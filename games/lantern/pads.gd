extends RefCounted
# Controller, keyboard and mouse as one set of wishes. Nothing sits on the stick clicks: they get pressed by accident.
const Signs := preload("res://signs.gd")
const DEAD := 0.15
const PAD := {MOVE = "Left stick", LOOK = "Right stick", STRIKE = "Right stick", LIGHT = "X", HEAVY = "Y", GUARD = "LB", DODGE = "A", TAKE = "B", FOCUS = "RB", LOCK = "LT", USE = "RT"}
const KEYS := {MOVE = "W A S D", LOOK = "Mouse", STRIKE = "Arrow keys", LIGHT = "Left mouse", HEAVY = "F", GUARD = "Right mouse", DODGE = "Space", TAKE = "C", FOCUS = "R", LOCK = "Q", USE = "E"}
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
var hands := Callable()             # somebody else at the controls: checks and the film
func key(w: String) -> String: return Signs.say(PAD[w]) if by_pad else KEYS[w]
static func clean(v: Vector2) -> Vector2:
	var n := v.length()
	return Vector2.ZERO if n < DEAD else v / n * clampf(remap(n, DEAD, 0.95, 0.0, 1.0), 0.0, 1.0)
func read(dt: float) -> Dictionary:
	if hands.is_valid(): return hands.call(dt)
	var k := func (n: Key) -> bool: return Input.is_physical_key_pressed(n)
	var b := func (n: MouseButton) -> bool: return Input.is_mouse_button_pressed(n) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var h := {light = b.call(MOUSE_BUTTON_LEFT) or k.call(KEY_J), heavy = k.call(KEY_F) or k.call(KEY_K) or b.call(MOUSE_BUTTON_XBUTTON1), guard = b.call(MOUSE_BUTTON_RIGHT) or k.call(KEY_L), dodge = k.call(KEY_SPACE), take = k.call(KEY_C) or k.call(KEY_I), focus = k.call(KEY_R) or b.call(MOUSE_BUTTON_XBUTTON2), lock = k.call(KEY_Q) or b.call(MOUSE_BUTTON_MIDDLE), use = k.call(KEY_E)}
	var o := {move = Vector2(float(k.call(KEY_D)) - float(k.call(KEY_A)), float(k.call(KEY_W)) - float(k.call(KEY_S))).limit_length(1.0), look = Vector2.ZERO, run = k.call(KEY_SHIFT)}
	var arrows := Vector2(float(k.call(KEY_RIGHT)) - float(k.call(KEY_LEFT)), float(k.call(KEY_UP)) - float(k.call(KEY_DOWN)))
	if o.move != Vector2.ZERO or mouse != Vector2.ZERO or h.light: by_pad = false
	for d: int in all():
		var l := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)))
		var r := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)))
		if l != Vector2.ZERO: o.move = l
		if r != Vector2.ZERO: o.look = r
		if l != Vector2.ZERO or r != Vector2.ZERO: by_pad = true
		var on := func (n: JoyButton) -> bool: return Input.is_joy_button_pressed(d, n)
		var g := {light = on.call(JOY_BUTTON_X), heavy = on.call(JOY_BUTTON_Y), dodge = on.call(JOY_BUTTON_A), take = on.call(JOY_BUTTON_B), guard = on.call(JOY_BUTTON_LEFT_SHOULDER), focus = on.call(JOY_BUTTON_RIGHT_SHOULDER), lock = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.35, use = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.35}
		for q: String in g:
			if g[q]:
				h[q] = true
				by_pad = true
	o.look += arrows
	for q: String in ["light", "heavy", "dodge", "take", "focus", "lock", "use"]: o[q] = h[q] and not was.get(q, false)
	o.guard = h.guard and not was.get("guard_old", false)
	if not h.guard: h.erase("guard_old")
	elif was.get("guard_old", false): h.guard_old = true
	o.mouse = mouse
	mouse = Vector2.ZERO
	was = h
	return o
# What is still held down from a menu does nothing until it is let go.
func forget() -> void:
	was = {light = true, heavy = true, dodge = true, take = true, focus = true, lock = true, use = true, guard_old = true}
	mouse = Vector2.ZERO
