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

	/** Called whenever a toggle changes. */
	public static var onChange:Null<Void->Void>;

	private static function set_rotationCollisionVisualizer(value:Bool):Bool {
		if (rotationCollisionVisualizer == value) return value;
		rotationCollisionVisualizer = value;
		if (onChange != null) onChange();
		return value;
	}

	/** Back to the defaults (deterministic tests). */
	public static function resetForTests():Void {
		rotationCollisionVisualizer = false;
		onChange = null;
	}
}
