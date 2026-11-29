package pr2.levelEditor;

import openfl.display.Shape;
import pr2.gameplay.RotationMath;

typedef PassableSide = {
	var block:EditorBlockObject;
	/** The course turn the player must be in: 90, 180 or -90. */
	var rotation:Int;
	/** "left", "right" or "bottom": the block face the turned player meets, in the player's view. */
	var face:String;
	/** The block's side in the editor (level) view: "left", "right", "top" or "bottom". */
	var side:String;
}

/**
	Port-only Super Secret Options overlay: block sides a turned player can
	pass through.

	Before pushing the player out of a wall or ceiling block, Flash's
	LocalCharacter.processBlocks asks whether the next block over is filled,
	`getBlock(block.getPosX() -/+ 30, block.getPosY() [+ 30])`. Those are level
	coordinates, but `getBlock` rotates them again as if they were the turned
	course's, so on a turned course the question is asked across 0,0. When a
	real block sits on that rotated tile, the push is skipped and the player
	goes through that face. This finds every such face, using the game's own
	lookup (Data.rotatePoint with its truncation, then floor to a tile).
**/
class PassableSides extends Shape {
	private static inline var SEG:Int = 30;
	/** Strip width inside the block, in level pixels. */
	private static inline var STRIP:Float = 6;

	public var sides(default, null):Array<PassableSide> = [];
	public var color(default, null):Int = -1;
	private var signature:String = "";
	private var drawnWindow:String = "";
	private var viewCenterX:Float = 0;
	private var viewCenterY:Float = 0;
	private var viewHalfWidth:Float = 275;
	private var viewHalfHeight:Float = 200;

	public function new() {
		super();
		name = "passableSides";
	}

	public function setColor(value:Int):Void {
		if (color == value) return;
		color = value;
		drawnWindow = "";
		redraw();
	}

	/** The checks: the level-pixel offset Flash adds to the block's corner, and the face it guards. */
	private static final CHECKS:Array<{dx:Int, dy:Int, face:String}> = [
		// wallRight (moving right, vx >= -1): the block's left face.
		{dx: -SEG, dy: 0, face: "left"},
		// wallLeft (moving left, vx <= 1): the block's right face.
		{dx: SEG, dy: 0, face: "right"},
		// ceiling / headBlock / topBlock (moving up): the block's bottom face.
		{dx: 0, dy: SEG, face: "bottom"}
	];

	/**
		Where a face the turned player meets lies in the level view: the
		course direction from the block toward the player, mapped to the level
		the way Data.rotatePoint maps course points.
	**/
	public static function levelSide(face:String, rotation:Int):String {
		var dx = face == "left" ? -1 : (face == "right" ? 1 : 0);
		var dy = face == "bottom" ? 1 : 0;
		var p = RotationMath.rotatePoint(dx, dy, rotation);
		return p.x < 0 ? "left" : (p.x > 0 ? "right" : (p.y < 0 ? "top" : "bottom"));
	}

	/** The tile Flash reads for a block's check on a course turned `rotation`. */
	public static function readTile(segX:Int, segY:Int, dx:Int, dy:Int, rotation:Int):{x:Int, y:Int} {
		var p = RotationMath.rotatePoint(segX * SEG + dx, segY * SEG + dy, rotation);
		return {x: Math.floor(p.x / SEG), y: Math.floor(p.y / SEG)};
	}

	private static inline function solid(block:EditorBlockObject):Bool {
		return block.type != null && block.type.isSolid();
	}

	/** Recomputes when the blocks have changed since the last call. */
	public function update(blocks:Array<EditorBlockObject>):Void {
		var buf = new StringBuf();
		for (block in blocks) {
			buf.add(block.segX);
			buf.add(",");
			buf.add(block.segY);
			buf.add(",");
			buf.add(block.code);
			buf.add(";");
		}
		var next = buf.toString();
		if (next == signature) return;
		signature = next;
		var byTile = new Map<String, EditorBlockObject>();
		for (block in blocks) if (solid(block)) byTile.set(block.segX + "," + block.segY, block);
		sides = [];
		for (block in blocks) {
			if (!solid(block)) continue;
			for (rotation in RotationCollisionGhosts.ROTATIONS) {
				for (check in CHECKS) {
					var tile = readTile(block.segX, block.segY, check.dx, check.dy, rotation);
					if (byTile.exists(tile.x + "," + tile.y)) {
						sides.push({block: block, rotation: rotation, face: check.face, side: levelSide(check.face, rotation)});
					}
				}
			}
		}
		drawnWindow = "";
		redraw();
	}

	public function clear():Void {
		graphics.clear();
		sides = [];
		signature = "";
		drawnWindow = "";
	}

	/** Draws the strips around the view centred on level point (`centerX`, `centerY`). */
	public function drawAround(centerX:Float, centerY:Float, halfWidth:Float, halfHeight:Float):Void {
		viewCenterX = centerX;
		viewCenterY = centerY;
		viewHalfWidth = halfWidth;
		viewHalfHeight = halfHeight;
		redraw();
	}

	private function redraw():Void {
		var stepX = Math.max(SEG, viewHalfWidth / 2);
		var stepY = Math.max(SEG, viewHalfHeight / 2);
		var cellX = Math.round(viewCenterX / stepX);
		var cellY = Math.round(viewCenterY / stepY);
		var window = cellX + "," + cellY + "," + Math.round(viewHalfWidth) + "," + Math.round(viewHalfHeight) + "," + sides.length;
		if (window == drawnWindow) return;
		drawnWindow = window;
		var left = cellX * stepX - viewHalfWidth * 2.5;
		var right = cellX * stepX + viewHalfWidth * 2.5;
		var top = cellY * stepY - viewHalfHeight * 2.5;
		var bottom = cellY * stepY + viewHalfHeight * 2.5;
		graphics.clear();
		graphics.beginFill(color, 0.85);
		for (entry in sides) {
			var bx = entry.block.segX * SEG, by = entry.block.segY * SEG;
			if (bx + SEG < left || bx > right || by + SEG < top || by > bottom) continue;
			switch (entry.side) {
				case "left": graphics.drawRect(bx, by, STRIP, SEG);
				case "right": graphics.drawRect(bx + SEG - STRIP, by, STRIP, SEG);
				case "top": graphics.drawRect(bx, by, SEG, STRIP);
				default: graphics.drawRect(bx, by + SEG - STRIP, SEG, STRIP);
			}
		}
		graphics.endFill();
	}
}
