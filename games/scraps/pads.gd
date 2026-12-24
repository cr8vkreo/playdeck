extends RefCounted
# Who holds what. A device is a controller (0 and up) or the keyboard: -1 all of it, -2 its left half, -3 its right half.
const DEAD := 0.24
var was := {}
func forget() -> void: was.clear()
static func bend(v: float) -> float: return 0.0 if absf(v) < DEAD else signf(v) * clampf(remap(absf(v), DEAD, 0.92, 0.0, 1.0), 0.0, 1.0)
static func k(n: int) -> bool: return Input.is_physical_key_pressed(n)
static func named(d: int) -> String: return "Controller %d" % (d + 1) if d >= 0 else ["Keyboard", "Keyboard left", "Keyboard right"][-1 - d]
static func help(d: int) -> String: return "" if d >= 0 else ["WASD or arrows, Space jumps, J grabs", "WASD, Space jumps, F grabs", "Arrows, Enter jumps, right Shift grabs"][-1 - d]
func raw(d: int) -> Dictionary:
	var x := 0.0; var y := 0.0; var jump := false; var act := false
	if d >= 0:
		x = bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_X)); y = -bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		x = clampf(x + float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)), -1.0, 1.0); y = clampf(y + float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)), -1.0, 1.0)
		jump = Input.is_joy_button_pressed(d, JOY_BUTTON_A) or Input.is_joy_button_pressed(d, JOY_BUTTON_B); act = Input.is_joy_button_pressed(d, JOY_BUTTON_X) or Input.is_joy_button_pressed(d, JOY_BUTTON_Y) or Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER)
	else:
		if d != -3: x += float(k(KEY_D)) - float(k(KEY_A)); y += float(k(KEY_W)) - float(k(KEY_S)); jump = k(KEY_SPACE); act = k(KEY_J) or k(KEY_F)
		if d != -2: x += float(k(KEY_RIGHT)) - float(k(KEY_LEFT)); y += float(k(KEY_UP)) - float(k(KEY_DOWN)); jump = jump or k(KEY_ENTER) or k(KEY_KP_ENTER); act = act or Input.is_key_pressed(KEY_SHIFT) and d == -1 or d == -3 and (k(KEY_CTRL) or k(KEY_SHIFT) or k(KEY_KP_0))
		x = clampf(x, -1.0, 1.0); y = clampf(y, -1.0, 1.0)
	return {x = x, y = y, jump = jump, act = act}
func read(d: int) -> Dictionary:
	var r := raw(d); var o: Dictionary = was.get(d, {jump = true, act = true}); r.jumped = r.jump and not o.jump; r.acted = r.act and not o.act; was[d] = r; return r
func rumble(d: int, a: float, b: float, t: float) -> void: if d >= 0: Input.start_joy_vibration(d, a, b, t)
