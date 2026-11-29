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
		var binding = LobbyArt.bind(DisplayUtil.directChildByName(art, "close_bt"), function():Void startFadeOut());
		if (binding != null) bindings.push(binding);
	}

	override public function remove():Void {
		for (binding in bindings) LobbyArt.unbind(binding);
		bindings = [];
		art.dispose();
		super.remove();
	}
}

class SuperSecretOptionsView extends NativeView {
	public final rotationVisualizer:GameCheckBox;

	public function new() {
		super();
		var background = AuthoredScale9.shadowPanel();
		background.name = "background";
		background.x = -140;
		background.y = -95;
		background.width = 280;
		background.height = 190;
		addChild(background);

		label("title", "-- Super Secret Options --", -125, -84, 250, 17.05, 14, true, TextFormatAlign.CENTER);

		rotationVisualizer = ownControl(new GameCheckBox("Rotation block collision visualizer"));
		rotationVisualizer.name = "rotationVisualizer";
		rotationVisualizer.x = -115;
		rotationVisualizer.y = -56;
		rotationVisualizer.setSize(240, 22);
		addChild(rotationVisualizer);

		label("help", "Shows every block rotated about 0,0. A player turned that way also collides with it."
			+ " Ctrl-click a block to go to its next rotated copy, or a copy to go back.", -115, -30, 235, 58, 10, false,
			TextFormatAlign.LEFT);

		var keyY = 32.0;
		var keyX = -115.0;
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

		var close = ownControl(new GameButton("Close"));
		close.name = "close_bt";
		close.x = -40;
		close.y = 60;
		close.setSize(80, 23.7);
		addChild(close);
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
