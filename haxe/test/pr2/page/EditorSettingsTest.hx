package pr2.page;

import haxe.crypto.Md5;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.geom.Point;
import openfl.text.TextField;
import openfl.ui.Keyboard;
import pr2.app.AppStage;
import pr2.lobby.account.ColorPicker;
import pr2.lobby.account.Settings;
import pr2.lobby.account.StatSlider;
import pr2.lobby.Memory;
import pr2.gameplay.Items;
import pr2.gameplay.LevelConfig;
import pr2.level.BlockType;
import pr2.level.Level.LevelTextObject;
import pr2.level.ObjectCodes;
import pr2.level.LevelDecoder;
import pr2.net.ServerConfig;
import pr2.net.ServerLevelData;
import pr2.net.LobbySocket;
import pr2.levelEditor.LevelEditor;
import pr2.levelEditor.LevelEditorMenuView;
import pr2.levelEditor.GetLevelsPopup;
import pr2.levelEditor.SaveLevelPopup;
import pr2.levelEditor.TestCoursePage;
import pr2.levelEditor.ChooseLevelsModeView;
import pr2.levelEditor.EditorSideBarCatalog;
import pr2.levelEditor.EditorBackgroundColorPickerButton;
import pr2.levelEditor.EditorBrushColorPickerButton;
import pr2.levelEditor.EditorBlockObject;
import pr2.levelEditor.EditorHatsSettingsPopup;
import pr2.levelEditor.EditorItemSettingsPopup;
import pr2.levelEditor.EditorModeSettingsPopup;
import pr2.levelEditor.EditorMusicSettingsPopup;
import pr2.levelEditor.EditorNativeGraphic;
import pr2.levelEditor.EditorDrawableLayer;
import pr2.levelEditor.EditorObjectLayer;
import pr2.levelEditor.EditorSideBarEntry;
import pr2.levelEditor.EditorTextObject;
import pr2.levelEditor.EditorValueSettingsPopup;
import pr2.levelEditor.EditorBrushCursor;
import pr2.levelEditor.BrushSizeButtonView;
import pr2.levelEditor.BrushSizeMenuView;
import pr2.levelEditor.EditorBrushSizePickerButton;
import pr2.runtime.FontResolver;
import pr2.ui.CustomCursor;
import pr2.ui.StageFocus;
import pr2.ui.controls.GameButton;
import pr2.ui.controls.GameSelect;
import pr2.lobby.dialogs.ConfirmPopup;
import pr2.lobby.dialogs.Popup;
import pr2.util.DisplayUtil;

class EditorSettingsTest {
	private static var assertions:Int = 0;

	public static function main():Void {
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testSideBarCatalog", testSideBarCatalog);
		if (pr2.DeterministicTestMode.finishSmokeSuite("EditorSettingsTest")) return;
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testChooseLevelsModeAuthoredLayout", testChooseLevelsModeAuthoredLayout);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testLevelEditorMenuAuthoredLayout", testLevelEditorMenuAuthoredLayout);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testSideBarsInitializeLazily", testSideBarsInitializeLazily);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBlockOptionsButtonAuthoredStates", testBlockOptionsButtonAuthoredStates);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testAuthoredEditorToolGraphics", testAuthoredEditorToolGraphics);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBrushSizePickerAuthoredLayout", testBrushSizePickerAuthoredLayout);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testDefaultSetters", testDefaultSetters);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testSettingButtonValuesRefresh", testSettingButtonValuesRefresh);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testVariablesAndLevelVars", testVariablesAndLevelVars);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testApplyLoadedLevelData", testApplyLoadedLevelData);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testPasswordHashing", testPasswordHashing);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBackgroundColorPickerCommit", testBackgroundColorPickerCommit);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBrushColorPickerStageCapture", testBrushColorPickerStageCapture);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBackgroundButtonCommit", testBackgroundButtonCommit);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testEditorBackgroundAndLayerParity", testEditorBackgroundAndLayerParity);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBlockGridLinesFollowZoomAndCamera", testBlockGridLinesFollowZoomAndCamera);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testSuperSecretRotationVisualizer", testSuperSecretRotationVisualizer);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testAlternateMovementControlsPanEditorCamera", testAlternateMovementControlsPanEditorCamera);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testTextObjectSaveStringUsesDecodedArtFormat", testTextObjectSaveStringUsesDecodedArtFormat);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testValueSettingsPopupCommit", testValueSettingsPopupCommit);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testMusicSettingsPopupCommit", testMusicSettingsPopupCommit);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testModeSettingsPopupCommit", testModeSettingsPopupCommit);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testHatsSettingsPopupCommit", testHatsSettingsPopupCommit);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBrushTargetGating", testBrushTargetGating);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testStampPlacementCancellationAndCursorScale", testStampPlacementCancellationAndCursorScale);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testArtLayerSwitchDeselectsItem", testArtLayerSwitchDeselectsItem);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testLayerFocusClearsCrossLayerSelection", testLayerFocusClearsCrossLayerSelection);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testSelectedBlockButtonsClearNeighbours", testSelectedBlockButtonsClearNeighbours);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBlockDragPlacement", testBlockDragPlacement);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testFlashBlockReplayStacksStartBlock", testFlashBlockReplayStacksStartBlock);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testFlashArtLayerActionLog", testFlashArtLayerActionLog);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testFlashDrawLayerUndoRedoSteps", testFlashDrawLayerUndoRedoSteps);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testModalPopupBlocksEditorInput", testModalPopupBlocksEditorInput);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testBlockObjectInteractions", testBlockObjectInteractions);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testObjectDeleterLifecycle", testObjectDeleterLifecycle);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testTextToolDropLifecycle", testTextToolDropLifecycle);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testTextObjectEditSemantics", testTextObjectEditSemantics);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testStampDrawObjectActions", testStampDrawObjectActions);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testAuthoredStampDimensions", testAuthoredStampDimensions);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testStampObjectLimitUsesMessagePopup", testStampObjectLimitUsesMessagePopup);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testEditorToolCursorLifecycle", testEditorToolCursorLifecycle);
		pr2.DeterministicTestMode.runTest("EditorSettingsTest.testCustomCursorRuntimeHooks", testCustomCursorRuntimeHooks);
		trace('EditorSettingsTest passed $assertions assertions');
	}

	private static function testStampObjectLimitUsesMessagePopup():Void {
		var resets = 0;
		var layer = new EditorObjectLayer(1, 1, function():Void resets++);
		layer.fillObjectSlotsForTests(50000);
		assertEquals(null, layer.addStamp(0, 100, 100), "stamp placement stops at Flash's per-layer object limit");
		assertEquals(1, resets, "object-limit flow resets the selected editor tool");
		var open = Popup.getOpen();
		var message = Std.downcast(open[open.length - 1], pr2.lobby.dialogs.MessagePopup);
		assertNotNull(message, "object-limit flow opens Flash MessagePopup");
		message.remove();
		layer.remove();
	}

	private static function testLevelEditorMenuAuthoredLayout():Void {
		var view = new LevelEditorMenuView();
		var background = Std.downcast(directChild(view, "background"), Sprite);
		assertNotNull(background, "editor menu mounts exact XFL background panels");
		assertEquals(4, background.numChildren, "editor menu keeps all four authored background panels separate");
		assertNotNull(background.getChildAt(0).scale9Grid, "editor menu bottom-left panel preserves its scale grid");
		assertNotNull(background.getChildAt(1).scale9Grid, "editor menu right panel preserves its scale grid");
		assertNotNull(background.getChildAt(2).scale9Grid, "editor menu bottom-right panel preserves its scale grid");
		assertNotNull(background.getChildAt(3).scale9Grid, "editor menu top panel preserves its scale grid");
		var glow = directChild(view, "selectedGlow");
		assertNotNull(glow, "editor menu mounts exact XFL selected glow");
		assertClose(-198.9, glow.x, "editor menu glow x follows XFL matrix");
		assertClose(-180, glow.y, "editor menu glow y follows XFL matrix");
		var layer00 = Std.downcast(directChild(view, "layer00Button"), GameButton);
		var settings = Std.downcast(directChild(view, "settingsButton"), GameButton);
		var save = Std.downcast(directChild(view, "saveButton"), GameButton);
		assertEquals("Art 00", layer00.label, "editor menu preserves authored Art 00 label");
		assertClose(-255, layer00.x, "editor menu Art 00 x follows XFL matrix");
		assertClose(-191, layer00.y, "editor menu top rail y follows XFL matrix");
		assertClose(49.9847412109375, layer00.controlWidth, "editor menu Art 00 width follows XFL component scale");
		assertClose(137, settings.x, "editor menu settings x follows XFL matrix");
		assertClose(54.9942016601562, settings.controlWidth, "editor menu settings width follows XFL component scale");
		assertClose(-254.6, save.x, "editor menu save x follows XFL matrix");
		assertClose(169, save.y, "editor menu bottom rail y follows XFL matrix");
		var zoom:GameSelect<String> = Std.downcast(directChild(view, "zoomSelect"), GameSelect);
		assertClose(30, zoom.x, "editor menu zoom x follows XFL matrix");
		assertClose(169, zoom.y, "editor menu zoom y follows XFL matrix");
		assertEquals(7, zoom.length, "editor menu preserves authored zoom option count");
		assertEquals("25", zoom.itemAt(0), "editor menu preserves authored minimum zoom");
		assertEquals("500", zoom.itemAt(6), "editor menu preserves authored maximum zoom");
		view.dispose();
	}

	private static function testChooseLevelsModeAuthoredLayout():Void {
		var view = new ChooseLevelsModeView();
		var background = directChild(view, "background");
		assertNotNull(background, "choose-level mode mounts the authored ShadowBG");
		assertClose(-122.5, background.x, "choose-level ShadowBG x follows XFL matrix");
		assertClose(-68.75, background.y, "choose-level ShadowBG y follows XFL matrix");
		assertClose(0.900802612304688, background.scaleX, "choose-level ShadowBG x scale follows XFL matrix");
		assertClose(0.719802856445312, background.scaleY, "choose-level ShadowBG y scale follows XFL matrix");
		assertNotNull(background.scale9Grid, "choose-level ShadowBG preserves its authored scale grid");

		var title = Std.downcast(directChild(view, "title"), TextField);
		var prompt = Std.downcast(directChild(view, "prompt"), TextField);
		assertNotNull(title, "choose-level title field");
		assertNotNull(prompt, "choose-level prompt field");
		assertEquals("-- Choose Mode --", title.text, "choose-level title preserves XFL copy");
		assertEquals("Which do you want to view?", prompt.text, "choose-level prompt preserves XFL copy");
		assertClose(-109.95, title.x, "choose-level title x matches the SWF field box for its XFL text bounds");
		assertClose(220.95, title.width, "choose-level title width matches the SWF field box for its XFL bounds");

		var reports = Std.downcast(directChild(view, "reports_bt"), GameButton);
		var mine = Std.downcast(directChild(view, "mine_bt"), GameButton);
		var cancel = Std.downcast(directChild(view, "cancel_bt"), GameButton);
		assertNotNull(reports, "choose-level report button");
		assertNotNull(mine, "choose-level owned-level button");
		assertNotNull(cancel, "choose-level cancel button");
		assertEquals("Level Reports", reports.label, "choose-level report label follows component parameter");
		assertEquals("My Levels", mine.label, "choose-level owned-level label follows component parameter");
		assertClose(-97.8, reports.x, "choose-level report button x follows XFL matrix");
		assertClose(11.95, mine.x, "choose-level owned-level button x follows XFL matrix");
		assertClose(84.9899291992188, reports.controlWidth, "choose-level report width follows XFL component scale");
		assertClose(-40, cancel.x, "choose-level cancel x follows XFL matrix");
		assertClose(27, cancel.y, "choose-level cancel y follows XFL matrix");
		view.dispose();
	}

	private static function testBlockOptionsButtonAuthoredStates():Void {
		var button = assertAuthoredButtonStates("BlockOptionsButton", "block-options");
		assertClose(14.35, button.width, "block-options preserves the exported authored bounds");
		assertClose(14, button.height, "block-options preserves the authored hit-frame height");
		button.dispose();
	}

	private static function testAuthoredEditorToolGraphics():Void {
		for (kind in [
			"BrushButtonGraphic",
			"BrushGraphic",
			"EraserButtonGraphic",
			"HatsButtonGraphic",
			"LandscapeGraphic",
			"MusicNoteGraphic",
			"ObjectDeleterButtonGraphic",
			"TextToolButtonGraphic",
			"TextToolCursorGraphic"
		]) {
			var graphic = new EditorNativeGraphic(kind);
			assertEquals(1, graphic.numChildren, '$kind contains one exact composed XFL root');
			assertEquals("authoredStatic", graphic.getChildAt(0).name, '$kind does not use a procedural glyph substitute');
			assertTrue(graphic.width > 1 && graphic.height > 1, '$kind composed XFL art is visible');
			graphic.dispose();
		}
		assertAuthoredButtonStates("DeleteButton", "delete").dispose();
		assertAuthoredButtonStates("ResizeButton", "resize").dispose();
		assertAuthoredButtonStates("EditTextButton", "edit-text").dispose();

		var valueButton = new EditorNativeGraphic("ValueButtonGraphic");
		assertEquals(2, valueButton.numChildren, "value button contains only the two authored XFL text fields");
		assertEquals("title", valueButton.titleBox.text, "value button preserves the authored default title");
		assertEquals("val", valueButton.valueBox.text, "value button preserves the authored default value");
		assertClose(-1.25, valueButton.titleBox.x, "value button title x matches the SWF field box for its XFL matrix");
		assertClose(2.0, valueButton.titleBox.y, "value button title y matches the SWF field box for its XFL matrix");
		assertClose(31.55, valueButton.titleBox.width, "value button title width matches the SWF field box for its XFL bounds");
		assertClose(11.75, valueButton.valueBox.y, "value button value y matches the SWF field box for its XFL matrix");
		assertEquals(0x666666, valueButton.titleBox.defaultTextFormat.color, "value button title color follows XFL");
		assertEquals(0x024775, valueButton.valueBox.defaultTextFormat.color, "value button value color follows XFL");
		assertEquals(false, valueButton.titleBox.defaultTextFormat.bold, "value button title is not procedurally bolded");
		valueButton.dispose();

		var itemButton = new EditorNativeGraphic("ItemButtonGraphic");
		assertEquals(3, itemButton.numChildren, "item button preserves all three XFL ItemBitmap layers");
		var itemPositions = [[3.0, 1.0], [9.0, 8.25], [15.0, 15.0]];
		for (index in 0...itemPositions.length) {
			var bitmap = Std.downcast(itemButton.getChildAt(index), openfl.display.Bitmap);
			assertNotNull(bitmap, 'item button layer $index uses the authored bitmap');
			assertEquals('authoredBitmap$index', bitmap.name, 'item button layer $index ordering');
			assertClose(itemPositions[index][0], bitmap.x, 'item button layer $index x follows nested XFL matrices');
			assertClose(itemPositions[index][1], bitmap.y, 'item button layer $index y follows nested XFL matrices');
			assertClose(0.5, bitmap.scaleX, 'item button layer $index XFL scale');
			assertEquals(false, bitmap.smoothing, 'item button layer $index preserves Flash bitmap sampling');
		}
		itemButton.dispose();
	}

	private static function assertAuthoredButtonStates(kind:String, label:String):EditorNativeGraphic {
		var button = new EditorNativeGraphic(kind);
		assertEquals("authoredHit", button.getChildAt(0).name, '$label uses the exact XFL hit frame');
		assertEquals("authoredState0", button.getChildAt(button.numChildren - 1).name, '$label starts on the authored up frame');
		button.dispatchEvent(new MouseEvent(MouseEvent.ROLL_OVER));
		assertEquals("authoredState1", button.getChildAt(button.numChildren - 1).name, '$label hover uses XFL frame 2');
		button.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN));
		assertEquals("authoredState2", button.getChildAt(button.numChildren - 1).name, '$label press uses XFL frame 3');
		button.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP));
		assertEquals("authoredState1", button.getChildAt(button.numChildren - 1).name, '$label release restores hover frame');
		button.dispatchEvent(new MouseEvent(MouseEvent.ROLL_OUT));
		assertEquals("authoredState0", button.getChildAt(button.numChildren - 1).name, '$label rollout restores up frame');
		return button;
	}

	private static function testBrushSizePickerAuthoredLayout():Void {
		var buttonView = new BrushSizeButtonView();
		var background = directChild(buttonView, "background");
		assertNotNull(background, "size picker mounts the authored ColorPicker skin");
		assertClose(1.36363220214844, background.scaleX, "size picker background x scale follows XFL");
		assertClose(1.36363220214844, background.scaleY, "size picker background y scale follows XFL");
		assertClose(15, buttonView.circle.x, "size picker circle x follows XFL");
		assertClose(15, buttonView.circle.y, "size picker circle y follows XFL");
		buttonView.dispose();

		var menu = new BrushSizeMenuView();
		var menuBackground = directChild(menu, "background");
		var title = Std.downcast(directChild(menu, "title"), TextField);
		assertNotNull(menuBackground, "size picker menu mounts authored ShadowBG");
		assertNotNull(menuBackground.scale9Grid, "size picker ShadowBG preserves its authored scale grid");
		assertClose(-96.9, menuBackground.x, "size picker menu background x follows XFL matrix");
		assertClose(-61.4, menuBackground.y, "size picker menu background y follows XFL matrix");
		assertEquals("-- Brush Size --", title.text, "size picker menu preserves authored title");
		assertClose(-75, menu.slider.x, "size picker slider x follows XFL matrix");
		assertClose(29, menu.slider.y, "size picker slider y follows XFL matrix");
		// Flash applies the 1.875 XFL instance scale as a width change (80 * 1.875),
		// so the port widens the control instead of stretching the thumb via scaleX.
		assertClose(1, menu.slider.scaleX, "size picker slider keeps unit scale so the thumb is not smeared");
		assertClose(150, menu.slider.controlWidth, "size picker slider renders at the authored width");
		assertEquals(100.0, menu.slider.maximum, "size picker slider preserves authored maximum");
		assertClose(-29, menu.textInput.x, "size picker input x follows XFL matrix");
		assertClose(-13, menu.textInput.y, "size picker input y follows XFL matrix");
		assertEquals(3, menu.textInput.maxChars, "size picker input preserves authored maxChars");
		assertEquals("0-9", menu.textInput.textField.restrict, "size picker input preserves numeric restriction");
		menu.dispose();

		var editor = new LevelEditor();
		editor.initialize();
		var picker = new EditorBrushSizePickerButton();
		editor.addChild(picker);
		editor.setBrushSize(255);
		picker.updateCircle();
		assertClose(Math.sqrt(255) * 3, picker.previewSizeForTests(), "size picker preview does not apply a non-Flash clamp");
		picker.remove();
		editor.remove();
	}

	private static function directChild(container:Sprite, name:String):Null<DisplayObject> {
		return DisplayUtil.directChildByName(container, name);
	}

	private static function testSideBarCatalog():Void {
		var rotateLeft = EditorSideBarCatalog.hoverInfo("blocks", "rotateL");
		assertEquals("Rotate Left Block", rotateLeft.title, "sidebar catalog preserves conditional block titles");
		assertTrue(rotateLeft.desc.indexOf("round and round") != -1, "sidebar catalog preserves authored descriptions");

		var background = EditorSideBarCatalog.backgroundSpec("bg3");
		assertNotNull(background, "sidebar catalog resolves known backgrounds");
		assertEquals(ObjectCodes.BG3Code, background.code, "sidebar catalog maps background linkage codes");
		assertEquals(null, EditorSideBarCatalog.backgroundSpec("unknown"), "sidebar catalog rejects unknown backgrounds");
	}

	private static function testSideBarsInitializeLazily():Void {
		var editor = new LevelEditor();
		editor.initialize();
		@:privateAccess assertNotNull(editor.menu.blocksSideBar, "initial editor view constructs the visible blocks sidebar");
		@:privateAccess assertEquals(null, editor.menu.settingsSideBar, "initial editor view defers the settings sidebar");
		@:privateAccess assertEquals(null, editor.menu.stampsSideBar, "initial editor view defers the stamps sidebar");
		@:privateAccess assertEquals(null, editor.menu.toolsSideBar, "initial editor view defers the drawing-tools sidebar");
		@:privateAccess assertEquals(null, editor.menu.backgroundSideBar, "initial editor view defers the background sidebar");
		assertNotNull(editor.menu.settings, "first settings access constructs its sidebar");
		@:privateAccess assertNotNull(editor.menu.settingsSideBar, "constructed settings sidebar is retained");
		editor.remove();
	}

	private static function testDefaultSetters():Void {
		var editor = new LevelEditor();
		editor.setSong(null);
		editor.setGravity("");
		editor.setMaxTime(null);
		editor.setMinRank("");
		editor.setCowboyChance("");
		editor.setGameMode("eggs");
		editor.setItems("Laser`Sword");
		editor.setBadHats("2,16,1,99");
		editor.setColor(0x123456);

		assertEquals("", editor.song, "null song saves as empty string");
		assertEquals("1", editor.gravity, "blank gravity defaults to 1");
		assertEquals("120", editor.maxTime, "blank time defaults to 120");
		assertEquals("0", editor.minRank, "blank rank defaults to 0");
		assertEquals("5", editor.cowboyChance, "blank cowboy chance defaults to 5");
		assertEquals("egg", editor.gameMode, "legacy eggs mode normalizes");
		assertArrayEquals([Items.LASER_GUN, Items.SWORD], editor.allowedItems, "allowed item names resolve");
		assertEquals("2,16", editor.badHats.join(","), "bad hats filter no-hat and out-of-range ids");
		assertEquals(0x123456, editor.color, "background color is tracked");
	}

	private static function testSettingButtonValuesRefresh():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.setMinRank("12");
		editor.setGravity("2.5");
		editor.setMaxTime("90");
		editor.setGameMode("deathmatch");
		editor.setCowboyChance("25");
		editor.setPass("secret");

		assertEquals("12", settingEntry(editor, "rank").displayedValueForTests(), "minimum-rank button refreshes after editing");
		assertEquals("2.5", settingEntry(editor, "gravity").displayedValueForTests(), "gravity button refreshes after editing");
		assertEquals("90", settingEntry(editor, "time").displayedValueForTests(), "time button refreshes after editing");
		assertEquals("deathmatch", settingEntry(editor, "mode").displayedValueForTests(), "mode button refreshes after editing");
		assertEquals("25", settingEntry(editor, "sfcm").displayedValueForTests(), "cowboy-chance button refreshes after editing");
		assertEquals("secret", settingEntry(editor, "pass").displayedValueForTests(), "password button refreshes after editing");
		editor.remove();
	}

	private static function settingEntry(editor:LevelEditor, id:String):EditorSideBarEntry {
		return cast editor.menu.settings.getChildByName(id + "Entry");
	}

	private static function testVariablesAndLevelVars():Void {
		var vars = new Map<String, String>();
		vars.set("live", "1");
		vars.set("min_level", "12");
		vars.set("has_pass", "1");
		vars.set("title", "Editor Vars");
		vars.set("note", "notes");
		vars.set("song", "7");
		vars.set("gravity", "3");
		vars.set("max_time", "500");
		vars.set("items", "Mine`Teleport");
		vars.set("badHats", "3,1");
		vars.set("gameMode", "deathmatch");
		vars.set("cowboyChance", "150");
		vars.set("credits", "alice`bob");

		var editor = new LevelEditor();
		editor.setVariables(vars);
		var levelVars = editor.getLevelVars();

		assertEquals(1.0, editor.live, "live flag loads");
		assertEquals("12", editor.minRank, "min rank loads");
		assertEquals(1, editor.hasPass, "password placeholder marks passworded level");
		assertEquals("", levelVars.get("passHash"), "asterisk placeholder does not submit a hash");
		assertEquals("Editor Vars", levelVars.get("title"), "title exports");
		assertEquals("notes", levelVars.get("note"), "note exports");
		assertEquals("7", levelVars.get("song"), "song exports");
		assertEquals("3.0", levelVars.get("gravity"), "gravity uses LevelConfig formatting");
		assertEquals("500", levelVars.get("max_time"), "max time exports");
		assertEquals("2`4", levelVars.get("items"), "items export as backtick codes");
		assertEquals("3", levelVars.get("badHats"), "bad hats export as comma list");
		assertEquals("deathmatch", levelVars.get("gameMode"), "game mode exports");
		assertEquals("100", levelVars.get("cowboyChance"), "cowboy chance clamps through LevelConfig");
		assertEquals("alice`bob", levelVars.get("credits"), "credits export with backticks");
		var saveParts = levelVars.get("data").split("`");
		assertEquals(14, saveParts.length, "empty m4 save string has every layer field");
		assertEquals("m4", saveParts[0], "empty save uses m4 format");
		assertEquals(StringTools.hex(LevelConfig.DEFAULT_COLOR).toLowerCase(), saveParts[1], "empty save exports background color");
		for (i in 2...saveParts.length) {
			assertEquals("", saveParts[i], 'empty save layer $i is blank');
		}
	}

	private static function testApplyLoadedLevelData():Void {
		var vars = new Map<String, String>();
		vars.set("live", "1");
		vars.set("min_level", "9");
		vars.set("has_pass", "1");
		vars.set("title", "Loaded Editor Level");
		vars.set("note", "loaded note");
		vars.set("song", "4");
		vars.set("gravity", "2");
		vars.set("max_time", "300");
		vars.set("items", "Sword");
		vars.set("badHats", "5");
		vars.set("gameMode", "objective");
		vars.set("cowboyChance", "25");
		vars.set("data", [
			"m4",
			"abcdef",
			"0;0;11,1;0;16,1;0;10;4",
			"",
			"",
			"",
			"c123456,t8,mdraw,d10;12;5;6",
			"",
			"",
			"BG7",
			"",
			"",
			"c654321,merase,d20;22;3;4",
			""
		].join("`"));

		var editor = new LevelEditor();
		editor.initialize();
		editor.applyLoadedLevelData(new ServerLevelData(vars, true), true);

		assertEquals("Loaded Editor Level", editor.title, "loaded level title applies to editor");
		assertEquals("loaded note", editor.note, "loaded level note applies to editor");
		assertEquals("9", editor.minRank, "loaded level minimum rank applies to editor");
		assertEquals(1, editor.hasPass, "loaded password marker applies to editor");
		assertEquals("objective", editor.gameMode, "loaded game mode applies to editor");
		assertEquals(0xABCDEF, editor.color, "loaded m4 data applies background color");
		assertEquals(207, editor.artBackgroundCode, "loaded m4 data applies art background code");
		assertEquals(true, editor.reportsMode, "loaded report mode applies to editor menu");
		assertEquals(3, editor.blockLayer.blocks.length, "loaded block data replaces default editor blocks");
		assertEquals("0;0;11,1;0;16,1;0;10;4", editor.blockLayer.getSaveString(), "loaded blocks export with original options");
		assertEquals("c123456,t8,mdraw,d10;12;5;6", editor.drawLayers[0].getSaveString(), "loaded draw layer 1 preserves draw actions");
		assertEquals(4, editor.drawLayers[0].drawActions.length, "loaded draw layer 1 decodes editable draw actions");
		assertEquals("c654321,merase,d20;22;3;4", editor.drawLayers[3].getSaveString(), "loaded draw layer 4 preserves draw actions");
		assertEquals(0, editor.drawLayers[0].redoArray.length, "loaded draw layer clears redo state");
		editor.remove();
	}

	private static function testBackgroundButtonCommit():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.menu.changeSideBar(editor.menu.bg);
		var bg1 = Std.downcast(editor.menu.bg.getChildByName("bg1Entry"), EditorSideBarEntry);
		var bg5 = Std.downcast(editor.menu.bg.getChildByName("bg5Entry"), EditorSideBarEntry);

		bg1.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		assertEquals(8172673, editor.color, "BG1 button commits Flash background color");
		assertEquals(201, editor.artBackgroundCode, "BG1 button commits art background code");
		assertEquals("201", editor.getLevelVars().get("data").split("`")[9], "BG1 button exports art background code");
		assertEquals(1, @:privateAccess editor.artBackgroundContainer.numChildren,
			"BG1 button immediately mounts its selected SVG background");
		assertEquals("", editor.selectedToolId, "background button does not select a placement tool");

		bg5.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		assertEquals(0, editor.color, "BG5 button commits Flash black background color");
		assertEquals(205, editor.artBackgroundCode, "BG5 button commits art background code");
		assertEquals("205", editor.getLevelVars().get("data").split("`")[9], "BG5 button exports art background code");
		assertEquals(2, @:privateAccess editor.artBackgroundContainer.numChildren,
			"BG5 button mounts its SVG background and authored circle grid");

		editor.setColor(0x224466);
		assertEquals(null, editor.artBackgroundCode, "plain color commit clears selected art background");
		assertEquals("", editor.getLevelVars().get("data").split("`")[9], "plain color commit clears art background export");
		editor.remove();
	}

	private static function testPasswordHashing():Void {
		var editor = new LevelEditor();
		editor.setPass("secret");
		var levelVars = editor.getLevelVars();
		assertEquals(1, editor.hasPass, "plain password marks level passworded");
		assertEquals(Md5.encode("secret" + ServerConfig.LEVEL_PASS_SALT), levelVars.get("passHash"), "plain password hashes with level salt");

		editor.setPass("");
		levelVars = editor.getLevelVars();
		assertEquals(0, editor.hasPass, "empty password clears password flag");
		assertEquals("", levelVars.get("passHash"), "empty password submits no hash");
	}

	private static function testBackgroundColorPickerCommit():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.menu.changeSideBar(editor.menu.bg);
		var picker = Std.downcast(editor.menu.bg.getChildByName("colorEntry"), EditorBackgroundColorPickerButton);
		assertNotNull(picker, "background sidebar mounts a color picker entry");
		assertEquals(LevelConfig.DEFAULT_COLOR, picker.pickerColor(), "background picker opens with editor color");
		assertEquals(ColorPicker.LEFT, @:privateAccess picker.picker.direction, "background picker opens to the left like Flash");

		picker.setPickedColor(0x224466);
		assertEquals(0x224466, editor.color, "background picker commits editor color");
		assertEquals("224466", editor.getLevelVars().get("data").split("`")[1], "background picker color exports in m4 data");

		editor.setColor(0xABCDEF);
		assertEquals(0xABCDEF, picker.pickerColor(), "background picker updates after editor color changes");
		var focusResets = 0;
		StageFocus.resetHook = function():Void {
			focusResets++;
		};
		@:privateAccess picker.picker.dispatchEvent(new Event(Event.CLOSE));
		assertEquals(1, focusResets, "background picker close returns focus to stage");
		StageFocus.resetHooks();
		editor.remove();
	}

	private static function testBrushColorPickerStageCapture():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.menu.changeSideBar(editor.menu.tools);
		var button = Std.downcast(editor.menu.tools.getChildByName("colorEntry"), EditorBrushColorPickerButton);
		assertNotNull(button, "draw tools mount a brush color picker");
		assertEquals(ColorPicker.LEFT, @:privateAccess button.picker.direction, "draw color picker opens to the left like Flash");

		@:privateAccess button.picker.openPopup();
		var popup:pr2.lobby.account.ColorPickerPopup = cast @:privateAccess button.picker.popup;
		var eyedropper = @:privateAccess popup.eyedropper;
		var stage = AppStage.stage;
		if (stage != null) {
			assertEquals(stage.stageWidth, eyedropper.captureWidthForTests(),
				"draw eyedropper capture is limited to stage width instead of editor world bounds");
			assertEquals(stage.stageHeight, eyedropper.captureHeightForTests(),
				"draw eyedropper capture is limited to stage height instead of editor world bounds");
		} else {
			assertEquals(1, eyedropper.captureWidthForTests(), "headless draw eyedropper uses its minimal fallback capture");
			assertEquals(1, eyedropper.captureHeightForTests(), "headless draw eyedropper uses its minimal fallback capture");
		}
		popup.setColor(0x123456);
		assertEquals(0, editor.brushColor, "draw color preview does not repeatedly commit or steal focus");
		@:privateAccess button.picker.closePopup();
		assertEquals(0x123456, editor.brushColor, "draw color commits when the picker closes like Flash");
		editor.remove();
	}

	private static function testBlockGridLinesFollowZoomAndCamera():Void {
		var grid = new BlockGridLines();
		assertEquals(false, grid.mouseEnabled, "block grid ignores direct mouse input");
		assertEquals(false, grid.mouseChildren, "block grid ignores child mouse input");
		assertClose(580, grid.drawnWidth, "default block grid covers the editor viewport plus one segment horizontally");
		assertClose(430, grid.drawnHeight, "default block grid covers the editor viewport plus one segment vertically");

		grid.setZoom(0.5);
		assertClose(1130, grid.drawnWidth, "zoomed-out block grid redraws wider in local coordinates");
		assertClose(830, grid.drawnHeight, "zoomed-out block grid redraws taller in local coordinates");
		grid.setPos(-77, -44);
		assertClose(expectedGridPos(-77, grid.drawnWidth), grid.x, "block grid x follows Flash setPos");
		assertClose(expectedGridPos(-44, grid.drawnHeight), grid.y, "block grid y follows Flash setPos");
		assertClose(-557, grid.x, "block grid centres on the page origin horizontally");
		assertClose(-404, grid.y, "block grid centres on the page origin vertically");
		grid.remove();
		assertEquals(null, grid.parent, "block grid remove detaches the overlay");

		var editor = new LevelEditor();
		editor.initialize();
		assertNotNull(editor.blockGrid, "level editor mounts block grid overlay");
		assertTrue(editor.blockGrid.parent == editor.blockLayer.parent, "block grid shares the editor layer container");
		assertTrue(editor.blockGrid.parent.getChildIndex(editor.blockGrid) < editor.blockGrid.parent.getChildIndex(editor.blockLayer),
			"block grid sits behind editor blocks");
		editor.setZoom(0.5);
		assertClose(1, editor.displayScale, "Flash glides towards a new zoom instead of jumping");
		@:privateAccess editor.stepZoomGlide();
		assertClose(0.85, editor.displayScale, "each glide frame moves 30% of the way to the zoom");
		editor.finishZoomGlide();
		assertClose(0.5, editor.displayScale, "glide finishes at the chosen zoom");
		var container = editor.blockGrid.parent;
		assertClose(0.5, container.scaleX, "editor layers use the shown scale");
		assertClose(137.5, container.x, "editor zooms around the stage centre horizontally");
		assertClose(100, container.y, "editor zooms around the stage centre vertically");
		editor.setPos(-900, -720);
		assertClose(1130, editor.blockGrid.drawnWidth, "editor zoom redraws block grid");
		assertClose(275 + expectedGridPos(editor.posX - 275, editor.blockGrid.drawnWidth), editor.blockGrid.x,
			"editor pan repositions block grid x");
		assertClose(200 + expectedGridPos(editor.posY - 200, editor.blockGrid.drawnHeight), editor.blockGrid.y,
			"editor pan repositions block grid y");
		editor.remove();
		assertEquals(null, editor.blockGrid, "editor teardown clears block grid reference");
	}

	private static function testSuperSecretRotationVisualizer():Void {
		pr2.levelEditor.SuperSecretOptions.resetForTests();
		var seg = pr2.levelEditor.RotationCollisionGhosts.rotatedSeg(450, 338, 90);
		assertEquals(338, seg.x, "Data.rotatePoint 90 puts y in x");
		assertEquals(-451, seg.y, "Data.rotatePoint 90 puts -x in y");
		seg = pr2.levelEditor.RotationCollisionGhosts.rotatedSeg(450, 338, 180);
		assertEquals(-451, seg.x, "180 negates x");
		assertEquals(-339, seg.y, "180 negates y");
		seg = pr2.levelEditor.RotationCollisionGhosts.rotatedSeg(450, 338, -90);
		assertEquals(-339, seg.x, "-90 puts -y in x");
		assertEquals(450, seg.y, "-90 puts x in y");

		var now = 100.0;
		LevelEditor.secretComboClock = () -> now;
		var editor = new LevelEditor();
		editor.initialize();
		var button = editor.menu.art.superSecretButton;
		assertEquals(false, button.visible, "Super Secret Options starts hidden");
		for (key in [Keyboard.NUMBER_9, Keyboard.F]) {
			@:privateAccess editor.onKeyDown(new openfl.events.KeyboardEvent(openfl.events.KeyboardEvent.KEY_DOWN, true, false, 0, key));
			@:privateAccess editor.onKeyUp(new openfl.events.KeyboardEvent(openfl.events.KeyboardEvent.KEY_UP, true, false, 0, key));
			now += 0.3;
		}
		assertEquals(false, button.visible, "9 and F alone do not show it");
		@:privateAccess editor.onKeyDown(new openfl.events.KeyboardEvent(openfl.events.KeyboardEvent.KEY_DOWN, true, false, 0, Keyboard.B));
		assertEquals(true, button.visible, "9 + F + B within a second shows Super Secret Options");

		var start = editor.blockLayer.localToGlobal(new Point(450 * 30 + 15, 338 * 30 + 15));
		var placed = editor.blockLayer.addBlockAtStage(ObjectCodes.BLOCK_BASIC1, null, start.x, start.y, false);
		assertNotNull(placed, "a block to rotate");
		assertEquals(false, editor.rotationJumpAt(start.x, start.y), "Ctrl-click does nothing while the visualizer is off");
		pr2.levelEditor.SuperSecretOptions.rotationCollisionVisualizer = true;
		assertEquals(true, editor.rotationGhosts.visible, "turning it on shows the rotated copies");
		assertEquals(3, editor.rotationGhosts.ghosts.length, "one copy per turn");
		var label = editor.menu.art.rotationLabel;
		assertEquals(true, editor.rotationJumpAt(start.x, start.y), "Ctrl-click on a block jumps");
		assertClose(275 - (338 * 30 + 15), editor.posX, "camera goes to the +90 copy (x)");
		assertClose(200 - (-451 * 30 + 15), editor.posY, "camera goes to the +90 copy (y), outside the normal level area");
		assertEquals(true, label.visible && label.text.indexOf("+90") >= 0, 'the label says +90: ${label.text}');
		var center = editor.blockLayer.localToGlobal(new Point(338 * 30 + 15, -451 * 30 + 15));
		assertEquals(true, editor.rotationJumpAt(center.x, center.y), "Ctrl-click on a copy jumps back");
		assertClose(275 - (450 * 30 + 15), editor.posX, "back at the block");
		assertEquals(true, label.text.indexOf("original") >= 0, 'the label says original: ${label.text}');
		start = editor.blockLayer.localToGlobal(new Point(450 * 30 + 15, 338 * 30 + 15));
		editor.rotationJumpAt(start.x, start.y);
		assertEquals(true, label.text.indexOf("+180") >= 0, 'the next Ctrl-click goes on to +180: ${label.text}');
		assertClose(200 - (-339 * 30 + 15), editor.posY, "camera goes to the +180 copy");
		pr2.levelEditor.SuperSecretOptions.rotationCollisionVisualizer = false;
		assertEquals(false, label.visible, "turning it off hides the label");
		assertTrue(editor.posY <= 0, "and brings the camera back inside the level");

		editor.setPos(275 + 5000, 200 + 5000);
		assertClose(275 - 275, editor.posX, "normally the camera stops at the level's left edge");
		pr2.levelEditor.SuperSecretOptions.cameraBypassBoundary = true;
		editor.setPos(275 + 5000, 200 + 5000);
		assertClose(275 + 5000, editor.posX, "bypassing the boundary lets the camera past it (x)");
		assertClose(200 + 5000, editor.posY, "bypassing the boundary lets the camera past it (y)");
		assertEquals(false, editor.mapBoundary.visible, "the map boundary starts hidden");
		pr2.levelEditor.SuperSecretOptions.mapBoundaryColor = 0x00FF00;
		pr2.levelEditor.SuperSecretOptions.showMapBoundary = true;
		assertEquals(true, editor.mapBoundary.visible, "Map boundary shows the outline");
		assertEquals(0x00FF00, editor.mapBoundary.color, "in the swatch colour");
		editor.setPos(275 + 100, 200 + 100);
		var edge = editor.mapBoundary.getBounds(editor.mapBoundary);
		assertClose(-1, edge.x, "the outline runs down level x = 0 (2 px wide)", 0.5);
		assertClose(-1, edge.y, "and along level y = 0", 0.5);
		assertTrue(edge.width > 300 && edge.height > 300, "drawn across the view around the corner");
		pr2.levelEditor.SuperSecretOptions.cameraBypassBoundary = false;
		assertClose(275 - 275, editor.posX, "turning the bypass off brings the camera back inside");

		// A wall block, and a block on the tile Flash reads for its -90 ceiling check.
		var wall = editor.blockLayer.localToGlobal(new Point(450 * 30 + 15, 338 * 30 + 15));
		editor.blockLayer.addBlockAtStage(ObjectCodes.BLOCK_BASIC1, null, wall.x, wall.y, false);
		var read = pr2.levelEditor.PassableSides.readTile(450, 338, 0, 30, -90);
		assertEquals(-339, read.x, "the -90 ceiling check reads across 0,0 (x)");
		assertEquals(450, read.y, "the -90 ceiling check reads across 0,0 (y)");
		var door = editor.blockLayer.localToGlobal(new Point(read.x * 30 + 15, read.y * 30 + 15));
		editor.blockLayer.addBlockAtStage(ObjectCodes.BLOCK_BASIC1, null, door.x, door.y, false);
		pr2.levelEditor.SuperSecretOptions.showPassableSides = true;
		var found = editor.passableSides.sides.filter(s -> s.block.segX == 450 && s.block.segY == 338);
		assertEquals(1, found.length, "the wall block gets one passable side");
		assertEquals(-90, found[0].rotation, "for players turned -90");
		assertEquals("bottom", found[0].face, "through its ceiling face");
		assertEquals("left", found[0].side, "drawn on its left side in the editor");
		editor.remove();
		LevelEditor.secretComboClock = haxe.Timer.stamp;
		pr2.levelEditor.SuperSecretOptions.resetForTests();
	}

	private static function testAlternateMovementControlsPanEditorCamera():Void {
		Settings.useMemoryStoreForTests();
		Settings.init("AlternateEditorControls");
		Settings.setValue(Settings.ALTERNATE_CONTROLS, {up: 84, right: 89, down: 71, left: 70, item: 73});
		var editor = new LevelEditor();
		editor.initialize();
		var startX = editor.posX;

		@:privateAccess editor.pressedKeys[89] = true;
		@:privateAccess editor.keyScroll(new Event(Event.ENTER_FRAME));

		assertTrue(editor.posX < startX, "configured alternate right key pans the editor camera like Flash");
		editor.remove();
		Settings.disablePersistenceForTests();
	}

	private static function testTextObjectSaveStringUsesDecodedArtFormat():Void {
		var layer = new EditorObjectLayer(1, 1);
		var textObject = layer.addText("Hello #`,&+-;", 105, 116, 0x123456);
		textObject.moveToLocal(120, 130);
		textObject.resizeTo(1.23, 0.75);

		var decoded = LevelDecoder.decodeArtObjects("m4", layer.getSaveString());
		assertEquals(1, decoded.length, "text object save emits one art object");
		var text = Std.downcast(decoded[0], LevelTextObject);
		assertNotNull(text, "text object save decodes as text");
		assertEquals("Hello #35#96#44#38#43#45#59", text.text, "text object save escapes Flash separators");
		assertEquals(120, text.x, "text object save exports moved x");
		assertEquals(130, text.y, "text object save exports moved y");
		assertEquals(0x123456, text.color, "text object save exports color");
		assertEquals(1.23, text.scaleX, "text object save exports width scale");
		assertEquals(0.75, text.scaleY, "text object save exports height scale");
		layer.remove();
	}

	private static function testValueSettingsPopupCommit():Void {
		var editor = new LevelEditor();

		var rankPopup = new EditorValueSettingsPopup(editor, new Sprite(), "rank");
		assertEquals("0", rankPopup.value(), "rank popup opens with editor minimum rank");
		var valueBackground = directChild(rankPopup.art, "background");
		assertNotNull(valueBackground, "value menu mounts authored ShadowBG");
		assertClose(-114.95, valueBackground.x, "value menu background x follows XFL matrix");
		assertClose(-72.75, valueBackground.y, "value menu background y follows XFL matrix");
		assertClose(-115.45, rankPopup.art.titleBox.x, "value menu title x matches the SWF field box for its XFL matrix");
		assertClose(-63.0, rankPopup.art.titleBox.y, "value menu title y matches the SWF field box for its XFL matrix");
		assertClose(1.00047302246094, rankPopup.art.titleBox.scaleX, "value menu title scale follows XFL matrix");
		assertClose((226.85 + 4) * 1.00047302246094, rankPopup.art.titleBox.width, "value menu displayed title width matches the SWF field box for its XFL bounds");
		assertClose(-104.5, rankPopup.art.descBox.x, "value menu description x matches the SWF field box for its XFL matrix");
		assertClose(210.0, rankPopup.art.descBox.width, "value menu description width matches the SWF field box for its XFL bounds");
		assertClose(-39, rankPopup.art.valueInput.x, "value menu input x follows XFL matrix");
		assertClose(10, rankPopup.art.valueInput.y, "value menu input y follows XFL matrix");
		assertClose(77.9998779296875, rankPopup.art.valueInput.controlWidth, "value menu input width follows XFL scale");
		rankPopup.setValue("42");
		assertEquals("42", editor.minRank, "rank popup commits minimum rank");
		assertEquals("42", editor.getLevelVars().get("min_level"), "rank popup export uses minimum rank");
		rankPopup.remove();

		var gravityPopup = new EditorValueSettingsPopup(editor, new Sprite(), "gravity");
		gravityPopup.setValue("2.5");
		assertEquals("2.5", editor.gravity, "gravity popup commits gravity");
		assertEquals("2.5", editor.getLevelVars().get("gravity"), "gravity popup export uses gravity");
		gravityPopup.setValue("");
		assertEquals("0", editor.getLevelVars().get("gravity"), "empty gravity popup value uses Flash default zero");
		gravityPopup.remove();

		var timePopup = new EditorValueSettingsPopup(editor, new Sprite(), "time");
		var focusResets = 0;
		StageFocus.resetHook = function():Void focusResets++;
		timePopup.setValue("9");
		timePopup.setValue("99");
		assertEquals(0, focusResets, "typing multiple time-limit characters keeps focus in the value field");
		timePopup.setValue("0");
		assertEquals("0", editor.maxTime, "time popup commits infinite-time zero");
		assertEquals("0", editor.getLevelVars().get("max_time"), "time popup export uses committed time");
		timePopup.remove();
		assertEquals(1, focusResets, "closing the value popup returns focus to the stage");
		StageFocus.resetHooks();

		var cowboyPopup = new EditorValueSettingsPopup(editor, new Sprite(), "sfcm");
		cowboyPopup.setValue("75");
		assertEquals("75", editor.cowboyChance, "cowboy chance popup commits chance");
		assertEquals("75", editor.getLevelVars().get("cowboyChance"), "cowboy chance popup exports chance");
		cowboyPopup.remove();

		var passPopup = new EditorValueSettingsPopup(editor, new Sprite(), "pass");
		passPopup.setValue("secret");
		assertEquals(1, editor.hasPass, "password popup marks level passworded");
		assertEquals(Md5.encode("secret" + ServerConfig.LEVEL_PASS_SALT), editor.getLevelVars().get("passHash"),
			"password popup exports salted password hash");
		passPopup.setValue("");
		assertEquals(0, editor.hasPass, "empty password popup clears password flag");
		assertEquals("", editor.getLevelVars().get("passHash"), "empty password popup exports no hash");
		passPopup.remove();
	}

	private static function testMusicSettingsPopupCommit():Void {
		var editor = new LevelEditor();
		editor.setSong("");
		var popup = new EditorMusicSettingsPopup(editor, new Sprite());

		assertEquals("random", popup.selectedSongId(), "blank editor song opens as random");
		var musicBackground = directChild(popup.art, "background");
		var musicTitle = Std.downcast(directChild(popup.art, "title"), TextField);
		var musicDesc = Std.downcast(directChild(popup.art, "description"), TextField);
		assertNotNull(musicBackground, "music menu mounts authored ShadowBG");
		assertClose(-120, musicBackground.x, "music menu background x follows XFL matrix");
		assertClose(-50, musicBackground.y, "music menu background y follows XFL matrix");
		assertEquals("-- Music --", musicTitle.text, "music menu preserves authored title");
		assertEquals("This song will play by default for players playing your course. Choose none for no song and random for a random one from the list.",
			musicDesc.text, "music menu preserves authored description");
		assertClose(-100, popup.dropdown.x, "music selector is centered like Flash GameSound");
		assertClose(-15, popup.dropdown.y, "music selector y follows Flash MusicMenu");
		assertEquals(4, popup.dropdown.rowCount, "music selector preserves Flash GameSound rowCount");
		assertEquals("random", popup.previewSongIdForTests(), "music menu previews its initial selection");

		popup.setSelectedSongId("7");
		assertEquals("7", editor.song, "music menu commits selected track");
		assertEquals("7", popup.previewSongIdForTests(), "music menu previews the selected track");
		assertEquals("7", editor.getLevelVars().get("song"), "committed music selection exports as level vars");

		popup.setSelectedSongId("0");
		assertEquals("0", editor.song, "music menu commits no-song selection");
		popup.remove();
	}

	private static function testModeSettingsPopupCommit():Void {
		var editor = new LevelEditor();
		editor.setGameMode("objective");
		var popup = new EditorModeSettingsPopup(editor, new Sprite());

		assertEquals("objective", popup.selectedMode(), "mode menu loads editor game mode");
		var modeBackground = directChild(popup.art, "background");
		var modeTitle = Std.downcast(directChild(popup.art, "title"), TextField);
		var modeDesc = Std.downcast(directChild(popup.art, "description"), TextField);
		assertNotNull(modeBackground, "mode menu mounts authored ShadowBG");
		assertClose(-116.5, modeBackground.x, "mode menu background x follows XFL matrix");
		assertClose(-59.3, modeBackground.y, "mode menu background y follows XFL matrix");
		assertEquals("-- Game Mode --", modeTitle.text, "mode menu title preserves XFL copy");
		assertEquals("Each game mode has a different goal and method of winning.", modeDesc.text, "mode menu description preserves XFL copy");
		assertClose(-50, popup.dropdown.x, "mode menu dropdown x follows XFL matrix");
		assertClose(23, popup.dropdown.y, "mode menu dropdown y follows XFL matrix");
		assertEquals(6, popup.dropdown.length, "mode menu includes all authored modes plus Roguelike");
		assertEquals(6, popup.dropdown.rowCount, "mode menu shows all game modes without introducing a scrollbar");
		popup.dropdown.selectedIndex = 0;
		assertEquals("Race", popup.dropdown.selectedOption.label, "mode menu authored choice order starts with Race");
		popup.dropdown.selectedIndex = 1;
		assertEquals("Objective", popup.dropdown.selectedOption.label, "mode menu authored choice order keeps Objective second");
		popup.dropdown.selectedIndex = 3;
		assertEquals("Alien Eggs", popup.dropdown.selectedOption.label, "mode menu preserves authored Alien Eggs label");
		@:privateAccess popup.autoDismiss.armForTests();
		popup.dropdown.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		popup.dropdown.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		assertEquals(true, popup.dropdown.open, "mode menu dropdown survives capture and opens from a real click");
		popup.dropdown.close();

		popup.setSelectedMode("hat");
		assertEquals("hat", editor.gameMode, "mode menu commits selected game mode");
		assertEquals("hat", editor.getLevelVars().get("gameMode"), "committed mode menu selection exports as level vars");

		popup.setSelectedMode("eggs");
		assertEquals("egg", editor.gameMode, "mode menu normalizes legacy eggs mode");

		popup.setSelectedMode("roguelike");
		assertEquals("roguelike", editor.gameMode, "mode menu commits the Roguelike game mode");
		assertEquals(15, editor.badHats.length, "Roguelike applies its required all-hats restriction");

		var focusResets = 0;
		StageFocus.resetHook = function():Void focusResets++;
		@:privateAccess popup.autoDismiss.armForTests();
		popup.dropdown.dispatchEvent(new Event(Event.OPEN));
		@:privateAccess popup.autoDismiss.stageMouseDownForTests(-1000, -1000);
		assertEquals(false, @:privateAccess popup.removed, "mode menu stays open while combo dropdown is open");
		@:privateAccess popup.selectMode("hat");
		popup.dropdown.dispatchEvent(new Event(Event.CLOSE));
		assertEquals("hat", editor.gameMode, "mode menu close commits selected mode");
		assertEquals(0, focusResets, "mode menu combo close does not reset focus before popup removal");
		popup.remove();
		assertEquals(1, focusResets, "mode menu removal returns focus to stage");
		StageFocus.resetHooks();
	}

	private static function testHatsSettingsPopupCommit():Void {
		var editor = new LevelEditor();
		editor.setBadHats("5,12");
		var popup = new EditorHatsSettingsPopup(editor, new Sprite());
		var hatsBackground = directChild(popup.art, "background");
		var hatsTitle = Std.downcast(directChild(popup.art, "title"), TextField);
		var expCheck = Std.downcast(directChild(popup.art, "hat2"), pr2.ui.controls.GameCheckBox);
		var cheeseCheck = Std.downcast(directChild(popup.art, "hat16"), pr2.ui.controls.GameCheckBox);
		assertNotNull(hatsBackground, "hats menu mounts authored ShadowBG");
		assertClose(-145, hatsBackground.x, "hats menu background x follows XFL matrix");
		assertClose(-85, hatsBackground.y, "hats menu background y follows XFL matrix");
		assertEquals("-- Hats Allowed --", hatsTitle.text, "hats menu preserves authored title");
		assertEquals("EXP", expCheck.label, "hats menu preserves authored EXP label");
		assertClose(-130.85, expCheck.x, "hats menu EXP x follows XFL matrix");
		assertClose(-48.8, expCheck.y, "hats menu EXP y follows XFL matrix");
		assertEquals("Cheese", cheeseCheck.label, "hats menu preserves authored Cheese label");
		assertClose(49.1, cheeseCheck.x, "hats menu Cheese x follows XFL matrix");
		assertClose(51.2, cheeseCheck.y, "hats menu Cheese y follows XFL matrix");

		assertEquals(false, popup.isHatAllowed(5), "hats menu loads existing cowboy ban");
		assertEquals(false, popup.isHatAllowed(12), "hats menu loads existing thief ban");
		assertEquals(true, popup.isHatAllowed(6), "hats menu leaves other hats allowed");

		popup.setHatAllowed(5, true);
		popup.setHatAllowed(6, false);
		popup.remove();

		assertArrayEquals([6, 12], editor.badHats, "hats menu commits unchecked hats in Flash order");
		assertEquals("6,12", editor.getLevelVars().get("badHats"), "committed hats menu selection exports as level vars");

		editor.setGameMode("hat");
		editor.setBadHats("");
		popup = new EditorHatsSettingsPopup(editor, new Sprite());
		assertEquals(false, popup.isHatAllowed(14), "hat attack forces artifact unchecked");
		popup.remove();
		assertArrayEquals([14], editor.badHats, "hat attack artifact state commits as banned");
	}

	private static function testEditorToolCursorLifecycle():Void {
		Memory.clear();
		var editor = new LevelEditor();
		editor.initialize();

		editor.selectEditorTool("tools", "brush");
		assertNotNull(editor.toolCursor.current, "brush selection creates a cursor");
		assertEquals("brush", editor.toolCursor.current.toolId, "brush cursor records tool id");
		var brushCursor = Std.downcast(editor.toolCursor.current, EditorBrushCursor);
		assertNotNull(brushCursor, "brush selection uses a brush cursor");
		var circle = editor.toolCursor.current.getChildAt(0);
		editor.setBrushSize(12);
		editor.setZoom(0.5);
		editor.finishZoomGlide();
		assertClose(6, circle.width, "brush cursor width scales by zoom");
		assertClose(6, circle.height, "brush cursor height scales by zoom");
		var circleBounds = circle.getBounds(editor.toolCursor.current);
		assertClose(0, circleBounds.x + circleBounds.width / 2, "brush cursor remains centered horizontally on the mouse");
		assertClose(0, circleBounds.y + circleBounds.height / 2, "brush cursor remains centered vertically on the mouse");

		editor.selectEditorTool("stamps", "text");
		assertNotNull(editor.toolCursor.current, "text selection creates a cursor");
		assertEquals("text", editor.toolCursor.current.toolId, "text cursor records tool id");
		assertEquals(true, editor.toolCursor.current.ignoresTemporaryDelete, "text cursor does not temporary-swap to delete");
		editor.toolCursor.beginTemporaryDelete();
		assertEquals(false, Memory.has("leCursorTempInstanceType"), "text cursor does not store temporary delete memory");

		editor.selectEditorTool("tools", "brush");
		editor.toolCursor.beginTemporaryDelete();
		assertEquals(false, Memory.has("leCursorTempInstanceType"), "brush cursor does not store temporary delete memory");
		editor.selectEditorTool("blocks", "brick");
		assertEquals("brick", editor.selectedToolId, "block selection starts from brick");
		editor.toolCursor.beginTemporaryDelete();
		assertEquals("blocks", editor.selectedToolSidebar, "temporary delete preserves block sidebar");
		assertEquals("delete", editor.selectedToolId, "temporary delete updates editor tool id");
		assertEquals("delete", editor.toolCursor.current.toolId, "temporary delete swaps cursor");
		assertEquals(ObjectCodes.BLOCK_BRICK, Memory.getInt("leCursorTempInstanceID"), "temporary delete stores cursor id in Memory");
		assertEquals("blocks", Memory.getString("leCursorTempSidebar"), "temporary delete stores sidebar in Memory");
		assertEquals("brick", Memory.getString("leCursorTempToolId"), "temporary delete stores tool id in Memory");
		editor.toolCursor.endTemporaryDelete();
		assertEquals("blocks", editor.selectedToolSidebar, "temporary delete restores sidebar");
		assertEquals("brick", editor.selectedToolId, "temporary delete restores tool id");
		assertEquals(false, Memory.has("leCursorTempInstanceType"), "temporary delete clears Memory on restore");
		editor.toolCursor.beginTemporaryDelete();
		assertEquals("delete", editor.selectedToolId, "Ctrl swaps to delete again");
		@:privateAccess editor.toolCursor.current.keyUpHandler(new openfl.events.KeyboardEvent(openfl.events.KeyboardEvent.KEY_UP, true, false, 0, Keyboard.A));
		assertEquals("brick", editor.selectedToolId, "Flash restores the tool when any key is released, not only Ctrl");

		assertTrue(editor.blockGrid.visible, "the block grid shows while blocks are focused");
		editor.focusNone();
		assertTrue(!editor.blockGrid.visible, "Flash focusNone hides the block grid");
		editor.focusOnActiveObjectLayer();
		assertTrue(!editor.blockGrid.visible, "the block grid stays hidden on art layers");
		editor.focusOnBlocks();
		assertTrue(editor.blockGrid.visible, "the block grid returns with the blocks layer");

		editor.remove();
		assertEquals(null, CustomCursor.instance, "editor teardown clears custom cursor singleton");
		Memory.clear();
	}

	private static function testCustomCursorRuntimeHooks():Void {
		var forwarded = false;
		var cursor = new CustomCursor();
		cursor.addEventListener(MouseEvent.MOUSE_DOWN, function(_:MouseEvent):Void forwarded = true);
		@:privateAccess cursor.touchHandler(new TouchEvent(TouchEvent.TOUCH_BEGIN));
		assertEquals(true, forwarded, "custom cursor forwards touch begin as mouse down");
		assertEquals(MouseEvent.MOUSE_MOVE, CustomCursor.touchTypeToMouseType(TouchEvent.TOUCH_MOVE), "custom cursor maps touch move");
		assertEquals(-1, cursor.getID(), "base custom cursor exposes default identity");
		cursor.remove();

		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("stamps", "stamp0");
		assertEquals(ObjectCodes.STAMP_TREE, editor.toolCursor.current.getID(), "stamp cursor exposes object id");
		editor.selectEditorTool("blocks", "brick");
		assertEquals(ObjectCodes.BLOCK_BRICK, editor.toolCursor.current.getID(), "block cursor exposes block id");
		editor.remove();
	}

	private static function testBrushTargetGating():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("tools", "brush");

		var drawPoint = pointOutsideMenu(editor);
		assertEquals(true, editor.canStartBrushFromTargetForTests(editor.activeDrawLayer, drawPoint.x, drawPoint.y),
			"brush starts from the active drawable layer");
		assertEquals(true, editor.canStartBrushFromTargetForTests(editor.activeObjectLayer, drawPoint.x, drawPoint.y),
			"brush starts from transparent active object-layer targets");
		assertEquals(true, editor.canStartBrushFromTargetForTests(editor.blockGrid, drawPoint.x, drawPoint.y),
			"brush starts from grid line targets");
		assertEquals(true, editor.canStartBrushFromTargetForTests(editor, drawPoint.x, drawPoint.y),
			"brush starts from editor background targets");
		assertEquals(false, editor.canStartBrushFromTargetForTests(editor.menu, drawPoint.x, drawPoint.y),
			"brush rejects menu targets");

		assertEquals(true, editor.beginSelectedBrushAt(drawPoint.x, drawPoint.y), "brush starts when the draw layer is idle");
		var brushCursor = Std.downcast(editor.toolCursor.current, EditorBrushCursor);
		assertEquals(false, brushCursor.visible, "brush preview hides while a stroke is being drawn");
		assertEquals(false, editor.beginSelectedBrushAt(drawPoint.x + 2, drawPoint.y + 2), "brush cannot restart while the draw layer is busy");
		assertEquals(false, editor.canStartBrushFromTargetForTests(editor.activeDrawLayer, drawPoint.x + 2, drawPoint.y + 2),
			"target gate rejects busy draw layers");
		assertEquals(true, editor.endSelectedBrush(), "brush stroke finishes after busy-layer check");
		assertEquals(true, brushCursor.visible, "brush preview returns after a stroke finishes");
		assertEquals(true, editor.beginSelectedBrushAt(drawPoint.x, drawPoint.y), "brush can start again after finishing");
		editor.activeDrawLayer.finishStroke();
		assertEquals(false, editor.continueSelectedBrushAt(drawPoint.x + 4, drawPoint.y + 4),
			"brush stroke stops if the drawable layer is no longer drawing");
		assertEquals(false, editor.isDrawing(), "editor clears drawing state when the drawable layer stops");
		assertEquals(true, brushCursor.visible, "brush preview returns when drawing is interrupted");

		editor.selectEditorTool("tools", "eraser");
		assertEquals(true, editor.canStartBrushFromTargetForTests(editor.activeDrawLayer, drawPoint.x, drawPoint.y),
			"eraser uses the same drawable target gate");
		editor.remove();
	}

	private static function testStampPlacementCancellationAndCursorScale():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("stamps", "stamp0");
		var drawPoint = pointOutsideMenu(editor);

		assertEquals(true, editor.canPlaceStampFromTargetForTests(editor, drawPoint.x, drawPoint.y),
			"stamp placement accepts editor background targets");
		assertEquals(false, editor.canPlaceStampFromTargetForTests(editor.menu, drawPoint.x, drawPoint.y),
			"stamp placement rejects menu targets");
		assertEquals(true, editor.canPlaceStampFromTargetForTests(editor.activeObjectLayer, drawPoint.x, drawPoint.y),
			"stamp placement accepts transparent active object-layer targets");

		assertNotNull(editor.toolCursor.current, "stamp selection creates an object cursor");
		assertClose(1, editor.toolCursor.current.scaleX, "stamp cursor starts at active object layer scale");
		assertClose(1, editor.toolCursor.current.scaleY, "stamp cursor starts at active object layer y scale");
		editor.setActiveObjectLayer(5);
		editor.toolCursor.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		assertClose(2, editor.toolCursor.current.scaleX, "stamp cursor follows active object layer x scale");
		assertClose(2, editor.toolCursor.current.scaleY, "stamp cursor follows active object layer y scale");

		editor.menu.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		assertEquals("", editor.selectedToolId, "menu click cancels pending stamp placement");
		assertEquals(0, editor.activeObjectLayer.placedObjects.length, "menu click does not place a stamp");

		editor.selectEditorTool("stamps", "stamp0");
		editor.activeObjectLayer.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		assertEquals("stamp0", editor.selectedToolId, "object-layer click keeps the selected stamp active");
		assertEquals(1, editor.activeObjectLayer.placedObjects.length, "object-layer click places a stamp");
		var existingStamp = @:privateAccess editor.activeObjectLayer.placedDisplays[0];
		assertEquals(false, editor.canPlaceStampFromTargetForTests(existingStamp, drawPoint.x, drawPoint.y),
			"stamp placement rejects existing stamps so their resize controls can receive the click");
		editor.remove();
	}

	private static function testArtLayerSwitchDeselectsItem():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("stamps", "stamp0");
		var firstLayer = editor.activeObjectLayer;
		firstLayer.addStamp(0, 100, 100);
		firstLayer.selectPlacedStampForTests(0);
		assertNotNull(@:privateAccess firstLayer.selectedStamp, "stamp starts selected on active art layer");

		editor.setActiveObjectLayer(1);
		assertNotNull(@:privateAccess firstLayer.selectedStamp, "reselecting the same art layer keeps its selected item");
		editor.setActiveObjectLayer(2);
		assertEquals(null, @:privateAccess firstLayer.selectedStamp, "switching art layers deselects the selected stamp");
		assertEquals(false, firstLayer.mouseChildren, "inactive art layer stamps cannot steal placement clicks");
		assertEquals(true, editor.activeObjectLayer.mouseChildren, "active art layer stamps remain interactive");

		editor.setActiveObjectLayer(1);
		firstLayer.addText("layer text", 100, 100, 0);
		assertNotNull(@:privateAccess firstLayer.selectedText, "text starts selected on active art layer");
		editor.setActiveObjectLayer(3);
		assertEquals(null, @:privateAccess firstLayer.selectedText, "switching art layers deselects the selected text");
		editor.remove();
	}

	private static function testLayerFocusClearsCrossLayerSelection():Void {
		var editor = new LevelEditor();
		editor.initialize();

		editor.selectEditorTool("blocks", "brick");
		assertEquals(true, editor.blockLayer.mouseChildren, "block layer is interactive while focused");
		// Flash Background.unfocus/focusOn: the focused layer shows at full alpha,
		// every other layer at 0.25, and focusNone shows them all.
		editor.focusOnBlocks();
		assertClose(1, editor.blockLayer.alpha, "focused block layer is opaque");
		assertClose(0.25, editor.objectLayers[0].alpha, "unfocused art layer is dimmed like Flash");
		editor.setActiveObjectLayer(2);
		editor.focusOnActiveObjectLayer();
		assertClose(0.25, editor.blockLayer.alpha, "block layer dims while an art layer is focused");
		assertClose(1, editor.objectLayers[1].alpha, "focused art layer objects are opaque");
		assertClose(1, editor.drawLayers[1].alpha, "focused art layer drawing is opaque with its objects");
		assertClose(0.25, editor.drawLayers[0].alpha, "other art layers stay dimmed");
		editor.focusNone();
		assertClose(1, editor.blockLayer.alpha, "focusNone shows the block layer fully");
		assertClose(1, editor.objectLayers[4].alpha, "focusNone shows every art layer fully");
		editor.selectEditorTool("blocks", "brick");
		var block = editor.blockLayer.blocks[0];
		assertNotNull(block, "editor seeds at least one block");
		editor.selectBlock(block);
		assertEquals(block, editor.selectedBlock, "block selects while the block layer is focused");

		editor.selectEditorTool("stamps", "stamp0");
		assertEquals(null, editor.selectedBlock, "switching to an art layer deselects the block");
		assertEquals(false, editor.blockLayer.mouseChildren, "blocks are not selectable on art layers");
		assertEquals(false, editor.blockLayer.mouseEnabled, "block layer ignores mouse input on art layers");

		var layer = editor.activeObjectLayer;
		layer.addStamp(0, 100, 100);
		layer.selectPlacedStampForTests(0);
		assertNotNull(@:privateAccess layer.selectedStamp, "stamp selects on the active art layer");
		editor.selectEditorTool("blocks", "brick");
		assertEquals(null, @:privateAccess layer.selectedStamp, "switching to the block layer deselects the stamp");
		assertEquals(true, editor.blockLayer.mouseChildren, "block layer is interactive again after returning");
		editor.remove();
	}

	private static function testSelectedBlockButtonsClearNeighbours():Void {
		var editor = new LevelEditor();
		editor.initialize();
		var seg = LevelEditor.segSize;

		// Fill a 2x2 patch so the chosen block has neighbours below and to the
		// left, where its corner-straddling delete/options buttons spill over.
		editor.selectEditorTool("blocks", "custom");
		editor.placeSelectedBlockAt(300, 200, false);
		editor.placeSelectedBlockAt(300 - seg, 200, false);
		editor.placeSelectedBlockAt(300, 200 + seg, false);
		editor.placeSelectedBlockAt(300 - seg, 200 + seg, false);

		var target:EditorBlockObject = null;
		for (block in editor.blockLayer.blocks) {
			if (blockAtSeg(editor, block.segX - 1, block.segY) != null
				&& blockAtSeg(editor, block.segX, block.segY + 1) != null
				&& blockAtSeg(editor, block.segX - 1, block.segY + 1) != null) {
				target = block;
				break;
			}
		}
		assertNotNull(target, "seeded a block surrounded on its lower-left corner");
		editor.selectBlock(target);

		// The delete button is centred on the block's bottom-left corner (local
		// 0, seg) and its art spans +/-7, so three of its quarters hang over the
		// neighbouring cells. Every quarter must still resolve to this block's
		// own button rather than to whichever neighbour sits beneath it.
		assertTargetIsOwnButton(editor, target, 3, seg - 3, "delete quarter over the block itself");
		assertTargetIsOwnButton(editor, target, -3, seg - 3, "delete quarter over the left neighbour");
		assertTargetIsOwnButton(editor, target, -3, seg + 3, "delete quarter over the below-left neighbour");
		assertTargetIsOwnButton(editor, target, 3, seg + 3, "delete quarter over the below neighbour");

		// A front art layer (layers four and five) renders above the block layer,
		// so its painted strokes must not steal a button quarter either. Paint one
		// straight over the bottom-left quarter and confirm the button still wins;
		// this holds only because unfocused draw layers surrender their mouse input.
		var frontLayer = editor.drawLayers[4];
		var global = target.localToGlobal(new Point(-3, seg + 3));
		var local = frontLayer.globalToLocal(global);
		var canvas:Sprite = @:privateAccess frontLayer.brushCanvas;
		canvas.graphics.lineStyle(40, 0xFF0000);
		canvas.graphics.moveTo(local.x - 30, local.y);
		canvas.graphics.lineTo(local.x + 30, local.y);
		assertTargetIsOwnButton(editor, target, -3, seg + 3, "delete quarter over a front-layer stroke");
		editor.remove();
	}

	private static function assertTargetIsOwnButton(editor:LevelEditor, block:EditorBlockObject, localX:Float, localY:Float,
			message:String):Void {
		var global = block.localToGlobal(new Point(localX, localY));
		var stack:Array<DisplayObject> = [];
		@:privateAccess editor.__hitTest(global.x, global.y, false, stack, true, editor);
		var top = stack.length > 0 ? stack[stack.length - 1] : null;
		assertNotNull(top, message + ": a display object receives the click");
		assertEquals("DeleteButton", top.name, message + ": the click hits a delete button");
		var descendsFromBlock = false;
		var node:DisplayObject = top;
		while (node != null) {
			if (node == block) {
				descendsFromBlock = true;
				break;
			}
			node = node.parent;
		}
		assertEquals(true, descendsFromBlock, message + ": the button belongs to the selected block, not a neighbour");
	}

	private static function blockAtSeg(editor:LevelEditor, segX:Int, segY:Int):EditorBlockObject {
		for (block in editor.blockLayer.blocks) {
			if (block.segX == segX && block.segY == segY) {
				return block;
			}
		}
		return null;
	}

	// Flash BlockObject.endDrag records "d<dragged index>" when a block lands on another
	// one, and the replay skips deleting start blocks while the move overwrites the
	// target cell, so undo + redo leaves the start block stacked on the replaced block.
	// Flash ObjectBackground keeps stamps and texts in one objArray: action indices,
	// saved order and replay all follow placement order.
	private static function testFlashArtLayerActionLog():Void {
		var layer = new EditorObjectLayer(1, 1);
		layer.addText("hi", 100, 100, 0xFF0000);
		layer.deselectItem();
		var placed = layer.addStamp(0, 300, 300);
		assertEquals(2, layer.saveArray.length, "text and stamp placement each log one action");
		assertEquals("o0;" + placed.x + ";" + placed.y, layer.saveArray[1], "the stamp logs an attach after the text");
		assertTrue(layer.getSaveString().split(",")[0].indexOf(";t;") > 0, "the earlier text is saved before the stamp");
		var startY = placed.y;
		layer.dragPlacedStampForTests(0, 310, 310, 310, 310);
		assertEquals("m1;" + placed.x + ";" + placed.y, layer.saveArray[2], "a click logs a move with the stamp's objArray index");
		layer.dragPlacedStampForTests(0, 310, 310, 310, 340);
		assertEquals(3, layer.saveArray.length, "Flash does not log a purely vertical drag");
		assertEquals(startY + 30, layer.placedObjects[0].y, "the vertical drag still moves the stamp");
		assertTrue(layer.undo(), "the click move can be undone");
		assertEquals(startY, layer.placedObjects[0].y, "undo replays the log, dropping the unlogged vertical drag");
		assertTrue(layer.redo(), "the click move can be redone");
		layer.addStamp(0, 300, 300);
		var removed = layer.removeObjectsTouchingPoint(310, 310);
		assertTrue(removed, "the delete tool removes a stamp under the point");
		assertEquals(1, layer.placedObjects.length, "Flash's forward splice skips the stamp right after a removed one");
		assertEquals("d1", layer.saveArray[layer.saveArray.length - 1], "the delete logs the removed stamp's objArray index");
		layer.selectPlacedStampForTests(0);
		assertTrue(layer.deleteSelectedStamp(), "Delete/Backspace removes the selected stamp");
		assertEquals("d1", layer.saveArray[layer.saveArray.length - 1], "the keyboard delete is logged like Flash deleteObject");
		assertEquals(0, layer.placedObjects.length, "the selected stamp is gone");

		var text = new LevelTextObject("a", 5, 6, 0);
		var object = new pr2.level.Level.LevelArtObject(0, 10, 20, 1, 1);
		layer.loadArtLayer(new pr2.level.Level.LevelArtLayer([], [object], [text], 1, [text, object]));
		assertEquals("ua;5;6;0;100;100", layer.saveArray[0], "loaded text becomes a Flash u action");
		assertEquals("o0;10;20", layer.saveArray[1], "loaded stamps become Flash o actions in saved order");
		assertTrue(layer.undo(), "loaded art can be undone");
		assertEquals(0, layer.placedObjects.length, "undo removes the last loaded stamp");
		assertEquals(1, layer.textObjects.length, "the earlier loaded text remains");
		layer.remove();
	}

	// Flash DrawableBackground.redo stops when the entry below the last redo entry is a
	// stroke, so a stroke that changed the brush colour needs two redo presses.
	private static function testFlashDrawLayerUndoRedoSteps():Void {
		var layer = new EditorDrawableLayer(1, 1);
		layer.beginStroke(10, 10, "draw", 4, 0xFF0000);
		layer.extendStroke(20, 20);
		layer.finishStroke();
		layer.beginStroke(30, 30, "draw", 4, 0x00FF00);
		layer.extendStroke(40, 40);
		layer.finishStroke();
		assertEquals(4, layer.saveArray.length, "each stroke logs its colour change and its stroke");
		assertTrue(layer.undo(), "the second stroke can be undone");
		assertEquals(2, layer.saveArray.length, "undo removes the stroke with its colour change");
		assertTrue(layer.redo(), "redo restores something");
		assertEquals(3, layer.saveArray.length, "the first redo restores only the colour change");
		assertEquals("c00ff00", layer.saveArray[2], "the colour change comes back first");
		assertTrue(layer.redo(), "a second redo restores the stroke");
		assertEquals(4, layer.saveArray.length, "the stroke comes back on the second redo");
		layer.remove();
	}

	private static function testFlashBlockReplayStacksStartBlock():Void {
		var editor = new LevelEditor();
		editor.initialize();
		var layer = editor.blockLayer;
		assertEquals(4, layer.saveArray.length, "Flash records the four start blocks as attach actions");
		assertTrue(!layer.undo(), "start-block actions cannot be undone");
		var start = layer.blocks[0];
		var stagePoint = layer.localToGlobal(new Point(start.x - LevelEditor.segSize + 15, start.y - LevelEditor.segSize + 15));
		var brick = layer.addBlockAtStage(ObjectCodes.BLOCK_BRICK, BlockType.Brick, stagePoint.x, stagePoint.y, false);
		assertNotNull(brick, "a block can be placed diagonally above the start block");
		var cellX = brick.segX;
		var cellY = brick.segY;
		layer.moveBlockToSeg(start, cellX, cellY);
		assertEquals(4, layer.blocks.length, "dropping the start block replaces the block below the drop");
		assertEquals("d0", layer.saveArray[5], "Flash logs a delete of the dragged start block, not the replaced block");
		assertEquals("m0;" + Std.int(cellX * LevelEditor.segSize) + ";" + Std.int(cellY * LevelEditor.segSize), layer.saveArray[6], "then logs the move");
		assertTrue(layer.undo(), "the move can be undone");
		assertEquals(5, layer.blocks.length, "undo replays the log: the brick returns");
		assertTrue(layer.redo(), "the move can be redone");
		assertEquals(5, layer.blocks.length, "redo keeps the brick because the replayed delete targets the start block");
		var stacked = [for (block in layer.blocks) if (block.segX == cellX && block.segY == cellY) block];
		assertEquals(2, stacked.length, "the start block and the brick share one cell after undo and redo");
		assertEquals(start.code, layer.getBlockAtSeg(cellX, cellY).code, "the start block owns the cell");
		assertEquals(layer.numChildren - 1, layer.getChildIndex(layer.getBlockAtSeg(cellX, cellY)), "the moved start block is drawn on top");
		editor.remove();
	}

	private static function testBlockDragPlacement():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("blocks", "brick");
		var point = pointOutsideMenu(editor);
		var nextPoint = new Point(point.x + LevelEditor.segSize, point.y);

		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, point.x, point.y));
		var firstBlock = editor.blockLayer.getBlockAtStage(point.x, point.y);
		assertNotNull(firstBlock, "block drag placement starts from mouse down");
		assertEquals(ObjectCodes.BLOCK_BRICK, firstBlock.code, "block drag placement uses the selected block code");

		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, nextPoint.x, nextPoint.y));
		var draggedBlock = editor.blockLayer.getBlockAtStage(nextPoint.x, nextPoint.y);
		assertNotNull(draggedBlock, "block drag placement continues on mouse move");
		assertEquals(ObjectCodes.BLOCK_BRICK, draggedBlock.code, "block drag placement creates blocks while dragging");
		assertEquals(null, editor.selectedBlock, "block drag placement does not select each created block");

		var count = editor.blockLayer.blocks.length;
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, nextPoint.x, nextPoint.y));
		assertEquals(count, editor.blockLayer.blocks.length, "block drag placement skips occupied segments");
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, nextPoint.x, nextPoint.y));
		assertEquals(6, editor.blockLayer.saveArray.length, "Flash logs the four start blocks and then one attach action per placed block");
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, nextPoint.x + LevelEditor.segSize, nextPoint.y));
		assertEquals(count, editor.blockLayer.blocks.length, "block drag placement stops on mouse up");
		editor.remove();
	}

	private static function testEditorBackgroundAndLayerParity():Void {
		var editor = new LevelEditor();
		editor.initialize();
		var layers = @:privateAccess editor.layerContainer;
		assertEquals(0, layers.getChildIndex(editor.drawLayers[2]), "draw layer 3 is the rearmost editable layer");
		assertEquals(1, layers.getChildIndex(editor.objectLayers[2]), "stamp layer 3 sits above its drawing layer");
		assertEquals(6, layers.getChildIndex(editor.blockGrid), "block grid follows the three rear art layers");
		assertEquals(7, layers.getChildIndex(editor.blockLayer), "blocks sit between rear and front art layers");
		assertEquals(8, layers.getChildIndex(editor.objectLayers[3]), "stamp layer 4 sits immediately in front of blocks");
		assertEquals(9, layers.getChildIndex(editor.drawLayers[3]), "front drawing layer 4 sits above its stamps");
		assertClose(1, editor.drawLayers[0].scaleX, "art 1 brush canvas remains unscaled");
		assertClose(1, editor.drawLayers[1].scaleX, "art 2 brush canvas remains unscaled");
		assertClose(1, editor.drawLayers[2].scaleX, "art 3 brush canvas remains unscaled");
		assertClose(1, editor.drawLayers[3].scaleX, "art 0 brush canvas remains unscaled");
		assertClose(1, editor.drawLayers[4].scaleX, "art 00 brush canvas remains unscaled");
		assertClose(0.5, editor.drawLayers[1].layerScale, "art 2 retains its Flash parallax factor separately");
		assertClose(0.25, editor.drawLayers[2].layerScale, "art 3 retains its Flash parallax factor separately");
		assertClose(2, editor.drawLayers[4].layerScale, "art 00 retains its Flash parallax factor separately");

		editor.setColor(0x336699);
		assertClose(0.9, editor.objectLayers[0].transform.colorTransform.redMultiplier,
			"layer 1 receives the Flash background tint");
		assertClose(0.6, editor.objectLayers[2].transform.colorTransform.redMultiplier,
			"parallax layer 3 receives the stronger Flash tint");
		editor.selectArtBackground(ObjectCodes.BG5Code, 0);
		assertEquals(ObjectCodes.BG5Code, editor.artBackgroundCode, "editor tracks the selected authored background");
		assertEquals(true, @:privateAccess editor.artBackgroundContainer.numChildren > 0,
			"selected authored background is visible in the editor");

		var paintPoint = pointOutsideMenu(editor);
		editor.selectEditorTool("tools", "brush");
		for (layerNum in 1...6) {
			editor.setActiveObjectLayer(layerNum);
			assertEquals(true, editor.beginSelectedBrushAt(paintPoint.x, paintPoint.y), 'art $layerNum accepts a brush stroke');
			assertEquals(true, editor.endSelectedBrush(), 'art $layerNum finishes its brush stroke');
		}
		var previewLevel = LevelDecoder.decode(editor.getSaveString());
		for (i in 0...previewLevel.artLayers.length) {
			var stroke = previewLevel.artLayers[i].drawActions[0];
			var parallax = previewLevel.artLayers[i].scale;
			// Flash's editor extends `GamePage`, whose `initialize` translates the page
			// to the stage centre (275, 200) *outside* the parallax multiply, so only
			// the scroll component is scaled (`Background.setPos`).
			assertClose(paintPoint.x, stroke.values[0] + 275 + Math.round((editor.posX - 275) * parallax),
				'art ${i + 1} paint keeps its tester screen x');
			assertClose(paintPoint.y, stroke.values[1] + 200 + Math.round((editor.posY - 200) * parallax),
				'art ${i + 1} paint keeps its tester screen y');
		}
		editor.remove();
	}

	private static function testAuthoredStampDimensions():Void {
		var editor = new LevelEditor();
		editor.initialize();
		var point = pointOutsideMenu(editor);
		var localPoint = editor.activeObjectLayer.globalToLocal(point);
		var fred = editor.activeObjectLayer.addStamp(ObjectCodes.STAMP_CACTUS, point.x, point.y);
		var fredBounds = editor.activeObjectLayer.placedStampOutlineBoundsForTests(0);
		assertEquals(true, fredBounds.width > 30 && fredBounds.height > 30, "Fred uses authored dimensions instead of a 30px placeholder");
		assertClose(localPoint.x, fred.x + fredBounds.x + fredBounds.width / 2, "Fred is centered on its drop point", 2);

		var treePoint = new Point(point.x + 125, point.y);
		var treeLocal = editor.activeObjectLayer.globalToLocal(treePoint);
		var tree = editor.activeObjectLayer.addStamp(ObjectCodes.STAMP_TREE, treePoint.x, treePoint.y);
		var treeBounds = editor.activeObjectLayer.placedStampOutlineBoundsForTests(1);
		assertClose(treeLocal.x, tree.x + treeBounds.x + treeBounds.width / 2, "raster tree is centered on its drop point", 2);
		assertClose(treeLocal.y, tree.y + treeBounds.y + treeBounds.height / 2, "raster tree is vertically centered on its drop point", 2);
		var treeEntry = Std.downcast(editor.menu.stamps.getChildByName("stamp0Entry"), EditorSideBarEntry);
		var treeIconBounds = treeEntry.iconBoundsForTests();
		assertEquals(true, Math.max(treeIconBounds.width, treeIconBounds.height) >= 23,
			"raster stamp preview fills the authored 24px button box");
		assertEquals(true, treeEntry.usesNativeChromeForTests(), "sidebar button chrome is native and has no timeline to advance");

		var buildingPoint = new Point(point.x + 250, point.y + 100);
		var buildingLocal = editor.activeObjectLayer.globalToLocal(buildingPoint);
		var building = editor.activeObjectLayer.addStamp(ObjectCodes.STAMP_BUILDING1, buildingPoint.x, buildingPoint.y);
		var buildingBounds = editor.activeObjectLayer.placedStampOutlineBoundsForTests(2);
		assertEquals(true, buildingBounds.width > 30 && buildingBounds.height > 30,
			"building uses authored dimensions instead of a 30px placeholder");
		assertClose(buildingLocal.x, building.x + buildingBounds.x + buildingBounds.width / 2, "building is centered on its drop point", 2);
		editor.remove();
	}

	private static function testBlockObjectInteractions():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("blocks", "item");
		var point = pointOutsideMenu(editor);
		var itemBlock = editor.placeSelectedBlockAt(point.x, point.y);
		assertNotNull(itemBlock, "block interaction setup places an item block");
		assertEquals(true, itemBlock.deleteable, "placed blocks are deleteable");
		assertNotNull(itemBlock.getChildByName("DeleteButton"), "selected deleteable blocks show the authored delete button");
		assertNotNull(itemBlock.getChildByName("optionsButton"), "selected option blocks show the authored options button");

		editor.setZoom(0.5);
		editor.finishZoomGlide();
		assertClose(2, itemBlock.deleteButtonScaleXForTests(), "block delete control counter-scales editor zoom");
		assertClose(2, itemBlock.optionButtonScaleXForTests(), "block option control counter-scales editor zoom");
		editor.setZoom(1);
		editor.finishZoomGlide();

		var startSegX = itemBlock.segX;
		var startSegY = itemBlock.segY;
		var itemCenter = itemBlock.localToGlobal(new Point(LevelEditor.segSize / 2, LevelEditor.segSize / 2));
		itemBlock.beginDragAt(itemCenter.x, itemCenter.y);
		itemBlock.dragTo(itemCenter.x + LevelEditor.segSize * 2 - 2, itemCenter.y + LevelEditor.segSize + 7);
		itemBlock.endDragAt(itemCenter.x + LevelEditor.segSize * 2 - 2, itemCenter.y + LevelEditor.segSize + 7);
		assertEquals(startSegX + 2, itemBlock.segX, "block drag snaps x to the 30px grid");
		assertEquals(startSegY + 1, itemBlock.segY, "block drag snaps y to the 30px grid");
		assertEquals(itemBlock, editor.blockLayer.getBlockAtSeg(startSegX + 2, startSegY + 1), "snapped drag updates block lookup");
		assertEquals(null, editor.blockLayer.getBlockAtSeg(startSegX, startSegY), "snapped drag clears the previous lookup");

		var startBlock:EditorBlockObject = null;
		for (block in editor.blockLayer.blocks) {
			if (!block.deleteable) {
				startBlock = block;
				break;
			}
		}
		assertNotNull(startBlock, "editor seeds non-deleteable start blocks");
		editor.selectBlock(startBlock);
		assertEquals(null, startBlock.getChildByName("DeleteButton"), "start blocks do not show a delete control");
		var protectedSegX = startBlock.segX;
		var protectedSegY = startBlock.segY;
		var currentCenter = itemBlock.localToGlobal(new Point(LevelEditor.segSize / 2, LevelEditor.segSize / 2));
		var protectedCenter = startBlock.localToGlobal(new Point(LevelEditor.segSize / 2, LevelEditor.segSize / 2));
		itemBlock.beginDragAt(currentCenter.x, currentCenter.y);
		itemBlock.dragTo(protectedCenter.x, protectedCenter.y);
		itemBlock.endDragAt(protectedCenter.x, protectedCenter.y);
		assertEquals(startSegX + 2, itemBlock.segX, "dragging onto a start block keeps the moved block in its last segment");
		assertEquals(startSegY + 1, itemBlock.segY, "protected start overwrite keeps the moved block y segment");
		assertEquals(startBlock, editor.blockLayer.getBlockAtSeg(protectedSegX, protectedSegY), "dragging onto a start block preserves that block");
		editor.remove();
	}

	private static function testObjectDeleterLifecycle():Void {
		var editor = new LevelEditor();
		editor.initialize();
		var point = pointOutsideMenu(editor);
		var nextPoint = new Point(point.x + 300, point.y);

		editor.selectEditorTool("stamps", "stamp0");
		editor.placeSelectedToolAt(point.x, point.y);
		editor.placeSelectedToolAt(nextPoint.x, nextPoint.y);
		assertEquals(2, editor.activeObjectLayer.placedObjects.length, "deleter setup places two stamps");
		editor.selectEditorTool("stamps", "delete");
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, point.x, point.y));
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, nextPoint.x, nextPoint.y));
		assertEquals(0, editor.activeObjectLayer.placedObjects.length, "object deleter continues deleting stamps while dragging");
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, nextPoint.x, nextPoint.y));

		editor.selectEditorTool("blocks", "brick");
		var blockPoint = pointOutsideMenu(editor);
		var nextBlockPoint = new Point(blockPoint.x + LevelEditor.segSize, blockPoint.y);
		editor.placeSelectedBlockAt(blockPoint.x, blockPoint.y);
		editor.placeSelectedBlockAt(nextBlockPoint.x, nextBlockPoint.y);
		assertNotNull(editor.blockLayer.getBlockAtStage(blockPoint.x, blockPoint.y), "deleter setup places first block");
		assertNotNull(editor.blockLayer.getBlockAtStage(nextBlockPoint.x, nextBlockPoint.y), "deleter setup places second block");
		editor.selectEditorTool("blocks", "delete");
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, blockPoint.x, blockPoint.y));
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true, false, nextBlockPoint.x, nextBlockPoint.y));
		assertEquals(null, editor.blockLayer.getBlockAtStage(blockPoint.x, blockPoint.y), "block deleter removes the mouse-down block");
		assertEquals(null, editor.blockLayer.getBlockAtStage(nextBlockPoint.x, nextBlockPoint.y), "block deleter continues deleting while dragging");
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, nextBlockPoint.x, nextBlockPoint.y));
		editor.remove();
	}

	private static function testModalPopupBlocksEditorInput():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("blocks", "brick");
		var point = pointOutsideMenu(editor);
		var popup = new pr2.lobby.dialogs.MessagePopup("Save failed");

		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, point.x, point.y));
		assertEquals(null, editor.blockLayer.getBlockAtStage(point.x, point.y), "modal popup prevents block placement underneath its cover");
		popup.remove();
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true, false, point.x, point.y));
		assertNotNull(editor.blockLayer.getBlockAtStage(point.x, point.y), "editor input resumes after the modal popup closes");
		editor.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true, false, point.x, point.y));
		editor.remove();
	}

	private static function testTextToolDropLifecycle():Void {
		var editor = new LevelEditor();
		editor.initialize();
		editor.selectEditorTool("stamps", "text");
		assertEquals("text", editor.toolCursor.current.toolId, "text tool creates authored cursor");
		var point = pointOutsideMenu(editor);
		var label = editor.placeSelectedTextAt(point.x, point.y);
		assertNotNull(label, "text tool drops a text object");
		var expected = editor.activeObjectLayer.globalToLocal(new Point(point.x - 5, point.y - 16));
		assertEquals(Std.int(expected.x), Std.int(label.x), "text tool applies Flash x drop offset");
		assertEquals(Std.int(expected.y), Std.int(label.y), "text tool applies Flash y drop offset");
		assertEquals(true, label.isEditing(), "text tool immediately starts editing dropped text");
		assertEquals("", editor.selectedToolId, "text tool clears selected tool after drop");
		assertEquals(null, editor.toolCursor.current, "text tool removes cursor after drop");
		assertEquals(false, label.displayFieldVisibleForTests(), "text display field is hidden while editing");
		assertEquals(500, label.editFieldMaxCharsForTests(), "text edit field preserves Flash max character limit");
		assertEquals(true, label.editFieldWidthForTests() >= 100, "text edit field preserves Flash minimum edit width");
		assertEquals(false, label.hasAuthoredEditButtonForTests(), "text edit button is removed while editing");
		assertEquals(true, label.hasColorPickerForTests(), "text object mounts the color picker control while editing");
		assertEquals(FontResolver.resolve("Verdana"), label.fontNameForTests(), "editor text uses the authored Verdana font");
		assertClose(18, label.fontSizeForTests(), "editor text uses the authored 18px font size");
		label.setEditingText("label");
		label.finishEditing();
		assertEquals(false, label.isEditing(), "text edit controls stop editing on finish");
		assertEquals(true, label.displayFieldVisibleForTests(), "text display field returns after editing");
		assertEquals(true, label.hasAuthoredEditButtonForTests(), "text object restores the authored edit button after editing");
		assertEquals(true, label.hasColorPickerForTests(), "text object keeps the color picker control after editing");
		editor.setZoom(0.5);
		editor.finishZoomGlide();
		assertClose(2, label.editButtonScaleXForTests(), "text edit button counter-scales editor zoom");
		assertClose(0.8, label.colorPickerScaleXForTests(), "text color picker uses Flash 0.4 control scale and counters editor zoom");
		assertClose(2, label.resizeHandleScaleXForTests(), "text draw-object resize handle counter-scales editor zoom");
		editor.remove();
	}

	private static function testTextObjectEditSemantics():Void {
		var editor = new LevelEditor();
		editor.initialize();
		var point = pointOutsideMenu(editor);
		EditorTextObject.lastColor = 0;

		var label = editor.activeObjectLayer.addText("seed", point.x, point.y, 0x123456, true);
		label.setEditingText("changed");
		label.finishEditing();
		assertEquals(-1, editor.activeObjectLayer.getActionString().indexOf(",y"),
			"text changes are not recorded until the text object is deselected");
		editor.activeObjectLayer.selectTextObjectForTests(-1);
		assertEquals(true, StringTools.endsWith(editor.activeObjectLayer.getActionString(), ",y0;changed;1193046"),
			"text changes record Flash y action on deselect");

		assertEquals("#3596", EditorTextObject.escapeText("#96"), "escapeText replaces # before encoded-looking text");
		assertEquals("#96", EditorTextObject.parseText("#3596"), "parseText replaces #35 last");
		assertEquals("#96#`&,;+-", EditorTextObject.parseText("#3596#35#96#38#44#59#43#45"),
			"parseText replacement order matches Flash");

		EditorTextObject.lastColor = 0x010203;
		var colorText = editor.activeObjectLayer.addText("color", point.x + 100, point.y, 0x111111);
		colorText.setColor(0x222222);
		assertEquals(0x010203, EditorTextObject.lastColor, "direct text color changes do not replace lastColor");
		colorText.chooseColorForTests(0x333333);
		assertEquals(0x333333, EditorTextObject.lastColor, "color picker commits update lastColor");

		var editingText = editor.activeObjectLayer.addText("keep", point.x + 200, point.y, 0x444444, true);
		editingText.handleDeleteKeyForTests(Keyboard.BACKSPACE);
		assertEquals(true, editor.activeObjectLayer.textObjects.indexOf(editingText) >= 0,
			"Backspace does not delete text objects while editing nonempty text");
		editingText.setEditingText("");
		editingText.handleDeleteKeyForTests(Keyboard.DELETE);
		assertEquals(-1, editor.activeObjectLayer.textObjects.indexOf(editingText),
			"Delete removes text objects while editing an empty field");

		var plainText = editor.activeObjectLayer.addText("gone", point.x + 300, point.y, 0x555555);
		plainText.handleDeleteKeyForTests(Keyboard.DELETE);
		assertEquals(-1, editor.activeObjectLayer.textObjects.indexOf(plainText),
			"Delete removes selected text objects when not editing");

		var blankText = editor.activeObjectLayer.addText("text", point.x + 400, point.y, 0x666666, true);
		blankText.setEditingText("   ");
		blankText.finishEditing();
		assertEquals(-1, editor.activeObjectLayer.textObjects.indexOf(blankText), "blank edited text deletes the text object");
		EditorTextObject.lastColor = 0;
		editor.remove();
	}

	private static function testStampDrawObjectActions():Void {
		var editor = new LevelEditor();
		editor.initialize();
		var point = pointOutsideMenu(editor);
		var stamp = editor.activeObjectLayer.addStamp(0, point.x, point.y);
		var originalX = stamp.x;
		var originalY = stamp.y;
		assertEquals("o0;" + originalX + ";" + originalY, editor.activeObjectLayer.getActionString(), "stamp placement records Flash add-object action");
		editor.activeObjectLayer.selectPlacedStampForTests(0);
		editor.setZoom(0.5);
		editor.finishZoomGlide();
		assertClose(2, editor.activeObjectLayer.placedStampResizeHandleScaleXForTests(0),
			"stamp draw-object resize handle counter-scales editor zoom");
		editor.setZoom(1);
		editor.finishZoomGlide();

		editor.activeObjectLayer.dragPlacedStampForTests(0, point.x, point.y, point.x + 30, point.y + 45);
		assertEquals(originalX + 30, editor.activeObjectLayer.placedObjects[0].x, "stamp drag rounds and stores moved x");
		assertEquals(originalY + 45, editor.activeObjectLayer.placedObjects[0].y, "stamp drag rounds and stores moved y");
		assertEquals("o0;" + originalX + ";" + originalY + ",m0;" + editor.activeObjectLayer.placedObjects[0].x + ";"
			+ editor.activeObjectLayer.placedObjects[0].y, editor.activeObjectLayer.getActionString(), "stamp drag records Flash move action");

		var moved = editor.activeObjectLayer.placedObjects[0];
		var resizeStart = editor.activeObjectLayer.localToGlobal(new Point(moved.x, moved.y));
		var resizeEnd = editor.activeObjectLayer.localToGlobal(new Point(moved.x + 285, moved.y + 129.5625));
		editor.activeObjectLayer.resizePlacedStampForTests(0, resizeStart.x, resizeStart.y, resizeEnd.x, resizeEnd.y);
		assertEquals(1.25, editor.activeObjectLayer.placedObjects[0].scaleX, "stamp resize rounds scale x");
		assertEquals(0.75, editor.activeObjectLayer.placedObjects[0].scaleY, "stamp resize rounds scale y");
		assertEquals(true, StringTools.endsWith(editor.activeObjectLayer.getActionString(), ",r0;1.25;0.75"),
			"stamp resize records Flash resize action");

		editor.selectEditorTool("stamps", "delete");
		var deletePoint = editor.activeObjectLayer.localToGlobal(new Point(moved.x + 10, moved.y + 10));
		assertEquals(true, editor.deleteSelectedObjectAt(deletePoint.x, deletePoint.y), "stamp delete removes resized draw object");
		assertEquals(0, editor.activeObjectLayer.placedObjects.length, "stamp delete removes model object");
		assertEquals(true, StringTools.endsWith(editor.activeObjectLayer.getActionString(), ",d0"), "stamp delete records Flash delete action");

		assertEquals(true, editor.activeObjectLayer.undo(), "stamp delete undo is available");
		assertEquals(1, editor.activeObjectLayer.placedObjects.length, "stamp delete undo rebuilds object");
		assertEquals(1.25, editor.activeObjectLayer.placedObjects[0].scaleX, "stamp delete undo restores scale x");
		assertEquals(0.75, editor.activeObjectLayer.placedObjects[0].scaleY, "stamp delete undo restores scale y");
		assertEquals(true, editor.activeObjectLayer.redo(), "stamp delete redo is available");
		assertEquals(0, editor.activeObjectLayer.placedObjects.length, "stamp delete redo removes object again");
		editor.remove();
	}

	private static function assertArrayEquals(expected:Array<Int>, actual:Array<Int>, message:String):Void {
		assertions++;
		if (expected.length != actual.length) {
			throw '$message: expected $expected, got $actual';
		}
		for (i in 0...expected.length) {
			if (expected[i] != actual[i]) {
				throw '$message: expected $expected, got $actual';
			}
		}
	}

	private static function drawActionCount(layer:EditorDrawableLayer):Int {
		var count = 0;
		for (entry in layer.saveArray) {
			if (StringTools.startsWith(entry, "d")) {
				count++;
			}
		}
		return count;
	}

	private static function pointOutsideMenu(editor:LevelEditor):Point {
		for (x in [40, 120, 240, 480, 720, 960]) {
			for (y in [40, 120, 240, 480, 720]) {
				if (!editor.isPointOverMenu(x, y)) {
					return new Point(x, y);
				}
			}
		}
		throw "expected a test point outside the editor menu";
	}

	/** Flash BlockGridLines.setPos (its width includes the 1-unit stroke). */
	private static function expectedGridPos(camera:Float, drawnSize:Float):Float {
		return camera % BlockGridLines.SEG_SIZE - Math.floor((drawnSize + 1) / 2 / BlockGridLines.SEG_SIZE) * BlockGridLines.SEG_SIZE;
	}

	private static function assertClose(expected:Float, actual:Float, message:String, tolerance:Float = 0.01):Void {
		assertions++;
		if (Math.isNaN(actual) || Math.abs(expected - actual) > tolerance) {
			throw '$message: expected $expected, got $actual';
		}
	}

	private static function assertEquals(expected:Dynamic, actual:Dynamic, message:String):Void {
		assertions++;
		if (expected != actual) {
			throw '$message: expected $expected, got $actual';
		}
	}

	private static function assertTrue(actual:Bool, message:String):Void {
		assertions++;
		if (!actual) {
			throw '$message: expected true';
		}
	}

	private static function assertNotNull(actual:Dynamic, message:String):Void {
		assertions++;
		if (actual == null) {
			throw '$message: expected non-null';
		}
	}
}
