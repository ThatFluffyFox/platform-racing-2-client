package pr2.levelEditor;

import openfl.display.Sprite;
import openfl.geom.Point;
import pr2.level.Level.LevelBlock;
import pr2.level.BlockType;
import pr2.level.ObjectCodes;

class EditorBlockLayer extends Sprite {
	// Flash BlockBackground keeps an action log (saveArray) rather than snapshots:
	// "o<code>;x;y[;options]" attaches, "m<index>;x;y" moves objArray[index] and
	// "d<index>" deletes it. Undo/redo clear the layer and replay the whole log, so
	// the replay inherits Flash's quirks: attaches skip the occupancy check, moves
	// overwrite whatever occupies the target cell, and a drop onto another block
	// records a delete of the dragged block's index. Replaying such a log can leave
	// two blocks (a start block included) stacked in one cell, as in Flash.
	private static inline final START_ACTIONS = 4;

	public final editor:LevelEditor;
	/** Flash objArray: every attached block in attach order. */
	public final blocks:Array<EditorBlockObject> = [];
	public var saveArray(default, null):Array<String> = [];
	public var redoArray(default, null):Array<String> = [];
	/** Flash blockArray: one block per cell; may disagree with `blocks` after a replay. */
	private final blocksBySeg:Map<String, EditorBlockObject> = new Map();

	public function new(editor:LevelEditor) {
		super();
		this.editor = editor;
		name = "editorBlockLayer";
		addStartPositions();
	}

	public function resetToInitialBlocks():Void {
		editor.selectBlock(null);
		clearBlocks();
		saveArray = [];
		redoArray = [];
		addStartPositions();
		notifyHistoryChanged();
	}

	private function addStartPositions():Void {
		for (code in ObjectCodes.BLOCK_START1...ObjectCodes.BLOCK_START4 + 1) {
			addObject(code, Std.int(code * LevelEditor.segSize + 10000), Std.int(LevelEditor.segSize * 2 + 10000), false);
		}
	}

	private function addObject(code:Int, localX:Int, localY:Int, select:Bool):Null<EditorBlockObject> {
		if (getBlockAtPos(localX, localY) != null) {
			return null;
		}
		var block = attachObject(code, localX, localY, "", select);
		recordAction("o" + code + ";" + localX + ";" + localY);
		return block;
	}

	public function addBlockAtStage(code:Int, type:Null<BlockType>, stageX:Float, stageY:Float, select:Bool = true):Null<EditorBlockObject> {
		// Flash BlockObjectPlacer.dropObject: addObject(code, round(pt.x - 15), round(pt.y - 15)).
		var point = globalToLocal(new Point(stageX, stageY));
		return addObject(code, Math.round(point.x - 15), Math.round(point.y - 15), select);
	}

	public function getBlockAtSeg(segX:Int, segY:Int):Null<EditorBlockObject> {
		return blocksBySeg.get(segKey(segX, segY));
	}

	/** Flash BlockBackground.getBlockAt: the blockArray occupant of the rounded cell. */
	public function getBlockAtPos(localX:Float, localY:Float):Null<EditorBlockObject> {
		return getBlockAtSeg(Math.round(localX / LevelEditor.segSize), Math.round(localY / LevelEditor.segSize));
	}

	// Flash records every placed block as its own action; there is no batching.
	public function beginHistoryBatch():Void {}

	public function endHistoryBatch():Void {}

	public function getBlockAtStage(stageX:Float, stageY:Float):Null<EditorBlockObject> {
		var point = globalToLocal(new Point(stageX, stageY));
		return getBlockAtPos(point.x - 15, point.y - 15);
	}

	public function removeBlock(block:EditorBlockObject, record:Bool = true):Void {
		var index = blocks.indexOf(block);
		if (index < 0) {
			return;
		}
		if (record) {
			recordAction("d" + index);
		}
		detachBlock(block);
	}

	/** Flash BlockObject.remove: clears the block's own cell (whoever occupies it) and splices objArray. */
	private function detachBlock(block:EditorBlockObject):Void {
		if (editor.selectedBlock == block) {
			editor.selectBlock(null);
		}
		var key = segKey(block.segX, block.segY);
		if (blocksBySeg.exists(key)) {
			blocksBySeg.remove(key);
		}
		var index = blocks.indexOf(block);
		if (index >= 0) {
			blocks.splice(index, 1);
		}
		block.remove();
	}

	/**
		Flash BlockObject.endDrag for a block dropped at local (dropX, dropY).
		The dragged block's own position is restored first, as in Flash.
	**/
	public function dropBlock(block:EditorBlockObject, dropX:Float, dropY:Float, dragStartX:Float, dragStartY:Float):Void {
		if (blocks.indexOf(block) < 0) {
			return;
		}
		var seg = LevelEditor.segSize;
		var newX = Math.round(dropX / seg) * seg;
		var newY = Math.round(dropY / seg) * seg;
		block.x = block.lastX;
		block.y = block.lastY;
		var blockAt = getBlockAtPos(newX, newY);
		var overwrite = true;
		if (blockAt != null && blockAt != block) {
			if (isStartBlockCode(blockAt.code)) {
				overwrite = false;
			} else {
				// Flash records the dragged block's index here, not the replaced block's.
				recordAction("d" + blocks.indexOf(block));
				detachBlock(blockAt);
			}
		}
		if (overwrite) {
			block.lastX = newX;
			block.lastY = newY;
			block.x = newX;
			block.y = newY;
		}
		moveBlock(block.segX, block.segY, Math.round(block.x / seg), Math.round(block.y / seg));
		// DrawObject.endDrag: x/y rounded, then Flash's own `x != startX || y == startY` test.
		block.x = Math.round(block.x);
		block.y = Math.round(block.y);
		if (block.x != dragStartX || block.y == dragStartY) {
			recordAction("m" + blocks.indexOf(block) + ";" + Std.int(block.x) + ";" + Std.int(block.y));
		}
		addChild(block);
	}

	/** Flash BlockBackground.moveBlock: moves the occupant of the origin cell, overwriting the target cell. */
	private function moveBlock(originX:Int, originY:Int, destX:Int, destY:Int):Void {
		var block = getBlockAtSeg(originX, originY);
		if (block == null) {
			return;
		}
		blocksBySeg.remove(segKey(originX, originY));
		blocksBySeg.set(segKey(destX, destY), block);
		block.setSeg(destX, destY);
		addChild(block);
	}

	/** Compatibility wrapper for programmatic moves (tests): a drop of the block onto the cell. */
	public function moveBlockToSeg(block:EditorBlockObject, nextSegX:Int, nextSegY:Int):Bool {
		if (blocks.indexOf(block) < 0) {
			return false;
		}
		var before = saveArray.length;
		var startX = block.x;
		var startY = block.y;
		dropBlock(block, nextSegX * LevelEditor.segSize, nextSegY * LevelEditor.segSize, startX, startY);
		return saveArray.length != before;
	}

	public function updateBlockControlScales():Void {
		for (block in blocks) {
			block.updateControlScale();
		}
	}

	public function loadBlocks(decodedBlocks:Array<LevelBlock>):Void {
		// Flash LevelEditor.setSaveString -> GamePage.decodeBlockString turns the
		// level's blocks into "o" actions, so a loaded level's blocks are undoable.
		editor.selectBlock(null);
		clearBlocks();
		var actions:Array<String> = [];
		for (decoded in decodedBlocks) {
			actions.push("o" + (decoded.code - 100) + ";" + decoded.worldX + ";" + decoded.worldY + (decoded.options != "" ? ";" + decoded.options : ""));
		}
		saveArray = actions;
		redoArray = [];
		replay();
		notifyHistoryChanged();
	}

	// Flash never records block option changes; undo/redo replays the attach options.
	public function recordBlockOptionsChanged():Void {}

	public function refreshItemBlocksForAllowedItems(allowedItems:Array<Int>):Int {
		var changed = 0;
		for (block in blocks) {
			if (block.refreshItemOptionsForAllowedItems(allowedItems)) {
				changed++;
			}
		}
		return changed;
	}

	public function canUndo():Bool {
		return saveArray.length > START_ACTIONS;
	}

	public function undo():Bool {
		if (saveArray.length <= START_ACTIONS) {
			return false;
		}
		redoArray.push(saveArray.pop());
		replay();
		notifyHistoryChanged();
		return true;
	}

	public function redo():Bool {
		var had = redoArray.length > 0;
		if (had) {
			saveArray.push(redoArray.pop());
		}
		replay();
		notifyHistoryChanged();
		return had;
	}

	public function getSaveString():String {
		var out:Array<String> = [];
		var lastX = 0;
		var lastY = 0;
		var lastCode = 0;
		for (block in blocks) {
			var code = block.code - 100;
			var blockX = Std.int(block.x / LevelEditor.segSize);
			var blockY = Std.int(block.y / LevelEditor.segSize);
			var relX = blockX - lastX;
			var relY = blockY - lastY;
			lastX = blockX;
			lastY = blockY;
			var row = relX + ";" + relY;
			if (code != lastCode || block.options != "") {
				lastCode = code;
				row += ";" + code;
				if (block.options != "") {
					row += ";" + block.options;
				}
			}
			out.push(row);
		}
		return out.join(",");
	}

	public function remove():Void {
		clearBlocks();
		saveArray = [];
		redoArray = [];
		if (parent != null) {
			parent.removeChild(this);
		}
	}

	private function clearBlocks():Void {
		var i = blocks.length - 1;
		while (i >= 0) {
			if (editor.selectedBlock == blocks[i]) {
				editor.selectBlock(null);
			}
			blocks[i].remove();
			i--;
		}
		blocks.resize(0);
		blocksBySeg.clear();
	}

	/** Flash ObjectBackground.draw after clear(): replay the action log from the start. */
	private function replay():Void {
		editor.selectBlock(null);
		clearBlocks();
		for (action in saveArray) {
			if (action == null || action.length == 0) {
				continue;
			}
			var body = action.substr(1);
			switch (action.charAt(0)) {
				case "o":
					var parts = body.split(";");
					var options = parts.length > 3 ? parts.slice(3).join(";") : "";
					attachObject(Std.parseInt(parts[0]), parseNumber(parts[1]), parseNumber(parts[2]), options, false);
				case "m":
					var parts = body.split(";");
					var block = blocks[Std.parseInt(parts[0])];
					if (block != null) {
						var seg = LevelEditor.segSize;
						moveBlock(block.segX, block.segY, Math.floor(parseNumber(parts[1]) / seg), Math.floor(parseNumber(parts[2]) / seg));
					}
				case "d":
					var block = blocks[Std.parseInt(body)];
					if (block == null) {
						// Flash throws on the null object here, which ends the replay.
						break;
					}
					if (!isStartBlockCode(block.code)) {
						detachBlock(block);
					}
				default:
			}
		}
	}

	/** Flash BlockBackground.attachObject: no occupancy check, the cell's previous occupant stays drawn. */
	private function attachObject(code:Int, localX:Float, localY:Float, options:String, select:Bool):EditorBlockObject {
		if (code < 100) {
			code += 100;
		}
		var block = new EditorBlockObject(editor, code, typeForCode(code), snap(localX), snap(localY), options);
		block.deleteable = !isStartBlockCode(code);
		blocks.push(block);
		blocksBySeg.set(segKey(block.segX, block.segY), block);
		addChild(block);
		if (select) {
			editor.selectBlock(block);
		}
		return block;
	}

	private function recordAction(action:String):Void {
		saveArray.push(action);
		redoArray = [];
		notifyHistoryChanged();
	}

	private function notifyHistoryChanged():Void {
		if (editor.menu != null) {
			editor.menu.updateUndoRedoState();
		}
	}

	private static function parseNumber(value:String):Float {
		var parsed = Std.parseFloat(value);
		return Math.isNaN(parsed) ? 0 : parsed;
	}

	private static inline function snap(value:Float):Int {
		return Std.int(Math.round(value / LevelEditor.segSize) * LevelEditor.segSize);
	}

	private static inline function segKey(segX:Int, segY:Int):String {
		return segX + ":" + segY;
	}

	private static function isStartBlockCode(code:Int):Bool {
		return code >= ObjectCodes.BLOCK_START1 && code <= ObjectCodes.BLOCK_START4;
	}

	private static function typeForCode(code:Int):Null<BlockType> {
		return switch (code) {
			case ObjectCodes.BLOCK_START1 | ObjectCodes.BLOCK_START2 | ObjectCodes.BLOCK_START3 | ObjectCodes.BLOCK_START4:
				BlockType.Start;
			case ObjectCodes.BLOCK_FINISH:
				BlockType.Finish;
			case ObjectCodes.BLOCK_ICE:
				BlockType.Ice;
			case ObjectCodes.BLOCK_ARROW_DOWN:
				BlockType.ArrowDown;
			case ObjectCodes.BLOCK_ARROW_UP:
				BlockType.ArrowUp;
			case ObjectCodes.BLOCK_ARROW_LEFT:
				BlockType.ArrowLeft;
			case ObjectCodes.BLOCK_ARROW_RIGHT:
				BlockType.ArrowRight;
			case ObjectCodes.BLOCK_MINE:
				BlockType.Mine;
			case ObjectCodes.BLOCK_ITEM:
				BlockType.Item;
			case ObjectCodes.BLOCK_ITEM_INF:
				BlockType.InfiniteItem;
			case ObjectCodes.BLOCK_CRUMBLE:
				BlockType.Crumble;
			case ObjectCodes.BLOCK_VANISH:
				BlockType.Vanish;
			case ObjectCodes.BLOCK_MOVE:
				BlockType.Move;
			case ObjectCodes.BLOCK_WATER:
				BlockType.Water;
			case ObjectCodes.BLOCK_ROTATE_RIGHT:
				BlockType.RotateRight;
			case ObjectCodes.BLOCK_ROTATE_LEFT:
				BlockType.RotateLeft;
			case ObjectCodes.BLOCK_PUSH:
				BlockType.Push;
			case ObjectCodes.BLOCK_SAFETY:
				BlockType.Safety;
			case ObjectCodes.BLOCK_TELEPORT:
				BlockType.Teleport;
			case ObjectCodes.BLOCK_CUSTOM_STATS:
				BlockType.CustomStats;
			case ObjectCodes.BLOCK_BRICK:
				BlockType.Brick;
			case ObjectCodes.BLOCK_HAPPY:
				BlockType.Happy;
			case ObjectCodes.BLOCK_SAD:
				BlockType.Sad;
			case ObjectCodes.BLOCK_HEART:
				BlockType.Heart;
			case ObjectCodes.BLOCK_TIME:
				BlockType.Time;
			case ObjectCodes.BLOCK_BASIC1 | ObjectCodes.BLOCK_BASIC2 | ObjectCodes.BLOCK_BASIC3 | ObjectCodes.BLOCK_BASIC4:
				BlockType.Basic;
			case ObjectCodes.BLOCK_MINION_EGG:
				null;
			default:
				BlockType.Solid;
		}
	}

	public static function specForTool(toolId:String):Null<EditorBlockSpec> {
		return switch (toolId) {
			case "basic1": {code: ObjectCodes.BLOCK_BASIC1, type: BlockType.Basic};
			case "basic2": {code: ObjectCodes.BLOCK_BASIC2, type: BlockType.Basic};
			case "basic3": {code: ObjectCodes.BLOCK_BASIC3, type: BlockType.Basic};
			case "basic4": {code: ObjectCodes.BLOCK_BASIC4, type: BlockType.Basic};
			case "brick": {code: ObjectCodes.BLOCK_BRICK, type: BlockType.Brick};
			case "finish": {code: ObjectCodes.BLOCK_FINISH, type: BlockType.Finish};
			case "ice": {code: ObjectCodes.BLOCK_ICE, type: BlockType.Ice};
			case "item": {code: ObjectCodes.BLOCK_ITEM, type: BlockType.Item};
			case "infItem": {code: ObjectCodes.BLOCK_ITEM_INF, type: BlockType.InfiniteItem};
			case "left": {code: ObjectCodes.BLOCK_ARROW_LEFT, type: BlockType.ArrowLeft};
			case "right": {code: ObjectCodes.BLOCK_ARROW_RIGHT, type: BlockType.ArrowRight};
			case "up": {code: ObjectCodes.BLOCK_ARROW_UP, type: BlockType.ArrowUp};
			case "down": {code: ObjectCodes.BLOCK_ARROW_DOWN, type: BlockType.ArrowDown};
			case "teleport": {code: ObjectCodes.BLOCK_TELEPORT, type: BlockType.Teleport};
			case "mine": {code: ObjectCodes.BLOCK_MINE, type: BlockType.Mine};
			case "crumble": {code: ObjectCodes.BLOCK_CRUMBLE, type: BlockType.Crumble};
			case "vanish": {code: ObjectCodes.BLOCK_VANISH, type: BlockType.Vanish};
			case "move": {code: ObjectCodes.BLOCK_MOVE, type: BlockType.Move};
			case "water": {code: ObjectCodes.BLOCK_WATER, type: BlockType.Water};
			case "rotateR": {code: ObjectCodes.BLOCK_ROTATE_RIGHT, type: BlockType.RotateRight};
			case "rotateL": {code: ObjectCodes.BLOCK_ROTATE_LEFT, type: BlockType.RotateLeft};
			case "push": {code: ObjectCodes.BLOCK_PUSH, type: BlockType.Push};
			case "happy": {code: ObjectCodes.BLOCK_HAPPY, type: BlockType.Happy};
			case "sad": {code: ObjectCodes.BLOCK_SAD, type: BlockType.Sad};
			case "custom": {code: ObjectCodes.BLOCK_CUSTOM_STATS, type: BlockType.CustomStats};
			case "safety": {code: ObjectCodes.BLOCK_SAFETY, type: BlockType.Safety};
			case "heart": {code: ObjectCodes.BLOCK_HEART, type: BlockType.Heart};
			case "time": {code: ObjectCodes.BLOCK_TIME, type: BlockType.Time};
			case "egg": {code: ObjectCodes.BLOCK_MINION_EGG, type: null};
			default: null;
		}
	}
}
