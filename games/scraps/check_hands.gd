extends SceneTree
# From the title into a level with nothing but a controller: pressed buttons and a pushed stick on device 0.
var g: Node
var bad := 0
func ok(v: bool, what: String) -> void:
	if not v: bad += 1
	print("PASS  " if v else "WRONG ", what)
func button(b: int, d := 0) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = d; e.button_index = b as JoyButton; e.pressed = down
		Input.parse_input_event(e); for i in 3: await process_frame
	for i in 3: await process_frame
func axis(a: int, v: float, d := 0) -> void:
	var e := InputEventJoypadMotion.new(); e.device = d; e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
func hold(b: int, down: bool, d := 0) -> void:
	var e := InputEventJoypadButton.new(); e.device = d; e.button_index = b as JoyButton; e.pressed = down; Input.parse_input_event(e)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	g = load("res://Ring.tscn").instantiate(); root.add_child(g); for i in 20: await process_frame
	for i in 14:
		if g.mode == "game" and g.job != "demo": break
		await button(JOY_BUTTON_A); for k in 30: await process_frame
	ok(g.mode == "game", "pressing A gets you into a level (%s, %s)" % [g.mode, g.job])
	ok(g.seats[0].dev == -1 or g.seats[0].dev == 0, "one person")
	for i in 60: await process_frame
	var me: Variant = g.stage.pals[0]; var from: Vector2 = me.p; axis(JOY_AXIS_LEFT_X, 1.0); for i in 50: await process_frame
	ok(me.p.x > from.x + 1.5, "the stick walks: %.1f" % (me.p.x - from.x)); axis(JOY_AXIS_LEFT_X, 0.0); for i in 30: await process_frame
	var y: float = me.p.y; hold(JOY_BUTTON_A, true); for i in 10: await process_frame
	ok(me.p.y > y + 0.5, "A jumps"); hold(JOY_BUTTON_A, false); await button(JOY_BUTTON_START); ok(g.mode == "pause", "Start pauses"); await button(JOY_BUTTON_B); for i in 10: await process_frame
	ok(g.mode == "game", "B goes on")
	g.pads.forget(); g.seats.append({dev = 1, cpu = false, look = g.seats[0].look}); g.Pads.met[1] = true
	ok(g.Pads.hands(0, g.seats).has(0) and not g.Pads.hands(0, g.seats).has(1) and g.Pads.hands(1, g.seats) == [1], "with two people everybody has their own")
	print("FAILURES ", bad); quit()
