extends RefCounted
# Who holds what. A device is a controller (0 and up) or the keyboard: -1 all of it, -2 its left half, -3 its right half.
const DEAD := 0.16
var was := {}
var easy := {}                  # device -> the gas stays down by itself
func forget() -> void: was.clear()
static func bend(v: float) -> float: return 0.0 if absf(v) < DEAD else signf(v) * pow(clampf(remap(absf(v), DEAD, 0.94, 0.0, 1.0), 0.0, 1.0), 1.25)
static func k(n: int) -> bool: return Input.is_physical_key_pressed(n)
static func on(d: int, b: int) -> bool: return Input.is_joy_button_pressed(d, b)
static func named(d: int) -> String: return "Controller %d" % (d + 1) if d >= 0 else ["Keyboard", "Keyboard left", "Keyboard right"][-1 - d]
func raw(d: int) -> Dictionary:
	var o := {steer = 0.0, up = 0.0, gas = 0.0, brake = 0.0, hop = false, use = false, look = false}
	if d >= 0:
		o.steer = clampf(bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_X)) + float(on(d, JOY_BUTTON_DPAD_RIGHT)) - float(on(d, JOY_BUTTON_DPAD_LEFT)), -1.0, 1.0)
		o.up = clampf(-bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)) + float(on(d, JOY_BUTTON_DPAD_UP)) - float(on(d, JOY_BUTTON_DPAD_DOWN)), -1.0, 1.0)
		o.gas = 1.0 if on(d, JOY_BUTTON_A) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.25 else 0.0
		o.brake = 1.0 if on(d, JOY_BUTTON_B) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.25 else 0.0
		o.hop = on(d, JOY_BUTTON_RIGHT_SHOULDER)
		o.use = on(d, JOY_BUTTON_LEFT_SHOULDER) or on(d, JOY_BUTTON_X)
		o.look = on(d, JOY_BUTTON_Y)
	else:
		if d != -3:
			o.steer += float(k(KEY_D)) - float(k(KEY_A))
			o.up += float(k(KEY_W)) - float(k(KEY_S))
			o.hop = k(KEY_SPACE)
			o.use = k(KEY_F) or k(KEY_J)
			o.look = k(KEY_Q)
		if d != -2:
			o.steer += float(k(KEY_RIGHT)) - float(k(KEY_LEFT))
			o.up += float(k(KEY_UP)) - float(k(KEY_DOWN))
			o.hop = o.hop or k(KEY_ENTER) or k(KEY_KP_ENTER)
			o.use = o.use or k(KEY_CTRL) or k(KEY_SHIFT) or k(KEY_KP_0)
		o.steer = clampf(o.steer, -1.0, 1.0)
		o.gas = 1.0 if o.up > 0.0 else 0.0
		o.brake = 1.0 if o.up < 0.0 else 0.0
	return o
# What a driver needs, with what was just pressed.
func read(d: int, auto := false) -> Dictionary:
	var r := raw(d)
	var o: Dictionary = was.get(d, {hop = true, use = true})
	r.hopped = r.hop and not o.hop
	r.used = r.use and not o.use
	was[d] = {hop = r.hop, use = r.use}
	r.behind = r.up < -0.5 or r.look
	if auto and r.brake <= 0.0: r.gas = 1.0
	return {steer = r.steer, gas = r.gas, brake = r.brake, hop = r.hop, hopped = r.hopped, use = r.used, behind = r.behind, look = r.look}
func rumble(d: int, a: float, b: float, t: float) -> void: if d >= 0: Input.start_joy_vibration(d, a, b, t)
