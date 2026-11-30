package pr2.runtime;

import openfl.display.Sprite;
import openfl.events.Event;
import openfl.text.TextField;
import openfl.text.TextFormat;
import pr2.app.AppStage;

/**
	Port-only diagnostic (`/fps` in race chat): game ticks, stage frames and
	background-ticker frames per second, refreshed twice a second, plus the
	highest tick rate seen. For tracking down moments where the game runs fast.
**/
class RateMeter extends Sprite {
	static var instance:Null<RateMeter>;

	final text:TextField;
	var windowStart:Float = 0;
	var stageFrames:Int = 0;
	var startTicks:Int = 0;
	var startDriven:Int = 0;
	var maxTicks:Float = 0;

	public static function toggle():Bool {
		var stage = AppStage.stage;
		if (stage == null) return false;
		if (instance != null) {
			instance.removeEventListener(Event.ENTER_FRAME, instance.onFrame);
			if (instance.parent != null) instance.parent.removeChild(instance);
			instance = null;
			return false;
		}
		instance = new RateMeter();
		stage.addChild(instance);
		return true;
	}

	function new() {
		super();
		mouseEnabled = false;
		mouseChildren = false;
		text = new TextField();
		text.selectable = false;
		text.mouseEnabled = false;
		text.background = true;
		text.backgroundColor = 0x000000;
		text.textColor = 0xFFFFFF;
		text.defaultTextFormat = new TextFormat("_sans", 11, 0xFFFFFF);
		text.width = 250;
		text.height = 32;
		text.x = 150;
		text.y = 2;
		text.multiline = true;
		addChild(text);
		reset();
		addEventListener(Event.ENTER_FRAME, onFrame);
	}

	static function now():Float {
		#if js
		return js.Browser.window.performance.now();
		#else
		return haxe.Timer.stamp() * 1000;
		#end
	}

	function reset():Void {
		windowStart = now();
		stageFrames = 0;
		startTicks = FrameClock.current == null ? 0 : FrameClock.current.simulationFrameNumber;
		startDriven = BackgroundTicker.drivenFrames;
	}

	function onFrame(_:Event):Void {
		if (parent != null && parent.getChildIndex(this) != parent.numChildren - 1) parent.addChild(this);
		stageFrames++;
		var elapsed = now() - windowStart;
		if (elapsed < 500) return;
		var ticks = (FrameClock.current == null ? 0 : FrameClock.current.simulationFrameNumber) - startTicks;
		var tickRate = ticks * 1000 / elapsed;
		var frameRate = stageFrames * 1000 / elapsed;
		var drivenRate = (BackgroundTicker.drivenFrames - startDriven) * 1000 / elapsed;
		if (tickRate > maxTicks) maxTicks = tickRate;
		#if js
		var hidden = js.Browser.document.hidden ? " hidden" : "";
		#else
		var hidden = "";
		#end
		text.text = 'ticks/s ${Math.round(tickRate)} (max ${Math.round(maxTicks)})  frames/s ${Math.round(frameRate)}\n'
			+ 'background frames/s ${Math.round(drivenRate)}$hidden';
		reset();
	}
}
