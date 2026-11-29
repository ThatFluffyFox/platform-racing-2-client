package pr2.runtime;

import format.SVG;
import format.svg.FillType;
import format.svg.Group;
import format.svg.Group.DisplayElement;
import format.svg.Text;
import haxe.Json;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.display.Graphics;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.utils.Assets;

/** Loads Animate-exported SVG text and renders it as OpenFL vector graphics. */
class SvgAsset {
	private static inline var SVG_PREFIX = "assets/svg/";
	private static inline var SVG_PACK_PREFIX = "assets/svg-packs/";
	private static final parsed:Map<String, SvgDocument> = new Map();
	private static final packEntries:Map<String, Dynamic> = new Map();
	private static final symbolExcludedContent:Map<String, String> = new Map();

	public static function create(assetPath:String):Shape {
		return get(assetPath).createShape();
	}

	/**
		`create`, but as a GPU triangle mesh (`GpuVectorMesh`) when the art converts;
		otherwise the ordinary vector shape. The mesh is built once per asset.
	**/
	public static function createMesh(assetPath:String):Shape {
		return get(assetPath).createMeshShape();
	}

	/**
		Renders an SVG plus its static text elements. The `format.svg` Graphics
		backend deliberately no-ops `renderText`, so source-derived presentation
		frames containing authored text otherwise appear blank. TextFields retain
		the SVG parser's composed matrices and use the embedded PR2 font faces.
	**/
	public static function createWithText(assetPath:String):Sprite {
		var content = prepare(loadText(assetPath));
		var svg = new SVG(content);
		var container = new Sprite();
		var shape = shapeFromPrepared(content);
		container.addChild(shape);

		var descriptors:Array<Text> = [];
		collectTextDescriptors(svg.data, descriptors);
		var values:Array<String> = [];
		collectTextValues(Xml.parse(content).firstElement(), values);
		for (i in 0...descriptors.length) {
			if (i >= values.length || values[i] == "") continue;
			var descriptor = descriptors[i];
			var color = switch (descriptor.fill) {
				case FillSolid(value): value;
				default: 0x000000;
			};
			var field = new TextField();
			field.autoSize = TextFieldAutoSize.LEFT;
			field.embedFonts = true;
			field.mouseEnabled = false;
			field.selectable = false;
			field.defaultTextFormat = new TextFormat(FontResolver.resolve(descriptor.font_family), Math.round(descriptor.font_size), color);
			field.text = values[i];
			// TextField includes a two-pixel gutter; remove it and align its top to
			// the SVG baseline before applying the fully composed SVG matrix.
			field.x = descriptor.x - 2;
			field.y = descriptor.y - descriptor.font_size - 2;
			field.alpha = descriptor.fill_alpha;
			var textContainer = new Sprite();
			textContainer.transform.matrix = descriptor.matrix;
			textContainer.addChild(field);
			container.addChild(textContainer);
		}
		return container;
	}

	private static function collectTextDescriptors(group:Group, output:Array<Text>):Void {
		for (child in group.children) {
			switch (child) {
				case DisplayText(text): output.push(text);
				case DisplayGroup(childGroup): collectTextDescriptors(childGroup, output);
				case DisplayPath(_):
			}
		}
	}

	private static function collectTextValues(node:Xml, output:Array<String>):Void {
		if (node == null) return;
		if (node.nodeType == Xml.Element && localName(node.nodeName) == "text") {
			output.push(xmlText(node));
			return;
		}
		if (node.nodeType != Xml.Element && node.nodeType != Xml.Document) return;
		for (child in node) collectTextValues(child, output);
	}

	private static function xmlText(node:Xml):String {
		var value = "";
		for (child in node) {
			switch (child.nodeType) {
				case Xml.PCData, Xml.CData: value += child.nodeValue;
				case Xml.Element: value += xmlText(child);
				default:
			}
		}
		return value;
	}

	public static function createFromText(content:String):Shape {
		var prepared = prepare(content);
		return shapeFromPrepared(prepared);
	}

	/** Renders an authored composition without instances of one nested XFL symbol. */
	public static function createWithoutSymbol(assetPath:String, symbolName:String):Shape {
		var cacheKey = assetPath + "\n" + symbolName;
		var content = symbolExcludedContent.get(cacheKey);
		if (content != null) return shapeFromPrepared(content);
		var document = Xml.parse(prepare(loadText(assetPath)));
		var root = document.firstElement();
		if (root == null) throw 'Invalid SVG asset $assetPath';
		removeSymbol(root, symbolName);
		content = prepare(document.toString());
		symbolExcludedContent.set(cacheKey, content);
		return shapeFromPrepared(content);
	}

	/** Applies Flash-style solid color channels to named XFL instance groups before rendering. */
	public static function createTinted(assetPath:String, tints:Map<String, Int>, hidden:Array<String>):Shape {
		var document = Xml.parse(prepare(loadText(assetPath)));
		var root = document.firstElement();
		if (root == null) throw 'Invalid SVG asset $assetPath';
		applyNamedTints(root, tints, hidden, null);
		var content = document.toString();
		return shapeFromPrepared(content);
	}

	/** Renders the local contents of one named XFL instance without its attachment matrix. */
	public static function createInstanceContents(assetPath:String, instanceName:String):Shape {
		var document = Xml.parse(prepare(loadText(assetPath)));
		var root = document.firstElement();
		if (root == null) throw 'Invalid SVG asset $assetPath';
		var instance = findNamedInstance(root, instanceName);
		if (instance == null) throw 'SVG asset $assetPath has no instance $instanceName';
		var content = "";
		for (child in instance) content += child.toString();
		var width = root.get("width");
		var height = root.get("height");
		var viewBox = root.get("viewBox");
		var isolated = '<svg xmlns="http://www.w3.org/2000/svg" width="$width" height="$height" viewBox="$viewBox">$content</svg>';
		return createFromText(isolated);
	}

	/** Returns artwork translated so its visible bounds begin at local (0, 0). */
	public static function createNormalized(assetPath:String):Sprite {
		var container = new Sprite();
		var shape = create(assetPath);
		var bounds = shape.getBounds(shape);
		shape.x = -bounds.x;
		shape.y = -bounds.y;
		container.addChild(shape);
		return container;
	}

	/** Returns artwork normalized to its visible top-left and fitted to a box. */
	public static function createFitted(assetPath:String, width:Float, height:Float):Sprite {
		var container = createNormalized(assetPath);
		var shape = container.getChildAt(0);
		var bounds = shape.getBounds(shape);
		if (bounds.width > 0 && bounds.height > 0) {
			shape.scaleX = width / bounds.width;
			shape.scaleY = height / bounds.height;
		}
		return container;
	}

	public static function bounds(assetPath:String):Rectangle {
		var shape = create(assetPath);
		return shape.getBounds(shape);
	}

	/**
		Recolours `shape` to Flash's `ColorTransform.color = color` result (every
		fill, stroke and gradient stop becomes `color`, alpha kept) by drawing a
		pre-tinted copy of `assetPath` instead of setting a colour transform.
		On HTML5 a colour transform makes OpenFL rasterize the shape into its own
		bitmap, which lands slightly blurred and offset over the art beneath it,
		so black shapes that the tinted channel covers exactly in Flash (the moon
		hat's eye) show a dark fringe. Returns false for hairline art, which
		keeps using the colour transform.
	**/
	public static function applySolidTint(shape:Shape, assetPath:String, color:Int, mesh:Bool = false):Bool {
		var key = assetPath + "#" + StringTools.hex(color & 0xFFFFFF, 6);
		var svg = tinted.get(key);
		if (svg == null) {
			var document = Xml.parse(prepare(loadText(assetPath)));
			var root = document.firstElement();
			if (root == null) throw 'Invalid SVG asset $assetPath';
			// Paths without a fill attribute inherit the root's (default black).
			root.set("fill", "#000000");
			applyNamedTints(root, new Map(), [], color & 0xFFFFFF);
			svg = new SvgDocument(document.toString());
			// A solid tint only recolours fills: the outlines match the asset's.
			svg.geometryKey = assetPath;
			tinted.set(key, svg);
		}
		if (svg.usesHairlines()) return false;
		if (mesh) svg.drawMeshInto(shape); else svg.drawInto(shape);
		shape.transform.colorTransform = new openfl.geom.ColorTransform();
		return true;
	}

	private static final tinted:Map<String, SvgDocument> = new Map();

	private static function get(assetPath:String):SvgDocument {
		var svg = parsed.get(assetPath);
		if (svg == null) {
			var content = prepare(loadText(assetPath));
			svg = new SvgDocument(content);
			svg.geometryKey = assetPath;
			parsed.set(assetPath, svg);
		}
		return svg;
	}

	private static function shapeFromPrepared(content:String):Shape {
		return new SvgDocument(content).createShape();
	}

	/** Test seam for HTML5's positive local hairline compensation. */
	private static function shapeFromPreparedAtHairlineThickness(content:String, thickness:Float):Shape {
		return new SvgDocument(content).createShapeAtHairlineThickness(thickness);
	}

	private static function loadText(assetPath:String):String {
		var content:Null<String> = null;
		#if sys
		#if pr2_test
		if (StringTools.startsWith(assetPath, "assets/mobile/") && sys.FileSystem.exists(assetPath)) content = sys.io.File.getContent(assetPath);
		#end
		if (StringTools.startsWith(assetPath, SVG_PREFIX)) {
			// Repository tools can read source SVGs directly. Installed native apps
			// have only the packaged assets, so continue to the pack lookup there.
			var localPath = "art/svg/" + assetPath.substr(SVG_PREFIX.length);
			if (sys.FileSystem.exists(localPath)) content = sys.io.File.getContent(localPath);
		}
		#end
		if (content == null && StringTools.startsWith(assetPath, SVG_PREFIX)) {
			content = loadPackEntry(assetPath);
		}
		// Non-SVG text assets retain the ordinary OpenFL lookup path.
		try {
			if (content == null) content = Assets.getText(assetPath);
		} catch (_:Dynamic) {
			// Direct `<asset>` SVG entries are classified as binary by OpenFL.
			// Fall through to getBytes for any remaining legacy asset.
		}
		if (content == null) {
			try {
				var bytes = Assets.getBytes(assetPath);
				if (bytes != null) content = bytes.toString();
			} catch (_:Dynamic) {
				// Packed SVG entries deliberately have no individual OpenFL asset.
			}
		}
		if (content == null) {
			throw 'Missing SVG asset $assetPath';
		}
		return content;
	}

	private static function loadPackEntry(assetPath:String):Null<String> {
		var group = packGroup(assetPath);
		var entries = packEntries.get(group);
		if (entries == null) {
			var packPath = SVG_PACK_PREFIX + group + ".json";
			var packText = Assets.getText(packPath);
			if (packText == null) throw 'Missing SVG pack $packPath';
			var pack:Dynamic = Json.parse(packText);
			entries = Reflect.field(pack, "entries");
			if (entries == null) throw 'Invalid SVG pack $packPath';
			packEntries.set(group, entries);
		}
		var content:Dynamic = Reflect.field(entries, assetPath);
		return content == null ? null : Std.string(content);
	}

	private static function packGroup(assetPath:String):String {
		var relative = assetPath.substr(SVG_PREFIX.length);
		var parts = relative.split("/");
		return parts[0] == "character" ? "character_" + parts[1] : parts[0];
	}

	/** openfl/svg does not implement SVG <use>; Animate relies on it heavily. */
	public static function prepare(content:String):String {
		// Animate writes `matrix( 1, ...)`; openfl/svg's permissive separator
		// regex interprets that leading space as an empty first operand.
		var normalized = ~/matrix\(\s+/g.replace(content, "matrix(");
		var document = Xml.parse(normalized);
		var root = document.firstElement();
		if (root == null) {
			return content;
		}
		var definitions:Map<String, Xml> = new Map();
		collectIds(root, definitions);
		expandChildren(root, definitions, false);
		var expandedDefinitions:Map<String, Xml> = new Map();
		collectIds(root, expandedDefinitions);
		bakeColorTransforms(root, SvgColorTransform.IDENTITY, expandedDefinitions, new Map());
		return document.toString();
	}

	/**
		Bake group opacity and Animate's colour-transform filters into the paint.

		Animate exports a Flash instance colour transform (alpha, tint, brightness)
		as `filter="url(#…)"` pointing at a single diagonal `feColorMatrix`.
		`format.svg` ignores filters, so those instances drew at full opacity in
		their authored colours (e.g. the gladiator body's translucent highlights
		painted it white). Fold each such transform, composed down the group tree,
		into fill/stroke colours and gradient stops like Flash's per-instance
		ColorTransform. Gradients are cloned per transform so a shared gradient is
		never transformed twice.
	**/
	private static function bakeColorTransforms(node:Xml, inherited:SvgColorTransform, definitions:Map<String, Xml>,
		gradientClones:Map<String, String>):Void {
		if (node.nodeType != Xml.Element || localName(node.nodeName) == "defs") return;
		var local = SvgColorTransform.IDENTITY;
		if (node.exists("opacity")) {
			var parsed = Std.parseFloat(node.get("opacity"));
			if (!Math.isNaN(parsed)) local = SvgColorTransform.alpha(parsed);
			node.remove("opacity");
		}
		var filter = node.get("filter");
		if (filter != null) {
			var transform = colorMatrixFilter(filter, definitions);
			if (transform != null) {
				local = transform.then(local);
				node.remove("filter");
			}
		}
		var combined = local.then(inherited);
		if (isPaintedElement(localName(node.nodeName))) {
			if (!combined.isIdentity()) {
				transformPaint(node, "fill", combined, definitions, gradientClones);
				transformPaint(node, "stroke", combined, definitions, gradientClones);
			}
			combined = SvgColorTransform.IDENTITY;
		}
		for (child in node.elements()) bakeColorTransforms(child, combined, definitions, gradientClones);
	}

	/** The colour transform of a filter made only of one diagonal `feColorMatrix`, else null. **/
	private static function colorMatrixFilter(reference:String, definitions:Map<String, Xml>):Null<SvgColorTransform> {
		var id = paintReference(reference);
		if (id == null) return null;
		var filter = definitions.get(id);
		if (filter == null || localName(filter.nodeName) != "filter") return null;
		var primitives = [for (child in filter.elements()) child];
		if (primitives.length != 1 || localName(primitives[0].nodeName) != "feColorMatrix") return null;
		var matrix = primitives[0];
		var input = matrix.get("in");
		if (input != null && input != "SourceGraphic") return null;
		var type = matrix.get("type");
		if (type != null && type != "matrix") return null;
		var text = matrix.get("values");
		if (text == null) return null;
		var values = [for (part in ~/[\s,]+/g.split(StringTools.trim(text))) Std.parseFloat(part)];
		if (values.length != 20) return null;
		for (row in 0...4) {
			for (column in 0...4) {
				if (row != column && values[row * 5 + column] != 0) return null;
			}
		}
		for (value in values) if (Math.isNaN(value)) return null;
		return new SvgColorTransform([values[0], values[6], values[12], values[18]], [values[4], values[9], values[14], values[19]]);
	}

	private static function paintReference(paint:Null<String>):Null<String> {
		if (paint == null) return null;
		paint = StringTools.trim(paint);
		if (!StringTools.startsWith(paint, "url(#") || !StringTools.endsWith(paint, ")")) return null;
		return paint.substr(5, paint.length - 6);
	}

	private static function transformPaint(node:Xml, attribute:String, transform:SvgColorTransform, definitions:Map<String, Xml>,
		gradientClones:Map<String, String>):Void {
		var paint = node.get(attribute);
		var opacityAttribute = attribute + "-opacity";
		var id = paintReference(paint);
		if (id != null) {
			// `format.svg` applies path alpha to solid fills but not gradient fills.
			var clone = transformedGradient(id, transform, definitions, gradientClones);
			if (clone != null) node.set(attribute, 'url(#$clone)');
			return;
		}
		if (paint == null && attribute == "stroke") return;
		if (paint == "none") return;
		var color = parseColor(paint == null ? "#000000" : paint);
		if (color == null) {
			// Unknown paint: keep the colour and still apply the alpha part.
			var own = node.exists(opacityAttribute) ? Std.parseFloat(node.get(opacityAttribute)) : 1.0;
			if (Math.isNaN(own)) own = 1;
			node.set(opacityAttribute, Std.string(transform.alphaOf(own)));
			return;
		}
		var own = node.exists(opacityAttribute) ? Std.parseFloat(node.get(opacityAttribute)) : 1.0;
		if (Math.isNaN(own)) own = 1;
		node.set(attribute, formatColor(transform.colorOf(color)));
		node.set(opacityAttribute, Std.string(transform.alphaOf(own)));
	}

	private static function transformedGradient(id:String, transform:SvgColorTransform, definitions:Map<String, Xml>,
		gradientClones:Map<String, String>):Null<String> {
		var key = id + "|" + transform.key();
		if (gradientClones.exists(key)) return gradientClones.get(key);
		var gradient = definitions.get(id);
		if (gradient == null || gradient.parent == null) return null;
		var clone = Xml.parse(gradient.toString()).firstElement();
		var cloneId = '${id}__ct${Lambda.count(gradientClones)}';
		clone.set("id", cloneId);
		for (stop in clone.elements()) {
			if (localName(stop.nodeName) != "stop") continue;
			var color = parseColor(stop.exists("stop-color") ? stop.get("stop-color") : "#000000");
			if (color != null) stop.set("stop-color", formatColor(transform.colorOf(color)));
			var own = stop.exists("stop-opacity") ? Std.parseFloat(stop.get("stop-opacity")) : 1.0;
			if (Math.isNaN(own)) own = 1;
			stop.set("stop-opacity", Std.string(transform.alphaOf(own)));
		}
		gradient.parent.addChild(clone);
		definitions.set(cloneId, clone);
		gradientClones.set(key, cloneId);
		return cloneId;
	}

	private static function parseColor(paint:String):Null<Int> {
		paint = StringTools.trim(paint);
		if (StringTools.startsWith(paint, "#")) {
			var hex = paint.substr(1);
			if (hex.length == 3) hex = hex.charAt(0) + hex.charAt(0) + hex.charAt(1) + hex.charAt(1) + hex.charAt(2) + hex.charAt(2);
			if (hex.length != 6) return null;
			return Std.parseInt("0x" + hex);
		}
		return switch (paint.toLowerCase()) {
			case "black": 0x000000;
			case "white": 0xFFFFFF;
			default: null;
		};
	}

	private static function formatColor(color:Int):String {
		return "#" + StringTools.hex(color & 0xFFFFFF, 6);
	}

	private static function isPaintedElement(name:String):Bool {
		return ["path", "rect", "circle", "ellipse", "line", "polyline", "polygon", "text"].indexOf(name) >= 0;
	}

	private static function collectIds(node:Xml, definitions:Map<String, Xml>):Void {
		if (node.nodeType != Xml.Element) {
			return;
		}
		if (node.exists("id")) {
			definitions.set(node.get("id"), node);
		}
		for (child in node.elements()) {
			collectIds(child, definitions);
		}
	}

	private static function expandChildren(parent:Xml, definitions:Map<String, Xml>, insideDefs:Bool):Void {
		var children = [for (child in parent) child];
		for (child in children) {
			parent.removeChild(child);
		}
		for (child in children) {
			if (child.nodeType != Xml.Element) {
				parent.addChild(child);
				continue;
			}
			var childInsideDefs = insideDefs || localName(child.nodeName) == "defs";
			if (!childInsideDefs && localName(child.nodeName) == "use") {
				var replacement = expandedUse(child, definitions);
				if (replacement != null) {
					expandChildren(replacement, definitions, false);
					parent.addChild(replacement);
				}
				continue;
			}
			expandChildren(child, definitions, childInsideDefs);
			parent.addChild(child);
		}
	}

	private static function expandedUse(use:Xml, definitions:Map<String, Xml>):Null<Xml> {
		var href = use.exists("xlink:href") ? use.get("xlink:href") : use.get("href");
		if (href == null || href.charAt(0) != "#") {
			return null;
		}
		var source = definitions.get(href.substr(1));
		if (source == null) {
			return null;
		}

		var clone = Xml.parse(source.toString()).firstElement();
		var wrapper = Xml.createElement("g");
		for (attribute in use.attributes()) {
			if (attribute != "href" && attribute != "xlink:href" && attribute != "x" && attribute != "y") {
				wrapper.set(attribute, use.get(attribute));
			}
		}
		var x = use.exists("x") ? Std.parseFloat(use.get("x")) : 0.0;
		var y = use.exists("y") ? Std.parseFloat(use.get("y")) : 0.0;
		if (x != 0 || y != 0) {
			var translated = Xml.createElement("g");
			translated.set("transform", 'translate($x,$y)');
			translated.addChild(clone);
			wrapper.addChild(translated);
		} else {
			wrapper.addChild(clone);
		}
		return wrapper;
	}

	private static inline function localName(name:String):String {
		var colon = name.indexOf(":");
		return colon < 0 ? name : name.substr(colon + 1);
	}

	private static function findNamedInstance(node:Xml, instanceName:String):Null<Xml> {
		if (node.nodeType != Xml.Element) return null;
		if (node.get("data-xfl-instance") == instanceName) return node;
		for (child in node.elements()) {
			var found = findNamedInstance(child, instanceName);
			if (found != null) return found;
		}
		return null;
	}

	private static function removeSymbol(node:Xml, symbolName:String):Void {
		var children = [for (child in node.elements()) child];
		for (child in children) {
			if (child.get("data-xfl-symbol") == symbolName) {
				node.removeChild(child);
			} else {
				removeSymbol(child, symbolName);
			}
		}
	}

	private static function applyNamedTints(node:Xml, tints:Map<String, Int>, hidden:Array<String>, inherited:Null<Int>):Bool {
		if (node.nodeType != Xml.Element) return true;
		var instance = node.get("data-xfl-instance");
		if (instance != null && hidden.indexOf(instance) >= 0) return false;
		var color = inherited;
		if (instance != null && tints.exists(instance)) color = tints.get(instance);
		if (color != null) {
			var encoded = "#" + StringTools.hex(color, 6);
			for (attribute in ["fill", "stroke", "stop-color", "flood-color"]) {
				var value = node.get(attribute);
				if (value != null && StringTools.startsWith(value, "#")) node.set(attribute, encoded);
			}
		}
		var children = [for (child in node) child];
		for (child in children) if (!applyNamedTints(child, tints, hidden, color)) node.removeChild(child);
		return true;
	}
}

private class SvgDocument {
	private final content:String;
	private final rendered:Shape;
	private final hasHairlines:Bool;
	private final authoredBounds:Rectangle;
	private static inline var MAX_HAIRLINE_RENDERS:Int = 4;
	private final hairlineRenders:Map<String, Shape> = new Map();
	private var hairlineRenderCount:Int = 0;

	public function new(content:String) {
		this.content = content;
		hasHairlines = content.indexOf('stroke-width="0"') >= 0;
		var svg = new SVG(content);
		rendered = new Shape();
		new SvgGradientStrokeRenderer(svg.data, content).render(rendered.graphics);
		authoredBounds = rendered.getBounds(rendered);
	}

	public function createShape():Shape {
		if (hasHairlines) {
			return new HairlineSvgShape(renderHairlines, authoredBounds);
		}
		var shape = new Shape();
		shape.graphics.copyFrom(rendered.graphics);
		return shape;
	}

	public function usesHairlines():Bool return hasHairlines;

	/** Names this document's outlines for `GpuVectorMesh`'s geometry cache. */
	public var geometryKey:Null<String>;
	private var meshRendered:Null<Shape>;
	private var meshTried:Bool = false;

	/**
		Raster pixels per art unit for GPU parts: crisp for a character preview
		shown up to about 2x on a 2x display.
	**/
	public static inline var GPU_RASTER_SCALE:Float = 4;

	/**
		The art drawn once into a bitmap at GPU_RASTER_SCALE and shown as one
		bitmap-filled quad (`beginBitmapFill` without a matrix + `drawTriangles`),
		which OpenFL draws on the GPU at any transform without re-rasterizing.
		This replaced a triangulated vector mesh (`GpuVectorMesh`), which dropped
		some shapes (the Jigg hat's J) and left hairline seams between its bands.
	**/
	private function meshGraphics():Null<Graphics> {
		if (!meshTried) {
			meshTried = true;
			if (!hasHairlines) {
				var bounds = rendered.getBounds(rendered);
				if (bounds.width > 0 && bounds.height > 0) {
					var scale = GPU_RASTER_SCALE;
					var data = new openfl.display.BitmapData(Std.int(Math.ceil(bounds.width * scale)) + 2,
						Std.int(Math.ceil(bounds.height * scale)) + 2, true, 0);
					data.draw(rendered, new openfl.geom.Matrix(scale, 0, 0, scale, -bounds.x * scale + 1, -bounds.y * scale + 1), null, null, null,
						true);
					var x0 = bounds.x - 1 / scale, y0 = bounds.y - 1 / scale;
					var x1 = x0 + data.width / scale, y1 = y0 + data.height / scale;
					var shape = new Shape();
					shape.graphics.beginBitmapFill(data, null, false, true);
					shape.graphics.drawTriangles(openfl.Vector.ofArray([x0, y0, x1, y0, x1, y1, x0, y1]),
						openfl.Vector.ofArray([0, 1, 2, 0, 2, 3]), openfl.Vector.ofArray([0.0, 0, 1, 0, 1, 1, 0, 1]));
					shape.graphics.endFill();
					meshRendered = shape;
				}
			}
		}
		return meshRendered == null ? null : meshRendered.graphics;
	}

	public function createMeshShape():Shape {
		var graphics = meshGraphics();
		if (graphics == null) return createShape();
		var shape = new Shape();
		shape.graphics.copyFrom(graphics);
		return shape;
	}

	public function drawMeshInto(shape:Shape):Void {
		var graphics = meshGraphics();
		if (graphics == null) {
			drawInto(shape);
			return;
		}
		shape.graphics.clear();
		shape.graphics.copyFrom(graphics);
	}

	public function drawInto(shape:Shape):Void {
		shape.graphics.clear();
		shape.graphics.copyFrom(rendered.graphics);
	}

	public function createShapeAtHairlineThickness(thickness:Float):Shape {
		var shape = new HairlineSvgShape(renderHairlines, authoredBounds);
		shape.refreshAt(thickness);
		return shape;
	}

	/**
		Every hairline instance used to parse and render the SVG again, twice when
		a scale9 grid was set after creation; the 30-odd SquarePanel buttons of an
		editor sidebar spent most of its build doing that. Render once per
		thickness (one per window scale) and copy, as `createShape` does.
	**/
	private function renderHairlines(graphics:Graphics, thickness:Float):Void {
		var key = Std.string(thickness);
		var cached = hairlineRenders.get(key);
		if (cached == null) {
			if (hairlineRenderCount >= MAX_HAIRLINE_RENDERS) {
				hairlineRenders.clear();
				hairlineRenderCount = 0;
			}
			cached = new Shape();
			var svg = new SVG(content);
			new SvgGradientStrokeRenderer(svg.data, content, thickness).render(cached.graphics);
			hairlineRenders.set(key, cached);
			hairlineRenderCount++;
		}
		graphics.clear();
		graphics.copyFrom(cached.graphics);
	}
}

/** Re-renders hairline SVGs when SHOW_ALL changes its device scale. */
@:access(openfl.display.Graphics)
private class HairlineSvgShape extends Shape {
	private final renderHairlines:(Graphics, Float) -> Void;
	private final authoredBounds:Rectangle;
	private var lastThickness:Float = Math.NaN;
	private var lastPadded:Bool = false;

	public function new(renderHairlines:(Graphics, Float) -> Void, authoredBounds:Rectangle) {
		super();
		this.renderHairlines = renderHairlines;
		this.authoredBounds = authoredBounds.clone();
		addEventListener(Event.ADDED_TO_STAGE, addedToStage);
		addEventListener(Event.REMOVED_FROM_STAGE, removedFromStage);
		refresh();
	}

	private function addedToStage(_event:Event):Void {
		addEventListener(Event.ENTER_FRAME, enteredFrame);
		refresh();
	}

	private function removedFromStage(_event:Event):Void {
		removeEventListener(Event.ENTER_FRAME, enteredFrame);
	}

	private function enteredFrame(_event:Event):Void {
		refresh();
	}

	private function refresh():Void {
		refreshAt(HairlineScale.current(stage));
	}

	public function refreshAt(thickness:Float):Void {
		var padded = scale9Grid != null;
		if (!Math.isNaN(lastThickness) && Math.abs(lastThickness - thickness) < 0.000001 && padded == lastPadded) return;
		lastThickness = thickness;
		lastPadded = padded;
		renderHairlines(graphics, thickness);
		// HTML5 needs a positive local width to rasterize a one-device-pixel
		// hairline, but that width must not enlarge Flash's zero-width bounds.
		// Layout and scale9 sizing therefore continue to use the authored bounds.
		var bounds = authoredBounds.clone();
		// Scale9 panels are rasterized only inside their bounds, which cut off the
		// outer half of their edge lines (the pale top border of panels all but
		// vanished). Pad them by one line width so each edge stays a solid pixel.
		if (padded) bounds.inflate(thickness, thickness);
		graphics.__bounds = bounds;
	}
}
