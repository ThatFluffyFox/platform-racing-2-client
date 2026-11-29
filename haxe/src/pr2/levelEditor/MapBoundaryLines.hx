package pr2.levelEditor;

import openfl.display.Shape;

/**
	Port-only Super Secret Options overlay: the edges of the level area the
	editor camera is normally kept inside (level x and y from 0 to 60000), drawn
	in level coordinates like the block layer. Only the stretch near the view is
	drawn, since one shape spanning the whole level is too large to render.
**/
class MapBoundaryLines extends Shape {
	/** Line width in level pixels, so it scales with the zoom like the block grid. */
	public static inline var LINE_WIDTH:Float = 2;

	public var color(default, null):Int = -1;
	private var drawnWindow:String = "";

	public function new() {
		super();
		name = "mapBoundaryLines";
	}

	public function setColor(value:Int):Void {
		if (color == value) return;
		color = value;
		drawnWindow = "";
	}

	/** Draws the boundary around the view centred on level point (`centerX`, `centerY`). */
	public function drawAround(centerX:Float, centerY:Float, halfWidth:Float, halfHeight:Float, levelWidth:Float, levelHeight:Float):Void {
		var stepX = Math.max(30, halfWidth / 2);
		var stepY = Math.max(30, halfHeight / 2);
		var cellX = Math.round(centerX / stepX);
		var cellY = Math.round(centerY / stepY);
		var window = cellX + "," + cellY + "," + Math.round(halfWidth) + "," + Math.round(halfHeight) + "," + color;
		if (window == drawnWindow) return;
		drawnWindow = window;
		var left = cellX * stepX - halfWidth * 2.5;
		var right = cellX * stepX + halfWidth * 2.5;
		var top = cellY * stepY - halfHeight * 2.5;
		var bottom = cellY * stepY + halfHeight * 2.5;
		graphics.clear();
		graphics.lineStyle(LINE_WIDTH, color, 1);
		// Each edge, clipped to the window.
		var y0 = Math.max(0, top), y1 = Math.min(levelHeight, bottom);
		if (y0 < y1) {
			for (x in [0.0, levelWidth]) {
				if (x >= left && x <= right) {
					graphics.moveTo(x, y0);
					graphics.lineTo(x, y1);
				}
			}
		}
		var x0 = Math.max(0, left), x1 = Math.min(levelWidth, right);
		if (x0 < x1) {
			for (y in [0.0, levelHeight]) {
				if (y >= top && y <= bottom) {
					graphics.moveTo(x0, y);
					graphics.lineTo(x1, y);
				}
			}
		}
	}

	public function clear():Void {
		graphics.clear();
		drawnWindow = "";
	}
}
