extends SceneTree
# A menu or a question on the home screen has the whole screen: a tap on an
# answer, beside it, or on what lies under it never reaches the page behind.
var failures := 0
func expect(ok: bool, story: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", story)
func _initialize(): call_deferred("run")
func click(home, p: Vector2):
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		home._gui_input(e)
func run():
	for kind in ["home", "home_ribbon", "home_edge"]:
		var home = load("res://%s.gd" % kind).new()
		root.add_child(home)
		home.size = Vector2(1280, 800)
		var told := []
		home.option_chosen.connect(func (a, _b, c): told.append([a, c]))
		home.activated.connect(func (a, _b): told.append(["behind", a]))
		for f in 3: await process_frame
		var all := Rect2(0, 0, 1280, 800)
		var under := func ():
			home.hits.clear()
			for what in ["tile", "button", "column", "row", "play", "bar", "profile", "exit"]: home.hits.append([all, what, 0])
			for i in home.menu.size(): home.hits.append([Rect2(900, 300 + i*64, 330, 54), "menu", i])
		home.ask_exit()
		under.call()
		click(home, Vector2(1000, 320))
		expect(told == [["exit", "quit"]] and home.menu.is_empty(), kind + ": Yes means yes and nothing else " + str(told))
		told.clear()
		home.ask_exit()
		under.call()
		click(home, Vector2(1000, 380))
		expect(told == [["exit", "stay"]], kind + ": No, too")
		told.clear()
		home.ask_exit()
		under.call()
		click(home, Vector2(300, 600))
		expect(told.is_empty() and home.menu.is_empty() and not home.launching, kind + ": a tap beside it only puts it away")
		home.ask_exit()
		var at = [home.get("index"), home.get("col"), str(home.get("rows"))]
		for w in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			var e := InputEventMouseButton.new()
			e.button_index = w
			e.pressed = true
			home._gui_input(e)
		expect(at == [home.get("index"), home.get("col"), str(home.get("rows"))], kind + ": the wheel turns nothing behind it")
		home.queue_free()
	quit(failures)
