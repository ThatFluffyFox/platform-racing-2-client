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
		graphics.lineStyle(LINE_THICKNESS, 0x777777, 0.25);
		var curX:Float = 0;
		while (curX <= maxSegsX) {
			graphics.moveTo(curX, 0);
			graphics.lineTo(curX, maxSegsY);
			curX += SEG_SIZE;
		}
		var curY:Float = 0;
		while (curY <= maxSegsY) {
			graphics.moveTo(0, curY);
			graphics.lineTo(maxSegsX, curY);
			curY += SEG_SIZE;
		}
	}
}
