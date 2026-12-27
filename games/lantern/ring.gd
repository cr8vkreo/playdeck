extends Node3D
# Lantern Row. One night, one street, five lanterns that somebody took.
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const Play := preload("play.gd")
const Menu := preload("menu.gd")
const Hud := preload("hud.gd")
const Pads := preload("pads.gd")
const Sounds := preload("sounds.gd")
const Cups := preload("cups.gd")
const Story := preload("story.gd")
const SAVE := "user://lantern.cfg"
const PAR := [170.0, 150.0, 200.0]
var launcher := {}                   # filled by CR8V Station: {home = Callable, ...}
var set_ := {sound = 90, music = 70, rumble = true, shake = true, low = false, invert = false, strikes = true, stick = 5, mouse = 5, ease = 1, hints = true}
var run := {}                        # the story as you left it: {at, from, gifts}
var best := {}                       # chapter -> {marks, time}, night -> wave
var reach := 0                       # the furthest chapter you may pick
var mode := "menu"                   # menu, game, scene, pause, over, result, gift, end
var telling := false                 # the story, one chapter after the other
var offer: Array = []                # three gifts on the shrine
var result := {marks = 0, time = 0.0, hits = 0, best = 0, parries = 0, throws = 0, falls = 0, new = false}
var play := Play.new()
var menu := Menu.new()
var hud := Hud.new()
var pads := Pads.new()
var sounds := Sounds.new()
var cups := Cups.new()
var clock := 0.0
var nav := {}
var laggy := 0.0
var smooth_before := 0
var scale_before := 1.0
var detail_before := 1.0
var curtain := 1.0                   # black over everything
var then := Callable()
var tune := ""
var taught := {}                     # hints you have already followed
var armed := false                   # picked something up in this chapter
var told_falls := 0
var lesson := {}                     # {id, t}
# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode == "game": pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready() -> void:
	Input.joy_connection_changed.connect(unplugged)
	smooth_before = get_viewport().msaa_3d
	scale_before = get_viewport().scaling_3d_scale
	detail_before = get_viewport().mesh_lod_threshold
	keep_load()
	add_child(sounds)
	play.ring = self
	play.sounds = sounds
	play.cups = cups
	add_child(play)
	play.build()
	play.told.connect(told)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.ring = self
	layer.add_child(hud)
	menu.ring = self
	apply()
	behind()
	menu.open("main")
	cups.wake(self)
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
func _exit_tree() -> void:
	get_viewport().msaa_3d = smooth_before
	get_viewport().scaling_3d_scale = scale_before
	get_viewport().mesh_lod_threshold = detail_before
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "game" and DisplayServer.get_name() != "headless": pause()
# ---- what is kept
static func num(v: Variant, lo: float, hi: float) -> float: return clampf(float(v), lo, hi) if (v is float or v is int) and is_finite(float(v)) else lo
func keep_load() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	for k: String in set_:
		var v: Variant = f.get_value("set", k, set_[k])
		if typeof(v) == typeof(set_[k]): set_[k] = v
	set_.sound = clampi(set_.sound, 0, 100)
	set_.music = clampi(set_.music, 0, 100)
	set_.stick = clampi(set_.stick, 1, 10)
	set_.mouse = clampi(set_.mouse, 1, 10)
	set_.ease = clampi(set_.ease, 0, 2)
	reach = int(num(f.get_value("night", "reach", 0), 0, 3))
	var r: Variant = f.get_value("night", "run", {})
	if r is Dictionary and r.has("at"):
		var g: Variant = r.get("gifts", [])
		run = {at = int(num(r.at, 0, 2)), from = 0, gifts = (g as Array).filter(func (n: Variant) -> bool: return n is String and Story.GIFTS.has(n)) if g is Array else []}
		run.falls = int(num(r.get("falls"), 0, 999))
		run.from = int(num(r.get("from"), 0, Story.CHAPTERS[run.at].fights.size() - 1))
	for i in 3:
		var b: Variant = f.get_value("best", str(i), {})
		if b is Dictionary and num(b.get("marks"), 0, 5) > 0.0: best[i] = {marks = int(num(b.marks, 1, 5)), time = num(b.get("time"), 1.0, 99999.0)}
	var n: Variant = f.get_value("best", "night", 0)
	if num(n, 0, 9999) > 0.0: best["night"] = int(num(n, 0, 9999))
	var t: Variant = f.get_value("night", "taught", [])
	if t is Array: for k: Variant in t: if k is String and LESSONS.has(k): taught[k] = true
func keep_save() -> void:
	var f := ConfigFile.new()
	for k: String in set_: f.set_value("set", k, set_[k])
	f.set_value("night", "reach", reach)
	f.set_value("night", "taught", taught.keys())
	if not run.is_empty(): f.set_value("night", "run", run)
	for k: Variant in best: f.set_value("best", str(k), best[k])
	f.save(SAVE)
	cups.keep()
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0)
	var v := get_viewport()
	Light.picture(v, set_.low, scale_before, 1.4)
	play.stage.lighter(set_.low)
	play.fx.few = set_.low
	play.ease_ = set_.ease
# A computer that cannot keep up gets a softer picture, not a slower game.
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.4: return              # one long wait is not a slow computer
	laggy = clampf(laggy + (minf(dt, 0.1) if dt > 0.0215 else -dt * 0.6), 0.0, 4.0)
	if laggy < 3.0: return
	laggy = 0.0
	var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif play.stage.see: play.stage.lighter(true)
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
func buzz(a: float, b: float, t: float) -> void:
	if not set_.rumble or not pads.by_pad: return
	for d: int in Pads.all(): Input.start_joy_vibration(d, a, b, t)
# ---- going places. The picture goes dark, then it happens.
func through(f: Callable) -> void:
	if DisplayServer.get_name() == "headless":
		f.call()
		return
	if then.is_valid(): return
	then = f
func catch_mouse(on: bool) -> void: if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
# Into a chapter, at its start or at the gate you had opened.
func enter(c: int, from := 0) -> void: through(func () -> void:
	hud.clear()
	pads.forget()
	play.with_scenes = true
	play.ease_ = set_.ease
	play.flames = 5
	play.you.gifts = {}
	if telling: for g: String in run.gifts: play.you.gifts[g] = true
	mode = "game"
	armed = false
	told_falls = 0
	play.begin(c, from)
	catch_mouse(true))
func start(e: int) -> void:
	set_.ease = e
	telling = true
	run = {at = 0, from = 0, gifts = [], falls = 0}
	play.seen = {}
	keep_save()
	enter(0)
func go_on() -> void:
	telling = true
	enter(run.at, run.from)
func only(c: int) -> void:
	telling = false
	play.seen = {}
	enter(c)
func again(from := 0) -> void: enter(play.chapter, from)
func behind() -> void:                 # what lies behind the title
	play.with_scenes = false
	play.clear_()
	play.stage.load_("row")
	play.you.visible = true
	play.you.position = Vector3(-0.35, 0, -2.3)
	play.you.yaw = PI
	play.you.riding = false
	play.you.hp = play.you.hp_max
	if play.you.held != "": play.you.lose()
	play.you.ready_ = false
	play.you.wish = {}
	play.you.stand()
	play.you.actor.play("idle", {join = 0.01})
func to_menu(p := "main") -> void: through(func () -> void:
	keep_save()
	mode = "menu"
	hud.clear()
	catch_mouse(false)
	behind()
	menu.open("main")
	if p != "main": menu.go(p))
func leave() -> void:
	keep_save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func pause() -> void:
	if mode != "game": return
	mode = "pause"
	menu.open("pause")
	sounds.play("page", -6.0)
	catch_mouse(false)
func resume() -> void:
	mode = "game"
	pads.forget()
	catch_mouse(true)
func skip() -> void: play.skip()
func page(m: String, p: String) -> void:
	mode = m
	menu.open(p)
	catch_mouse(false)
# ---- what the street says
func told(what: String, more: Variant) -> void:
	match what:
		"scene":
			if mode in ["game", "scene"]: mode = "scene" if more else "game"
			if not more: pads.forget()
		"cleared":
			sounds.play("clear", -4.0)
			sounds.at("gate", play.you.position + Vector3(0, 1, -4), 0.0, 1.0, 0.5)
			if telling:
				run.falls = run.get("falls", 0) + int(play.score.falls) - told_falls
				told_falls = int(play.score.falls)
				run.from = mini(play.done, Story.CHAPTERS[play.chapter].fights.size() - 1)
				keep_save()
		"beaten":
			sounds.soon(0.8, "won", -2.0)
			var f: Node3D = more
			cups.win(f.kind)
			if play.ease_ == 2 and f.kind == "vane": cups.win("master")
		"chapter": chapter_done(more)
		"lost":
			sounds.play("fallen", 0.0)
			page("over", "lost")
		"tide_over":
			if more >= best.get("night", 0) + 1: best["night"] = more
			if more >= 5: cups.win("night5")
			if more >= 10: cups.win("night10")
			if more >= 15: cups.win("night15")
			keep_save()
		"fallen": cups.win("fell")
		"flame": sounds.play("fallen", -8.0)
		"throw": cups.win("thrown")
		"parry":
			cups.win("parry")
			if play.score.parries >= 10: cups.win("parry10")
		"took":
			armed = true
			cups.win("took")
			if cups.one_of("things", play.you.held) >= 4: cups.win("things")
		"palm": cups.win("palm")
	hud.told(what, more)
func chapter_done(c: int) -> void:
	var s: Dictionary = play.score
	var marks := clampi(5 - int(s.falls) - (1 if s.taken > 160.0 else 0) - (1 if s.time > PAR[c] else 0), 1, 5)
	var b: Dictionary = best.get(c, {})
	result = {marks = marks, time = s.time, hits = s.hits, best = s.best, parries = s.parries, throws = s.throws, falls = s.falls, new = b.is_empty() or marks > b.marks or marks == b.marks and s.time < b.time}
	best[c] = {marks = maxi(marks, b.get("marks", 0)), time = minf(s.time, b.get("time", INF))}
	reach = maxi(reach, mini(c + 1, 3))
	if s.falls == 0: cups.win("whole")
	if not armed: cups.win("bare")
	if s.taken < 40.0: cups.win("calm")
	if marks == 5: cups.win("five")
	if s.best >= 30: cups.win("thirty")
	if s.time < PAR[c] * 0.5: cups.win("quick")
	if best.has(0) and best.has(1) and best.has(2) and best[0].marks == 5 and best[1].marks == 5 and best[2].marks == 5: cups.win("fifteen")
	if telling:
		var fell: int = run.get("falls", 0) + int(s.falls) - told_falls
		if c == 2 and fell == 0: cups.win("one")
		if c < 2: run = {at = c + 1, from = 0, gifts = run.gifts, falls = fell}
		else: run = {}
	keep_save()
	page("result", "result")
func after_result() -> void:
	var c: int = play.chapter
	if not telling: to_menu("chapters")
	elif c < 2:
		offer = Story.GIFTS.keys().filter(func (g: String) -> bool: return not g in run.gifts)
		offer.shuffle()
		offer = offer.slice(0, 3)
		page("gift", "gift")
		sounds.play("gift", -2.0)
	else: through(func () -> void:
		play.clear_()
		play.stage.load_("row")
		mode = "scene"
		play.with_scenes = true
		play.show_(Story.END, func () -> void:
			cups.win("home")
			page("end", "end")))
func take_gift(g: String) -> void:
	run.gifts = run.gifts + [g]
	cups.win("gift")
	if cups.one_of("gifts", g) == Story.GIFTS.size(): cups.win("gifts")
	keep_save()
	enter(run.at)
# ---- a word of help at the moment it is of use, until you have done it once or twice
const LESSONS := {strike = "[STRIKE]: flick it at somebody to hit them. Keep it there for a hard one", move = "[MOVE] walk   [LOOK] look around", light = "[LIGHT] quick hit   [HEAVY] hard hit. Mix them", guard = "Hold [GUARD] to cover. Press it just before a blow lands to turn it aside", red = "Red goes through a guard. Step away with [DODGE]", take = "Out of balance: [TAKE] throws them", focus = "The ring is full: [FOCUS] for the open palm", use = "[USE] picks it up. Once more throws it"}
func strikes_now() -> bool: return set_.strikes and play.fight_ >= 0 and play.nearest(play.you, 7.0) != null
func teach(dt: float) -> void:
	if not set_.hints or mode != "game" or play.fall_t >= 0.0:
		lesson = {}
		return
	var y: Node3D = play.you
	if not lesson.is_empty():
		lesson.t += dt
		if lesson.has("done"): lesson.done += dt
		var w: Dictionary = y.wish
		var id: String = lesson.id
		var did: bool = {move = y.vel.length() > 2.0, strike = w.has("hit"), light = play.score.hits > 5, guard = w.get("guard", false), red = y.state == "dodge", take = not play.busy.is_empty(), focus = y.blow_name == "palm" and y.state == "blow", use = y.held != ""}[id]
		if did and not lesson.has("done"):
			lesson.done = 0.0
			taught[id] = true
		if lesson.get("done", 0.0) > 1.4 or lesson.t > 9.0 or id == "take" and play.open_foe == null and lesson.t > 1.0: lesson = {}
		return
	var next := ""
	if not taught.has("move") and play.fight_ < 0: next = "move"
	elif play.open_foe and not taught.has("take"): next = "take"
	elif play.fight_ >= 0:
		if set_.strikes and not taught.has("strike") and play.score.hits > 0 and strikes_now(): next = "strike"
		elif not taught.has("light"): next = "light"
		elif not taught.has("red") and play.foes.any(func (f: Node3D) -> bool: return f.red and f.state == "blow"): next = "red"
		elif not taught.has("guard") and play.score.taken > 0.0: next = "guard"
		elif not taught.has("focus") and y.focus >= 1.0: next = "focus"
	elif not taught.has("use") and y.held == "" and not play.thing_near(y).is_empty(): next = "use"
	if next != "": lesson = {id = next, t = 0.0}
# ---- every picture
func _process(dt: float) -> void:
	ease_off(dt)
	dt = minf(dt, 0.05)
	clock += dt
	steer_menu()
	if then.is_valid():
		curtain = move_toward(curtain, 1.0, dt * 3.4)
		if curtain >= 1.0:
			var f := then
			then = Callable()
			f.call()
	else: curtain = move_toward(curtain, 0.0, dt * 1.8)
	match mode:
		"game", "scene", "over", "result", "end":
			var w := pads.read(dt) if mode == "game" and not then.is_valid() else {}
			var turn := Vector2.ZERO
			if not w.is_empty():
				if w.lock: play.lock_on()
				var k: float = 0.55 + set_.stick * 0.42
				var l: Vector2 = w.look
				var b := Basis(Vector3.UP, play.cam.yaw)
				if strikes_now() and not w.guard:            # they are here: the stick strikes, the view follows by itself
					var s: Dictionary = play.aim.read(l, dt)
					if not s.is_empty():
						w.hit = b * Vector3(s.way.x, 0, -s.way.y)
						w.hard = s.hard
					l = Vector2.ZERO
				else: play.aim.rest()
				l = l * (0.35 + 0.65 * l.length())
				turn = Vector2(l.x * k * dt, l.y * k * 0.62 * dt) + Vector2(w.mouse.x, -w.mouse.y) * 0.00055 * set_.mouse
				if set_.invert: turn.y = -turn.y
				w.way = b * Vector3(w.move.x, 0, -w.move.y)
				if w.dodge or w.take or w.light or w.heavy or w.has("hit"): hud.tap()
			play.you.wish = w
			play.tick(dt, turn)
		"menu": title(dt)
	teach(dt)
	music()
	sounds.airs(mode != "menu" and play.stage.in_rain(play.you.position) or mode == "menu", dt)
	sounds.step(dt)
	if mode == "game" and play.you.streak >= 10: cups.win("ten")
	hud.tick(dt)
func music() -> void:
	var t := "menu"
	if not mode in ["menu", "end"]:
		t = Story.CHAPTERS[play.chapter].tune
		if play.fight_ >= 0 and mode != "scene": t = "boss" if play.boss and play.boss.here and play.boss.alive() else "row"
		if mode in ["over", "result", "gift"]: t = ""
	if t != tune:
		tune = t
		sounds.tune(t)
# Behind the title: he stands in the rain under the lanterns, seen from one side, then the other.
const VIEWS := [[Vector3(1.25, 1.35, 0.2), Vector3(0.95, 1.45, 0.0), Vector3(-1.35, 1.75, -7.0)], [Vector3(-2.6, 0.75, -5.4), Vector3(-2.9, 0.9, -4.8), Vector3(0.9, 1.75, 1.6)], [Vector3(-1.4, 3.9, 2.4), Vector3(-1.2, 3.5, 1.6), Vector3(-1.9, 2.4, -12.0)]]
func title(dt: float) -> void:
	var t := fmod(clock, 45.0) / 15.0
	var q: Array = VIEWS[int(t)]
	var g := t - floorf(t)
	var c: Camera3D = play.cam
	c.fov = 48.0
	c.look_at_from_position((q[0] as Vector3).lerp(q[1], smoothstep(0.0, 1.0, g)), q[2])
	c.make_current()
	hud.veil = maxf(0.0, maxf(1.0 - g * 12.0, (g - 0.93) * 14.0)) if clock > 3.0 else 0.0
	play.you.tick(dt)
	play.stage.step(dt)
	play.fx.step(dt)
# ---- pressing things outside play
func _input(e: InputEvent) -> void:
	Pads.meet(e)
	Signs.meet(e)
	if e is InputEventMouseMotion and mode == "game": if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: pads.mouse += e.relative
	if e is InputEventJoypadMotion or (e.is_pressed() and e.is_echo()): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1
	var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if btn >= 0: pads.by_pad = true
	elif key >= 0: pads.by_pad = false
	if mode == "game":
		if key == KEY_ESCAPE or btn == JOY_BUTTON_START: pause()
		elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if then.is_valid(): return
	if mode == "scene":
		if key in [KEY_ENTER, KEY_ESCAPE, KEY_SPACE] or btn in [JOY_BUTTON_A, JOY_BUTTON_START] or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): skip()
		return
	if e is InputEventMouse:
		mouse(e)
		return
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E] or btn == JOY_BUTTON_A: menu.press()
	elif key in [KEY_ESCAPE, KEY_BACKSPACE] or btn == JOY_BUTTON_B or (btn == JOY_BUTTON_START and mode == "pause"): menu.back()
func mouse(e: InputEvent) -> void:
	var p: Vector2 = hud.get_local_mouse_position() / hud.k
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		menu.move(Vector2i(0, -1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		menu.back()
		return
	for h: Array in hud.hits:
		if not h[0].has_point(p): continue
		if menu.at != h[1]:
			menu.at = h[1]
			sounds.play("pick", -12.0)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if h.size() > 2 and h[2] is String:          # the other sheet of the guide
				hud.leaf = 1 - hud.leaf
				sounds.play("pick")
			elif menu.rows[menu.at].get("turns", false): menu.turn(-1 if p.x < h[2] else 1)
			else: menu.press()
		return
func steer_menu() -> void:
	if mode in ["game", "scene"]:
		nav = {}
		return
	var d := Vector2i.ZERO
	for j: int in Pads.all():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if absf(s.y) > 0.6 and absf(s.y) > absf(s.x): d.y = int(signf(s.y))
		elif absf(s.x) > 0.6: d.x = int(signf(s.x))
		for q: Array in [[JOY_BUTTON_DPAD_UP, Vector2i(0, -1)], [JOY_BUTTON_DPAD_DOWN, Vector2i(0, 1)], [JOY_BUTTON_DPAD_LEFT, Vector2i(-1, 0)], [JOY_BUTTON_DPAD_RIGHT, Vector2i(1, 0)]]: if Input.is_joy_button_pressed(j, q[0]): d = q[1]
	for q: Array in [[KEY_UP, Vector2i(0, -1)], [KEY_W, Vector2i(0, -1)], [KEY_DOWN, Vector2i(0, 1)], [KEY_S, Vector2i(0, 1)], [KEY_LEFT, Vector2i(-1, 0)], [KEY_A, Vector2i(-1, 0)], [KEY_RIGHT, Vector2i(1, 0)], [KEY_D, Vector2i(1, 0)]]: if Input.is_physical_key_pressed(q[0]): d = q[1]
	if d == Vector2i.ZERO:
		nav = {}
		return
	var now := Time.get_ticks_msec()
	if nav.get("d") != d: nav = {d = d, next = now + 330}
	elif now < nav.next: return
	else: nav.next = now + 85
	menu.move(d)
