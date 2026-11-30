package pr2.runtime;

/**
	Converts a Flash `BlurFilter` amount into the OpenFL amount that blurs as far.

	Flash blurs with `quality` passes of a box filter `blur` pixels wide. OpenFL's
	GPU BlurFilter instead runs `round(blur * quality / 4) + 1` passes of a 7-tap
	Gaussian whose radius halves every two passes, which spreads about 2.4 times
	as far for the same number (a super-jump charge's 25px blur smeared the
	character to ~3.5 times its width instead of ~2 times). Both blurs are
	compared by their spread (variance); the OpenFL amount with the same
	variance is found by bisection.
**/
class BlurSpread {
	// OpenFL BlurShader taps (offsets as a fraction of the radius, weights).
	static final TAP_OFFSETS:Array<Float> = [0.5, 0.75, 1.0];
	static final TAP_WEIGHTS:Array<Float> = [0.24197, 0.05399, 0.00443];

	/** OpenFL's blurX/blurY for a Flash blur of `flashBlur` at `quality`. */
	public static function openflAmount(flashBlur:Float, quality:Int):Float {
		if (flashBlur <= 0) return 0;
		var passes = quality > 0 ? quality : 1;
		var target = flashVariance(flashBlur, passes);
		var lo = 0.0, hi = flashBlur;
		while (openflVariance(hi, passes) < target) hi *= 2;
		for (_ in 0...40) {
			var mid = (lo + hi) / 2;
			if (openflVariance(mid, passes) < target) lo = mid; else hi = mid;
		}
		return (lo + hi) / 2;
	}

	/** `passes` box blurs `width` pixels wide. */
	public static function flashVariance(width:Float, passes:Int):Float {
		return passes * Math.max(0, width * width - 1) / 12;
	}

	/** OpenFL BlurFilter's horizontal passes for `amount` at `quality`. */
	public static function openflVariance(amount:Float, quality:Int):Float {
		if (amount <= 0) return 0;
		var tapVariance = 0.0;
		for (i in 0...TAP_OFFSETS.length) tapVariance += 2 * TAP_WEIGHTS[i] * TAP_OFFSETS[i] * TAP_OFFSETS[i];
		var passCount = Math.round(amount * (quality / 4)) + 1;
		var total = 0.0;
		for (pass in 0...passCount) {
			var radius = amount * Math.pow(0.5, pass >> 1);
			total += tapVariance * radius * radius;
		}
		return total;
	}
}
