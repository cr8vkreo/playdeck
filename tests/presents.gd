extends SceneTree
# "CR8V GAMES presents" ends by itself, goes at any button, and that button chooses nothing in the menu. GAME=name
var g: Node
var bad := 0
func ok(yes: bool, what: String) -> void: if not yes: bad += 1; print("WRONG  ", what)
func wait(n: int) -> void: for i in n: await process_frame
func _initialize() -> void: go.call_deferred()
func page() -> String: return "%s %s %s" % [g.mode, g.menu.name() if g.menu.has_method("name") else g.menu.get("page"), g.menu.at]
func show_() -> Object: g.presents = load("res://presents.gd").play(g, g.band if "band" in g else g.sounds); return g.presents
func ev(kind: String, down: bool) -> InputEvent:
	var e: InputEvent
	match kind:
		"pad", "stick": e = InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_A if kind == "pad" else JOY_BUTTON_LEFT_STICK
		"key": e = InputEventKey.new(); e.keycode = KEY_ENTER; e.physical_keycode = KEY_ENTER
		"click": e = InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.position = Vector2(200, 400); e.global_position = e.position
		"touch": e = InputEventScreenTouch.new(); e.position = Vector2(200, 400)
	e.pressed = down; return e
func go() -> void:
	Engine.max_fps = 0
	g = load("res://Ring.tscn").instantiate(); if "launcher" in g: g.launcher = {home = func () -> void: pass}
	root.add_child(g); await wait(6)
	ok(g.presents == null, "it plays where there is no screen")
	ok(g.is_processing() and g.is_processing_input(), "the game does not run by itself")
	var was := page(); var p := show_(); await wait(30)
	ok(not g.is_processing() and not g.is_processing_input(), "the menu listens behind it")
	var long: float = p.LONG; var n := 0
	ok(long + p.OUT <= 3.6, "it takes %.1f s" % (long + p.OUT))
	while is_instance_valid(p) and n < 400: await process_frame; n += 1
	ok(absf((n + 30) / 60.0 - long - 0.35) < 0.6, "gone after %.2f s" % ((n + 30) / 60.0)); ok(g.is_processing() and g.is_processing_input(), "the menu does not wake"); ok(page() == was, "the menu moved: " + page())
	for kind: String in ["pad", "key", "click", "touch"]:
		p = show_(); await wait(12); Input.parse_input_event(ev(kind, true)); await wait(3)
		ok(p.out >= 0.0, kind + " does not skip it"); await wait(6); ok(not g.is_processing_input(), "the menu hears that " + kind)
		Input.parse_input_event(ev(kind, false)); await wait(50)
		ok(not is_instance_valid(p) and g.is_processing_input(), "still there after " + kind); ok(page() == was, kind + " also chose: " + page())
	p = show_(); await wait(12); Input.parse_input_event(ev("stick", true)); await wait(2); Input.parse_input_event(ev("stick", false)); await wait(3); ok(p.out < 0.0, "a stick's button does something")
	if g.has_method("online"): p.cut(); await wait(2); ok(not is_instance_valid(p) and g.is_processing(), "it keeps the other player waiting"); p = show_(); await wait(3)
	g.queue_free(); await wait(4)          # leaving in the middle of it
	print("PRESENTS ", OS.get_environment("GAME"), " ALL GOOD" if bad == 0 else " wrong: %d" % bad); quit(bad)
