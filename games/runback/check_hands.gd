extends SceneTree
# From the title into the building and back with nothing but a controller (buttons and sticks of device 0), then the same on the keys.
var g: Node
var bad := 0
func ok(v: bool, what: String) -> void:
	if not v: bad += 1
	print("PASS  " if v else "WRONG ", what)
func wait(n: int) -> void: for i in n: await process_frame
func hold(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b as JoyButton
	e.pressed = down
	Input.parse_input_event(e)
func button(b: int) -> void:
	hold(b, true)
	await wait(4)
	hold(b, false)
	await wait(6)
func axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)
func held(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func key(k: Key) -> void:
	held(k, true)
	await wait(4)
	held(k, false)
	await wait(6)
func until(m: String, most := 700) -> void:
	for i in most:
		if g.mode == m: return
		await process_frame
func _initialize() -> void: go.call_deferred()
func go() -> void:
	g = load("res://Runback.tscn").instantiate()
	root.add_child(g)
	await wait(40)
	var m: RefCounted = g.menu
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 1, "down to the next line")
	axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(5)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	await wait(5)
	ok(m.at == 0, "the stick goes back")
	for p: String in ["keys", "options", "leave"]:
		for i in m.rows.size(): if m.rows[i].key == p: m.at = i
		await button(JOY_BUTTON_A)
		ok(m.name() == p, "A opens " + p)
		if p == "options":
			var was: int = g.set_.sound
			await button(JOY_BUTTON_DPAD_LEFT)
			ok(g.set_.sound == was - 10, "left turns the sound down")
			await button(JOY_BUTTON_DPAD_RIGHT)
		if p == "keys":
			await button(JOY_BUTTON_DPAD_RIGHT)
			ok(g.hud.leaf == 1, "right turns the page")
		await button(JOY_BUTTON_B)
		ok(m.name() == "main", "B closes it")
	m.at = 0
	await button(JOY_BUTTON_A)
	await until("open", 90)
	ok(g.mode == "open", "a new job begins with the opening")
	await wait(40)
	await button(JOY_BUTTON_A)
	ok(g.mode == "open", "A only goes to the next line")
	await wait(30)
	await button(JOY_BUTTON_START)
	await until("count", 90)
	ok(g.mode == "count", "Start goes past it")
	await until("rec")
	var y: Node3D = g.job.you
	var from: Vector3 = y.position
	axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(3)
	ok(y.vel.length() > 0.01, "the stick is felt within three frames")
	await wait(32)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(from.distance_to(y.position) > 0.5, "the stick walks: %.1f m" % from.distance_to(y.position))
	await wait(30)
	hold(JOY_BUTTON_RIGHT_SHOULDER, true)
	axis(JOY_AXIS_LEFT_X, 1.0)
	from = y.position
	await wait(30)
	var fast: float = from.distance_to(y.position)
	hold(JOY_BUTTON_RIGHT_SHOULDER, false)
	axis(JOY_AXIS_LEFT_X, 0.0)
	ok(fast > 0.8, "RB runs: %.1f m in half a second" % fast)
	await wait(20)
	await button(JOY_BUTTON_B)
	ok(y.low, "B goes low")
	await button(JOY_BUTTON_B)
	ok(not y.low, "and up again")
	var turned: float = g.cam.yaw
	axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait(20)
	axis(JOY_AXIS_RIGHT_X, 0.0)
	ok(absf(wrapf(turned - g.cam.yaw, -PI, PI)) > 0.2, "the right stick looks round")
	await button(JOY_BUTTON_LEFT_STICK)
	await button(JOY_BUTTON_RIGHT_STICK)
	ok(g.mode == "rec" and not y.low and y.state == "free", "the stick clicks do nothing")
	await button(JOY_BUTTON_X)
	ok(y.state == "dance", "X dances: " + y.state)
	await wait(60)
	var t: int = g.job.tick
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait(30)
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	ok(g.job.tick - t > 60, "RT winds on: %d ticks in 30 frames" % (g.job.tick - t))
	await button(JOY_BUTTON_START)
	ok(g.mode == "pause", "Start pauses")
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 1, "down in the pause")
	await button(JOY_BUTTON_B)
	ok(g.mode == "rec", "B goes on")
	await button(JOY_BUTTON_Y)
	ok(g.mode == "reel", "Y winds back: " + g.mode)
	await until("arm")
	await wait(20)
	ok(g.mode == "arm" and m.at == 1, "to the tracks, the second one ready")
	await button(JOY_BUTTON_DPAD_UP)
	await button(JOY_BUTTON_X)
	await wait(90)
	ok(g.job.takes[0] == null, "X empties a track")
	await button(JOY_BUTTON_X)
	await wait(90)
	ok(g.job.takes[0] != null, "and brings it back")
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_A)
	ok(g.mode == "count" and g.job.armed == 1, "A records the next take")
	await until("rec")
	ok(g.job.crew[0].there(), "the first one is there too")
	# the same on the keys
	y = g.job.you
	from = y.position
	held(KEY_W, true)
	held(KEY_SHIFT, true)
	await wait(30)
	held(KEY_W, false)
	held(KEY_SHIFT, false)
	ok(from.distance_to(y.position) > 0.8, "W and Shift run: %.1f m" % from.distance_to(y.position))
	ok(not g.pads.by_pad, "and the prompts show keys")
	await key(KEY_C)
	ok(y.low, "C goes low")
	await key(KEY_ESCAPE)
	ok(g.mode == "pause", "Esc pauses")
	await key(KEY_ESCAPE)
	ok(g.mode == "rec", "Esc goes on")
	await key(KEY_R)
	ok(g.mode == "reel", "R winds back")
	await until("arm")
	await wait(20)
	await key(KEY_UP)
	await key(KEY_ENTER)
	ok(g.mode == "count", "Enter records")
	print("FAILURES ", bad)
	quit()
