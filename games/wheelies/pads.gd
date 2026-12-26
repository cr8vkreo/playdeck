extends RefCounted
# Who holds what. A device is a controller (0 and up) or the keyboard: -1 all of it, -2 its left half, -3 its right half.
const DEAD := 0.12
var was := {}
var easy := {}                  # device -> the gas stays down by itself
func forget() -> void: was.clear()
static func bend(v: float) -> float: return 0.0 if absf(v) < DEAD else signf(v) * pow(clampf(remap(absf(v), DEAD, 0.94, 0.0, 1.0), 0.0, 1.0), 1.25)
# A trigger: half pressed is half the gas, and the last bit counts as all of it.
static func pull(v: float) -> float: return clampf(remap(v, 0.10, 0.80, 0.0, 1.0), 0.0, 1.0)
static func k(n: int) -> bool: return Input.is_physical_key_pressed(n)
static func on(d: int, b: int) -> bool: return Input.is_joy_button_pressed(d, b)
static func named(d: int) -> String: return "Controller %d" % (d + 1) if d >= 0 else ["Keyboard", "Keyboard left", "Keyboard right"][-1 - d]
# Every controller there is, also one that only shows itself by a pressed button.
static var met := {}
static func all() -> Array:
	var l: Array = Array(Input.get_connected_joypads())
	for d: int in met: if not l.has(d): l.append(d)
	return l
static func meet(e: InputEvent) -> void: if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: met[e.device] = true
# What seat i answers to. The first person also gets every controller and keyboard that nobody else has taken.
static func hands(i: int, seats: Array) -> Array:
	var l: Array = [seats[i].dev]
	if i > 0: return l
	var taken: Array = seats.map(func (s: Dictionary) -> int: return s.dev)
	for d: int in all(): if not taken.has(d): l.append(d)
	if not taken.any(func (d: int) -> bool: return d in [-1, -2, -3]): l.append(-1)
	return l
func raw(d: int) -> Dictionary:
	var o := {steer = 0.0, up = 0.0, gas = 0.0, brake = 0.0, hop = false, use = false, look = false}
	if d >= 0:
		o.steer = clampf(bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_X)) + float(on(d, JOY_BUTTON_DPAD_RIGHT)) - float(on(d, JOY_BUTTON_DPAD_LEFT)), -1.0, 1.0)
		o.up = clampf(-bend(Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)) + float(on(d, JOY_BUTTON_DPAD_UP)) - float(on(d, JOY_BUTTON_DPAD_DOWN)), -1.0, 1.0)
		o.gas = 1.0 if on(d, JOY_BUTTON_A) else pull(Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT))
		o.brake = 1.0 if on(d, JOY_BUTTON_B) else pull(Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT))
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
func read_seat(i: int, seats: Array, auto := false) -> Dictionary:
	var r := {steer = 0.0, up = 0.0, gas = 0.0, brake = 0.0, hop = false, use = false, look = false}
	for d: int in hands(i, seats):
		var q := raw(d)
		for a: String in ["steer", "up"]: if absf(q[a]) > absf(r[a]): r[a] = q[a]
		for a: String in ["gas", "brake"]: r[a] = maxf(r[a], q[a])
		for a: String in ["hop", "use", "look"]: r[a] = r[a] or q[a]
	return since(seats[i].dev, r, auto)
func read(d: int, auto := false) -> Dictionary: return since(d, raw(d), auto)
func since(d: int, r: Dictionary, auto: bool) -> Dictionary:
	var o: Dictionary = was.get(d, {hop = true, use = true})
	r.hopped = r.hop and not o.hop
	r.used = r.use and not o.use
	was[d] = {hop = r.hop, use = r.use}
	r.behind = r.up < -0.5 or r.look
	if auto and r.brake <= 0.0: r.gas = 1.0
	return {steer = r.steer, gas = r.gas, brake = r.brake, hop = r.hop, hopped = r.hopped, use = r.used, behind = r.behind, look = r.look}
func rumble(d: int, a: float, b: float, t: float) -> void: if d >= 0: Input.start_joy_vibration(d, a, b, t)
