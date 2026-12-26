extends SceneTree
# Somebody who presses everything at once: random sticks, buttons and keys through one mode of a game, for minutes. Afterwards nothing may be
# broken: no number that is none, nobody out of the world, the player still listens, the pause opens, and the way home works.
# GAME=name, SETUP=how the mode starts, WHO=where the player is, LIVE="game race" modes in which one plays, SECS=how long, SEED=which hands
const BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_BACK]
const KEYS := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_SHIFT, KEY_CTRL, KEY_E, KEY_Q, KEY_R, KEY_F, KEY_C, KEY_J, KEY_K, KEY_L, KEY_U, KEY_I, KEY_O, KEY_Z, KEY_X, KEY_1, KEY_2, KEY_3, KEY_TAB, KEY_ENTER]
var g: Node; var bad := 0; var dice := RandomNumberGenerator.new(); var held := {}; var keys := {}; var next := {}; var frame := 0; var told := {}; var homes := 0; var who_: Expression; var live_: PackedStringArray; var modes := {}; var shown := {}
func wrong(what: String) -> void:
	if told.has(what): return
	told[what] = 1; bad += 1; print("WRONG  ", what, "  (after %.0f s)" % (frame / 60.0))
func _initialize() -> void: go.call_deferred()
func wait(n: int) -> void: for i in n: await process_frame
func hold(b: int, down: bool) -> void: var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b as JoyButton; e.pressed = down; e.pressure = float(down); Input.parse_input_event(e)
func axis(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
func key(k: int, down: bool) -> void: var e := InputEventKey.new(); e.keycode = k as Key; e.physical_keycode = k as Key; e.pressed = down; Input.parse_input_event(e)
func tap(b: int) -> void: hold(b, true); await wait(3); hold(b, false); await wait(3)
func let_go() -> void:
	for b: int in held: hold(b, false)
	for k: int in keys: key(k, false)
	for a in 6: axis(a, 0.0)
	held.clear(); keys.clear(); next.clear(); await wait(4)
# One frame of it. Whatever is pressed is let go after a while.
func mash(play: bool) -> void:
	for b: int in held.keys(): held[b] -= 1; if held[b] <= 0: held.erase(b); hold(b, false)
	for k: int in keys.keys(): keys[k] -= 1; if keys[k] <= 0: keys.erase(k); key(k, false)
	for s in 4:          # two sticks and two triggers
		next[s] = next.get(s, 0) - 1; if next[s] > 0: continue
		next[s] = dice.randi_range(4, 70) if s != 1 else dice.randi_range(3, 40)
		if s < 2: var v := Vector2.from_angle(dice.randf() * TAU) * (1.0 if dice.randf() < 0.7 else dice.randf()) if dice.randf() < (0.85 if s == 0 else 0.45) else Vector2.ZERO; axis(s * 2, v.x); axis(s * 2 + 1, v.y)
		else: axis(s + 2, 1.0 if dice.randf() < (0.5 if s == 3 else 0.2) else 0.0)
	if dice.randf() < (0.16 if play else 0.07): var b: int = BUTTONS[dice.randi() % BUTTONS.size()]; if not held.has(b): hold(b, true); held[b] = dice.randi_range(2, 26) if dice.randf() < 0.85 else dice.randi_range(60, 160)
	if dice.randf() < 0.025: var k: int = KEYS[dice.randi() % KEYS.size()]; if not keys.has(k): key(k, true); keys[k] = dice.randi_range(2, 30)
	if play and dice.randf() < 0.0016: hold(JOY_BUTTON_START, true); held[JOY_BUTTON_START] = 3
func where() -> Variant: return who_.execute([g], null, false) if who_ else null
static func fine(v: Variant) -> bool: return v.is_finite() if v is Vector2 or v is Vector3 or v is Transform3D else is_finite(v) if v is float else true
func look() -> void:
	var todo: Array = [g]; while not todo.is_empty():
		var n: Node = todo.pop_back(); todo.append_array(n.get_children())
		if n is Node3D and not (n as Node3D).transform.is_finite(): wrong("%s has no place any more" % String(g.get_path_to(n)).left(70))
	var p: Variant = where(); if who_ and not who_.has_execute_failed() and p != null:
		if not fine(p): wrong("the player is nowhere")
		elif (p is Vector2 or p is Vector3) and p.length() > 20000.0: wrong("the player is %.0f m away" % p.length())
		elif p is Vector3 and p.y < -400.0: wrong("the player falls for ever: %s" % p)
func begin() -> void:
	var x := Expression.new(); x.parse(OS.get_environment("SETUP"), ["g"]); x.execute([g]); if x.has_execute_failed(): wrong("the start does not work: " + x.get_error_text())
	for i in 400: await wait(1); if g.mode in live_: return
	wrong("it does not start: mode " + g.mode)
func count() -> int: return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
func go() -> void:
	Engine.max_fps = 0; dice.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 1; seed(dice.seed); live_ = OS.get_environment("LIVE").split(" ", false)
	if OS.get_environment("WHO") != "": who_ = Expression.new(); who_.parse(OS.get_environment("WHO"), ["g"])
	g = load("res://Ring.tscn").instantiate(); if "launcher" in g: g.launcher = {home = func () -> void: homes += 1, feedback = func () -> void: pass}
	if "set_" in g: for k: String in ["sound", "music"]: if k in g.set_: g.set_[k] = 0
	root.add_child(g); await wait(12); if g.mode == "title": g.to_menu("main"); await wait(30)
	var before := count(); await begin(); var secs := float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 90.0; var out := 0; var starts := 1; var played := 0
	while frame < secs * 60.0:
		frame += 1; var play: bool = g.mode in live_; mash(play); await process_frame; modes[g.mode] = modes.get(g.mode, 0) + 1; played += int(play); out = 0 if play else out + 1; if g.mode in ["menu", "pause"]: shown[g.menu.name()] = 1
		if frame % 20 == 0: look()
		if out > 900:          # long enough in menus: the way back has to work for whoever wants it
			await let_go()
			for i in 14:
				if g.mode in live_: break
				await tap(JOY_BUTTON_B); await wait(20)
			if not g.mode in live_: await begin(); starts += 1
			out = 0
	# hands off: does the player still listen?
	await let_go()
	for i in 12:
		if g.mode in live_: break
		await tap(JOY_BUTTON_B); await wait(20)
	if not g.mode in live_: await begin()
	if who_ and g.mode in live_:
		var most := 0.0; var need := float(OS.get_environment("NEED")) if OS.has_environment("NEED") else 0.5
		for i in 16:
			if most > need: break
			if not g.mode in live_: await begin()
			axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); hold(JOY_BUTTON_A, i % 3 == 2); axis(i % 2, 1.0 if i % 4 < 2 else -1.0); var a: Variant = where(); await wait(90); var b: Variant = where(); axis(i % 2, 0.0); hold(JOY_BUTTON_A, false); if typeof(a) == typeof(b) and a != null: most = maxf(most, absf(a - b) if a is float else a.distance_to(b))
		if most <= need and OS.has_environment("DIAG"): var d := Expression.new(); d.parse(OS.get_environment("DIAG"), ["g"]); print(d.execute([g]))
		if most <= need: wrong("the player does not listen any more: %.2f in mode %s at %s" % [most, g.mode, where()])
	await let_go()
	for i in 10:
		if g.mode == "pause": break
		if not g.mode in live_: await tap(JOY_BUTTON_B)
		else: await tap(JOY_BUTTON_START)
		await wait(30)
	if g.mode != "pause": wrong("no pause, mode " + g.mode)
	else:
		homes = 0; g.menu.at = g.menu.rows.size() - 1; await wait(2); await tap(JOY_BUTTON_A)          # the last line always leads home
		for i in 400:
			if g.mode == "menu" or homes > 0 and i > 30: break
			await wait(1)
			if i % 60 == 59: g.menu.at = g.menu.rows.size() - 1; await tap(JOY_BUTTON_A)          # "leave without saving?"
		if g.mode != "menu" and g.mode != "title" and homes == 0: wrong("the way home ends in mode %s, page %s" % [g.mode, g.menu.name()])
	await wait(60); var after := count(); if after > before + 400: wrong("%d more things than before" % (after - before))
	print("MASH ", OS.get_environment("GAME"), " ", OS.get_environment("PART"), " seed ", dice.seed, " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad, ": %.0f s played of %.0f, %d starts, home %d times, things %d -> %d, modes %s, pages %s" % [played / 60.0, frame / 60.0, starts, homes, before, after, modes.keys(), shown.keys()]); g.queue_free(); await wait(3); quit(1 if bad else 0)
