extends SceneTree
# From the title to the finish with nothing but a controller: pressed buttons and a pushed stick on device 0.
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
		if g.mode == "race" and g.job != "demo": break
		await button(JOY_BUTTON_A); for k in 30: await process_frame
	ok(g.mode == "race", "pressing A gets you into a race (%s, %s)" % [g.mode, g.job])
	ok(g.seats[0].dev == -1 or g.seats[0].dev == 0, "one person")
	while g.show_.race.time < 0.0: await process_frame
	var me: Variant = g.show_.seen[0]; var from: float = me.v; hold(JOY_BUTTON_A, true)
	for i in 150: await process_frame
	ok(me.v > from + 8.0, "A is the gas: %.1f" % me.v)
	hold(JOY_BUTTON_A, false); axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); axis(JOY_AXIS_LEFT_X, 0.9); await process_frame
	ok(g.pads.read_seat(0, g.seats).steer > 0.7 and g.pads.read_seat(0, g.seats).gas == 1.0, "stick and trigger reach the kart")
	axis(JOY_AXIS_LEFT_X, 0.0); await button(JOY_BUTTON_START); ok(g.mode == "pause", "Start pauses")
	await button(JOY_BUTTON_B); for i in 10: await process_frame
	ok(g.mode == "race", "B goes on")
	g.pads.forget(); g.seats.append({dev = 1, look = g.seats[0].look, kart = 0}); g.Pads.met[1] = true
	ok(g.Pads.hands(0, g.seats).has(0) and not g.Pads.hands(0, g.seats).has(1) and g.Pads.hands(1, g.seats) == [1], "with two people everybody has their own")
	print("FAILURES ", bad); quit()
