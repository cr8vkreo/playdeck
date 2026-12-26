extends SceneTree
# From the title into the night with nothing but a controller: buttons and sticks of device 0.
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
	await button(JOY_BUTTON_DPAD_RIGHT)
	ok(m.at == 1, "right to the next candle")
	axis(JOY_AXIS_LEFT_X, -1.0)
	await wait(5)
	axis(JOY_AXIS_LEFT_X, 0.0)
	await wait(5)
	ok(m.at == 0, "the stick goes back")
	for p: String in ["fights", "keys", "options", "leave"]:
		for i in m.rows.size(): if m.rows[i].key == p: m.at = i
		await button(JOY_BUTTON_A)
		ok(m.name() == p, "A opens " + p)
		await button(JOY_BUTTON_B)
		ok(m.name() == "main", "B closes it")
	for i in m.rows.size(): if m.rows[i].key == "options": m.at = i
	await button(JOY_BUTTON_A)
	await button(JOY_BUTTON_DPAD_DOWN)
	var was: int = g.set_.sound
	await button(JOY_BUTTON_DPAD_LEFT)
	ok(g.set_.sound == was - 10, "left turns the sound down")
	await button(JOY_BUTTON_DPAD_RIGHT)
	await button(JOY_BUTTON_B)
	m.at = 0
	await button(JOY_BUTTON_A)
	ok(m.name() == "ease", "a new night asks how hard")
	await button(JOY_BUTTON_A)
	await wait(30)
	ok(g.mode == "game", "and begins")
	var from: Vector3 = g.play.you.position
	axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(90)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(from.distance_to(g.play.you.position) > 1.5, "the stick walks: %.1f m" % from.distance_to(g.play.you.position))
	await wait(20)
	hold(JOY_BUTTON_RIGHT_SHOULDER, true)
	await wait(6)
	hold(JOY_BUTTON_RIGHT_SHOULDER, false)
	ok(g.play.you.state != "stand", "RB swings: " + g.play.you.state)
	await wait(90)
	hold(JOY_BUTTON_LEFT_SHOULDER, true)
	await wait(20)
	ok(g.pads.read(0.016).guard, "LB raises the shield")
	hold(JOY_BUTTON_LEFT_SHOULDER, false)
	await button(JOY_BUTTON_START)
	ok(g.mode == "pause", "Start pauses")
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 1, "down in the pause")
	await button(JOY_BUTTON_B)
	ok(g.mode == "game", "B goes on")
	await wait(4)
	ok(g.play.you.state != "roll", "and does not roll")
	await wait(60)
	hold(JOY_BUTTON_B, true)
	await wait(5)
	ok(g.play.you.state != "roll", "in peace B waits: it may be a run")
	hold(JOY_BUTTON_B, false)
	await wait(4)
	ok(g.play.you.state == "roll", "a tap rolls")
	await wait(90)
	for i in 2:
		g.play.danger = 1.5
		await wait(2)
		hold(JOY_BUTTON_B, true)
		await wait(2)
		ok(g.play.you.state == "roll", "with a foe about it rolls on the press: " + g.play.you.state)
		if i == 0:
			hold(JOY_BUTTON_B, false)
			await wait(4)
			ok(g.play.you.want != "roll", "and letting go is not a second one")
			await wait(80)
	axis(JOY_AXIS_LEFT_Y, -1.0)
	g.play.danger = 1.5
	await wait(70)
	ok(g.pads.read(0.016).run, "holding on, it runs out of the roll")
	print("FAILURES ", bad)
	quit()
