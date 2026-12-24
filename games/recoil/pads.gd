extends RefCounted
# Controller, keyboard and mouse as one set of wishes. Nothing sits on the stick clicks: they get pressed by accident.
const DEAD := 0.13
var mouse := Vector2.ZERO           # how far it went since the last look
var by_pad := false
var _was := {}
var _tap := -9.0
var clock := 0.0
# Every controller there is, also one that only shows itself by a pressed button.
static var met := {}
static func all() -> Array:
	var l: Array = Array(Input.get_connected_joypads())
	for d: int in met: if not l.has(d): l.append(d)
	return l
static func meet(e: InputEvent) -> void: if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: met[e.device] = true
static func blank() -> Dictionary: return {move = Vector2.ZERO, look = Vector2.ZERO, mouse = Vector2.ZERO, fire = false, aim = false, run = false, crouch = false, jump = false, reload = false, fired = false, jumped = false, crouched = false, reloaded = false, swapped = false, dashed = false, hit = false, show = false, table = false, slot = -1, pad = false}
static func clean(v: Vector2) -> Vector2:
	var n := v.length(); return Vector2.ZERO if n < DEAD else v / n * clampf(remap(n, DEAD, 0.96, 0.0, 1.0), 0.0, 1.0)
func read(dt: float) -> Dictionary:
	clock += dt; var o := blank()
	var keys := func (n: Key) -> bool: return Input.is_physical_key_pressed(n)
	var button := func (n: MouseButton) -> bool: return Input.is_mouse_button_pressed(n) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var held := {fire = button.call(MOUSE_BUTTON_LEFT), aim = button.call(MOUSE_BUTTON_RIGHT), crouch = keys.call(KEY_C) or keys.call(KEY_CTRL), jump = keys.call(KEY_SPACE), reload = keys.call(KEY_R) or keys.call(KEY_E), swap = keys.call(KEY_Q), run = keys.call(KEY_SHIFT), hit = keys.call(KEY_V) or keys.call(KEY_F), show = keys.call(KEY_T), table = keys.call(KEY_TAB), dash = false, one = keys.call(KEY_1), two = keys.call(KEY_2)}
	o.move = Vector2(float(keys.call(KEY_D)) - float(keys.call(KEY_A)), float(keys.call(KEY_W)) - float(keys.call(KEY_S))).limit_length(1.0); if o.move != Vector2.ZERO or mouse != Vector2.ZERO or held.fire: by_pad = false
	for d: int in all():
		var l := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))); var r := clean(Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)))
		if l != Vector2.ZERO: o.move = l
		if r != Vector2.ZERO: o.look = r
		var t := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.25; var u := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.25; if l != Vector2.ZERO or r != Vector2.ZERO or t or u: by_pad = true
		for q: Array in [["fire", t], ["aim", u], ["crouch", Input.is_joy_button_pressed(d, JOY_BUTTON_B)], ["jump", Input.is_joy_button_pressed(d, JOY_BUTTON_A)], ["reload", Input.is_joy_button_pressed(d, JOY_BUTTON_X)], ["swap", Input.is_joy_button_pressed(d, JOY_BUTTON_Y)], ["dash", Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER)], ["hit", Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER)], ["show", Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)], ["table", Input.is_joy_button_pressed(d, JOY_BUTTON_BACK)]]: held[q[0]] = held[q[0]] or q[1]
	var new := func (k: String) -> bool: return held[k] and not _was.get(k, false)
	o.fire = held.fire; o.aim = held.aim; o.run = held.run or held.dash; o.crouch = held.crouch; o.jump = held.jump; o.reload = held.reload; o.table = held.table; o.fired = new.call("fire"); o.jumped = new.call("jump"); o.crouched = new.call("crouch"); o.reloaded = new.call("reload"); o.swapped = new.call("swap"); o.hit = new.call("hit"); o.show = new.call("show"); o.dashed = new.call("dash")
	if new.call("run"): if clock - _tap < 0.35: o.dashed = true
	if new.call("run"): _tap = clock
	if new.call("one"): o.slot = 0
	if new.call("two"): o.slot = 1
	o.mouse = mouse; mouse = Vector2.ZERO; o.pad = by_pad; _was = held; return o
func forget() -> void: _was = {fire = true, jump = true, crouch = true, reload = true, swap = true, hit = true, show = true, dash = true, run = true, one = true, two = true}; mouse = Vector2.ZERO
func rumble(weak: float, strong: float, time: float) -> void:
	if by_pad: for d: int in all(): Input.start_joy_vibration(d, weak, strong, time)
