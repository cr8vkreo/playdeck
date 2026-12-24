extends SceneTree
# CR8V Scraps, played by the computer. PART = levels:0 .. | moves | code | ...
const Tiles := preload("tiles.gd"); const Stage := preload("stage.gd"); const Brain := preload("brain.gd"); const Pal := preload("pal.gd"); const Games := preload("games.gd"); const Party := preload("party.gd")
var bad := 0
func expect(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("WRONG  ", what)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var part := OS.get_environment("PART"); var one := part.get_slice(":", 0)
	match one:
		"levels": levels(part.get_slice(":", 1))
		"minis": minis(part.get_slice(":", 1))
		"board": await board()
		"maker": await maker()
		"menus": await menus()
		"keys": await keys()
	await process_frame; print("SCRAPS ", part, " ALL GOOD" if bad == 0 else " %d WRONG" % bad); quit(mini(bad, 1))
func levels(which: String) -> void:
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json"))
	for i in which.split(","):
		var d := Tiles.check(all[int(i)]); expect(not d.is_empty() and Tiles.trouble(d) == "", "level is sound"); var s := Stage.new(); s.load_(d, 1); expect(s.golds.size() == 3, "%s has three gold buttons, not %d" % [d.name, s.golds.size()]); var a: Variant = s.pals[0]; a.brain = Brain.new(s, a); a.brain.quick = OS.has_environment("QUICK"); var told := Time.get_ticks_msec(); var where := {}; var most := 0.0; var warp := OS.get_environment("WARP"); if warp != "": a.p = Vector2(float(warp.get_slice(",", 0)), float(warp.get_slice(",", 1))); s.eye = a.p; s.spot = a.p
		while s.time < float(OS.get_environment("MOST") if OS.has_environment("MOST") else "240") and s.state == "on" and Time.get_ticks_msec() - told < 80000:
			var before: int = s.pops; var q: Vector2 = a.p; s.step(1.0 / 60.0); most = maxf(most, a.p.x)
			if OS.has_environment("TRACE") and Engine.get_process_frames() >= 0 and int(s.time * 60.0) % 12 == 0: print("%.1f  %.1f,%.1f v %.1f,%.1f %s g%d plan %s t%.2f way %.0f near %.1f bored %.1f" % [s.time, a.p.x, a.p.y, a.v.x, a.v.y, a.state, int(a.ground), a.brain.plan, a.brain.t, a.brain.side, a.brain.near(a.p), a.brain.bored])
			if s.pops > before: var k := "%d,%d" % [q.x, q.y]; where[k] = where.get(k, 0) + 1
		s.let_go.call_deferred(); expect(s.state == "won", "%s can be finished (got to %.0f of %d, now at %s)" % [d.name, most, s.w, a.p]); print("level %s  %s  %.0fs  pops %d  buttons %d  gold %s  took %.1fs %s" % [i, d.name, s.time, s.pops, s.buttons, s.got, (Time.get_ticks_msec() - told) / 1000.0, where])

func minis(which: String) -> void:
	for id in which.split("+"):
		var s := Stage.new(); s.load_(Games.level(id), 4); var g := Games.new(); g.start(id, s, 7); for a: Variant in s.pals: a.brain = Brain.new(s, a); a.brain.quick = true; a.brain.slip = 0.08 if id == "pegs" else 0.25
		g.wait = 0.0; while s.time < 100.0 and not g.over: s.step(1.0 / 60.0)
		expect(g.over, id + " ends"); var p: Array = g.places(); expect(p.size() == 4 and p.min() == 0 and p.max() <= 3, id + " puts everybody in a place: %s" % [p]); print("mini ", id, "  %.0fs  %s  %s" % [s.time, range(4).map(func (i: int) -> String: return g.shown(i)), p])
var r: Node3D
func up() -> void:
	r = load("res://Ring.tscn").instantiate(); root.add_child(r); await process_frame; r.sounds.volume(0.0, 0.0)
func tap(key: int, uni := 0) -> void:
	for on: bool in [true, false]: var e := InputEventKey.new(); e.physical_keycode = key; e.keycode = key; e.pressed = on; e.unicode = uni if on else 0; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame; await process_frame
func hold(key: int, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = key; e.keycode = key; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func pad(dev: int, b: int) -> void:
	for on: bool in [true, false]: var e := InputEventJoypadButton.new(); e.device = dev; e.button_index = b; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame; await process_frame
func click(p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for on: bool in [true, false]: var e := InputEventMouseButton.new(); e.button_index = button; e.pressed = on; e.position = p; e.global_position = p; root.push_input(e); await process_frame; await process_frame
func to(key: String) -> void:
	for i in r.menu.rows.size(): if r.menu.rows[i].key == key: r.menu.at = i; return
	expect(false, "there is a row " + key + " on " + r.menu.name())
# A whole short party with nobody at the controls.
func board() -> void:
	await up(); r.seats[0].cpu = true; r.lay_out(5); var seen := {}; var minis_ := 0
	for i in 60 * 900:
		if r.mode == "podium": break
		if r.mode == "game" and r.stage.rule and not r.stage.rule.over: minis_ += 1; r.stage.rule.wait = 0.0; r.stage.rule.over = true; r.stage.rule.after = 9.0
		seen[r.party.state] = true; r._process(1.0 / 60.0) if i % 40 else await process_frame
	expect(r.mode == "podium", "a party of five rounds comes to an end, not " + r.mode + " " + r.party.state); expect(minis_ == 5, "a small game every round: %d" % minis_); for k in ["intro", "roll", "rolled", "walk", "land", "wheel", "card", "mini", "pay"]: expect(seen.has(k), "the party goes through " + k)
	expect(r.seats.size() == 4, "four at the table"); await tap(KEY_ENTER); expect(r.mode == "menu" and r.seats.size() == 1, "afterwards everybody is home again"); print("board ", r.seats.size(), " states ", seen.keys())
# Building with the keys, saving, handing over, trying out.
func maker() -> void:
	await up(); r.set_.low = true; r.open_maker(0); await process_frame; expect(r.mode == "maker", "the table is open"); var m: Variant = r.maker
	m.take("B"); m.cur = Vector2(9, 6); await hold(KEY_SPACE, true); await hold(KEY_SPACE, false); expect(m.at(Vector2i(9, 6)) == "B", "Space puts a block down, not '%s'" % m.at(Vector2i(9, 6)))
	await tap(KEY_Z); expect(m.at(Vector2i(9, 6)) == ".", "Z takes it back"); await hold(KEY_SPACE, true); await hold(KEY_SPACE, false); await hold(KEY_X, true); await hold(KEY_X, false); expect(m.at(Vector2i(9, 6)) == ".", "X rubs it out")
	var was: Vector2 = m.cur; await tap(KEY_RIGHT); expect(m.cur.x > was.x, "the arrows move the frame"); await tap(KEY_2); expect(m.tab() == 1, "2 opens the second drawer"); var h: String = m.hand; await tap(KEY_E); expect(m.hand != h, "E takes the next thing")
	m.take("st3"); m.st.tone = 4; m.cur = Vector2(12, 8); await hold(KEY_SPACE, true); await hold(KEY_SPACE, false); expect(m.data.stickers.size() == 1, "a sticker sticks"); await tap(KEY_TAB); expect(r.menu.name() == "palette" and r.mode == "pause", "Tab shows everything"); expect(r.menu.rows.size() == Tiles.ALL.size() + 26 - 1 or r.menu.rows.size() > 50, "all of it: %d" % r.menu.rows.size()); await tap(KEY_ESCAPE); expect(r.mode == "maker", "and away again, not " + r.mode)
	await tap(KEY_ESCAPE); expect(r.menu.name() == "make", "Escape opens the menu"); to("name"); await tap(KEY_ENTER); expect(r.menu.name() == "name", "the name page"); for i in 30: await tap(KEY_BACKSPACE)
	await tap(KEY_O, 79); await tap(KEY_K, 107); expect(r.menu.word == "Ok", "typing works, not " + r.menu.word); await tap(KEY_ENTER); expect(m.data.name == "Ok", "the name is taken: " + m.data.name); to("theme"); await tap(KEY_ENTER); r.menu.at = 2; await tap(KEY_ENTER); expect(m.data.theme == Tiles.THEMES[2][0], "the look changes")
	to("size"); await tap(KEY_ENTER); var w: int = m.w(); await tap(KEY_RIGHT); expect(m.w() == w + 10, "longer by ten"); await tap(KEY_ESCAPE); to("save"); await tap(KEY_ENTER); expect(r.mine[0].get("name", "") == "Ok" and m.saved, "it is saved")
	to("try"); await tap(KEY_ENTER); expect(r.mode == "game" and r.job == "test", "it can be played, not " + r.mode); await tap(KEY_ESCAPE); to("to_maker"); await tap(KEY_ENTER); expect(r.mode == "maker" and m.data.name == "Ok", "and built on")
	var code := Tiles.to_code(r.mine[0]); var got := Tiles.from_code(code); expect(got.get("rows") == r.mine[0].rows and got.stickers.size() == 1, "the code gives the same level"); for junk in ["", "hello", code.left(40), code + "!!", Tiles.HEAD + Marshalls.raw_to_base64(PackedByteArray([1, 2, 3])), Tiles.HEAD + "A".repeat(200000)]: Tiles.from_code(junk)
	expect(Tiles.from_code("hello").is_empty() and Tiles.from_code(code.left(40)).is_empty(), "nonsense is not a level")
	for i in 40: m.take(Tiles.ALL.keys()[i % Tiles.ALL.size()]); m.cur = Vector2(5 + i, 7); m.paint(true)
	expect(not Tiles.check(m.data).is_empty(), "one of everything is still a level"); r.bench(); await process_frame
	var n: Node3D = load("res://Ring.tscn").instantiate(); root.add_child(n); await process_frame; expect(n.mine[0].get("name", "") == "Ok", "it is still there the next time")
func menus() -> void:
	await up(); r.set_.low = true; expect(r.menu.name() == "main", "opens on the menu"); var i := 0
	for p: String in ["worlds", "minis", "rounds", "mine", "who", "guide", "options", "leave"]:
		r.menu.open("main"); to(p); await tap(KEY_ENTER); expect(r.menu.name() == p, "opens " + p + " not " + r.menu.name()); var all: Array = r.menu.rects(1920.0); expect(all.size() == r.menu.rows.size() and all.size() > 0, p + " has a place for every row")
		for wide: float in [1660.0, 1728.0, 1920.0, 2340.0]:
			all = r.menu.rects(wide); for a in all.size(): expect(all[a].position.x >= 0 and all[a].end.x <= wide and all[a].end.y <= 1080 and all[a].position.y >= 0, "%s row %d is on the screen at %d: %s" % [p, a, wide, all[a]]); for b in a: expect(not all[a].intersects(all[b]), "%s %d and %d do not lie on each other" % [p, a, b])
		# Everything on the page can be reached with the four directions.
		var seen := {0: true}; var todo := [0]; while todo.size() > 0: var at: int = todo.pop_back(); for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: var n: int = r.menu.near(at, d, 1728.0); if not seen.has(n): seen[n] = true; todo.append(n)
		expect(seen.size() == r.menu.rows.size(), p + " reaches %d of %d" % [seen.size(), r.menu.rows.size()]); await tap(KEY_ESCAPE); expect(r.menu.name() == "main", "back from " + p); i += 1
	r.menu.open("main"); to("options"); await tap(KEY_ENTER); await tap(KEY_LEFT); expect(r.set_.sound == 80, "sound down"); await tap(KEY_DOWN); await tap(KEY_DOWN); await tap(KEY_LEFT); expect(r.set_.rumble == false, "left is off"); await tap(KEY_RIGHT); expect(r.set_.rumble == true, "right is on")
	var row: Rect2 = r.menu.rects(r.hud.w)[0]; var way: Rect2 = r.menu.tape(row); await click((way.position + way.size * Vector2(0.4, 0.5)) * r.hud.k); expect(r.set_.sound == 40, "a click on the tape sets it: %d" % r.set_.sound); row = r.menu.rects(r.hud.w)[2]; await click(r.menu.pair(row)[0].get_center() * r.hud.k); expect(r.set_.rumble == false, "a click on OFF is off"); r.set_.rumble = true; r.menu.at = 0; for j in 4: await tap(KEY_RIGHT)
	expect(r.set_.sound == 80, "four steps up: %d" % r.set_.sound); await tap(KEY_ESCAPE)
	# The mouse.
	r.menu.open("main"); await process_frame; var q: Rect2 = r.menu.rects(r.hud.w)[2]; await click(q.get_center() * r.hud.k); expect(r.menu.name() == "minis", "a click opens the small games, not " + r.menu.name())
	r.menu.open("main"); to("worlds"); await tap(KEY_ENTER); r.menu.at = 1; await tap(KEY_ENTER); expect(r.mode == "game" and r.level == 1, "a level starts"); await tap(KEY_ESCAPE); expect(r.mode == "pause", "paused"); await tap(KEY_ESCAPE); expect(r.mode == "game", "on again"); r.stage.got = [true, true, false]; r.took = 61.0; r.stage.state = "won"; r.since = 9.0; for k in 4: await process_frame
	expect(r.mode == "over" and r.gold[1] == [true, true, false] and r.best[1] > 0.0, "the level counts"); expect(r.menu.rows[0].key == "next", "on to the next"); await tap(KEY_ENTER); expect(r.level == 2 and r.mode == "game", "which starts"); await tap(KEY_ESCAPE); to("levels"); await tap(KEY_ENTER); expect(r.mode == "menu" and r.menu.name() == "worlds", "back at the levels")
	r.keep_save(); var n: Node3D = load("res://Ring.tscn").instantiate(); root.add_child(n); await process_frame; expect(n.gold_count() == 2 and n.set_.sound == 80, "kept for the next time")
	var f := ConfigFile.new(); f.set_value("set", "sound", "loud"); f.set_value("set", "music", 9999); f.set_value("who", "looks", [{kind = "x"}, 4]); f.set_value("levels", "gold", [[1, 2, 3], "x"]); f.set_value("levels", "best", ["a", -3.0, INF]); f.save(r.SAVE); n = load("res://Ring.tscn").instantiate(); root.add_child(n); await process_frame; expect(n.set_.music == 100 and n.set_.sound == 90 and n.gold_count() == 0 and n.best[2] == 0.0, "a broken save does no harm")
	var home := [false]; r.launcher.home = func () -> void: home[0] = true
	r.menu.open("main"); to("leave"); await tap(KEY_ENTER); expect(r.menu.rows[r.menu.at].key == "stay", "asks first"); to("leave_now"); await tap(KEY_ENTER); expect(home[0], "and goes home")
# Who sits where, and whose keys move whom.
func keys() -> void:
	await up(); r.set_.low = true; to("who"); await tap(KEY_ENTER); expect(r.menu.name() == "who", "the page"); await tap(KEY_SPACE); r.curs[-1] = 3; await tap(KEY_SPACE); expect(r.seats[0].look.kind == 3, "the keyboard picks the fourth: %s" % r.seats[0].look)
	await pad(0, JOY_BUTTON_A); expect(r.seats.size() == 2 and r.seats[1].dev == 0, "a controller joins"); await pad(1, JOY_BUTTON_A); expect(r.seats.size() == 3, "and another"); var c: int = r.seats[0].look.tone; r.curs[0] = 4 + c; await pad(0, JOY_BUTTON_A); expect(r.seats[1].look.tone == c and r.seats[0].look.tone != c, "two never share a colour")
	await pad(1, JOY_BUTTON_B); expect(r.seats.size() == 2, "B leaves"); to("cpu"); for i in r.menu.rows.size(): if r.menu.rows[i].key == "cpu": r.curs[-1] = i
	await tap(KEY_SPACE); expect(r.seats.size() == 3 and r.seats[2].cpu, "a computer sits down"); await tap(KEY_ESCAPE); expect(r.menu.name() == "main", "done"); r.play_level(0); await process_frame; expect(r.stage.pals.size() == 3 and r.stage.pals[2].brain != null and r.stage.pals[0].brain == null, "three in the level")
	r.stage.pals[1].p.x -= 2.6; var x: float = r.stage.pals[0].p.x; var x1: float = r.stage.pals[1].p.x; await hold(KEY_D, true); for i in 40: await process_frame
	await hold(KEY_D, false); expect(r.stage.pals[0].p.x > x + 1.5, "D runs"); expect(absf(r.stage.pals[1].p.x - x1) < 1.2, "and only the one: %.1f to %.1f, first at %.1f" % [x1, r.stage.pals[1].p.x, r.stage.pals[0].p.x]); for i in 30: await process_frame
	await hold(KEY_SPACE, true); var y: float = r.stage.pals[0].p.y; for i in 14: await process_frame
	expect(r.stage.pals[0].p.y > y + 0.8, "Space jumps"); await hold(KEY_SPACE, false)
	r.start_mini("rain"); expect(r.seats.size() == 4 and r.stage.rule != null, "a small game fills up to four"); r.stage.rule.over = true; r.stage.rule.after = 9.0; r.stage.rule.wait = 0.0; for i in 3: await process_frame
	expect(r.mode == "over", "it ends"); to("levels"); await tap(KEY_ENTER); expect(r.seats.size() == 3 and r.menu.name() == "minis", "and the filler goes home: %d" % r.seats.size())
