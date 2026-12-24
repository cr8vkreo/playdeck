extends RefCounted
# Controllers and keyboard. Seat 0 has the first controller and the keyboard;
# with one controller and two people, the second one gets the keyboard.
const DEAD := 0.20
var people := 1
# Every controller there is, also one that only shows itself by a pressed button.
static var met := {}
static func all() -> Array:
	var l: Array = Array(Input.get_connected_joypads())
	for d: int in met: if not l.has(d): l.append(d)
	return l
static func meet(e: InputEvent) -> void: if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: met[e.device] = true
func device(seat: int) -> int:
	var l := all(); return l[seat] if seat < l.size() else -1
func keys(seat: int) -> bool:
	var n := all().size(); return seat == 0 if people <= 1 or n >= people or n == 0 else seat == n
static func clean(v: Vector2) -> Vector2:
	var n := v.length(); return Vector2.ZERO if n < DEAD else v / n * clampf(remap(n, DEAD, 0.94, 0.0, 1.0), 0.0, 1.0)
func read(seat: int) -> Dictionary:
	var o := {l = Vector2.ZERO, r = Vector2.ZERO, turbo = false, guard = false, shoot = false, pass_ = false, jump = false, pick = false, lights = false}; var d := device(seat)
	if d >= 0:
		o.l = clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))); o.r = clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)))
		o.turbo = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.35; o.guard = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.35
		o.pass_ = Input.is_joy_button_pressed(d, JOY_BUTTON_A); o.shoot = Input.is_joy_button_pressed(d, JOY_BUTTON_X); o.jump = Input.is_joy_button_pressed(d, JOY_BUTTON_Y); o.pick = Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER); o.lights = Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER)
	if keys(seat):
		var k := func (n): return Input.is_physical_key_pressed(n)
		var l := Vector2(float(k.call(KEY_D)) - float(k.call(KEY_A)), float(k.call(KEY_W)) - float(k.call(KEY_S))); if l != Vector2.ZERO: o.l = l.normalized()
		var r := Vector2(float(k.call(KEY_RIGHT)) - float(k.call(KEY_LEFT)), float(k.call(KEY_UP)) - float(k.call(KEY_DOWN))); if r != Vector2.ZERO: o.r = r.normalized()
		o.turbo = o.turbo or k.call(KEY_SHIFT); o.guard = o.guard or k.call(KEY_SPACE); o.shoot = o.shoot or k.call(KEY_J); o.pass_ = o.pass_ or k.call(KEY_K); o.jump = o.jump or k.call(KEY_L); o.pick = o.pick or k.call(KEY_U); o.lights = o.lights or k.call(KEY_I)
	return o
func rumble(seat: int, weak: float, strong: float, time: float):
	var d := device(seat)
	if d >= 0: Input.start_joy_vibration(d, weak, strong, time)
