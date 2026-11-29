package pr2.levelEditor;

/**
	Port-only level editor debug toggles, behind the hidden "Super Secret
	Options" button (hold or press 9 + F + B in the editor). None of these exist
	in the Flash client and none of them change a saved level.
**/
class SuperSecretOptions {
	/**
		Shows where each block lands when rotated 90, 180 and -90 degrees about
		the level's 0,0. Flash's collision reads a turned player's course
		coordinates as level coordinates in places, so a player turned that way
		is also affected by these rotated copies.
	**/
	public static var rotationCollisionVisualizer(default, set):Bool = false;

	/** Lets the editor camera scroll past the level boundary that normally stops it. */
	public static var cameraBypassBoundary(default, set):Bool = false;

	/** Draws the level boundary the camera normally stops at, in `mapBoundaryColor`. */
	public static var showMapBoundary(default, set):Bool = false;

	public static var mapBoundaryColor(default, set):Int = 0xFF0000;

	/** Marks block sides a turned player can pass through (see PassableSides), in `passableSidesColor`. */
	public static var showPassableSides(default, set):Bool = false;

	public static var passableSidesColor(default, set):Int = 0x00FF66;

	/** Called whenever a toggle changes. */
	public static var onChange:Null<Void->Void>;

	private static function set_rotationCollisionVisualizer(value:Bool):Bool {
		if (rotationCollisionVisualizer == value) return value;
		rotationCollisionVisualizer = value;
		if (onChange != null) onChange();
		return value;
	}

	private static function set_cameraBypassBoundary(value:Bool):Bool {
		if (cameraBypassBoundary == value) return value;
		cameraBypassBoundary = value;
		if (onChange != null) onChange();
		return value;
	}

	private static function set_showMapBoundary(value:Bool):Bool {
		if (showMapBoundary == value) return value;
		showMapBoundary = value;
		if (onChange != null) onChange();
		return value;
	}

	private static function set_mapBoundaryColor(value:Int):Int {
		if (mapBoundaryColor == value) return value;
		mapBoundaryColor = value;
		if (onChange != null) onChange();
		return value;
	}

	private static function set_showPassableSides(value:Bool):Bool {
		if (showPassableSides == value) return value;
		showPassableSides = value;
		if (onChange != null) onChange();
		return value;
	}

	private static function set_passableSidesColor(value:Int):Int {
		if (passableSidesColor == value) return value;
		passableSidesColor = value;
		if (onChange != null) onChange();
		return value;
	}

	/** Back to the defaults (deterministic tests). */
	public static function resetForTests():Void {
		onChange = null;
		rotationCollisionVisualizer = false;
		cameraBypassBoundary = false;
		showMapBoundary = false;
		mapBoundaryColor = 0xFF0000;
		showPassableSides = false;
		passableSidesColor = 0x00FF66;
	}
}
