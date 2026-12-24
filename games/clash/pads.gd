extends RefCounted
# From controllers and the keyboard to what fighter.gd reads. Seat 0 has the
# first controller and the keyboard, seat 1 the second controller, and so on.
# With one controller and two people, the second one gets the keyboard.
const F = preload("fighter.gd")
const DEAD := 0.22
var people := 1              # how many seats are played by hand

# Every controller there is, also one that only shows itself by a pressed button.
static var met := {}
static func all() -> Array:
	var l: Array = Array(Input.get_connected_joypads())
	for d in met: if not l.has(d): l.append(d)
	return l
static func meet(e: InputEvent):
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: met[e.device] = true

func device(seat: int) -> int:
	var l := all()
	return l[seat] if seat < l.size() else -1

func keys(seat: int) -> bool:
	var n := all().size()
	return seat == 0 if people <= 1 or n >= people or n == 0 else seat == n

func read(seat: int) -> Dictionary:
	var out := {stick = Vector2.ZERO, c = Vector2.ZERO, held = 0, hard = 1.0}
	var d := device(seat)
	if d >= 0:
		out.stick = clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)))
		out.c = clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)))
		var b := func (n): return Input.is_joy_button_pressed(d, n)
		if b.call(JOY_BUTTON_A): out.held |= F.A
		if b.call(JOY_BUTTON_B): out.held |= F.B
		if b.call(JOY_BUTTON_X) or b.call(JOY_BUTTON_Y): out.held |= F.JUMP
		if b.call(JOY_BUTTON_RIGHT_SHOULDER): out.held |= F.Z
		if b.call(JOY_BUTTON_DPAD_UP) or b.call(JOY_BUTTON_DPAD_DOWN): out.held |= F.TAUNTS
		var pull := maxf(Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT), Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT))
		if b.call(JOY_BUTTON_LEFT_SHOULDER): out.held |= F.GUARD
		elif pull > 0.3:
			out.held |= F.GUARD
			out.hard = clampf(remap(pull, 0.3, 0.9, 0.35, 1.0), 0.35, 1.0)
	if keys(seat): keyboard(out)
	return out

static func clean(v: Vector2) -> Vector2:
	# Straight lines are easy to find, and the edge is always reached.
	if v.length() < DEAD: return Vector2.ZERO
	var x := signf(v.x) * clampf(remap(absf(v.x), DEAD, 0.95, 0.0, 1.0), 0.0, 1.0)
	var y := signf(v.y) * clampf(remap(absf(v.y), DEAD, 0.95, 0.0, 1.0), 0.0, 1.0)
	return Vector2(x, y)

func keyboard(out: Dictionary):
	var k := func (n): return Input.is_physical_key_pressed(n)
	var s := Vector2(float(k.call(KEY_D)) - float(k.call(KEY_A)), float(k.call(KEY_W)) - float(k.call(KEY_S)))
	if s != Vector2.ZERO: out.stick = s * (0.5 if k.call(KEY_SHIFT) else 1.0)
	var c := Vector2(float(k.call(KEY_RIGHT)) - float(k.call(KEY_LEFT)), float(k.call(KEY_UP)) - float(k.call(KEY_DOWN)))
	if c != Vector2.ZERO: out.c = c
	if k.call(KEY_J): out.held |= F.A
	if k.call(KEY_K): out.held |= F.B
	if k.call(KEY_SPACE) or k.call(KEY_I): out.held |= F.JUMP
	if k.call(KEY_L): out.held |= F.GUARD; out.hard = 1.0
	if k.call(KEY_U): out.held |= F.Z
	if k.call(KEY_T): out.held |= F.TAUNTS

func rumble(seat: int, weak: float, strong: float, time: float):
	var d := device(seat)
	if d >= 0: Input.start_joy_vibration(d, weak, strong, time)
