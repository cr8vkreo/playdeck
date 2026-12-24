extends RefCounted
# The wheel, the pedals and the buttons. Any controller, or the keyboard, or both at once.
const DEAD := 0.16
var was := {}; var tapped := -9.0; var hot := false; var gas_for := 0.0; var clock := 0.0
func forget() -> void: was = {event = true, look = true, nitro = true, view = true}; hot = false; gas_for = 0.0
static func bend(v: float) -> float: var a := absf(v); return 0.0 if a < DEAD else signf(v) * pow(clampf((a - DEAD) / (0.95 - DEAD), 0.0, 1.0), 1.25)
static func k(n: int) -> bool: return Input.is_physical_key_pressed(n)
# For the pages: which way somebody pushes.
func raw(d: int) -> Vector2:
	if d < 0: return Vector2(float(k(KEY_D) or k(KEY_RIGHT)) - float(k(KEY_A) or k(KEY_LEFT)), float(k(KEY_S) or k(KEY_DOWN)) - float(k(KEY_W) or k(KEY_UP)))
	return Vector2(bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_X)) + float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)), bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)) + float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)))
func drive(dt: float, auto_gas: bool) -> Dictionary:
	clock += dt; var x := raw(-1).x; var gas := float(k(KEY_W) or k(KEY_UP)); var brake := k(KEY_S) or k(KEY_DOWN) or k(KEY_SPACE); var nitro := Input.is_key_pressed(KEY_SHIFT) or k(KEY_N); var event := k(KEY_E) or k(KEY_ENTER); var look := k(KEY_Q); var view := k(KEY_C)
	for d: int in Input.get_connected_joypads():
		x += raw(d).x; gas = maxf(gas, clampf((Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) - 0.06) / 0.8, 0.0, 1.0)); brake = brake or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.22 or Input.is_joy_button_pressed(d, JOY_BUTTON_B); nitro = nitro or Input.is_joy_button_pressed(d, JOY_BUTTON_A) or Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER); event = event or Input.is_joy_button_pressed(d, JOY_BUTTON_X); look = look or Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER); view = view or Input.is_joy_button_pressed(d, JOY_BUTTON_Y)
	if auto_gas and not (brake and absf(x) < 0.2): gas = 1.0
	if nitro and not was.get("nitro", false): hot = clock - tapped < 0.35; tapped = clock
	gas_for = gas_for + dt if gas > 0.4 else 0.0
	var o := {x = clampf(x, -1.0, 1.0), gas = gas, brake = brake, boost = 0 if not nitro else (2 if hot else 1), rev = gas_for, event = event and not was.get("event", false), view = view and not was.get("view", false), look = look}; was = {event = event, look = look, nitro = nitro, view = view}; return o
func rumble(a: float, b: float, t: float) -> void: for d: int in Input.get_connected_joypads(): Input.start_joy_vibration(d, a, b, t)
