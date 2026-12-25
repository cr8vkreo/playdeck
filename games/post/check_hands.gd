extends SceneTree
# From the title into the hall with nothing but a controller: buttons and sticks of device 0.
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
func _initialize() -> void: go.call_deferred()
func go() -> void:
	g = load("res://Ring.tscn").instantiate()
	root.add_child(g)
	await wait(20)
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
		await button(JOY_BUTTON_B)
		ok(m.name() == "main", "B closes it")
	for i in m.rows.size(): if m.rows[i].key == "options": m.at = i
	await button(JOY_BUTTON_A)
	var was: int = g.set_.sound
	await button(JOY_BUTTON_DPAD_LEFT)
	ok(g.set_.sound == was - 10, "left turns the sound down")
	await button(JOY_BUTTON_DPAD_RIGHT)
	await button(JOY_BUTTON_B)
	m.at = 0
	await button(JOY_BUTTON_A)
	await wait(20)
	ok(g.mode == "game", "A starts the night")
	var h: Node3D = g.play.hero
	var from: Vector3 = h.feet
	axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(30)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(from.distance_to(h.feet) > 1.5, "the stick runs: %.1f m" % from.distance_to(h.feet))
	await wait(30)
	hold(JOY_BUTTON_A, true)
	var top := 0.0
	for i in 40:
		await wait(1)
		top = maxf(top, h.feet.y)
	hold(JOY_BUTTON_A, false)
	ok(top > 1.3, "A jumps %.1f m" % top)
	await wait(40)
	hold(JOY_BUTTON_B, true)
	await wait(4)
	ok(h.state == "roll", "B rolls: " + h.state)
	hold(JOY_BUTTON_B, false)
	await wait(60)
	var turned: float = g.play.cam.yaw
	axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait(20)
	axis(JOY_AXIS_RIGHT_X, 0.0)
	ok(absf(wrapf(turned - g.play.cam.yaw, -PI, PI)) > 0.3, "the right stick looks round")
	h.put_(Vector3(-3.3, 0, 3.1), PI)
	await wait(5)
	await button(JOY_BUTTON_X)
	await wait(25)
	ok(h.load_.get("kind", "") == "parcel", "X picks up the parcel")
	hold(JOY_BUTTON_X, true)
	await wait(30)
	hold(JOY_BUTTON_X, false)
	await wait(4)
	ok(h.load_.is_empty() and g.play.room.parcel().p.y > 0.7, "held and let go, X throws it")
	await wait(30)
	await button(JOY_BUTTON_START)
	ok(g.mode == "pause", "Start pauses")
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 1, "down in the pause")
	await button(JOY_BUTTON_B)
	ok(g.mode == "game", "B goes on")
	await wait(3)
	ok(h.state != "roll", "and that B does not make him roll")
	g.told("done", null)
	await wait(5)
	ok(g.mode == "done" and m.name() == "done", "delivered: the page with the time")
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_A)
	ok(g.mode == "game", "stay and play about")
	print("FAILURES ", bad)
	quit()
