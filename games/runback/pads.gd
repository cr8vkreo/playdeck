extends RefCounted
# Controller, keyboard and mouse as one set of wishes. Nothing sits on the stick clicks: they get pressed by accident.
const Signs := preload("res://signs.gd")
const DEAD := 0.15
const PAD := {MOVE = "Left stick", LOOK = "Right stick", USE = "A", RUN = "RB", SNEAK = "B", DANCE = "X", BACK = "Y", SPOOL = "RT"}
const KEYS := {MOVE = "W A S D", LOOK = "Mouse", USE = "E", RUN = "Shift", SNEAK = "C", DANCE = "F", BACK = "R", SPOOL = "Tab"}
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
	var click: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var h := {use = k.call(KEY_E) or k.call(KEY_SPACE) or click, sneak = k.call(KEY_C) or k.call(KEY_CTRL), dance = k.call(KEY_F), back = k.call(KEY_R), run = k.call(KEY_SHIFT), spool = k.call(KEY_TAB)}
	var arrows := Vector2(float(k.call(KEY_RIGHT)) - float(k.call(KEY_LEFT)), float(k.call(KEY_UP)) - float(k.call(KEY_DOWN)))
	var o := {move = Vector2(float(k.call(KEY_D)) - float(k.call(KEY_A)), float(k.call(KEY_W)) - float(k.call(KEY_S))).limit_length(1.0), look = arrows}
	if o.move != Vector2.ZERO or mouse != Vector2.ZERO or h.use: by_pad = false
	for d: int in all():
		var l := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)))
		var r := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)))
		if l != Vector2.ZERO: o.move = l
		if r != Vector2.ZERO: o.look = r
		if l != Vector2.ZERO or r != Vector2.ZERO: by_pad = true
		var on := func (n: JoyButton) -> bool: return Input.is_joy_button_pressed(d, n)
		var g := {use = on.call(JOY_BUTTON_A), sneak = on.call(JOY_BUTTON_B), dance = on.call(JOY_BUTTON_X), back = on.call(JOY_BUTTON_Y), run = on.call(JOY_BUTTON_RIGHT_SHOULDER) or on.call(JOY_BUTTON_LEFT_SHOULDER) or Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.4, spool = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.4}
		for q: String in g:
			if g[q]:
				h[q] = true
				by_pad = true
	for q: String in ["use", "sneak", "dance", "back"]: o[q] = h[q] and not was.get(q, false)
	o.run = h.run
	o.spool = h.spool
	o.mouse = mouse
	mouse = Vector2.ZERO
	was = h
	return o
# What is still held down from a menu does nothing until it is let go.
func forget() -> void:
	was = {use = true, sneak = true, dance = true, back = true}
	mouse = Vector2.ZERO
