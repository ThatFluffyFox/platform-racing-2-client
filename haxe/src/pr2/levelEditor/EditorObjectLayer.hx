package pr2.levelEditor;

import com.jiggmin.data.Objects;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import pr2.level.Level.LevelArtLayer;
import pr2.level.Level.LevelArtObject;
import pr2.level.Level.LevelTextObject;

class EditorObjectLayer extends Sprite {
	private static inline var OBJECT_LIMIT:Int = 50000;
	public final layerNum:Int;
	public final placedObjects:Array<EditorPlacedObject> = [];
	public final textObjects:Array<EditorTextObject> = [];
	public var saveArray(default, null):Array<String> = [];
	public var redoArray(default, null):Array<String> = [];
	private final placedDisplays:Array<EditorStampDisplay> = [];
	/** Flash ObjectBackground.objArray: stamps and texts in attach order; action indices refer to it. */
	private final objArray:Array<DisplayObject> = [];
	private var selectedStamp:Null<EditorStampDisplay>;
	private var selectedText:Null<EditorTextObject>;
	private var onObjectLimit:Null<Void->Void>;

	public function new(layerNum:Int, layerScale:Float, ?onObjectLimit:Void->Void) {
		super();
		this.layerNum = layerNum;
		this.onObjectLimit = onObjectLimit;
		name = 'editorObjectLayer$layerNum';
		scaleX = layerScale;
		scaleY = layerScale;
	}

	public function addStamp(code:Int, stageX:Float, stageY:Float):Null<EditorPlacedObject> {
		if (objArray.length >= OBJECT_LIMIT) {
			if (onObjectLimit != null) onObjectLimit();
			pr2.app.ScreenFactory.message("Error: Object limit reached.");
			return null;
		}
		var size = stampDisplaySize(code);
		var point = globalToLocal(new Point(stageX, stageY));
		var placed = addPlacedStamp(code, Math.round(point.x - size.width / 2), Math.round(point.y - size.height / 2));
		recordAction("o" + code + ";" + placed.x + ";" + placed.y);
		return placed;
	}

	public function loadArtLayer(layer:Null<LevelArtLayer>):Void {
		// Flash GamePage.decodeObjectString2 turns the saved art into "o"/"u" actions
		// in saved order and replays them, so loaded art is part of the undo log.
		var actions:Array<String> = [];
		if (layer != null) {
			for (entry in layer.entries) {
				var text = Std.downcast(entry, LevelTextObject);
				if (text != null) {
					actions.push(encodedTextAction(text));
				} else {
					var object = Std.downcast(entry, LevelArtObject);
					if (object != null) actions.push(encodedObjectAction(object));
				}
			}
		}
		saveArray = actions;
		redoArray = [];
		replay();
		notifyHistoryChanged();
	}

	public function addText(text:String, stageX:Float, stageY:Float, color:Int, startEditing:Bool = false):EditorTextObject {
		var point = globalToLocal(new Point(stageX - 5, stageY - 16));
		var placed = attachText(text, Std.int(point.x), Std.int(point.y), color);
		recordAction("u" + placed.getEscapedText() + ";" + placed.x + ";" + placed.y + ";" + color + ";100;100");
		selectTextObject(placed);
		if (startEditing) {
			placed.startEditing();
		}
		return placed;
	}

	public function recordChangeText(textObject:EditorTextObject):Void {
		var index = objArray.indexOf(textObject);
		if (index >= 0) {
			recordAction("y" + index + ";" + textObject.getEscapedText() + ";" + textObject.color);
		}
	}

	public function recordMoveText(textObject:EditorTextObject):Void {
		recordMove(textObject);
	}

	public function recordResizeText(textObject:EditorTextObject):Void {
		recordResize(textObject);
	}

	/** Flash ObjectBackground.recordMove: "m<objArray index>;x;y". */
	public function recordMove(object:DisplayObject):Void {
		recordAction("m" + objArray.indexOf(object) + ";" + object.x + ";" + object.y);
	}

	/** Flash ObjectBackground.recordResize: "r<objArray index>;scaleX;scaleY". */
	public function recordResize(object:DisplayObject):Void {
		recordAction("r" + objArray.indexOf(object) + ";" + object.scaleX + ";" + object.scaleY);
	}

	/** Flash DrawObject.endDrag ends with holder.addChild(this). */
	public function bringToFront(object:DisplayObject):Void {
		if (object.parent == this) {
			addChild(object);
		}
	}

	public function removeTextObject(textObject:EditorTextObject, record:Bool = true):Void {
		var index = objArray.indexOf(textObject);
		if (index < 0) {
			return;
		}
		if (record) {
			recordAction("d" + index);
		}
		detachObject(textObject);
	}

	public function removePlacedDisplay(display:EditorStampDisplay):Void {
		var index = objArray.indexOf(display);
		if (index >= 0) {
			recordAction("d" + index);
			detachObject(display);
		}
	}

	public function deleteSelectedStamp():Bool {
		if (selectedStamp == null) {
			return false;
		}
		removePlacedDisplay(selectedStamp);
		return true;
	}

	public function recordMoveStamp(display:EditorStampDisplay):Void {
		recordMove(display);
	}

	public function recordResizeStamp(display:EditorStampDisplay):Void {
		recordResize(display);
	}

	public function selectPlacedStamp(display:Null<EditorStampDisplay>):Void {
		if (selectedStamp == display) {
			return;
		}
		if (selectedStamp != null) {
			selectedStamp.setSelected(false);
		}
		selectedStamp = display;
		if (selectedStamp != null) {
			selectedStamp.setSelected(true);
		}
	}

	public function selectTextObject(textObject:Null<EditorTextObject>):Void {
		if (selectedText == textObject) {
			return;
		}
		if (selectedText != null) {
			selectedText.deselect();
		}
		selectedText = textObject;
		if (selectedText != null) {
			selectedText.select();
		}
	}

	public function deselectItem():Void {
		selectPlacedStamp(null);
		selectTextObject(null);
	}

	public function fillObjectSlotsForTests(count:Int):Void {
		while (objArray.length < count) {
			objArray.push(null);
		}
	}

	public function selectTextObjectForTests(index:Int):Void {
		selectTextObject(index >= 0 && index < textObjects.length ? textObjects[index] : null);
	}

	public function selectPlacedStampForTests(index:Int):Void {
		selectPlacedStamp(index >= 0 && index < placedDisplays.length ? placedDisplays[index] : null);
	}

	public function placedStampHasAuthoredHandlesForTests(index:Int):Bool {
		if (index < 0 || index >= placedDisplays.length) {
			return false;
		}
		var display = placedDisplays[index];
		return display.hasAuthoredDeleteButtonForTests() && display.hasAuthoredResizeButtonForTests();
	}

	public function placedStampOutlineBoundsForTests(index:Int):Rectangle {
		return index >= 0 && index < placedDisplays.length ? placedDisplays[index].selectionOutlineBoundsForTests() : new Rectangle();
	}

	public function placedStampResizeHandleScaleXForTests(index:Int):Float {
		return index >= 0 && index < placedDisplays.length ? placedDisplays[index].resizeHandleScaleXForTests() : 0;
	}

	public function dragPlacedStampForTests(index:Int, startStageX:Float, startStageY:Float, endStageX:Float, endStageY:Float):Void {
		if (index < 0 || index >= placedDisplays.length) {
			return;
		}
		var display = placedDisplays[index];
		display.beginDragAt(startStageX, startStageY);
		display.endDragAt(endStageX, endStageY);
	}

	public function resizePlacedStampForTests(index:Int, startStageX:Float, startStageY:Float, endStageX:Float, endStageY:Float):Void {
		if (index < 0 || index >= placedDisplays.length) {
			return;
		}
		var display = placedDisplays[index];
		display.beginResizeAt(startStageX, startStageY);
		display.endResizeAt(endStageX, endStageY);
	}

	public function updateDrawObjectControlsForZoom():Void {
		for (display in placedDisplays) {
			display.refreshControlsForZoom();
		}
		for (textObject in textObjects) {
			textObject.refreshControlsForZoom();
		}
	}

	public function removeObjectsTouchingPoint(stageX:Float, stageY:Float):Bool {
		// Flash walks objArray forwards while splicing removed objects out, so the
		// object right after a removed one is skipped on that pass.
		var removed = false;
		var i = 0;
		while (i < objArray.length) {
			var object = objArray[i];
			if (object != null && touchesStagePoint(object, stageX, stageY)) {
				recordAction("d" + objArray.indexOf(object));
				detachObject(object);
				removed = true;
			}
			i++;
		}
		return removed;
	}

	/** Flash Background.undo: move the last action to redo, then clear and replay the log. */
	public function undo():Bool {
		var had = saveArray.length > 0;
		if (had) {
			redoArray.push(saveArray.pop());
		}
		replay();
		notifyHistoryChanged();
		return had;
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

	/** Flash ObjectBackground.getSaveString: objArray order, stamps and texts interleaved. */
	public function getSaveString():String {
		var entries:Array<String> = [];
		var lastX = 0;
		var lastY = 0;
		var lastCode = 0;
		for (object in objArray) {
			var currentX = Std.int(object.x);
			var currentY = Std.int(object.y);
			var relX = currentX - lastX;
			var relY = currentY - lastY;
			lastX = currentX;
			lastY = currentY;
			var widthPerc = Std.int(object.scaleX * 100);
			var heightPerc = Std.int(object.scaleY * 100);
			var textObject = Std.downcast(object, EditorTextObject);
			if (textObject != null) {
				if (textObject.text != "" && textObject.text != " ") {
					entries.push(relX + ";" + relY + ";t;" + textObject.getEscapedText() + ";" + textObject.color + ";" + widthPerc + ";" + heightPerc);
				}
				continue;
			}
			var display:EditorStampDisplay = cast object;
			var entry = relX + ";" + relY;
			if (display.code != lastCode) {
				lastCode = display.code;
				entry += ";" + display.code;
			}
			if (object.scaleX != 1 || object.scaleY != 1) {
				entry += ";" + widthPerc + ";" + heightPerc;
			}
			entries.push(entry);
		}
		return entries.join(",");
	}

	public function getActionString():String {
		return saveArray.join(",");
	}

	public function remove():Void {
		if (parent != null) {
			parent.removeChild(this);
		}
		clearObjects();
		saveArray = [];
		redoArray = [];
	}

	private function recordAction(action:String):Void {
		saveArray.push(action);
		redoArray = [];
		notifyHistoryChanged();
	}

	private function notifyHistoryChanged():Void {
		var editor = LevelEditor.editor;
		if (editor != null && editor.activeObjectLayer == this && editor.menu != null) {
			editor.menu.updateUndoRedoState();
		}
	}

	/** Flash ObjectBackground.clear + draw: rebuild every object from the action log. */
	private function replay():Void {
		clearObjects();
		for (action in saveArray) {
			if (action == null || action.length == 0) {
				continue;
			}
			var body = action.substr(1);
			var parts = body.split(";");
			switch (action.charAt(0)) {
				case "o":
					if (objArray.length < OBJECT_LIMIT) {
						var placed = addPlacedStamp(parseIntPart(parts, 0), Std.int(parseFloatPart(parts, 1)), Std.int(parseFloatPart(parts, 2)));
						if (parts.length > 4) {
							// Loaded "o" actions carry Flash's fractional scale (decodeObjectString2).
							placed.scaleX = parseFloatPart(parts, 3);
							placed.scaleY = parseFloatPart(parts, 4);
							placedDisplays[placedDisplays.length - 1].syncFromModel();
						}
					}
				case "u":
					if (objArray.length < OBJECT_LIMIT) {
						var placed = attachText(parts[0], parseIntPart(parts, 1), parseIntPart(parts, 2), parseIntPart(parts, 3));
						placed.resizeTo(parseFloatPart(parts, 4) / 100, parseFloatPart(parts, 5) / 100, false);
					}
				case "m":
					// Flash moveDrawObject ignores a missing object.
					var object = objectAt(parts[0]);
					if (object != null) {
						setObjectPosition(object, parseFloatPart(parts, 1), parseFloatPart(parts, 2));
					}
				case "r":
					var object = objectAt(parts[0]);
					if (object == null) {
						break; // Flash throws on the missing object, ending the replay.
					}
					setObjectScale(object, parseFloatPart(parts, 1), parseFloatPart(parts, 2));
				case "y":
					var textObject = Std.downcast(objectAt(parts[0]), EditorTextObject);
					if (textObject == null) {
						break;
					}
					textObject.setText(EditorTextObject.parseText(parts.length > 1 ? parts[1] : ""));
					textObject.setColor(parseIntPart(parts, 2));
				case "d":
					var object = objectAt(parts[0]);
					if (object == null) {
						break;
					}
					detachObject(object);
				default:
			}
		}
	}

	private function objectAt(indexText:String):Null<DisplayObject> {
		var index = Std.parseInt(indexText);
		return index == null || index < 0 || index >= objArray.length ? null : objArray[index];
	}

	private function setObjectPosition(object:DisplayObject, nextX:Float, nextY:Float):Void {
		var display = Std.downcast(object, EditorStampDisplay);
		if (display != null) {
			display.setPosition(nextX, nextY);
		} else {
			object.x = nextX;
			object.y = nextY;
		}
	}

	private function setObjectScale(object:DisplayObject, nextScaleX:Float, nextScaleY:Float):Void {
		var display = Std.downcast(object, EditorStampDisplay);
		if (display != null) {
			display.setScale(nextScaleX, nextScaleY);
			return;
		}
		var textObject = Std.downcast(object, EditorTextObject);
		if (textObject != null) {
			textObject.resizeTo(nextScaleX, nextScaleY, false);
		}
	}

	private static function parseIntPart(parts:Array<String>, index:Int):Int {
		var parsed = index < parts.length ? Std.parseInt(parts[index]) : null;
		return parsed == null ? 0 : parsed;
	}

	private static function parseFloatPart(parts:Array<String>, index:Int):Float {
		var parsed = index < parts.length ? Std.parseFloat(parts[index]) : Math.NaN;
		return Math.isNaN(parsed) ? 0 : parsed;
	}

	/** Flash DrawObject.remove: splice from objArray and drop the display. */
	private function detachObject(object:DisplayObject):Void {
		var index = objArray.indexOf(object);
		if (index >= 0) {
			objArray.splice(index, 1);
		}
		var display = Std.downcast(object, EditorStampDisplay);
		if (display != null) {
			if (selectedStamp == display) {
				selectedStamp = null;
			}
			var stampIndex = placedDisplays.indexOf(display);
			if (stampIndex >= 0) {
				placedDisplays.splice(stampIndex, 1);
				placedObjects.splice(stampIndex, 1);
			}
			display.remove();
			return;
		}
		var textObject = Std.downcast(object, EditorTextObject);
		if (textObject != null) {
			if (selectedText == textObject) {
				selectedText = null;
			}
			textObjects.remove(textObject);
			textObject.remove();
		}
	}

	private function addPlacedStamp(code:Int, x:Int, y:Int, scaleX:Float = 1, scaleY:Float = 1):EditorPlacedObject {
		var placed = new EditorPlacedObject(code, x, y, scaleX, scaleY);
		var display = createStampDisplay(placed, stampDisplaySize(code));
		placedObjects.push(placed);
		placedDisplays.push(display);
		objArray.push(display);
		addChild(display);
		return placed;
	}

	private function attachText(text:String, x:Int, y:Int, color:Int):EditorTextObject {
		var placed = new EditorTextObject(text, x, y, color, this);
		textObjects.push(placed);
		objArray.push(placed);
		addChild(placed);
		return placed;
	}

	private function clearObjects():Void {
		selectPlacedStamp(null);
		if (selectedText != null) {
			selectedText.deselect(false);
			selectedText = null;
		}
		var i = objArray.length - 1;
		while (i >= 0) {
			var object = objArray[i];
			var display = Std.downcast(object, EditorStampDisplay);
			if (display != null) display.remove();
			var textObject = Std.downcast(object, EditorTextObject);
			if (textObject != null) textObject.remove();
			i--;
		}
		objArray.resize(0);
		placedObjects.resize(0);
		placedDisplays.resize(0);
		textObjects.resize(0);
	}

	private static function encodedObjectAction(object:LevelArtObject):String {
		var action = "o" + object.code + ";" + Math.round(object.x) + ";" + Math.round(object.y);
		if (object.scaleX != 1 || object.scaleY != 1) {
			action += ";" + object.scaleX + ";" + object.scaleY;
		}
		return action;
	}

	private static function encodedTextAction(text:LevelTextObject):String {
		return "u" + text.text + ";" + Math.round(text.x) + ";" + Math.round(text.y) + ";" + text.color + ";"
			+ Math.round(text.scaleX * 100) + ";" + Math.round(text.scaleY * 100);
	}

	private function touchesStagePoint(display:DisplayObject, stageX:Float, stageY:Float):Bool {
		var point = globalToLocal(new Point(stageX, stageY));
		return display.getBounds(this).contains(point.x, point.y);
	}

	private function createStampDisplay(placed:EditorPlacedObject, size:StampSize):EditorStampDisplay {
		return new EditorStampDisplay(this, placed, size);
	}

	public static function createStampContent(placed:EditorPlacedObject, size:StampSize):Sprite {
		var holder = new Sprite();
		var display = Objects.getFromCode(placed.code);
		if (display != null) {
			holder.addChild(display);
		}
		return holder;
	}

	private static function stampDisplaySize(code:Int):StampSize {
		var display = Objects.getFromCode(code);
		if (display == null) {
			return new StampSize(30, 30);
		}
		// Bitmap exports retain high-resolution source bounds but are scaled to
		// the authored Flash size. Placement centers the displayed footprint.
		var size = new StampSize(Math.max(1, Math.abs(display.width)), Math.max(1, Math.abs(display.height)));
		return size;
	}
}
