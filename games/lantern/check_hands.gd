extends SceneTree
# From the title into the street with nothing but a controller: buttons and sticks of device 0.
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
	for p: String in ["chapters", "keys", "options", "leave"]:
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
	ok(m.name() == "ease", "a new story asks how hard")
	await button(JOY_BUTTON_DPAD_RIGHT)
	ok(m.at == 2, "right to the next scroll")
	await button(JOY_BUTTON_DPAD_LEFT)
	await button(JOY_BUTTON_A)
	await wait(30)
	ok(g.mode == "scene", "and begins with a scene")
	await button(JOY_BUTTON_A)
	ok(g.mode == "game", "A goes past it")
	await wait(20)
	var from: Vector3 = g.play.you.position
	axis(JOY_AXIS_LEFT_Y, -1.0)
	await wait(35)
	axis(JOY_AXIS_LEFT_Y, 0.0)
	ok(from.distance_to(g.play.you.position) > 1.5, "the stick walks: %.1f m" % from.distance_to(g.play.you.position))
	await wait(20)
	hold(JOY_BUTTON_X, true)
	await wait(6)
	hold(JOY_BUTTON_X, false)
	ok(g.play.you.state == "blow", "X hits: " + g.play.you.blow_name)
	await wait(70)
	hold(JOY_BUTTON_Y, true)
	await wait(6)
	hold(JOY_BUTTON_Y, false)
	ok(g.play.you.state == "blow", "Y hits hard: %s %s %s" % [g.play.you.blow_name, g.play.you.state, g.mode])
	await wait(90)
	hold(JOY_BUTTON_A, true)
	await wait(6)
	hold(JOY_BUTTON_A, false)
	ok(g.play.you.state == "dodge", "A steps away: " + g.play.you.state)
	await wait(90)
	hold(JOY_BUTTON_LEFT_SHOULDER, true)
	await wait(20)
	ok(g.play.you.state == "guard", "LB covers: " + g.play.you.state)
	hold(JOY_BUTTON_LEFT_SHOULDER, false)
	await button(JOY_BUTTON_START)
	ok(g.mode == "pause", "Start pauses")
	await button(JOY_BUTTON_DPAD_DOWN)
	ok(m.at == 1, "down in the pause")
	await button(JOY_BUTTON_B)
	ok(g.mode == "game", "B goes on")
	g.play.you.position = Vector3(0, 0, -8)
	for i in 400:
		await wait(1)
		if g.play.foes.any(func (f: Node3D) -> bool: return f.here and f.alive() and g.play.you.to(f).length() < 4.0): break
	await wait(10)
	var turned: float = g.play.cam.yaw
	axis(JOY_AXIS_RIGHT_X, -1.0)
	await wait(8)
	axis(JOY_AXIS_RIGHT_X, 0.0)
	ok(g.play.you.state == "blow" and absf(wrapf(turned - g.play.cam.yaw, -PI, PI)) < 0.2, "a flick of the right stick strikes and does not swing the view: " + g.play.you.blow_name)
	await wait(90)
	axis(JOY_AXIS_RIGHT_Y, -1.0)
	var hard := false
	for i in 70:
		await wait(1)
		hard = hard or g.play.you.chain.ends_with("h")
	axis(JOY_AXIS_RIGHT_Y, 0.0)
	ok(hard, "held out, a hard one follows")
	g.set_.strikes = false
	turned = g.play.cam.yaw
	axis(JOY_AXIS_RIGHT_X, 1.0)
	await wait(20)
	axis(JOY_AXIS_RIGHT_X, 0.0)
	ok(absf(wrapf(turned - g.play.cam.yaw, -PI, PI)) > 0.3, "set to look round, the stick turns the view")
	g.set_.strikes = true
	print("FAILURES ", bad)
	quit()
