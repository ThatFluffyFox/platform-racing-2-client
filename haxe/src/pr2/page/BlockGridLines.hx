package pr2.page;

import openfl.display.Sprite;

/**
	Level-editor block grid overlay from `background.BlockGridLines`.
**/
class BlockGridLines extends Sprite {
	public static inline var SEG_SIZE:Float = 30;
	public static inline var VIEW_WIDTH:Float = 550;
	public static inline var VIEW_HEIGHT:Float = 400;
	private static inline var LINE_THICKNESS:Float = 1;

	public var drawnWidth(default, null):Float = 0;
	public var drawnHeight(default, null):Float = 0;

	public function new() {
		super();
		mouseEnabled = false;
		mouseChildren = false;
		drawGrid(1);
	}

	public function setZoom(zoom:Float):Void {
		if (Math.isNaN(zoom) || zoom <= 0) {
			return;
		}
		drawGrid(zoom);
	}

	/**
		Flash `BlockGridLines.setPos`: `remX %= segSize; x = remX -
		floor((width / 2) / segSize) * segSize`, so the grid is centred on the page
		origin. `originX/Y` is where that origin sits in this parent.
	**/
	public function setPos(remX:Float, remY:Float, originX:Float = 0, originY:Float = 0):Void {
		x = originX + remX % SEG_SIZE - Math.floor((drawnWidth + LINE_THICKNESS) / 2 / SEG_SIZE) * SEG_SIZE;
		y = originY + remY % SEG_SIZE - Math.floor((drawnHeight + LINE_THICKNESS) / 2 / SEG_SIZE) * SEG_SIZE;
	}

	public function remove():Void {
		graphics.clear();
		if (parent != null) {
			parent.removeChild(this);
		}
	}

	private function drawGrid(zoom:Float):Void {
		var maxSegsX = VIEW_WIDTH / zoom + SEG_SIZE;
		var maxSegsY = VIEW_HEIGHT / zoom + SEG_SIZE;
		drawnWidth = maxSegsX;
		drawnHeight = maxSegsY;
		graphics.clear();
		// Flash draws 1-unit lines in the scaled page, so they thin out (and fade)
		// as the editor zooms out and thicken as it zooms in.
		//
		// The lines are 1-unit-wide filled quads drawn as triangles, not strokes:
		// OpenFL draws strokes on a canvas at the on-screen scale, so every frame
		// of a zoom glide re-rasterized the whole grid (up to ~2800 x 2000 px)
		// and uploaded it as a texture. Solid-fill triangles render on the GPU at
		// any scale. Horizontal lines stop at the vertical ones, so crossings are
		// not doubled, as with one stroked path.
		var half = LINE_THICKNESS / 2;
		var vertices = new openfl.Vector<Float>();
		var indices = new openfl.Vector<Int>();
		function quad(x0:Float, y0:Float, x1:Float, y1:Float):Void {
			var base = Std.int(vertices.length / 2);
			vertices.push(x0);
			vertices.push(y0);
			vertices.push(x1);
			vertices.push(y0);
			vertices.push(x1);
			vertices.push(y1);
			vertices.push(x0);
			vertices.push(y1);
			indices.push(base);
			indices.push(base + 1);
			indices.push(base + 2);
			indices.push(base);
			indices.push(base + 2);
			indices.push(base + 3);
		}
		var columns:Array<Float> = [];
		var curX:Float = 0;
		while (curX <= maxSegsX) {
			columns.push(curX);
			quad(curX - half, -half, curX + half, maxSegsY + half);
			curX += SEG_SIZE;
		}
		var curY:Float = 0;
		while (curY <= maxSegsY) {
			var from = -half;
			for (column in columns) {
				if (column - half > from) quad(from, curY - half, column - half, curY + half);
				from = column + half;
			}
			if (maxSegsX + half > from) quad(from, curY - half, maxSegsX + half, curY + half);
			curY += SEG_SIZE;
		}
		graphics.beginFill(0x777777, 0.25);
		graphics.drawTriangles(vertices, indices);
		graphics.endFill();
	}
}
