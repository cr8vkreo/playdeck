extends SceneTree
# From the title into a fight, there and back, with nothing but a controller: pressed buttons and pushed sticks on device 0.
var g: Node
var bad := 0
func ok(v: bool, what: String) -> void:
	if not v: bad += 1
	print("PASS  " if v else "WRONG ", what)
func wait(n: int) -> void: for i in n: await process_frame
func button(b: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b as JoyButton; e.pressed = down; Input.parse_input_event(e); await wait(3)
func axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	g = load("res://Ring.tscn").instantiate(); root.add_child(g); await wait(10); g.sounds.loud = 0.0
	await button(JOY_BUTTON_DPAD_RIGHT); ok(g.menu.at == 1, "the pad goes to the next picture (%d)" % g.menu.at); await button(JOY_BUTTON_DPAD_DOWN); ok(g.menu.at in [6, 7, 8], "and down to the buttons (%d)" % g.menu.at)
	await button(JOY_BUTTON_DPAD_UP); await button(JOY_BUTTON_DPAD_LEFT); await button(JOY_BUTTON_DPAD_LEFT) if g.menu.at != 0 else await wait(1); ok(g.menu.at == 0, "and back (%d)" % g.menu.at)
	axis(JOY_AXIS_LEFT_X, 1.0); await wait(4); axis(JOY_AXIS_LEFT_X, 0.0); await wait(3); ok(g.menu.at == 1, "the stick does the same (%d)" % g.menu.at); await button(JOY_BUTTON_DPAD_RIGHT); await button(JOY_BUTTON_DPAD_RIGHT); await button(JOY_BUTTON_A); ok(g.menu.name() == "set", "A opens"); var was: bool = g.set_.teams; await button(JOY_BUTTON_DPAD_RIGHT); ok(g.set_.teams != was, "right changes an answer"); await button(JOY_BUTTON_DPAD_LEFT); await button(JOY_BUTTON_B); ok(g.menu.name() == "main", "B goes back")
	while g.menu.name() != "main": await button(JOY_BUTTON_B)
	g.menu.at = 2; await button(JOY_BUTTON_A); ok(g.mode == "game" and g.fight, "A starts the fight"); while g.war.count_in > 0.0: await process_frame
	var from: Vector3 = g.man.position; axis(JOY_AXIS_LEFT_Y, -1.0); await wait(60); ok(g.man.position.distance_to(from) > 1.5 or not g.war.me.live, "the left stick walks: %.1f m" % g.man.position.distance_to(from)); axis(JOY_AXIS_LEFT_Y, 0.0)
	var yaw: float = g.man.yaw; axis(JOY_AXIS_RIGHT_X, 1.0); await wait(20); axis(JOY_AXIS_RIGHT_X, 0.0); ok(absf(g.man.yaw - yaw) > 0.1 or not g.war.me.live, "the right stick looks"); var n: int = g.man.shots; axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); await wait(50); axis(JOY_AXIS_TRIGGER_RIGHT, 0.0); ok(g.man.shots > n or not g.war.me.live, "R2 fires")
	await button(JOY_BUTTON_START); ok(g.mode == "pause", "Start pauses"); await button(JOY_BUTTON_B); ok(g.mode == "game", "B goes on")
	g.to_menu(); g.menu.at = 0; await wait(4); await button(JOY_BUTTON_A); ok(g.menu.name() == "tale", "A opens the story"); await button(JOY_BUTTON_A); ok(g.menu.name() == "role", "who goes in"); await button(JOY_BUTTON_DPAD_RIGHT); await button(JOY_BUTTON_A); await wait(20); ok(g.mode == "game" and g.tale.on, "and the train rolls"); ok(g.set_.role == "runner", "as the one that was taken (%s)" % g.set_.role)
	await button(JOY_BUTTON_START); ok(g.mode == "pause", "Start pauses it"); await button(JOY_BUTTON_B); await wait(100); await button(JOY_BUTTON_A); await wait(6); ok(g.tale.beat == 1, "A skips the ride"); 
	g.to_menu(); g.menu.at = 1; await wait(4); await button(JOY_BUTTON_A); ok(g.menu.name() == "night", "A opens the pier"); await button(JOY_BUTTON_A); await wait(30); ok(g.mode == "game" and g.nightly(), "and the night begins")
	from = g.man.position; axis(JOY_AXIS_LEFT_Y, -1.0); await wait(60); axis(JOY_AXIS_LEFT_Y, 0.0); ok(g.man.position.distance_to(from) > 1.0, "the stick walks there too"); var at_: Dictionary = g.pier.stands.filter(func (x: Dictionary) -> bool: return x.kind == "gate")[0]; g.night.tickets = 5000; g.man.put(Vector3(at_.at.x, 0, at_.at.z + 1.6), 0.0); await wait(6); await button(JOY_BUTTON_X); await wait(4); ok(g.pier.gates[0].open, "X opens the way"); await button(JOY_BUTTON_START); ok(g.mode == "pause", "Start pauses it"); for i in 4: await button(JOY_BUTTON_DPAD_RIGHT)
	await button(JOY_BUTTON_A); await wait(6); ok(g.mode == "menu" and not g.nightly(), "and it can be ended (%d)" % g.menu.at); print("FAILURES ", bad); quit(1 if bad else 0)
