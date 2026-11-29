package pr2.levelEditor;

import openfl.display.Shape;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import pr2.assets.NativeAssetIds.FontAsset;
import pr2.assets.NativeAssets;
import pr2.lobby.LobbyArt;
import pr2.lobby.LobbyArt.Binding;
import pr2.lobby.dialogs.Popup;
import pr2.ui.AuthoredScale9;
import pr2.ui.controls.GameButton;
import pr2.ui.controls.GameCheckBox;
import pr2.ui.view.NativeView;
import pr2.util.DisplayUtil;

/**
	Port-only: the hidden level editor debug toggles (see `SuperSecretOptions`),
	in the style of the editor's other popups.
**/
class SuperSecretOptionsPopup extends Popup {
	public final art:SuperSecretOptionsView;
	private var bindings:Array<Binding> = [];

	public function new() {
		super();
		art = new SuperSecretOptionsView();
		addChild(art);
		art.rotationVisualizer.selected = SuperSecretOptions.rotationCollisionVisualizer;
		art.rotationVisualizer.onChange = function(on:Bool):Void SuperSecretOptions.rotationCollisionVisualizer = on;
		art.cameraBypass.selected = SuperSecretOptions.cameraBypassBoundary;
		art.cameraBypass.onChange = function(on:Bool):Void SuperSecretOptions.cameraBypassBoundary = on;
		art.mapBoundary.selected = SuperSecretOptions.showMapBoundary;
		art.mapBoundary.onChange = function(on:Bool):Void SuperSecretOptions.showMapBoundary = on;
		art.boundaryColor.setColor(SuperSecretOptions.mapBoundaryColor);
		art.boundaryColor.addEventListener(openfl.events.Event.CHANGE, changeBoundaryColor);
		art.passableSides.selected = SuperSecretOptions.showPassableSides;
		art.passableSides.onChange = function(on:Bool):Void SuperSecretOptions.showPassableSides = on;
		art.passableColor.setColor(SuperSecretOptions.passableSidesColor);
		art.passableColor.addEventListener(openfl.events.Event.CHANGE, changePassableColor);
		var binding = LobbyArt.bind(DisplayUtil.directChildByName(art, "close_bt"), function():Void startFadeOut());
		if (binding != null) bindings.push(binding);
	}

	private function changeBoundaryColor(_):Void {
		SuperSecretOptions.mapBoundaryColor = art.boundaryColor.getColor();
	}

	private function changePassableColor(_):Void {
		SuperSecretOptions.passableSidesColor = art.passableColor.getColor();
	}

	override public function remove():Void {
		art.boundaryColor.removeEventListener(openfl.events.Event.CHANGE, changeBoundaryColor);
		art.boundaryColor.remove();
		art.passableColor.removeEventListener(openfl.events.Event.CHANGE, changePassableColor);
		art.passableColor.remove();
		for (binding in bindings) LobbyArt.unbind(binding);
		bindings = [];
		art.dispose();
		super.remove();
	}
}

class SuperSecretOptionsView extends NativeView {
	public final rotationVisualizer:GameCheckBox;
	public final cameraBypass:GameCheckBox;
	public final mapBoundary:GameCheckBox;
	/** The map boundary's colour, a swatch like the editor's other colour pickers. */
	public final boundaryColor:pr2.lobby.account.ColorPicker;
	public final passableSides:GameCheckBox;
	public final passableColor:pr2.lobby.account.ColorPicker;

	public function new() {
		super();
		var background = AuthoredScale9.shadowPanel();
		background.name = "background";
		background.x = -170;
		background.y = -110;
		background.width = 340;
		background.height = 252;
		addChild(background);

		label("title", "-- Super Secret Options --", -145, -99, 290, 17.05, 14, true, TextFormatAlign.CENTER);

		rotationVisualizer = ownControl(new GameCheckBox("Rotation block collision visualizer"));
		rotationVisualizer.name = "rotationVisualizer";
		rotationVisualizer.x = -135;
		rotationVisualizer.y = -72;
		rotationVisualizer.setSize(240, 22);
		addChild(rotationVisualizer);

		label("help", "Shows every block rotated about 0,0. A player turned that way also collides with it."
			+ " Ctrl-click a block to go to its next rotated copy, or a copy to go back.", -135, -48, 275, 44, 10, false,
			TextFormatAlign.LEFT);

		var keyY = -2.0;
		var keyX = -135.0;
		for (rotation in RotationCollisionGhosts.ROTATIONS) {
			var swatch = new Shape();
			swatch.graphics.lineStyle(1, RotationCollisionGhosts.colorFor(rotation), 0.9);
			swatch.graphics.beginFill(RotationCollisionGhosts.colorFor(rotation), 0.4);
			swatch.graphics.drawRect(0, 0, 12, 12);
			swatch.graphics.endFill();
			swatch.x = keyX;
			swatch.y = keyY + 2;
			addChild(swatch);
			label("key" + rotation, rotationText(rotation), keyX + 15, keyY, 60, 16, 11, false, TextFormatAlign.LEFT);
			keyX += 80;
		}

		// Two options side by side: the camera boundary and its outline.
		cameraBypass = ownControl(new GameCheckBox("Camera bypasses boundary"));
		cameraBypass.name = "cameraBypass";
		cameraBypass.x = -135;
		cameraBypass.y = 24;
		cameraBypass.setSize(165, 22);
		addChild(cameraBypass);

		mapBoundary = ownControl(new GameCheckBox("Map boundary"));
		mapBoundary.name = "mapBoundary";
		mapBoundary.x = 35;
		mapBoundary.y = 24;
		mapBoundary.setSize(100, 22);
		addChild(mapBoundary);

		boundaryColor = swatchBeside(mapBoundary, "boundaryColor");

		passableSides = ownControl(new GameCheckBox("Passable sides"));
		passableSides.name = "passableSidesBox";
		passableSides.x = -135;
		passableSides.y = 54;
		passableSides.setSize(110, 22);
		addChild(passableSides);
		passableColor = swatchBeside(passableSides, "passableColor");

		var close = ownControl(new GameButton("Close"));
		close.name = "close_bt";
		close.x = -40;
		close.y = 102;
		close.setSize(80, 23.7);
		addChild(close);
	}

	/** A colour swatch just after a checkbox's label, centred on the label text. */
	private static inline var SWATCH_SCALE:Float = 0.65;

	private function swatchBeside(box:GameCheckBox, name:String):pr2.lobby.account.ColorPicker {
		var picker = new pr2.lobby.account.ColorPicker();
		picker.name = name;
		picker.direction = pr2.lobby.account.ColorPicker.LEFT;
		// About the checkbox's size; the colour popup opens on the stage, unscaled.
		picker.scaleX = picker.scaleY = SWATCH_SCALE;
		addChild(picker);
		var label = box.labelField;
		var size = picker.getBounds(picker);
		picker.x = box.x + label.x + label.textWidth + 4 + 6 - size.x * SWATCH_SCALE;
		picker.y = box.y + label.y + label.height / 2 - (size.y + size.height / 2) * SWATCH_SCALE;
		return picker;
	}

	public static function rotationText(rotation:Int):String {
		return (rotation > 0 ? "+" : "") + rotation + "°";
	}

	private function label(name:String, value:String, x:Float, y:Float, width:Float, height:Float, size:Int, bold:Bool,
			align:TextFormatAlign):Void {
		var text = new TextField();
		text.name = name;
		text.x = x;
		text.y = y;
		text.width = width;
		text.height = height;
		text.mouseEnabled = false;
		text.selectable = false;
		text.multiline = true;
		text.wordWrap = true;
		text.defaultTextFormat = new TextFormat(NativeAssets.font(FontAsset.Interface), size, 0x000000, bold, null, null, null, null, align);
		text.text = value;
		addChild(text);
	}
}
