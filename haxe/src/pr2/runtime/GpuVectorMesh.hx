package pr2.runtime;

import openfl.Vector;
import openfl.display.BitmapData;
import openfl.display.GradientType;
import openfl.display.Graphics;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;

/**
	Converts filled vector art into triangle meshes that OpenFL's WebGL renderer
	draws on the GPU.

	OpenFL rasterizes ordinary vector commands (curves, fills, gradients) on the CPU
	into a canvas and uploads the result as a texture, and it does that again whenever
	the shape's on-screen transform changes. An idling character rotates its parts every
	frame, so every part was repainted and re-uploaded every frame. The hardware path
	(`Context3DGraphics`) accepts only `beginFill` / `beginBitmapFill` followed by
	`drawTriangles`, so this converts each fill once:

	- curves are flattened to polylines in local coordinates;
	- each fill is decomposed into horizontal trapezoids by a scanline sweep that
	  honours the active winding rule (even-odd by default, like `CanvasGraphics`), the
	  trapezoid edges are split where neighbouring bands meet so the mesh has no
	  T-junctions (no cracks), and each is fanned from its centre;
	- solid fills become colour-filled triangles; linear and radial gradient fills
	  become textured triangles over a small baked gradient texture, with per-vertex
	  UVs from the inverse gradient matrix (pad spread clamps like Flash).

	Fill groups keep their command order, so layering is unchanged. Art the GPU path
	cannot reproduce exactly (strokes, bitmap or shader fills, reflect/repeat
	gradients, existing triangles) is left alone: `convert` returns false and the
	caller keeps the original vector commands.
**/
class GpuVectorMesh {
	/**
		Curve flattening tolerance as a fraction of the art's larger side: well under
		a tenth of a pixel at the sizes characters are shown.
	**/
	private static inline var TOLERANCE_FRACTION:Float = 1 / 500;
	private static inline var MIN_TOLERANCE:Float = 0.01;
	private static inline var EPSILON:Float = 1e-9;
	private static inline var GRADIENT_SIZE:Int = 256;
	private static inline var GRADIENT_EXTENT:Float = 819.2;

	private static final gradientTextures:Map<String, BitmapData> = new Map();
	/** Triangulated geometry by outline: tinted copies of one asset share it. */
	private static final meshCache:Map<String, Mesh> = new Map();
	private static inline var MAX_CACHED_MESHES:Int = 4096;
	private static var cachedMeshes:Int = 0;

	/**
		Writes a triangle-mesh copy of `source` into `target` (which is cleared).
		Returns false, leaving `target` untouched, if the art uses a feature this
		converter does not reproduce.
	**/
	public static function convert(source:Graphics, target:Graphics, ?geometryKey:String):Bool {
		var commands = readCommands(source);
		if (commands == null) return false;
		var tolerance = flatteningTolerance(commands);
		var groups = buildFillGroups(commands, tolerance);
		if (groups == null) return false;
		target.clear();
		for (index in 0...groups.length) emitGroup(groups[index], target, geometryKey == null ? null : geometryKey + "#" + index);
		return true;
	}

	// ---------------------------------------------------------------- commands

	private static function readCommands(source:Graphics):Null<Array<VectorCommand>> {
		var out:Array<VectorCommand> = [];
		@:privateAccess var buffer = source.__commands;
		var reader = new openfl.display._internal.DrawCommandReader(buffer);
		var ok = true;
		for (type in buffer.types) {
			switch (type) {
				case BEGIN_FILL:
					var c = reader.readBeginFill();
					out.push(BeginFill(c.color & 0xFFFFFF, c.alpha));
				case BEGIN_GRADIENT_FILL:
					var c = reader.readBeginGradientFill();
					if (c.spreadMethod != null && c.spreadMethod != SpreadMethod.PAD) ok = false;
					out.push(BeginGradient(c.type, c.colors.copy(), c.alphas.copy(), c.ratios.copy(),
						c.matrix == null ? new Matrix() : c.matrix.clone(), c.focalPointRatio));
				case END_FILL:
					reader.readEndFill();
					out.push(EndFill);
				case MOVE_TO:
					var c = reader.readMoveTo();
					out.push(MoveTo(c.x, c.y));
				case LINE_TO:
					var c = reader.readLineTo();
					out.push(LineTo(c.x, c.y));
				case CURVE_TO:
					var c = reader.readCurveTo();
					out.push(CurveTo(c.controlX, c.controlY, c.anchorX, c.anchorY));
				case CUBIC_CURVE_TO:
					var c = reader.readCubicCurveTo();
					out.push(CubicTo(c.controlX1, c.controlY1, c.controlX2, c.controlY2, c.anchorX, c.anchorY));
				case DRAW_RECT:
					var c = reader.readDrawRect();
					out.push(MoveTo(c.x, c.y));
					out.push(LineTo(c.x + c.width, c.y));
					out.push(LineTo(c.x + c.width, c.y + c.height));
					out.push(LineTo(c.x, c.y + c.height));
					out.push(LineTo(c.x, c.y));
				case LINE_STYLE:
					var c = reader.readLineStyle();
					// Clearing the line style is harmless; an actual stroke is not converted.
					if (c.thickness != null) ok = false;
				case WINDING_EVEN_ODD:
					reader.readWindingEvenOdd();
					out.push(Winding(false));
				case WINDING_NON_ZERO:
					reader.readWindingNonZero();
					out.push(Winding(true));
				default:
					reader.skip(type);
					ok = false;
			}
			if (!ok) break;
		}
		reader.destroy();
		return ok ? out : null;
	}

	private static function flatteningTolerance(commands:Array<VectorCommand>):Float {
		var minX = Math.POSITIVE_INFINITY, minY = Math.POSITIVE_INFINITY;
		var maxX = Math.NEGATIVE_INFINITY, maxY = Math.NEGATIVE_INFINITY;
		inline function add(x:Float, y:Float):Void {
			if (x < minX) minX = x;
			if (x > maxX) maxX = x;
			if (y < minY) minY = y;
			if (y > maxY) maxY = y;
		}
		for (command in commands) {
			switch (command) {
				case MoveTo(x, y), LineTo(x, y): add(x, y);
				case CurveTo(cx, cy, x, y): add(cx, cy); add(x, y);
				case CubicTo(c1x, c1y, c2x, c2y, x, y): add(c1x, c1y); add(c2x, c2y); add(x, y);
				default:
			}
		}
		if (minX > maxX) return 1;
		return Math.max(MIN_TOLERANCE, Math.max(maxX - minX, maxY - minY) * TOLERANCE_FRACTION);
	}

	// ------------------------------------------------------------- fill groups

	/**
		Mirrors `CanvasGraphics`: a fill collects every subpath until `endFill` or the
		next `begin*Fill`; each subpath is implicitly closed; the pen position carries
		across commands (a path may start with `lineTo` from the current point).
	**/
	private static function buildFillGroups(commands:Array<VectorCommand>, tolerance:Float):Null<Array<FillGroup>> {
		var groups:Array<FillGroup> = [];
		var current:Null<FillGroup> = null;
		var subpath:Null<Array<Float>> = null;
		var penX = 0.0, penY = 0.0;
		var nonZero = false;

		function closeSubpath():Void {
			if (current != null && subpath != null && subpath.length >= 6) current.subpaths.push(subpath);
			subpath = null;
		}
		function finishGroup():Void {
			closeSubpath();
			if (current != null && current.subpaths.length > 0) groups.push(current);
			current = null;
		}
		function point(x:Float, y:Float):Void {
			if (current == null) return;
			if (subpath == null) subpath = [penX, penY];
			var n = subpath.length;
			if (Math.abs(subpath[n - 2] - x) > EPSILON || Math.abs(subpath[n - 1] - y) > EPSILON) {
				subpath.push(x);
				subpath.push(y);
			}
		}

		for (command in commands) {
			switch (command) {
				case BeginFill(color, alpha):
					finishGroup();
					current = new FillGroup(Solid(color, alpha), nonZero);
				case BeginGradient(type, colors, alphas, ratios, matrix, focal):
					finishGroup();
					current = new FillGroup(Gradient(type, colors, alphas, ratios, matrix, focal), nonZero);
				case EndFill:
					finishGroup();
				case Winding(isNonZero):
					nonZero = isNonZero;
					if (current != null) current.nonZero = isNonZero;
				case MoveTo(x, y):
					closeSubpath();
					penX = x;
					penY = y;
				case LineTo(x, y):
					point(x, y);
					penX = x;
					penY = y;
				case CurveTo(cx, cy, x, y):
					var segments = quadraticSegments(penX, penY, cx, cy, x, y, tolerance);
					for (i in 1...segments + 1) {
						var t = i / segments, mt = 1 - t;
						point(mt * mt * penX + 2 * mt * t * cx + t * t * x, mt * mt * penY + 2 * mt * t * cy + t * t * y);
					}
					penX = x;
					penY = y;
				case CubicTo(c1x, c1y, c2x, c2y, x, y):
					var segments = cubicSegments(penX, penY, c1x, c1y, c2x, c2y, x, y, tolerance);
					for (i in 1...segments + 1) {
						var t = i / segments, mt = 1 - t;
						var a = mt * mt * mt, b = 3 * mt * mt * t, c = 3 * mt * t * t, d = t * t * t;
						point(a * penX + b * c1x + c * c2x + d * x, a * penY + b * c1y + c * c2y + d * y);
					}
					penX = x;
					penY = y;
			}
		}
		finishGroup();
		return groups;
	}

	private static function quadraticSegments(x0:Float, y0:Float, cx:Float, cy:Float, x1:Float, y1:Float, tolerance:Float):Int {
		var dx = x0 - 2 * cx + x1, dy = y0 - 2 * cy + y1;
		var d = Math.sqrt(dx * dx + dy * dy);
		return Std.int(Math.max(1, Math.min(64, Math.ceil(Math.sqrt(d / (4 * tolerance))))));
	}

	private static function cubicSegments(x0:Float, y0:Float, c1x:Float, c1y:Float, c2x:Float, c2y:Float, x1:Float, y1:Float,
			tolerance:Float):Int {
		var ax = x0 - 2 * c1x + c2x, ay = y0 - 2 * c1y + c2y;
		var bx = c1x - 2 * c2x + x1, by = c1y - 2 * c2y + y1;
		var d = Math.max(Math.sqrt(ax * ax + ay * ay), Math.sqrt(bx * bx + by * by));
		return Std.int(Math.max(1, Math.min(96, Math.ceil(Math.sqrt(3 * d / (4 * tolerance))))));
	}

	// ------------------------------------------------------------------ sweep

	/**
		`key` names the group's geometry when the caller knows it (an SVG asset's
		recoloured copies share their outlines); otherwise the outline itself is the key.
	**/
	private static function emitGroup(group:FillGroup, target:Graphics, ?key:String):Void {
		if (key == null) key = (group.nonZero ? "n" : "e") + group.subpaths.map(function(path) return path.join(",")).join("|");
		else {
			// Guard the shared key with the outline's shape counts.
			var points = 0;
			for (path in group.subpaths) points += path.length;
			key = (group.nonZero ? "n" : "e") + key + ":" + group.subpaths.length + ":" + points;
		}
		var mesh = meshCache.get(key);
		if (mesh == null) {
			mesh = triangulate(group.subpaths, group.nonZero);
			if (cachedMeshes < MAX_CACHED_MESHES) {
				meshCache.set(key, mesh);
				cachedMeshes++;
			}
		}
		if (mesh.indices.length == 0) return;
		switch (group.paint) {
			case Solid(color, alpha):
				target.beginFill(color, alpha);
				target.drawTriangles(mesh.vertices, mesh.indices);
				target.endFill();
			case Gradient(type, colors, alphas, ratios, matrix, focal):
				var texture = gradientTexture(type, colors, alphas, ratios, focal);
				var inverse = matrix.clone();
				inverse.invert();
				var uvt = new Vector<Float>(mesh.vertices.length);
				var i = 0;
				while (i < mesh.vertices.length) {
					var x = mesh.vertices[i], y = mesh.vertices[i + 1];
					var gx = inverse.a * x + inverse.c * y + inverse.tx;
					var gy = inverse.b * x + inverse.d * y + inverse.ty;
					uvt[i] = (gx / GRADIENT_EXTENT + 1) / 2;
					uvt[i + 1] = type == GradientType.RADIAL ? (gy / GRADIENT_EXTENT + 1) / 2 : 0.5;
					i += 2;
				}
				target.beginBitmapFill(texture, null, false, true);
				target.drawTriangles(mesh.vertices, mesh.indices, uvt);
				target.endFill();
		}
	}

	/**
		Scanline trapezoidation. Every edge endpoint and every crossing between two
		edges is an event row, so inside a band no edges cross and the winding count
		between consecutive edges is constant. Spans with a filled winding become
		trapezoids; their top and bottom sides are then split at every corner other
		trapezoids place on the same row, which removes T-junctions, and each
		trapezoid is fanned from its centre.
	**/
	public static function triangulate(subpaths:Array<Array<Float>>, nonZero:Bool):Mesh {
		var edges:Array<Edge> = [];
		for (path in subpaths) {
			var n = Std.int(path.length / 2);
			for (i in 0...n) {
				var j = (i + 1) % n;
				var x0 = path[i * 2], y0 = path[i * 2 + 1];
				var x1 = path[j * 2], y1 = path[j * 2 + 1];
				if (Math.abs(y1 - y0) <= EPSILON) continue;
				edges.push(y0 < y1 ? new Edge(x0, y0, x1, y1, 1) : new Edge(x1, y1, x0, y0, -1));
			}
		}
		var mesh = new Mesh();
		if (edges.length < 2) return mesh;
		edges.sort(function(a, b) return a.y0 < b.y0 ? -1 : (a.y0 > b.y0 ? 1 : 0));

		var rows:Array<Float> = [];
		for (edge in edges) {
			rows.push(edge.y0);
			rows.push(edge.y1);
		}
		for (i in 0...edges.length) {
			var a = edges[i];
			var j = i + 1;
			var aMin = Math.min(a.x0, a.x1), aMax = Math.max(a.x0, a.x1);
			while (j < edges.length && edges[j].y0 < a.y1) {
				var b = edges[j];
				if (Math.max(b.x0, b.x1) >= aMin && Math.min(b.x0, b.x1) <= aMax) {
					var y = crossingY(a, b);
					if (y != null) rows.push(y);
				}
				j++;
			}
		}
		rows.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		var ys:Array<Float> = [];
		for (y in rows) if (ys.length == 0 || y - ys[ys.length - 1] > EPSILON) ys.push(y);

		var traps:Array<Trapezoid> = [];
		var rowXs:Array<Array<Float>> = [for (_ in ys) []];
		var active:Array<Edge> = [];
		var next = 0;
		for (k in 0...ys.length - 1) {
			var ya = ys[k], yb = ys[k + 1];
			while (next < edges.length && edges[next].y0 <= ya + EPSILON) active.push(edges[next++]);
			var band:Array<BandEdge> = [];
			var w = 0;
			while (w < active.length) {
				var edge = active[w];
				if (edge.y1 <= ya + EPSILON) {
					active.splice(w, 1);
					continue;
				}
				var xa = edge.xAt(ya), xb = edge.xAt(yb);
				band.push(new BandEdge(xa, xb, edge.dir));
				w++;
			}
			if (band.length < 2) continue;
			band.sort(function(a, b) {
				var ma = a.xa + a.xb, mb = b.xa + b.xb;
				return ma < mb ? -1 : (ma > mb ? 1 : 0);
			});
			var winding = 0;
			var start:Null<BandEdge> = null;
			for (edge in band) {
				var wasInside = nonZero ? winding != 0 : (winding & 1) != 0;
				winding += edge.dir;
				var isInside = nonZero ? winding != 0 : (winding & 1) != 0;
				if (!wasInside && isInside) {
					start = edge;
				} else if (wasInside && !isInside && start != null) {
					if (edge.xa - start.xa > EPSILON || edge.xb - start.xb > EPSILON) {
						traps.push(new Trapezoid(k, start.xa, edge.xa, start.xb, edge.xb));
						rowXs[k].push(start.xa);
						rowXs[k].push(edge.xa);
						rowXs[k + 1].push(start.xb);
						rowXs[k + 1].push(edge.xb);
					}
					start = null;
				}
			}
		}
		for (xs in rowXs) xs.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));

		for (trap in traps) {
			var ya = ys[trap.row], yb = ys[trap.row + 1];
			var boundary:Array<Float> = [];
			// Top side, left to right, split at every corner on this row.
			boundary.push(trap.topLeft);
			boundary.push(ya);
			var top = rowXs[trap.row];
			var t = firstAbove(top, trap.topLeft + EPSILON);
			while (t < top.length && top[t] < trap.topRight - EPSILON) {
				if (top[t] - boundary[boundary.length - 2] > EPSILON) {
					boundary.push(top[t]);
					boundary.push(ya);
				}
				t++;
			}
			boundary.push(trap.topRight);
			boundary.push(ya);
			// Bottom side, right to left.
			var bottom = rowXs[trap.row + 1];
			boundary.push(trap.bottomRight);
			boundary.push(yb);
			var b = firstAbove(bottom, trap.bottomRight - EPSILON) - 1;
			while (b >= 0 && bottom[b] > trap.bottomLeft + EPSILON) {
				if (boundary[boundary.length - 2] - bottom[b] > EPSILON) {
					boundary.push(bottom[b]);
					boundary.push(yb);
				}
				b--;
			}
			boundary.push(trap.bottomLeft);
			boundary.push(yb);
			mesh.addFan(boundary);
		}
		return mesh;
	}

	/** Index of the first value >= `x` in a sorted array. */
	private static function firstAbove(values:Array<Float>, x:Float):Int {
		var lo = 0, hi = values.length;
		while (lo < hi) {
			var mid = (lo + hi) >> 1;
			if (values[mid] < x) lo = mid + 1; else hi = mid;
		}
		return lo;
	}

	private static function crossingY(a:Edge, b:Edge):Null<Float> {
		var top = Math.max(a.y0, b.y0), bottom = Math.min(a.y1, b.y1);
		if (bottom - top <= EPSILON) return null;
		var da = a.xAt(top) - b.xAt(top);
		var db = a.xAt(bottom) - b.xAt(bottom);
		if ((da > EPSILON && db < -EPSILON) || (da < -EPSILON && db > EPSILON)) {
			return top + (bottom - top) * (da / (da - db));
		}
		return null;
	}

	// --------------------------------------------------------------- gradients

	private static function gradientTexture(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, focal:Float):BitmapData {
		var radial = type == GradientType.RADIAL;
		var key = (radial ? "r" : "l") + ":" + colors.join(",") + ":" + alphas.join(",") + ":" + ratios.join(",") + ":" + (radial ? focal : 0);
		var texture = gradientTextures.get(key);
		if (texture != null) return texture;
		var ramp = buildRamp(colors, alphas, ratios);
		if (!radial) {
			texture = new BitmapData(GRADIENT_SIZE, 1, true, 0);
			for (x in 0...GRADIENT_SIZE) texture.setPixel32(x, 0, ramp[x]);
		} else {
			texture = new BitmapData(GRADIENT_SIZE, GRADIENT_SIZE, true, 0);
			var f = Math.max(-0.99, Math.min(0.99, focal));
			for (py in 0...GRADIENT_SIZE) {
				var gy = (py + 0.5) / GRADIENT_SIZE * 2 - 1;
				for (px in 0...GRADIENT_SIZE) {
					var gx = (px + 0.5) / GRADIENT_SIZE * 2 - 1;
					var t = radialRatio(gx, gy, f);
					texture.setPixel32(px, py, ramp[Std.int(Math.min(GRADIENT_SIZE - 1, t * (GRADIENT_SIZE - 1) + 0.5))]);
				}
			}
		}
		gradientTextures.set(key, texture);
		return texture;
	}

	/** Gradient position of (x, y) for a unit-circle radial gradient with its focal point at (f, 0). */
	private static function radialRatio(x:Float, y:Float, f:Float):Float {
		if (Math.abs(f) < 1e-6) return Math.min(1, Math.sqrt(x * x + y * y));
		// Point = F + s * dir reaches the circle at s = 1 for t = 1.
		var dx = x - f, dy = y;
		var len = Math.sqrt(dx * dx + dy * dy);
		if (len < 1e-9) return 0;
		var ux = dx / len, uy = dy / len;
		// Solve |F + r * u| = 1 for r > 0.
		var b = f * ux;
		var c = f * f - 1;
		var r = -b + Math.sqrt(b * b - c);
		return Math.min(1, len / r);
	}

	/** Flash gradient ramp: ratios 0..255 with linear RGB/alpha interpolation, padded at the ends. */
	private static function buildRamp(colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>):Array<Int> {
		var ramp:Array<Int> = [];
		var count = Std.int(Math.min(colors.length, Math.min(alphas.length, ratios.length)));
		for (i in 0...GRADIENT_SIZE) {
			var r = i / (GRADIENT_SIZE - 1) * 255;
			var color = 0, alpha = 1.0;
			if (count == 0) {
				color = 0;
				alpha = 0;
			} else if (r <= ratios[0]) {
				color = colors[0];
				alpha = alphas[0];
			} else if (r >= ratios[count - 1]) {
				color = colors[count - 1];
				alpha = alphas[count - 1];
			} else {
				var s = 0;
				while (s < count - 2 && r > ratios[s + 1]) s++;
				var span = ratios[s + 1] - ratios[s];
				var t = span <= 0 ? 0.0 : (r - ratios[s]) / span;
				color = lerpColor(colors[s], colors[s + 1], t);
				alpha = alphas[s] + (alphas[s + 1] - alphas[s]) * t;
			}
			var a = Std.int(Math.max(0, Math.min(255, Math.round(alpha * 255))));
			ramp.push((a << 24) | (color & 0xFFFFFF));
		}
		return ramp;
	}

	private static inline function lerpColor(a:Int, b:Int, t:Float):Int {
		var r = Math.round(((a >> 16) & 0xFF) + ((((b >> 16) & 0xFF) - ((a >> 16) & 0xFF)) * t));
		var g = Math.round(((a >> 8) & 0xFF) + ((((b >> 8) & 0xFF) - ((a >> 8) & 0xFF)) * t));
		var bl = Math.round((a & 0xFF) + (((b & 0xFF) - (a & 0xFF)) * t));
		return (r << 16) | (g << 8) | bl;
	}
}

private enum VectorCommand {
	BeginFill(color:Int, alpha:Float);
	BeginGradient(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix, focal:Float);
	EndFill;
	MoveTo(x:Float, y:Float);
	LineTo(x:Float, y:Float);
	CurveTo(cx:Float, cy:Float, x:Float, y:Float);
	CubicTo(c1x:Float, c1y:Float, c2x:Float, c2y:Float, x:Float, y:Float);
	Winding(nonZero:Bool);
}

private enum FillPaint {
	Solid(color:Int, alpha:Float);
	Gradient(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix, focal:Float);
}

private class FillGroup {
	public final paint:FillPaint;
	public var nonZero:Bool;
	public final subpaths:Array<Array<Float>> = [];

	public function new(paint:FillPaint, nonZero:Bool) {
		this.paint = paint;
		this.nonZero = nonZero;
	}
}

private class Edge {
	public final x0:Float;
	public final y0:Float;
	public final x1:Float;
	public final y1:Float;
	public final dir:Int;

	public function new(x0:Float, y0:Float, x1:Float, y1:Float, dir:Int) {
		this.x0 = x0;
		this.y0 = y0;
		this.x1 = x1;
		this.y1 = y1;
		this.dir = dir;
	}

	/** Exact at the endpoints, so neighbouring bands share identical corners. */
	public inline function xAt(y:Float):Float {
		return y <= y0 ? x0 : (y >= y1 ? x1 : x0 + (x1 - x0) * ((y - y0) / (y1 - y0)));
	}
}

private class BandEdge {
	public final xa:Float;
	public final xb:Float;
	public final dir:Int;

	public function new(xa:Float, xb:Float, dir:Int) {
		this.xa = xa;
		this.xb = xb;
		this.dir = dir;
	}
}

private class Trapezoid {
	public final row:Int;
	public final topLeft:Float;
	public final topRight:Float;
	public final bottomLeft:Float;
	public final bottomRight:Float;

	public function new(row:Int, topLeft:Float, topRight:Float, bottomLeft:Float, bottomRight:Float) {
		this.row = row;
		this.topLeft = topLeft;
		this.topRight = topRight;
		this.bottomLeft = bottomLeft;
		this.bottomRight = bottomRight;
	}
}

class Mesh {
	public final vertices:Vector<Float> = new Vector<Float>();
	public final indices:Vector<Int> = new Vector<Int>();

	public function new() {}

	/** Fans a convex polygon (x, y pairs) from its centroid so every side stays an edge. */
	public function addFan(boundary:Array<Float>):Void {
		var n = Std.int(boundary.length / 2);
		if (n < 3) return;
		var cx = 0.0, cy = 0.0;
		for (i in 0...n) {
			cx += boundary[i * 2];
			cy += boundary[i * 2 + 1];
		}
		var base = Std.int(vertices.length / 2);
		vertices.push(cx / n);
		vertices.push(cy / n);
		for (i in 0...n) {
			vertices.push(boundary[i * 2]);
			vertices.push(boundary[i * 2 + 1]);
		}
		for (i in 0...n) {
			indices.push(base);
			indices.push(base + 1 + i);
			indices.push(base + 1 + (i + 1) % n);
		}
	}
}
