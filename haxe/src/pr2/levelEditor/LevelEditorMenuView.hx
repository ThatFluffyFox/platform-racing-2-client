package pr2.levelEditor;

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import pr2.assets.NativeAssetIds.FontAsset;
import pr2.assets.NativeAssets;
import pr2.runtime.SvgAsset;
import pr2.ui.AuthoredScale9;
import pr2.ui.controls.GameButton;
import pr2.ui.controls.GameSelect;
import pr2.ui.view.NativeView;

/** Native editor command bar for tools, layers, history, files, and testing. */
class LevelEditorMenuView extends NativeView {
	public final zoomSelect:GameSelect<String>;
	/** Port-only: "Super Secret Options", shown above Save by 9 + F + B. */
	public final superSecretButton:GameButton;
	/** Port-only: under Art 00, the turn a rotation-visualizer Ctrl-click went to. */
	public final rotationLabel:TextField;

	public function new() {
		super();
		var background = new Sprite();
		background.name = "background";
		panel(background, "bottomLeftPanel", -265, 162, 2.72998046875, 0.350006103515625);
		panel(background, "rightPanel", 216, -198, 0.560043334960938, 3.56997680664063);
		panel(background, "bottomRightPanel", 21, 162, 1.7998046875, 0.350006103515625);
		panel(background, "topPanel", -265, -198, 4.66026306152344, 0.349945068359375);
		addChild(background);
		var glow = SvgAsset.create("assets/svg/editor/level_editor_menu_glow.svg");
		glow.name = "selectedGlow";
		glow.x = -198.9;
		glow.y = -180;
		addChild(glow);

		// Exact component matrices from LevelEditorMenu.xml. Flash's components
		// have a 100x22 authored size; the XFL `a` values scale their width only.
		button("layer00Button", "Art 00", -255, -191, 49.9847412109375);
		button("layer0Button", "Art 0", -199, -191, 49.9847412109375);
		button("blocksButton", "Blocks", -143, -191, 49.9862670898438);
		button("layer1Button", "Art 1", -87, -191, 49.9847412109375);
		button("layer2Button", "Art 2", -31, -191, 49.9847412109375);
		button("layer3Button", "Art 3", 25, -191, 49.9847412109375);
		button("bgButton", "BG", 81, -191, 49.993896484375);
		button("settingsButton", "Settings", 137, -191, 54.9942016601562);
		button("saveButton", "Save", -254.6, 169, 46.1044311523438);
		button("loadButton", "Load", -202.6, 169, 46.1044311523438);
		button("testButton", "Test", -150.9, 169, 46.1044311523438);
		button("newButton", "New", -98.4, 169, 46.1044311523438);
		button("exitButton", "Exit", -47, 169, 46.09375);
		var zoomValues = ["25", "50", "75", "100", "150", "250", "500"];
		zoomSelect = ownControl(new GameSelect<String>());
		zoomSelect.name = "zoomSelect";
		zoomSelect.x = 30;
		zoomSelect.y = 169;
		zoomSelect.setSize(60.009765625, 22);
		for (value in zoomValues) zoomSelect.addOption(value + "%", value);
		zoomSelect.rowCount = zoomValues.length;
		addChild(zoomSelect);
		button("undoButton", "Undo", 94.65, 169, 46.09375);
		button("redoButton", "Redo", 146.15, 169, 46.09375);

		superSecretButton = ownControl(new GameButton("Super Secret Options"));
		superSecretButton.name = "superSecretButton";
		superSecretButton.x = -254.6;
		superSecretButton.y = 169 - 22 - 12;
		superSecretButton.setSize(140, 22);
		superSecretButton.visible = false;
		addChild(superSecretButton);

		rotationLabel = new TextField();
		rotationLabel.name = "rotationLabel";
		rotationLabel.x = -255;
		rotationLabel.y = -160;
		rotationLabel.width = 170;
		rotationLabel.height = 18;
		rotationLabel.mouseEnabled = false;
		rotationLabel.selectable = false;
		rotationLabel.background = true;
		rotationLabel.backgroundColor = 0xFFFFFF;
		rotationLabel.border = true;
		rotationLabel.borderColor = 0x666666;
		rotationLabel.defaultTextFormat = new TextFormat(NativeAssets.font(FontAsset.Interface), 11, 0x000000, true);
		rotationLabel.visible = false;
		addChild(rotationLabel);
	}

	private function panel(parent:Sprite, name:String, x:Float, y:Float, scaleX:Float, scaleY:Float):Void {
		var art = AuthoredScale9.squarePanel();
		art.name = name;
		art.x = x;
		art.y = y;
		art.scaleX = scaleX;
		art.scaleY = scaleY;
		parent.addChild(art);
	}

	private function button(name:String, label:String, x:Float, y:Float, width:Float):Void {
		var control = ownControl(new GameButton(label));
		control.name = name;
		control.x = x;
		control.y = y;
		control.setSize(width, 22);
		addChild(control);
	}
}
