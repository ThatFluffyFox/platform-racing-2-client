package pr2.lobby.dialogs;

import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import pr2.lobby.account.AccountCharacter;
import pr2.lobby.account.Preset.Outfit;
import pr2.runtime.FontResolver;
import pr2.ui.FlashTextBox;
import pr2.ui.ShadowBgShape;

/**
	Port of Flash `dialogs.OutfitPopup` with its `OutfitPopupGraphic`: the OK/Cancel
	confirmation (ConfirmPopupGraphic, shifted left) beside a preview of the outfit
	and, when the outfit carries stats, its speed/acceleration/jumping. Only one is
	open at a time: a new one fades the previous out.
**/
class OutfitPopup extends Popup {
	public static var instance:Null<OutfitPopup>;

	// OutfitPopupGraphic placements.
	private static inline var MAIN_X:Float = -55.8;
	private static inline var MAIN_SCALE_X:Float = 1.0010986328125;
	private static inline var BG_SCALE_X:Float = 0.3865814208984375;
	private static inline var CHARACTER_BG_X:Float = 117.35;
	private static inline var CHARACTER_BG_Y:Float = -107.8;
	private static inline var CHARACTER_BG_SCALE_Y:Float = 0.78521728515625;
	private static inline var STATS_BG_X:Float = 222.5;
	private static inline var STATS_BG_Y:Float = 107.8;
	private static inline var STATS_BG_SCALE_Y:Float = -0.314056396484375;
	private static inline var CHARACTER_X:Float = 172;
	private static inline var CHARACTER_Y:Float = 7.5;
	/** frame1 moves the character and its panel down when there are no stats. */
	private static inline var NO_STATS_SHIFT:Float = 32.8;

	public var view(default, null):Null<ConfirmDialogView>;
	public var character(default, null):Null<AccountCharacter>;
	public var speedBox(default, null):TextField;
	public var accelBox(default, null):TextField;
	public var jumpnBox(default, null):TextField;
	private var art:Sprite;
	private var confirmFunction:Null<Void->Void>;

	public function new(confirmFunction:Void->Void, outfit:Outfit, message:String = "Are you sure?") {
		super();
		if (instance != null) {
			instance.startFadeOut();
		}
		instance = this;
		this.confirmFunction = confirmFunction;

		art = new Sprite();
		art.name = "m";
		addChild(art);

		var characterBg = new ShadowBgShape();
		characterBg.name = "characterBg";
		characterBg.x = CHARACTER_BG_X;
		characterBg.y = CHARACTER_BG_Y;
		characterBg.scaleX = BG_SCALE_X;
		characterBg.scaleY = CHARACTER_BG_SCALE_Y;
		art.addChild(characterBg);

		// Authored flipped (scale -0.387, -0.314 at 222.5, 107.8); the panel art is
		// symmetric, so the same rectangle is placed unflipped.
		var statsBg = new ShadowBgShape();
		statsBg.name = "statsBg";
		statsBg.scaleX = BG_SCALE_X;
		statsBg.scaleY = -STATS_BG_SCALE_Y;
		statsBg.x = STATS_BG_X - ShadowBgShape.NATURAL_WIDTH * BG_SCALE_X;
		statsBg.y = STATS_BG_Y + ShadowBgShape.NATURAL_HEIGHT * STATS_BG_SCALE_Y;
		art.addChild(statsBg);

		// Edit-text placements plus each field's own left bound (106.2 / 76.5 / 95.4).
		speedBox = statText("speedBox", "Speed: ", 17.15 + 106.2, 54.35);
		accelBox = statText("accelBox", "Acceleration: ", 46.85 + 76.5, 70.5);
		jumpnBox = statText("jumpnBox", "Jumping: ", 27.95 + 95.4, 86.65);

		view = new ConfirmDialogView(message);
		view.name = "main";
		view.x = MAIN_X;
		view.scaleX = MAIN_SCALE_X;
		view.onConfirm = clickOk;
		view.onCancel = startFadeOut;
		art.addChild(view);

		var hat = outfit.hat != null ? outfit.hat : (outfit.hats != null && outfit.hats.length > 0 ? outfit.hats[0] : 1);
		character = new AccountCharacter(hat, valueOr(outfit.head, 1), valueOr(outfit.body, 1), valueOr(outfit.feet, 1));
		character.name = "c";
		character.x = CHARACTER_X;
		character.y = CHARACTER_Y;
		art.addChild(character);
		// frame1: width += 50, height grown by the same amount scaled to the aspect ratio.
		var width = character.width;
		if (width > 0) {
			var ratio = character.height / width;
			var height = character.height;
			character.width = width + 50;
			character.height = height + 50 * ratio;
		}

		if (outfit.speed == null && outfit.acceleration == null && outfit.jumping == null) {
			speedBox.visible = accelBox.visible = jumpnBox.visible = statsBg.visible = false;
			character.y += NO_STATS_SHIFT;
			characterBg.y += NO_STATS_SHIFT;
		} else {
			speedBox.text += Std.string(valueOr(outfit.speed, 0));
			accelBox.text += Std.string(valueOr(outfit.acceleration, 0));
			jumpnBox.text += Std.string(valueOr(outfit.jumping, 0));
		}

		if (outfit.headColor != null) character.setHeadColors(outfit.headColor, valueOr(outfit.headColor2, -1));
		if (outfit.bodyColor != null) character.setBodyColors(outfit.bodyColor, valueOr(outfit.bodyColor2, -1));
		if (outfit.feetColor != null) character.setFeetColors(outfit.feetColor, valueOr(outfit.feetColor2, -1));
		if (hat > 1 && outfit.hatColor != null) character.setHatColors(outfit.hatColor, valueOr(outfit.hatColor2, -1));
	}

	private function statText(name:String, label:String, left:Float, y:Float):TextField {
		var field = new TextField();
		field.name = name;
		field.type = TextFieldType.DYNAMIC;
		field.selectable = false;
		field.mouseEnabled = false;
		field.multiline = false;
		field.wordWrap = false;
		var format = new TextFormat(FontResolver.resolve("Verdana"), 10, 0x000000);
		format.leading = 2;
		field.defaultTextFormat = format;
		// Authored edit-text bounds are 95 x 16.15 starting 2px above the placement,
		// including the 2px gutter.
		FlashTextBox.applyXflBox(field, left + 2, y, 91, 12.15);
		field.text = label;
		art.addChild(field);
		return field;
	}

	private function clickOk():Void {
		if (confirmFunction != null) confirmFunction();
		startFadeOut();
	}

	private static inline function valueOr(value:Null<Int>, fallback:Int):Int {
		return value == null ? fallback : value;
	}

	override public function remove():Void {
		if (instance == this) {
			instance = null;
		}
		confirmFunction = null;
		if (view != null) {
			view.dispose();
			view = null;
		}
		if (character != null) {
			character.remove();
			character = null;
		}
		super.remove();
	}
}
