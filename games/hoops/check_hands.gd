extends SceneTree
# From the title into a game, there and back, with nothing but a controller: pressed buttons and pushed sticks on device 0.
var g: Node
var bad := 0
func ok(v: bool, what: String):
	if not v: bad += 1
	print("PASS  " if v else "WRONG ", what)
func wait(n: int): for i in n: await process_frame
func button(b: int):
	for down in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b as JoyButton; e.pressed = down; Input.parse_input_event(e); await wait(3)
func axis(a: int, v: float):
	var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
func _initialize(): go.call_deferred()
func go():
	g = load("res://Ring.tscn").instantiate(); root.add_child(g); await wait(10)
	await button(JOY_BUTTON_DPAD_DOWN); ok(g.menu.at == 1, "the pad goes down"); await button(JOY_BUTTON_DPAD_UP); ok(g.menu.at == 0, "and up"); axis(JOY_AXIS_LEFT_Y, 1.0); await wait(4); axis(JOY_AXIS_LEFT_Y, 0.0); await wait(3); ok(g.menu.at == 1, "the stick does the same (%d)" % g.menu.at)
	await button(JOY_BUTTON_DPAD_DOWN); await button(JOY_BUTTON_A); ok(g.menu.name() == "guide", "A opens the guide"); await button(JOY_BUTTON_RIGHT_SHOULDER); ok(g.menu.tab.guide == 1, "R1 turns the page"); await button(JOY_BUTTON_LEFT_SHOULDER); ok(g.menu.tab.guide == 0, "L1 turns it back"); await button(JOY_BUTTON_B); ok(g.menu.name() == "main", "B goes back")
	g.set_.per = 1; g.set_.second = 0; g.menu.at = 0; await button(JOY_BUTTON_A); ok(g.menu.name() == "play", "the set-up page"); await button(JOY_BUTTON_DPAD_DOWN); var was: int = g.set_.per; await button(JOY_BUTTON_DPAD_RIGHT); ok(g.set_.per != was, "right changes an answer"); await button(JOY_BUTTON_DPAD_LEFT); await button(JOY_BUTTON_DPAD_UP); await button(JOY_BUTTON_A); ok(g.mode == "select", "to the roster")
	for i in 2: await button(JOY_BUTTON_A)
	ok(g.mode == "game", "A starts the game"); var me = g.world.men[g.mine[0]]
	for i in 900:
		if g.world.phase == "live": break
		await process_frame
	ok(g.world.phase == "live", "the ball is checked"); var from: Vector2 = me.pos; axis(JOY_AXIS_LEFT_X, 1.0); await wait(80); axis(JOY_AXIS_LEFT_X, 0.0); ok(me.pos.distance_to(from) > 0.8, "the left stick moves him: %.1f m" % me.pos.distance_to(from)); g.set_.dummy = 0
	g.to_menu(); g.to_select(true); g.random_rest(); await wait(150); me = g.world.men[g.mine[0]]; axis(JOY_AXIS_LEFT_Y, -1.0); await wait(20); axis(JOY_AXIS_LEFT_Y, 0.0); await wait(20); axis(JOY_AXIS_RIGHT_X, 1.0); await wait(5); axis(JOY_AXIS_RIGHT_X, 0.0); await wait(40); ok(g.done.size() >= 1, "a flick of the right stick is a move: %s" % [g.done.keys() if g.done is Dictionary else g.done])
	var shot := false; axis(JOY_AXIS_RIGHT_Y, 1.0)
	for i in 60:
		await process_frame; if me.state == "shot": shot = true
	axis(JOY_AXIS_RIGHT_Y, 0.0); ok(shot, "held down, it is a shot")
	ok(g.feet[0].visible and g.feet[0].position.distance_to(Vector3(me.pos.x, 0.0, me.pos.y)) < 0.5 and not g.feet[1].visible, "one ring, under his feet"); await button(JOY_BUTTON_START); ok(g.mode == "pause", "Start pauses"); await button(JOY_BUTTON_B); ok(g.mode == "game", "B goes on"); print("FAILURES ", bad); quit(1 if bad else 0)
