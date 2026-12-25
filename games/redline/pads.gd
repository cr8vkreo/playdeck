extends RefCounted
# The wheel, the pedals and the buttons. Any controller, or the keyboard, or both at once.
const DEAD := 0.16
# Every controller there is, also one that only shows itself by a pressed button.
static var met := {}
static func all() -> Array:
	var l: Array = Array(Input.get_connected_joypads()); for d: int in met: if not l.has(d): l.append(d)
	return l
static func meet(e: InputEvent) -> void: if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: met[e.device] = true
var was := {}; var tapped := -9.0; var hot := false; var gas_for := 0.0; var held_back := 0.0; var clock := 0.0
func forget() -> void: was = {call = true, look = true, nitro = true, view = true, more = true, less = true}; hot = false; gas_for = 0.0; held_back = 0.0
static func bend(v: float) -> float: var a := absf(v); return 0.0 if a < DEAD else signf(v) * pow(clampf((a - DEAD) / (0.95 - DEAD), 0.0, 1.0), 1.25)
static func k(n: int) -> bool: return Input.is_physical_key_pressed(n)
# For the pages: which way somebody pushes.
func raw(d: int) -> Vector2:
	if d < 0: return Vector2(float(k(KEY_D) or k(KEY_RIGHT)) - float(k(KEY_A) or k(KEY_LEFT)), float(k(KEY_S) or k(KEY_DOWN)) - float(k(KEY_W) or k(KEY_UP)))
	return Vector2(bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_X)) + float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)), bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)) + float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)))
func drive(dt: float, auto_gas: bool, manual := false, nitro_ := true) -> Dictionary:
	clock += dt; var x := raw(-1).x; var gas := float(k(KEY_W) or k(KEY_UP)); var stop := float(k(KEY_S) or k(KEY_DOWN)); var hand := k(KEY_SPACE); var nitro := Input.is_key_pressed(KEY_SHIFT) or k(KEY_N); var look := k(KEY_Q); var view := k(KEY_C); var again := k(KEY_R); var call := k(KEY_E); var more := k(KEY_X); var less := k(KEY_Z)
	for d: int in all():
		x += raw(d).x; gas = maxf(gas, clampf((Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) - 0.06) / 0.84, 0.0, 1.0)); stop = maxf(stop, clampf((Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) - 0.06) / 0.84, 0.0, 1.0)); hand = hand or Input.is_joy_button_pressed(d, JOY_BUTTON_B) or Input.is_joy_button_pressed(d, JOY_BUTTON_X); var r1 := Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER); var l1 := Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER)
		call = call or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)
		if manual: more = more or r1; less = less or l1
		else: nitro = nitro or r1; look = look or l1
		look = look or Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y) > 0.6; nitro = nitro or Input.is_joy_button_pressed(d, JOY_BUTTON_A); view = view or Input.is_joy_button_pressed(d, JOY_BUTTON_Y); again = again or Input.is_joy_button_pressed(d, JOY_BUTTON_BACK)
	if auto_gas and stop < 0.2: gas = 1.0
	if not nitro_: nitro = false
	if nitro and not was.get("nitro", false): hot = clock - tapped < 0.35; tapped = clock
	gas_for = gas_for + dt if gas > 0.4 else 0.0; held_back = held_back + dt if again else 0.0
	var o := {x = clampf(x, -1.0, 1.0), gas = gas, stop = stop, hand = hand, brake = stop > 0.04 or hand, boost = 0 if not nitro else (2 if hot else 1), rev = gas_for, view = view and not was.get("view", false), look = look, call = call and not was.get("call", false), shift = int(more and not was.get("more", false)) - int(less and not was.get("less", false)), again = held_back > 0.35 and held_back - dt <= 0.35}; was = {call = call, look = look, nitro = nitro, view = view, more = more, less = less}; return o
func rumble(a: float, b: float, t: float) -> void: for d: int in all(): Input.start_joy_vibration(d, a, b, t)
