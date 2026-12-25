extends SceneTree
# From the title into the room with nothing but a controller: buttons and sticks of device 0.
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
	for p: String in ["keys", "options", "records", "leave"]:
		for i in m.rows.size(): if m.rows[i].key == p: m.at = i
		await button(JOY_BUTTON_A)
		ok(m.name() == p, "A opens " + p)
		if p == "records":
			await button(JOY_BUTTON_DPAD_RIGHT)
			ok(m.at == 1, "right goes to the next record")
			await button(JOY_BUTTON_DPAD_DOWN)
			ok(m.at == 5, "down to the one under it")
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
	await wait(50)
	ok(g.mode == "game", "A starts it")
	var h: Node3D = g.play.hero
	await button(JOY_BUTTON_A)
	await wait(100)
	ok(g.play.show_t <= 0.0, "A cuts the flight through the room short")
	var from: Vector3 = h.feet
	axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(3)
	ok(Vector2(h.v.x, h.v.z).length() > 0.5, "the stick is felt within three pictures")
	await wait(27)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(from.distance_to(h.feet) > 1.5, "the stick runs: %.1f m" % from.distance_to(h.feet))
	await wait(30)
	hold(JOY_BUTTON_A, true)
	var top := 0.0
	from = h.feet
	for i in 40:
		await wait(1)
		top = maxf(top, h.feet.y - from.y)
	hold(JOY_BUTTON_A, false)
	ok(top > 1.3, "A jumps %.1f m" % top)
	await wait(40)
	hold(JOY_BUTTON_B, true)
	await wait(4)
	ok(h.state == "roll", "B rolls: " + h.state)
	hold(JOY_BUTTON_B, false)
	await wait(60)
	hold(JOY_BUTTON_X, true)
	await wait(4)
	ok(h.state == "ram", "X rams: " + h.state)
	hold(JOY_BUTTON_X, false)
	await wait(60)
	var turned: float = g.play.cam.yaw
	axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait(20)
	axis(JOY_AXIS_RIGHT_X, 0.0)
	ok(absf(wrapf(turned - g.play.cam.yaw, -PI, PI)) > 0.3, "the right stick looks round")
	await button(JOY_BUTTON_START)
	ok(g.mode == "pause", "Start pauses")
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 1, "down in the pause")
	await button(JOY_BUTTON_B)
	ok(g.mode == "game", "B goes on")
	await wait(3)
	ok(h.state != "roll", "and that B does not make him roll")
	for q: Dictionary in g.play.room.records: q.got = q.id != "bass"
	g.play.found = 7
	h.put_(g.play.room.record("bass").p - Vector3(0, 0.8, 0), 0.0)
	for i in 200:
		await wait(1)
		if g.play.end_t >= 0.0: break
	ok(g.play.found == 8, "the last record")
	ok(g.play.end_t >= 0.0 and h.state == "dance", "the whole song: he dances")
	await wait(520)
	ok(g.mode == "done" and m.name() == "done", "the page with the time")
	await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_DPAD_UP)
	await button(JOY_BUTTON_A)
	await wait(10)
	ok(g.mode == "game" and h.state == "stand", "stay and play about")
	print("FAILURES ", bad)
	quit(1 if bad else 0)
