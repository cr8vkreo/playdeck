extends RefCounted
# Controller, keyboard and mouse as one set of wishes. Nothing sits on the stick clicks: they get pressed by accident.
const Signs := preload("res://signs.gd")
const DEAD := 0.15
const PAD := {MOVE = "Left stick", LOOK = "Right stick", JUMP = "A", HAND = "X", ROLL = "B", BACK = "LT"}
const KEYS := {MOVE = "W A S D", LOOK = "Mouse", JUMP = "Space", HAND = "E", ROLL = "Shift", BACK = "Q"}
const DOES := ["jump", "hand", "roll", "back"]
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
	return Vector2.ZERO if n < DEAD else v / n * clampf(remap(n, DEAD, 0.92, 0.0, 1.0), 0.0, 1.0)
# {move, look, mouse, jump/hand/roll/back: just pressed, held: {the same: held down}}
func read(dt: float) -> Dictionary:
	if hands.is_valid(): return hands.call(dt)
	var k := func (n: Key) -> bool: return Input.is_physical_key_pressed(n)
	var b := func (n: MouseButton) -> bool: return Input.is_mouse_button_pressed(n) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var h := {jump = k.call(KEY_SPACE), hand = k.call(KEY_E) or b.call(MOUSE_BUTTON_LEFT) or k.call(KEY_J), roll = k.call(KEY_SHIFT) or b.call(MOUSE_BUTTON_RIGHT) or k.call(KEY_K), back = k.call(KEY_Q)}
	var o := {move = Vector2(float(k.call(KEY_D)) - float(k.call(KEY_A)), float(k.call(KEY_W)) - float(k.call(KEY_S))).limit_length(1.0), look = Vector2(float(k.call(KEY_RIGHT)) - float(k.call(KEY_LEFT)), float(k.call(KEY_UP)) - float(k.call(KEY_DOWN)))}
	if k.call(KEY_CTRL): o.move *= 0.4
	if o.move != Vector2.ZERO or mouse != Vector2.ZERO or h.jump or h.hand: by_pad = false
	for d: int in all():
		var l := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)))
		var r := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)))
		if l != Vector2.ZERO: o.move = l
		if r != Vector2.ZERO: o.look = r
		if l != Vector2.ZERO or r != Vector2.ZERO: by_pad = true
		var on := func (n: JoyButton) -> bool: return Input.is_joy_button_pressed(d, n)
		var g := {jump = on.call(JOY_BUTTON_A), hand = on.call(JOY_BUTTON_X), roll = on.call(JOY_BUTTON_B), back = Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.35 or on.call(JOY_BUTTON_LEFT_SHOULDER)}
		for q: String in g:
			if g[q]:
				h[q] = true
				by_pad = true
	for q: String in DOES: o[q] = h[q] and not was.get(q, false)
	# What was still held down from a menu does nothing until it is let go.
	o.held = {}
	for q: String in DOES:
		if not h[q]: _old.erase(q)
		o.held[q] = h[q] and not _old.has(q)
	o.mouse = mouse
	mouse = Vector2.ZERO
	was = h
	return o
var _old := {}
func forget() -> void:
	was = {jump = true, hand = true, roll = true, back = true}
	_old = was.duplicate()
	mouse = Vector2.ZERO
