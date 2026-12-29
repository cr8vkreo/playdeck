extends RefCounted
# Controller, keyboard and mouse as one set of wishes. Nothing sits on the stick clicks: they get pressed by accident.
const Signs := preload("res://signs.gd")
const DEAD := 0.15
const PAD := {MOVE = "the left stick", LOOK = "the right stick", LIGHT = "RB", HEAVY = "RT", GUARD = "LB", LOCK = "LT", ROLL = "B", HEAL = "X", SWAP = "Y", USE = "A"}
const KEYS := {MOVE = "W A S D", LOOK = "the mouse", LIGHT = "Left mouse button", HEAVY = "F", GUARD = "right mouse button", LOCK = "Q", ROLL = "Space", HEAL = "R", SWAP = "Tab", USE = "E"}
# Every controller there is, also one that only shows itself by a pressed button.
static var met := {}
static func all() -> Array:
	var l: Array = Array(Input.get_connected_joypads())
	for d: int in met: if not l.has(d): l.append(d)
	return l
static func meet(e: InputEvent) -> void: if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: met[e.device] = true
var mouse := Vector2.ZERO
var by_pad := false
var was := {}
var roll_t := 0.0
var near := false                  # somebody means harm: a roll cannot wait for the thumb to come up
var rolled := false                # this press has had its roll
var flick := 0.0
const FLING := 260.0                 # so far the mouse has to be thrown for the next foe
var flung := 0.0
var flung_t := 0.0
var hands := Callable()             # somebody else at the controls: checks and the film
func words(t: String) -> String:
	var k := PAD if by_pad else KEYS
	for w: String in k: t = t.replace("[" + w + "]", Signs.say(k[w]) if by_pad else k[w])
	return t[0].to_upper() + t.substr(1)
static func clean(v: Vector2) -> Vector2:
	var n := v.length()
	return Vector2.ZERO if n < DEAD else v / n * clampf(remap(n, DEAD, 0.95, 0.0, 1.0), 0.0, 1.0)
func read(dt: float) -> Dictionary:
	if hands.is_valid(): return hands.call(dt)
	var k := func (n: Key) -> bool: return Input.is_physical_key_pressed(n)
	var b := func (n: MouseButton) -> bool: return Input.is_mouse_button_pressed(n) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var h := {light = b.call(MOUSE_BUTTON_LEFT) or k.call(KEY_J), heavy = k.call(KEY_F) or k.call(KEY_K) or b.call(MOUSE_BUTTON_XBUTTON1), guard = b.call(MOUSE_BUTTON_RIGHT) or k.call(KEY_L), lock = k.call(KEY_Q) or b.call(MOUSE_BUTTON_MIDDLE), roll = k.call(KEY_SPACE), heal = k.call(KEY_R), swap = k.call(KEY_TAB) or k.call(KEY_1), use = k.call(KEY_E) or k.call(KEY_ENTER)}
	var run: bool = k.call(KEY_SHIFT)
	var o := {move = Vector2(float(k.call(KEY_D)) - float(k.call(KEY_A)), float(k.call(KEY_W)) - float(k.call(KEY_S))).limit_length(1.0), look = Vector2.ZERO, turn = 0.0}
	var arrows := Vector2(float(k.call(KEY_RIGHT)) - float(k.call(KEY_LEFT)), float(k.call(KEY_UP)) - float(k.call(KEY_DOWN)))
	if o.move != Vector2.ZERO or mouse != Vector2.ZERO or h.light: by_pad = false
	var pad_roll := false
	for d: int in all():
		var l := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)))
		var r := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)))
		if l != Vector2.ZERO: o.move = l
		if r != Vector2.ZERO: o.look = r
		var on := func (n: JoyButton) -> bool: return Input.is_joy_button_pressed(d, n)
		var g := {light = on.call(JOY_BUTTON_RIGHT_SHOULDER), heavy = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.35, guard = on.call(JOY_BUTTON_LEFT_SHOULDER), lock = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.35, heal = on.call(JOY_BUTTON_X), swap = on.call(JOY_BUTTON_Y) or on.call(JOY_BUTTON_DPAD_RIGHT), use = on.call(JOY_BUTTON_A)}
		pad_roll = pad_roll or on.call(JOY_BUTTON_B)
		for q: String in g:
			if g[q]:
				h[q] = true
				by_pad = true
		if l != Vector2.ZERO or r != Vector2.ZERO or pad_roll: by_pad = true
	o.look += arrows
	# On a controller one button rolls and runs. In peace a tap rolls and holding runs. With a foe about it rolls the moment
	# it goes down, and whoever keeps holding comes out of the roll running.
	var tapped := false
	if pad_roll:
		if roll_t <= 0.0:
			rolled = near
			tapped = near
		roll_t += maxf(dt, 0.0001)
	else:
		if roll_t > 0.0 and roll_t < 0.24 and not rolled: tapped = true
		roll_t = 0.0
	o.run = run or roll_t >= 0.24
	for q: String in ["light", "heavy", "lock", "heal", "swap", "use", "roll"]: o[q] = h[q] and not was.get(q, false)
	o.roll = o.roll or tapped
	o.guard = h.guard
	o.heavy_down = h.heavy
	o.mouse = mouse
	flung_t -= dt
	flung = move_toward(flung * exp(-12.0 * dt) + mouse.x, 0.0, dt * 60.0)
	mouse = Vector2.ZERO
	var side := signf(o.look.x) if absf(o.look.x) > 0.65 else 0.0
	if side != 0.0 and flick == 0.0: o.turn = side
	if absf(flung) > FLING and flung_t <= 0.0:          # a hard throw of the mouse, once
		o.turn = signf(flung)
		flung_t = 0.45
		flung = 0.0
	flick = side if absf(o.look.x) > 0.35 else 0.0
	was = h
	return o
func forget() -> void:
	was = {light = true, heavy = true, lock = true, heal = true, swap = true, use = true, roll = true}
	mouse = Vector2.ZERO
	roll_t = 0.0001                       # a button still down from the menu is not a roll
	rolled = true
