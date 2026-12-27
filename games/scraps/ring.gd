extends Node3D
# CR8V Scraps. A world of felt, cardboard and thread for one to four: ten levels, a board game, and a table to build your own.
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const Tiles := preload("tiles.gd"); const Stage := preload("stage.gd"); const Brain := preload("brain.gd"); const Show := preload("show.gd"); const Board := preload("board.gd"); const Party := preload("party.gd"); const Games := preload("games.gd"); const Maker := preload("maker.gd"); const Menu := preload("menu.gd"); const Hud := preload("hud.gd"); const Pads := preload("pads.gd"); const Sounds := preload("sounds.gd"); const Icons := preload("icons.gd"); const Doll := preload("doll.gd"); const Props := preload("props.gd")
const Cups := preload("cups.gd")
const SAVE := "user://scraps.cfg"; const MINE := "user://scraps_levels.cfg"; const TONES := Props.TONES; const SLOTS := 11
var launcher := {}               # filled by CR8V Station: {home = Callable, ...}
var set_ := {sound = 90, music = 60, rumble = true, low = false}
var mode := "menu"; var job := "demo"; var levels: Array = []; var level := 0; var gold: Array = []; var best: Array = []; var mine: Array = []; var slot := 0
var seats: Array = [{dev = -1, cpu = false, look = {kind = 0, tone = 0, hat = 0}}]; var spare: Array = [{kind = 1, tone = 1, hat = 3}, {kind = 2, tone = 2, hat = 8}, {kind = 3, tone = 3, hat = 1}, {kind = 0, tone = 4, hat = 2}]
var cups := Cups.new(); var curs := {}; var last := -1; var stage: Variant; var show_ := Show.new(); var board: Variant = null; var party: Variant = null; var maker := Maker.new(); var menu := Menu.new(); var hud := Hud.new(); var pads := Pads.new(); var sounds := Sounds.new(); var icons := Icons.new()
var wipe := 0.0; var then := Callable(); var since := 0.0; var took := 0.0; var record := ""; var nav := {}; var lately_pad := false; var filled := 0; var smooth_before := 0; var scale_before := 1.0; var laggy := 0.0; var mouse_down := 0; var foot := 0.0; var held := {}; var last_mini := "rain"
# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode == "game" and job != "demo": pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready() -> void:
	Input.joy_connection_changed.connect(unplugged)
	smooth_before = get_viewport().msaa_3d; scale_before = get_viewport().scaling_3d_scale
	for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://levels.json")): levels.append(Tiles.check(d)); gold.append([false, false, false]); best.append(0.0)
	for i in SLOTS: mine.append({})
	keep_load(); add_child(sounds); add_child(icons); add_child(show_); var layer := CanvasLayer.new(); add_child(layer); hud.ring = self; layer.add_child(hud); menu.ring = self; maker.ring = self; show_.cued_.connect(cue); apply(); for i in seats.size(): icons.seat(i, seats[i].look)
	menu.open("main"); attract(); cups.wake(self); stored()
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
func _exit_tree() -> void:
	if stage: stage.let_go()
	get_viewport().msaa_3d = smooth_before; get_viewport().scaling_3d_scale = scale_before
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "game" and job != "demo" and DisplayServer.get_name() != "headless": pause()
# ---- what is kept
static func look_ok(l: Variant) -> Dictionary: return {kind = clampi(int(l.get("kind", 0)), 0, 3), tone = clampi(int(l.get("tone", 0)), 0, 9), hat = clampi(int(l.get("hat", 0)), 0, Doll.HATS.size() - 1)} if l is Dictionary and [l.get("kind", 0), l.get("tone", 0), l.get("hat", 0)].all(func (v: Variant) -> bool: return v is int or v is float) else {kind = 0, tone = 0, hat = 0}
func keep_load() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) == OK:
		for k: String in set_: var v: Variant = f.get_value("set", k, set_[k]); if typeof(v) == typeof(set_[k]): set_[k] = v
		set_.sound = clampi(set_.sound, 0, 100); set_.music = clampi(set_.music, 0, 100); var l: Variant = f.get_value("who", "looks", []); if l is Array and l.size() >= 1: seats[0].look = look_ok(l[0]); for i in mini(3, l.size() - 1): spare[i] = look_ok(l[i + 1])
		var g: Variant = f.get_value("levels", "gold", []); var b: Variant = f.get_value("levels", "best", [])
		for i in levels.size():
			if g is Array and i < g.size() and g[i] is Array and g[i].size() == 3: gold[i] = g[i].map(func (v: Variant) -> bool: return v is bool and v)
			if b is Array and i < b.size() and b[i] is float and is_finite(b[i]) and b[i] >= 0.0: best[i] = b[i]
	f = ConfigFile.new(); if f.load(MINE) == OK: for i in SLOTS: var c: Variant = f.get_value("levels", str(i), ""); mine[i] = Tiles.from_code(c) if c is String else {}
func keep_save() -> void:
	var f := ConfigFile.new(); for k: String in set_: f.set_value("set", k, set_[k])
	var looks: Array = seats.map(func (s: Dictionary) -> Dictionary: return s.look); looks.append_array(spare); f.set_value("who", "looks", looks.slice(0, 4)); f.set_value("levels", "gold", gold); f.set_value("levels", "best", best); f.save(SAVE)
func keep_levels() -> void:
	var f := ConfigFile.new(); for i in SLOTS: if not mine[i].is_empty(): f.set_value("levels", str(i), Tiles.to_code(mine[i]))
	f.save(MINE)
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0); var v := get_viewport(); Light.picture(v, set_.low, scale_before); show_.low = set_.low; show_.scene.lighter(set_.low); if board: board.sun.shadow_enabled = not set_.low
func leave() -> void:
	keep_save(); if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
static func clocked(t: float) -> String: return "%d:%02d" % [int(t / 60.0), int(t) % 60]
func gold_count() -> int:
	var n := 0; for g: Array in gold: n += g.count(true)
	return n
func next_level() -> int:
	for i in best.size(): if best[i] <= 0.0: return i
	return 0
func who_text() -> String: var n := seats.filter(func (s: Dictionary) -> bool: return not s.cpu).size(); var c := seats.size() - n; return "%d %s%s" % [n, "player" if n == 1 else "players", "" if c == 0 else " and %d computer%s" % [c, "" if c == 1 else "s"]]
func what() -> String: return stage.data.name if job in ["story", "own", "test"] else "Party" if job == "party" else Games.of(last_mini)[1]
func seat_of(d: int) -> int:
	for i in seats.size(): if not seats[i].cpu and seats[i].dev == d: return i
	return -1
# ---- setting the stage. through: the curtain closes, then it happens.
func through(f: Callable) -> void:
	if DisplayServer.get_name() == "headless": f.call(); return
	if then.is_valid(): return
	then = f; sounds.play("puff", 2.0, 0.7)
func put(d: Dictionary, many: int) -> void:
	if stage: stage.let_go()
	stage = Stage.new(); stage.aspect = aspect(); stage.load_(d, many); show_.visible = true; if board: board.visible = false
	show_.set_stage(stage, seats.map(func (s: Dictionary) -> Dictionary: return s.look)); show_.cam.make_current(); pads.forget(); since = 0.0
func brains() -> void: for a: Variant in stage.pals: if job == "demo" or seats[a.seat].cpu: a.brain = Brain.new(stage, a); a.brain.quick = true
func aspect() -> float: var s := get_viewport().get_visible_rect().size; return clampf(s.x / maxf(1.0, s.y), 1.2, 2.4)
func strip() -> void: # the computers that only filled up the table go home
	while filled > 0 and seats.size() > 1: spare.push_front(seats.pop_back().look); filled -= 1
	filled = 0
func fill_up() -> void:
	filled = 0; while seats.size() < 4: seats.append({dev = -9, cpu = true, look = unlike(spare.pop_front() if not spare.is_empty() else {kind = seats.size(), tone = seats.size(), hat = 0})}); filled += 1; icons.seat(seats.size() - 1, seats[-1].look)
func unlike(l: Dictionary) -> Dictionary:
	while seats.any(func (s: Dictionary) -> bool: return s.look.tone == l.tone): l.tone = (l.tone + 1) % 10
	return l
func attract() -> void: job = "demo"; var i := randi() % 7; put(levels[i], maxi(1, seats.size())); brains(); sounds.tune("menu")
func to_menu(p := "main") -> void: through(back_home.bind(p))
func back_home(p: String) -> void:
	strip(); party = null; mode = "menu"; menu.open("main"); hud.slide = 0.0; attract(); if p != "main": menu.go(p)
func stand() -> void:
	job = "stand"; var d := Tiles.blank(24, 14); put(d, seats.size()); stage.hold = true; stage.span = 8.8; stage.eye = Vector2(12.0, 2.12); for i in seats.size(): stage.pals[i].p = Vector2(stand_x(i), 2.0)
func stand_x(i: int) -> float: return 12.0 + (i - 1.47) * 310.0 / 1080.0 * (8.8 / stage.aspect)
func play_level(i: int) -> void: through(func () -> void: level = i; job = "story"; begin(levels[i]))
func play_own() -> void: through(func () -> void: job = "own"; begin(mine[slot]))
func begin(d: Dictionary, from := Vector2(-1, -1)) -> void:
	put(d, seats.size()); if from.x >= 0.0: for a: Variant in stage.pals: a.p = from
	if from.x >= 0.0: stage.spot = from; stage.eye = from + Vector2(2, 3)
	brains(); mode = "game"; sounds.tune(d.theme); hud.shout(d.name, "Level %d" % (level + 1) if job == "story" else "by " + d.by if d.by != "" else "")
func once_more() -> void: through(func () -> void: begin(stage.data) if job != "mini" else mini_now(last_mini))
func after_level(k: String) -> void:
	if job == "party": to_menu(); return
	if k == "next": play_level(level + 1); return
	if job == "test": to_maker(); return
	to_menu({story = "worlds", own = "mine", mini = "minis"}.get(job, "main"))
func start_mini(id: String) -> void: through(func () -> void: job = "mini"; fill_up(); mini_now(id))
func mini_now(id: String) -> void:
	last_mini = id; put(Games.level(id), 4); var g := Games.new(); g.start(id, stage); brains(); for a: Variant in stage.pals: if a.brain: a.brain.slip = 0.08 if id == "pegs" else 0.25
	mode = "game"; hud.call_.age = 9.0; sounds.tune("party")
func start_party(n: int) -> void: through(lay_out.bind(n))
func lay_out(n: int) -> void:
	job = "party"; fill_up(); party = Party.new(); if board == null: board = Board.new(); add_child(board); board.sun.shadow_enabled = not set_.low
	party.said.connect(heard); party.start(seats, n); board.set_party(party, seats.map(func (s: Dictionary) -> Dictionary: return s.look)); to_board(); sounds.tune("party")
func to_board() -> void: mode = "board"; show_.visible = false; board.visible = true; board.cam.make_current(); show_.scene.build("meadow", 10, 10, set_.low, true); show_.built = ""; show_.scene.env.environment.background_color = Color("6b4a35"); show_.scene.env.environment.fog_enabled = false; pads.forget()
func heard(k: String, more: Variant) -> void:
	board.cue(k, more)
	match k:
		"plus", "minus", "spool", "hop", "present", "spring": sounds.play(k)
		"rolled": sounds.play("dice")
		"wheel": sounds.play("again", 0.0, 1.2)
		"card": sounds.play("go")
		"mini": through(func () -> void: mini_now(party.game))
		"pay": sounds.play("win")
		"end": party_cups(); mode = "podium"; menu.open("podium"); since = 0.0; sounds.duck = 3.0; sounds.play("win")
func pause() -> void: var was := mode; mode = "pause"; held = {was = was}; menu.open("make" if was == "maker" else "pause"); hud.slide = 0.0; sounds.pick()
func resume() -> void: mode = held.get("was", "game"); pads.forget(); sounds.pick(true)
# ---- building
func open_maker(i: int) -> void: through(func () -> void: slot = i; var d: Dictionary = mine[i] if not mine[i].is_empty() else Tiles.blank(); maker.open(d, i); job = "make"; mode = "maker"; bench())
func to_maker() -> void: through(func () -> void: job = "make"; mode = "maker"; maker.stale = true; bench())
func bench() -> void: maker.stale = false; var at: float = sounds.since; put(maker.data, 1); stage.foes.map(func (f: Variant) -> void: f.awake = false); maker.stage = stage; stage.hold = true; maker.view(0.0); sounds.since = at; sounds.tune(maker.data.theme)
func test_level(here: bool) -> void:
	var t := Tiles.trouble(maker.data); if t != "" and not (here and "start" in t): hud.tell(t); return
	var d: Dictionary = maker.data.duplicate(true); if not "P" in "".join(d.rows): var c := Vector2i(maker.cur); var y: int = d.rows.size() - 1 - c.y; d.rows[y] = d.rows[y].substr(0, c.x) + "P" + d.rows[y].substr(c.x + 1)
	through(func () -> void: job = "test"; begin(d, maker.cur + Vector2(0.5, 0.0) if here else Vector2(-1, -1)))
func save_level() -> bool:
	var d := Tiles.check(maker.data); if d.is_empty(): hud.tell("That did not work"); return false
	mine[maker.slot] = d; maker.saved = true; keep_levels(); cups.win("maker"); hud.tell("Saved"); sounds.play("half"); return true
func leave_maker() -> void: to_menu("mine")
func share(d: Dictionary) -> void: cups.win("share"); DisplayServer.clipboard_set(Tiles.to_code(d)); hud.tell("The code is copied. Paste it into a chat")
func paste() -> void:
	var d := Tiles.from_code(DisplayServer.clipboard_get()); if d.is_empty(): hud.tell("There is no level code to paste"); sounds.play("no"); return
	for i in SLOTS: if mine[i].is_empty(): mine[i] = d; keep_levels(); hud.tell("%s is in your levels" % d.name); sounds.play("half"); menu.fill(); return
	hud.tell("No room left. Throw one away first")
# ---- one picture
func cue(k: String, _at: Vector2, more: Variant) -> void:
	if job == "demo" or mode == "maker": return
	sounds.cue(k, more); if k in ["button", "gold"]: hud.pop = 1.0
	if k in ["slam", "pop", "ouch", "boom", "clang"] and set_.rumble: for s: Dictionary in seats: if not s.cpu: pads.rumble(last if s == seats[0] and s.dev < 0 and seat_of(last) < 0 else s.dev, 0.2, 0.6, 0.15)
	if k == "finish": won()
func won() -> void: since = 0.0; took = stage.time
func _process(dt: float) -> void:
	dt = minf(dt, 0.05); since += dt; ease_off(dt); curtain(dt); steer(); sounds.step(dt, mode == "pause"); stage.aspect = aspect()
	match mode:
		"menu":
			if job == "demo": demo(dt)
			elif job == "stand": stand_step(dt)
		"game": play(dt)
		"board": roll(dt)
		"podium": party.t += dt; board.step(dt)
		"over": stage.step(dt); show_.step(dt)
		"maker": build_step(dt)
	hud.tick(dt)
func curtain(dt: float) -> void:
	if then.is_valid():
		wipe = minf(1.0, wipe + dt * 3.6); if wipe >= 1.0: var f := then; then = Callable(); f.call()
	else: wipe = maxf(0.0, wipe - dt * 2.8)
func demo(dt: float) -> void: stage.step(dt); show_.step(dt); if (stage.state == "won" and stage.since > 2.5 or stage.time > 70.0) and not then.is_valid(): attract()
func stand_step(dt: float) -> void:
	for i in seats.size(): stage.pals[i].v.x = clampf((stand_x(i) - stage.pals[i].p.x) * 6.0, -4.0, 4.0); if absf(stand_x(i) - stage.pals[i].p.x) < 0.15: stage.pals[i].face = 0.35
	stage.step(dt); show_.step(dt)
func read_all() -> void: for i in seats.size(): stage.wishes[i] = pads.read_seat(i, seats) if not seats[i].cpu else {}
func play(dt: float) -> void:
	read_all(); var g: Variant = stage.rule
	if g and g.wait > 0.0:
		var was := ceili(g.wait); g.wait -= dt; if ceili(g.wait) != was and g.wait > 0.0: sounds.play("beep")
		if g.wait <= 0.0: sounds.play("go")
		show_.step(dt); return
	stage.step(dt); show_.step(dt); feet(dt)
	if g and g.over and g.after > 2.2 and not then.is_valid(): end_mini(g)
	elif g == null and stage.state == "won" and since > 2.6: finish()
func feet(dt: float) -> void: foot -= dt; if foot <= 0.0: for a: Variant in stage.pals: if a.ground and absf(a.v.x) > 2.0 and a.brain == null: foot = 1.2 / maxf(3.0, absf(a.v.x)); sounds.play("step"); return
func end_mini(g: Variant) -> void:
	if job == "party": var p: Array = g.places(); through(func () -> void: to_board(); party.result(p)); return
	mode = "over"; since = 0.0; menu.open("over"); hud.slide = 0.0; var at: Array = g.places()
	if range(seats.size()).any(func (i: int) -> bool: return not seats[i].cpu and at[i] == 0) and at.max() > 0: cups.win("mini"); if cups.one_of("minis", last_mini) >= Games.LIST.size(): cups.win("every_mini")
	cups.keep()
# What the levels are worth, also what was done before there were trophies.
func stored() -> void:
	if best.any(func (t: float) -> bool: return t > 0.0): cups.win("first_level")
	if gold.any(func (g: Array) -> bool: return g.all(func (v: bool) -> bool: return v)): cups.win("three_gold")
	if gold_count() >= 15: cups.win("fifteen")
	if gold_count() >= levels.size() * 3: cups.win("all_gold")
	if best.all(func (t: float) -> bool: return t > 0.0): cups.win("every_world")
func party_cups() -> void: cups.win("party"); if not seats[party.rank()[0]].cpu: cups.win("spools")
func finish() -> void:
	mode = "over"; since = 0.0; record = ""; hud.slide = 0.0
	if job == "story":
		var fresh := false; for i in 3: if stage.got[i] and not gold[level][i]: gold[level][i] = true; fresh = true
		if best[level] <= 0.0 or took < best[level]: record = "First time through" if best[level] <= 0.0 else "Your fastest"; best[level] = took
		elif fresh: record = "New gold button"
		keep_save(); stored(); if seats.filter(func (s: Dictionary) -> bool: return not s.cpu).size() > 1: cups.win("together")
	if job in ["test", "own"]: cups.win("proven")
	if job == "test": to_maker(); return
	menu.open("over")
func roll(dt: float) -> void:
	var press := false; var way := 0; var i: int = party.now
	for j in seats.size(): if not seats[j].cpu: var r: Dictionary = pads.read_seat(j, seats); if j == i or not party.state in ["roll", "offer", "rolled", "walk"]: press = press or r.jumped; way = int(signf(r.x)) if absf(r.x) > 0.5 else way
	if not then.is_valid(): party.step(dt, press, way)
	board.step(dt)
func build_step(dt: float) -> void:
	var d := Vector2i.ZERO; var go := false; var rub := false; var typed: bool = hud.note_age < 0.0
	for q: Dictionary in [pads.raw(-1)] + Pads.all().map(func (j: int) -> Dictionary: return pads.raw(j)):
		if absf(q.x) > 0.5: d.x = int(signf(q.x))
		if absf(q.y) > 0.5: d.y = int(signf(q.y))
	go = Pads.k(KEY_SPACE) or Pads.k(KEY_ENTER) or mouse_down == 1; rub = Pads.k(KEY_X) or Pads.k(KEY_DELETE) or mouse_down == 2; var z := 0.0; var s := 0.0; var turn := 0.0
	for j in Pads.all(): go = go or Input.is_joy_button_pressed(j, JOY_BUTTON_A); rub = rub or Input.is_joy_button_pressed(j, JOY_BUTTON_X); s += Input.get_joy_axis(j, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(j, JOY_AXIS_TRIGGER_LEFT); z += Pads.bend(Input.get_joy_axis(j, JOY_AXIS_RIGHT_Y))
	if maker.hand.begins_with("st"):
		maker.st.size = clampf(maker.st.size + s * dt * 2.5, 0.6, 5.0); for j in Pads.all(): turn += float(Input.is_joy_button_pressed(j, JOY_BUTTON_LEFT_SHOULDER)) - float(Input.is_joy_button_pressed(j, JOY_BUTTON_RIGHT_SHOULDER))
	else: z -= s
	if maker.hand.begins_with("st"): turn += float(Pads.k(KEY_Q)) - float(Pads.k(KEY_E)); maker.st.turn = fposmod(maker.st.turn + turn * dt * 2.4, TAU)
	maker.span = clampf(maker.span * (1.0 + z * dt), 17.0, 52.0); maker.step(dt, d, go, go and not held.get("go", false), rub, rub and not held.get("rub", false)); held.go = go; held.rub = rub
	if maker.stale and not (go or rub) or maker.stale and since > 0.15: since = 0.0; bench()
	show_.step(dt)
# ---- Pressing things outside play
func _input(e: InputEvent) -> void:
	Pads.meet(e)
	Signs.meet(e)
	if e is InputEventKey or e is InputEventMouseButton: last = -1
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: last = e.device
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: lately_pad = true
	elif e is InputEventKey or e is InputEventMouseButton or e is InputEventMouseMotion and e.relative.length() > 4.0: lately_pad = false
	if then.is_valid() or e is InputEventJoypadMotion or (e.is_pressed() and e.is_echo() and menu.name() != "name"): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1; var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1; var stop := key == KEY_ESCAPE or btn == JOY_BUTTON_START
	if mode in ["game", "board"]:
		if stop: pause()
		return
	if mode == "maker": maker_key(e, key, btn); return
	if e is InputEventMouse: mouse(e); return
	if menu.name() == "name" and e is InputEventKey and e.pressed: typing(e, key); return
	if menu.name() == "who": who_key(e, key, btn); return
	if menu.name() == "mine" and (key == KEY_V or btn == JOY_BUTTON_Y): paste(); return
	if menu.name() == "palette" and (key == KEY_TAB or btn == JOY_BUTTON_Y): resume(); return
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or btn == JOY_BUTTON_A: menu.press()
	elif key in [KEY_ESCAPE, KEY_BACKSPACE] or btn == JOY_BUTTON_B or (btn == JOY_BUTTON_START and mode == "pause"): menu.back()
func typing(e: InputEventKey, key: int) -> void:
	if key == KEY_BACKSPACE: menu.rub()
	elif key in [KEY_ENTER, KEY_KP_ENTER]: menu.at = menu.rows.size() - 1; menu.press()
	elif key == KEY_ESCAPE: menu.back()
	elif e.unicode >= 32: menu.letter(char(e.unicode))
# Everybody has a pointer of their own on the page where you choose who you are.
func who_key(e: InputEvent, key: int, btn: int) -> void:
	var d := e.device if btn >= 0 else -1; var half := -2 if key in [KEY_SPACE, KEY_J, KEY_F] else -3 if key in [KEY_ENTER, KEY_KP_ENTER] else -1
	if seat_of(-2) >= 0 and btn < 0: d = half if half != -1 else -2
	var yes := btn == JOY_BUTTON_A or key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]; var no := btn == JOY_BUTTON_B or key in [KEY_ESCAPE, KEY_BACKSPACE]; if btn < 0 and key < 0: return
	if btn == JOY_BUTTON_START: menu.back(); keep_save(); return
	if yes:
		if seat_of(d) < 0 and btn < 0 and seat_of(-1) < 0 and seat_of(-2) < 0: d = -1
		# A second pair of hands on the same keyboard: the arrows' own jump key.
		if d == -1 and key in [KEY_ENTER, KEY_KP_ENTER] and seat_of(-1) >= 0 and seats.size() < 4 and Pads.k(KEY_SHIFT): seats[seat_of(-1)].dev = -2; curs[-2] = curs.get(-1, 0); curs.erase(-1); d = -3
		if seat_of(d) < 0: join(d); return
		chosen(d, curs.get(d, 0))
	elif no:
		if seat_of(d) > 0: part(seat_of(d)); curs.erase(d)
		else: menu.back(); keep_save()
# Alone, you are whatever you hold when you open the page.
func seat_me() -> void: if seats.size() == 1: seats[0].dev = last
func join(d: int) -> void:
	var c := seats.filter(func (s: Dictionary) -> bool: return s.cpu)
	# A controller takes over from a keyboard nobody has touched.
	if seats.size() == 1 and d >= 0 and seats[0].dev == -1 and not curs.has(-1): seats[0].dev = d; curs[d] = 0; sounds.play("free"); return
	if seats.size() >= 4 and c.is_empty(): sounds.play("no"); return
	if seats.size() >= 4: var i := seats.find(c[-1]); seats[i].cpu = false; seats[i].dev = d
	else: seats.append({dev = d, cpu = false, look = unlike(spare.pop_front() if not spare.is_empty() else {kind = 0, tone = 0, hat = 0})})
	curs[d] = clampi(seat_of(d), 0, 3); sounds.play("free"); crew()
func part(i: int) -> void: if seats.size() > 1: spare.push_front(seats[i].look); seats.remove_at(i); sounds.play("pop", -4.0); crew()
func crew() -> void:
	for i in seats.size(): icons.seat(i, seats[i].look)
	if menu.name() == "who": stand(); for a: Variant in stage.pals: if a.seat == seats.size() - 1: a.v.y = 9.0
func chosen(d: int, i: int) -> void:
	var q: Dictionary = menu.rows[i]; var j := seat_of(d); if j < 0: return
	match q.key:
		"done": menu.back(); keep_save()
		"cpu":
			if seats.size() < 4: seats.append({dev = -9, cpu = true, look = unlike(spare.pop_front() if not spare.is_empty() else {kind = 0, tone = 0, hat = 0})}); sounds.play("free"); crew()
			else: sounds.play("no")
		"less":
			if seats.size() > 1 and seats.size() - 1 != j: part(seats.size() - 1)
			else: sounds.play("no")
		_:
			if q.key == "tone": for o in seats.size(): if o != j and seats[o].look.tone == q.n: seats[o].look.tone = seats[j].look.tone; redress(o)
			seats[j].look[q.key] = q.n; redress(j); sounds.play("put"); stage.pals[j].v.y = 8.0; stage.pals[j].ground = false
func redress(i: int) -> void: show_.dolls[i].dress(seats[i].look); icons.seat(i, seats[i].look)
func maker_key(e: InputEvent, key: int, btn: int) -> void:
	if e is InputEventMouse:
		var p: Vector2 = hud.make_input_local(e).position / hud.k
		if e is InputEventMouseButton:
			if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				for q: Array in hud.bar(): if q[0].has_point(p): bar_press(q); return
			if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: mouse_down = (1 if e.button_index == MOUSE_BUTTON_LEFT else 2) if e.pressed else 0
			if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var up := 1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0; if maker.hand.begins_with("st") and not Input.is_key_pressed(KEY_CTRL): maker.st.size = clampf(maker.st.size + up * 0.2, 0.6, 5.0)
				else: maker.span = clampf(maker.span * (1.0 - up * 0.08), 17.0, 52.0)
		if p.y < 890.0 or mouse_down: var c := cell(e.position); if c.x >= 0.0 and c.y >= 0.0 and c.x < maker.w() and c.y < maker.h(): maker.cur = c.floor() if not maker.hand.begins_with("st") else c - Vector2(0.5, 0.5)
		return
	if key == KEY_ESCAPE or btn == JOY_BUTTON_START: pause()
	elif key == KEY_TAB or btn == JOY_BUTTON_Y: pause(); menu.trail = ["palette"]; menu.go("palette"); menu.trail = ["palette"]
	elif key == KEY_Z or btn == JOY_BUTTON_B: sounds.play("wipe" if maker.undo() else "no")
	elif key == KEY_T or btn == JOY_BUTTON_BACK: test_level(false)
	elif not maker.hand.begins_with("st") and (key in [KEY_Q, KEY_E] or btn in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]): maker.next(-1 if key == KEY_Q or btn == JOY_BUTTON_LEFT_SHOULDER else 1); sounds.pick()
	elif key >= KEY_1 and key <= KEY_5: maker.take(maker.items(key - KEY_1)[0]); sounds.pick()
func bar_press(q: Array) -> void:
	sounds.pick(); match q[1]:
		"tab": maker.take(maker.items(q[2])[0])
		"item": maker.take(q[2])
		"all": pause(); menu.go("palette"); menu.trail = ["palette"]
func cell(p: Vector2) -> Vector2: var c: Camera3D = show_.cam; var o := c.project_ray_origin(p); var d := c.project_ray_normal(p); return Vector2(-1, -1) if absf(d.z) < 0.001 else Vector2(o.x + d.x * (0.62 - o.z) / d.z, o.y + d.y * (0.62 - o.z) / d.z)
func mouse(e: InputEvent) -> void:
	var p: Vector2 = hud.make_input_local(e).position / hud.k; if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: menu.back(); return
	var all: Array = menu.rects(hud.w)
	for i in all.size():
		if not all[i].has_point(p): continue
		var tap: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if menu.name() == "who":
			var d: int = seats[0].dev; curs[d] = i; if tap: chosen(d, i)
			return
		if menu.at != i: menu.at = i; sounds.pick()
		if tap:
			if menu.rows[i].get("turns", false): menu.tap(p)
			else: menu.press()
		return
func steer() -> void:
	if mode in ["game", "board", "maker"]: nav.clear(); return
	var all: Array = [-1] + Pads.all(); if menu.name() == "who" and seat_of(-2) >= 0: all = [-2, -3] + Pads.all()
	for d: int in all:
		var q := pads.raw(d); var v := Vector2i.ZERO; if menu.name() == "name" and d == -1: q.x = float(Pads.k(KEY_RIGHT)) - float(Pads.k(KEY_LEFT)); q.y = float(Pads.k(KEY_UP)) - float(Pads.k(KEY_DOWN))
		if absf(q.y) > 0.55 and absf(q.y) >= absf(q.x): v.y = -int(signf(q.y))
		elif absf(q.x) > 0.55: v.x = int(signf(q.x))
		if v == Vector2i.ZERO: nav.erase(d); continue
		var now := Time.get_ticks_msec(); var o: Dictionary = nav.get(d, {})
		if o.get("v") != v: nav[d] = {v = v, next = now + 330}
		elif now < o.next: continue
		else: o.next = now + 95
		if menu.name() != "who": menu.move(v)
		elif seat_of(d) >= 0: curs[d] = menu.near(curs.get(d, 0), v, hud.w); sounds.pick()
# A computer that cannot keep up gets a softer picture, not a slower game.
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.049: return
	laggy = clampf(laggy + (dt if dt > 0.0215 else -dt * 0.6), 0.0, 4.0); if laggy < 3.0: return
	laggy = 0.0; var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
	elif v.msaa_3d != Viewport.MSAA_DISABLED: v.msaa_3d = Viewport.MSAA_DISABLED
	elif v.scaling_3d_scale > 0.6: v.scaling_3d_scale = 0.6
