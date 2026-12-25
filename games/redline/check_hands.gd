extends SceneTree
# From the title into a run, through the pause and back, with nothing but a controller: pressed buttons and pushed sticks on device 0.
var g: Node
var bad := 0
func ok(v: bool, what: String) -> void:
	if not v: bad += 1
	print("PASS  " if v else "WRONG ", what)
func wait(n: int) -> void: for i in n: await process_frame
func button(b: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b as JoyButton; e.pressed = down; Input.parse_input_event(e); await wait(3)
func hold(b: int, down: bool) -> void: var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b as JoyButton; e.pressed = down; Input.parse_input_event(e)
func axis(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	g = load("res://Ring.tscn").instantiate(); root.add_child(g); await wait(10); g.sounds.loud = 0.0
	for n in 5: await button(JOY_BUTTON_DPAD_DOWN)
	ok(g.menu.at == 5, "down walks round the dial (%d)" % g.menu.at); for n in 4: await button(JOY_BUTTON_DPAD_UP)
	ok(g.menu.at == 1, "and up again (%d)" % g.menu.at); axis(JOY_AXIS_LEFT_Y, 1.0); await wait(3); axis(JOY_AXIS_LEFT_Y, 0.0); await wait(3); ok(g.menu.at == 2, "the stick does the same (%d)" % g.menu.at); await button(JOY_BUTTON_DPAD_DOWN); await button(JOY_BUTTON_DPAD_DOWN)
	await button(JOY_BUTTON_A); ok(g.menu.name() == "garage", "A opens the garage"); await button(JOY_BUTTON_A); ok(g.menu.name() == "cars", "A shows the cars"); await button(JOY_BUTTON_DPAD_RIGHT); await button(JOY_BUTTON_A); ok(g.look.car == "mako", "another car (%s)" % g.look.car); await button(JOY_BUTTON_B); await button(JOY_BUTTON_B); ok(g.menu.name() == "main", "B goes back")
	g.menu.at = 5; await button(JOY_BUTTON_A); ok(g.menu.name() == "guide" and g.lately_pad, "the guide shows the controller"); await button(JOY_BUTTON_B)
	g.menu.at = 0; await button(JOY_BUTTON_A); ok(g.menu.name() == "tracks", "THE RUN asks where"); await button(JOY_BUTTON_DPAD_RIGHT); ok(g.menu.at == 1, "right to the next road"); await button(JOY_BUTTON_A); ok(g.mode == "race" and g.kind == "run" and g.road.id == "canyon", "A starts it")
	while g.race.go < 0.5: await process_frame
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); await wait(150); ok(g.race.me.v > 15.0, "R2 drives: %.0f m/s" % g.race.me.v); var x: float = g.race.me.turned; axis(JOY_AXIS_LEFT_X, 1.0); await wait(20); ok(g.race.me.x > 0.3, "the stick steers: %.2f" % g.race.me.x); axis(JOY_AXIS_LEFT_X, 0.0); g.race.me.back(); await wait(20)
	g.race.me.nitro = 1.0; hold(JOY_BUTTON_A, true); await wait(20); ok(g.race.me.burn > 0, "A burns nitro"); hold(JOY_BUTTON_A, false); axis(JOY_AXIS_TRIGGER_RIGHT, 0.0); g.race.me.back(); await wait(5); var v: float = g.race.me.v; axis(JOY_AXIS_TRIGGER_LEFT, 1.0); await wait(30); ok(g.race.me.v < v - 2.0, "L2 brakes: %.0f to %.0f" % [v, g.race.me.v]); axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await button(JOY_BUTTON_START); ok(g.mode == "pause", "Start pauses"); await button(JOY_BUTTON_B); ok(g.mode == "race", "B goes on"); await button(JOY_BUTTON_START); g.menu.at = g.menu.rows.size() - 1; await button(JOY_BUTTON_A); await wait(40); ok(g.mode == "menu", "and out to the menu")
	g.menu.at = 2; await button(JOY_BUTTON_A); ok(g.menu.name() == "slide", "A opens the drift page"); await button(JOY_BUTTON_DPAD_DOWN); await button(JOY_BUTTON_A); ok(g.menu.name() == "locals", "and the locals"); await button(JOY_BUTTON_DPAD_RIGHT); ok(g.menu.at == 1, "right to the next one"); await button(JOY_BUTTON_B); g.menu.at = 0; await button(JOY_BUTTON_A); await wait(40); ok(g.mode == "race" and g.kind == "drift", "practice starts")
	while g.race.go < 0.5: await process_frame
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); await wait(150); axis(JOY_AXIS_LEFT_X, 1.0); hold(JOY_BUTTON_B, true); await wait(18); hold(JOY_BUTTON_B, false); var most := 0.0; for i in 40: await process_frame; most = maxf(most, absf(g.race.me.slip))
	ok(most > 0.2, "stick and hand brake start a slide: %.2f" % most); axis(JOY_AXIS_LEFT_X, 0.0); await button(JOY_BUTTON_START); g.menu.at = g.menu.rows.size() - 1; await button(JOY_BUTTON_A); await wait(40); ok(g.mode == "menu", "out again")
	print("FAILURES ", bad); quit(1 if bad else 0)
