package pr2.levelEditor;

import openfl.display.Shape;
import pr2.level.ObjectCodes;

typedef RotationGhost = {
	var source:EditorBlockObject;
	var rotation:Int;
	var segX:Int;
	var segY:Int;
}

/**
	Port-only editor overlay for the rotation collision bug.

	A turned player's position is kept in course coordinates, which Flash maps
	back to the level with `Data.rotatePoint(pos, rotation)` about the level's
	0,0. Where that point is used as a level position directly, a player turned
	by `rotation` is affected by a block at `Data.rotatePoint(block, rotation)`.
	This draws those rotated copies of every block (blue 90, purple 180, orange
	-90), in level coordinates like the block layer.
**/
class RotationCollisionGhosts extends Shape {
	/** The turns a course can be in, in the order Ctrl-click visits them. */
	public static final ROTATIONS:Array<Int> = [90, 180, -90];

	private static inline var SEG:Int = 30;

	public var ghosts(default, null):Array<RotationGhost> = [];
	private var ghostsByTile:Map<String, RotationGhost> = new Map();
	private var signature:String = "";

	public function new() {
		super();
		name = "rotationCollisionGhosts";
	}

	public static function colorFor(rotation:Int):Int {
		return switch (rotation) {
			case 90: 0x3399FF;
			case 180: 0xAA44FF;
			default: 0xFF8833;
		};
	}

	/** `Data.rotatePoint` on a block's centre, as a tile. */
	public static function rotatedSeg(segX:Int, segY:Int, rotation:Int):{x:Int, y:Int} {
		var cx = segX * SEG + SEG / 2;
		var cy = segY * SEG + SEG / 2;
		var rx = cx, ry = cy;
		switch (rotation) {
			case 90:
				rx = cy;
				ry = -cx;
			case 180 | -180:
				rx = -cx;
				ry = -cy;
			case -90:
				rx = -cy;
				ry = cx;
			default:
		}
		return {x: Math.floor(rx / SEG), y: Math.floor(ry / SEG)};
	}

	/** Redraws when the blocks have changed since the last call. */
	public function update(blocks:Array<EditorBlockObject>):Void {
		var buf = new StringBuf();
		for (block in blocks) {
			if (isStart(block)) continue;
			buf.add(block.segX);
			buf.add(",");
			buf.add(block.segY);
			buf.add(";");
		}
		var next = buf.toString();
		if (next == signature) return;
		signature = next;
		rebuild(blocks);
	}

	public function clear():Void {
		graphics.clear();
		ghosts = [];
		ghostsByTile = new Map();
		signature = "";
		drawnWindow = "";
	}

	/** The rotated copy covering a tile, if any. */
	public function ghostAt(segX:Int, segY:Int):Null<RotationGhost> {
		return ghostsByTile.get(segX + "," + segY);
	}

	private function rebuild(blocks:Array<EditorBlockObject>):Void {
		ghosts = [];
		ghostsByTile = new Map();
		for (rotation in ROTATIONS) {
			for (block in blocks) {
				if (isStart(block)) continue;
				var seg = rotatedSeg(block.segX, block.segY, rotation);
				var ghost:RotationGhost = {source: block, rotation: rotation, segX: seg.x, segY: seg.y};
				ghosts.push(ghost);
				var key = seg.x + "," + seg.y;
				if (!ghostsByTile.exists(key)) ghostsByTile.set(key, ghost);
			}
		}
		drawnWindow = "";
		redraw();
	}

	/**
		Draws only the copies around the view centred on level point
		(`centerX`, `centerY`) with half-size `halfWidth` x `halfHeight`: one
		shape spanning every copy, tens of thousands of pixels across, is too
		large for the renderer. Redraws only when the view moves to a new window.
	**/
	public function drawAround(centerX:Float, centerY:Float, halfWidth:Float, halfHeight:Float):Void {
		viewCenterX = centerX;
		viewCenterY = centerY;
		viewHalfWidth = halfWidth;
		viewHalfHeight = halfHeight;
		redraw();
	}

	private var viewCenterX:Float = 0;
	private var viewCenterY:Float = 0;
	private var viewHalfWidth:Float = 275;
	private var viewHalfHeight:Float = 200;
	private var drawnWindow:String = "";

	private function redraw():Void {
		// Windows a quarter view apart; each draw covers the view plus one more
		// view on every side, so small scrolls reuse it.
		var stepX = Math.max(SEG, viewHalfWidth / 2);
		var stepY = Math.max(SEG, viewHalfHeight / 2);
		var cellX = Math.round(viewCenterX / stepX);
		var cellY = Math.round(viewCenterY / stepY);
		var window = cellX + "," + cellY + "," + Math.round(viewHalfWidth) + "," + Math.round(viewHalfHeight) + "," + ghosts.length;
		if (window == drawnWindow) return;
		drawnWindow = window;
		var left = cellX * stepX - viewHalfWidth * 2.5;
		var right = cellX * stepX + viewHalfWidth * 2.5;
		var top = cellY * stepY - viewHalfHeight * 2.5;
		var bottom = cellY * stepY + viewHalfHeight * 2.5;
		graphics.clear();
		for (rotation in ROTATIONS) {
			var color = colorFor(rotation);
			var started = false;
			for (ghost in ghosts) {
				if (ghost.rotation != rotation) continue;
				var gx = ghost.segX * SEG, gy = ghost.segY * SEG;
				if (gx + SEG < left || gx > right || gy + SEG < top || gy > bottom) continue;
				if (!started) {
					graphics.lineStyle(1, color, 0.9);
					graphics.beginFill(color, 0.4);
					started = true;
				}
				graphics.drawRect(gx, gy, SEG, SEG);
			}
			if (started) graphics.endFill();
		}
	}

	/** Start blocks are only spawn points: Flash never adds them to the block grid. */
	public static inline function isStart(block:EditorBlockObject):Bool {
		return block.code >= ObjectCodes.BLOCK_START1 && block.code <= ObjectCodes.BLOCK_START4;
	}
}
