extends SceneTree
# From the title into a fight with nothing but a controller: buttons and sticks of device 0.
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
func press_on(key: String) -> void:
	for i in g.menu.rows.size(): if g.menu.rows[i].get("key", "") == key: g.menu.at = i
	await button(JOY_BUTTON_A)
# The hand is pushed with the stick until it is there.
func reach(c, to: Vector2) -> void:
	for i in 200:
		var d: Vector2 = to - c.hands[0].p
		if d.length() < 14.0: break
		var v := (d / 90.0).limit_length(1.0)
		if v.length() < 0.5: v = v.normalized() * 0.5
		axis(JOY_AXIS_LEFT_X, v.x)
		axis(JOY_AXIS_LEFT_Y, v.y)
		await process_frame
	axis(JOY_AXIS_LEFT_X, 0.0)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	await wait(4)
func go() -> void:
	DirAccess.remove_absolute("user://clash.cfg")
	g = load("res://Ring.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	var m = g.menu
	await button(JOY_BUTTON_A)
	ok(g.mode == "menu" and m.at == 0, "A opens the first page")
	await button(JOY_BUTTON_DPAD_RIGHT)
	ok(m.at == 1, "right to training")
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 2, "down to the guide")
	await button(JOY_BUTTON_DPAD_LEFT)
	ok(m.at == 0, "left to versus")
	await button(JOY_BUTTON_DPAD_RIGHT)
	ok(m.at == 2, "and right again, where you were")
	await button(JOY_BUTTON_A)
	ok(m.name() == "guide" and m.tab == 0, "A opens the guide")
	for n in 2:
		await button(JOY_BUTTON_RIGHT_SHOULDER)
		ok(m.tab == n + 1 and m.rows.size() > 10, "R1 turns to " + m.TABS[n + 1])
	await button(JOY_BUTTON_DPAD_RIGHT)
	ok(m.study_of == 1, "right to the next face")
	for i in 40:
		await button(JOY_BUTTON_DPAD_DOWN)
		if m.at < 0 or m.at >= m.rows.size() or m.rows[m.at].get("head", false): ok(false, "a row that is none")
	await button(JOY_BUTTON_LEFT_SHOULDER)
	ok(m.tab == 1 and not m.rows[m.at].get("head", false), "L1 turns back")
	await button(JOY_BUTTON_B)
	ok(m.name() == "main" and m.at == 2, "B closes it")
	await press_on("options")
	for i in m.rows.size():
		m.at = i
		var was = g.set_[m.rows[i].key]
		await button(JOY_BUTTON_DPAD_LEFT)
		ok(g.set_[m.rows[i].key] != was, "left changes " + m.rows[i].name)
		await button(JOY_BUTTON_DPAD_RIGHT)
		ok(g.set_[m.rows[i].key] == was, "and right puts it back")
	await button(JOY_BUTTON_B)
	await press_on("versus")
	ok(g.mode == "select", "versus asks who")
	var c = g.choice
	await reach(c, c.tile(2).get_center())
	await button(JOY_BUTTON_A)
	ok(g.set_.seats[0].who == c.Moves.ORDER[2] and c.hands[0].hold == -1, "a coin on the third face")
	await wait(30)
	await button(JOY_BUTTON_START)
	ok(c.phase == "stage", "Start goes on to the stages")
	await reach(c, c.stage_tile(0, c.stages().size()).get_center())
	await button(JOY_BUTTON_A)
	await wait(90)
	ok(g.mode == "fight", "into a fight with a controller")
	for i in 300:
		if g.count == 0: break
		await process_frame
	var from: float = g.world.fighters[0].pos.x
	axis(JOY_AXIS_LEFT_X, 1.0 if from < 0.0 else -1.0)
	await wait(20)
	ok(absf(g.world.fighters[0].pos.x - from) > 3.0, "the stick runs: %.1f" % absf(g.world.fighters[0].pos.x - from))
	axis(JOY_AXIS_LEFT_X, 0.0)
	await button(JOY_BUTTON_START)
	ok(g.mode == "pause" and m.name() == "pause", "Start pauses")
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 1, "down in the pause")
	await button(JOY_BUTTON_B)
	ok(g.mode == "fight", "B goes on")
	g.begin(true)
	await wait(10)
	await button(JOY_BUTTON_START)
	ok(m.name() == "lab", "training has its own pause")
	await button(JOY_BUTTON_DPAD_RIGHT)
	ok(g.set_.dummy == 1, "right: the other one crouches")
	await button(JOY_BUTTON_DPAD_UP)
	ok(m.at == 6, "up to the buttons")
	await button(JOY_BUTTON_DPAD_RIGHT)
	ok(m.at == 7, "right along them")
	await button(JOY_BUTTON_DPAD_UP)
	ok(m.at == 5, "and up to the settings")
	await press_on("resume")
	ok(g.mode == "fight" and g.world.training, "and on")
	print("FAILURES ", bad)
	quit()
