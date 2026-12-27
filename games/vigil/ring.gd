extends Node3D
# Vigil. A keeper, a drowned town, three who will not lie down, and a lamp to light again.
const Light := preload("res://light.gd")
const Play := preload("play.gd")
const Menu := preload("menu.gd")
const Hud := preload("hud.gd")
const Signs := preload("res://signs.gd")
const Pads := preload("pads.gd")
const Sounds := preload("sounds.gd")
const Cups := preload("cups.gd")
const SAVE := "user://vigil.cfg"
const AREAS := [[-14.0, "The Landing"], [-44.0, "Ferry Street"], [-93.0, "Tidewell Square"], [-133.0, "Bell Court"], [-160.0, "Hall of Ropes"], [-198.0, "Drowned Cloister"], [-249.5, "Drowned Nave"], [-311.0, "The Long Bridge"], [-999.0, "Lamp Rock"]]
var launcher := {}                   # filled by CR8V Station: {home = Callable, ...}
var set_ := {sound = 90, music = 70, rumble = true, shake = true, low = false, invert = false, stick = 5, mouse = 5, ease = 1}
var kept := {}                       # the night as it was last kept
var best := {}                       # fight -> {time, clean}
var mode := "menu"                   # menu, game, rest, pause, over, end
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
var curtain := 1.0                   # black over everything
var then := Callable()
var areas: Array = []                # already named since you woke
var tune := ""
# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode == "game": pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready() -> void:
	Input.joy_connection_changed.connect(unplugged)
	smooth_before = get_viewport().msaa_3d
	scale_before = get_viewport().scaling_3d_scale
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
	play.load_(kept)
	menu.open("main")
	cups.wake(self)
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
func _exit_tree() -> void:
	get_viewport().msaa_3d = smooth_before
	get_viewport().scaling_3d_scale = scale_before
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "game" and DisplayServer.get_name() != "headless": pause()
# ---- what is kept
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
	var n: Variant = f.get_value("night", "state", {})
	if n is Dictionary: kept = n
	for id: String in ["bellward", "maren", "king"]:
		var b: Variant = f.get_value("fights", id, {})
		if b is Dictionary and Play.num(b.get("time"), 0.0, 99999.0) > 0.0: best[id] = {time = Play.num(b.time, 0.0, 99999.0), clean = b.get("clean") is bool and b.clean}
func keep_save() -> void:
	var f := ConfigFile.new()
	for k: String in set_: f.set_value("set", k, set_[k])
	if not kept.is_empty(): f.set_value("night", "state", kept)
	for id: String in best: f.set_value("fights", id, best[id])
	f.save(SAVE)
	cups.keep()
func keep_night() -> void:
	if play.trial != "": return
	kept = play.state()
	keep_save()
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0)
	var v := get_viewport()
	v.msaa_3d = Viewport.MSAA_DISABLED if set_.low else Viewport.MSAA_4X
	v.scaling_3d_scale = Light.scale(v, scale_before, 480.0) if set_.low else scale_before
	play.world.light = set_.low
	play.world.moon.shadow_enabled = not set_.low
	play.world.moon.light_energy = 0.28 if set_.low else 0.95          # without shadows it would shine into every street
	play.world.moon.light_specular = 0.12 if set_.low else 1.0
	play.world.env.glow_enabled = not set_.low
	play.fx.few = set_.low
	play.world.plain(set_.low)
	for f: Node3D in play.foes + [play.you]: f.fig.shine("plain", set_.low)
	play.ease_ = set_.ease
	play.hard()
# A computer that cannot keep up gets a softer picture, not a slower game.
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.049: return
	laggy = clampf(laggy + (dt if dt > 0.0215 else -dt * 0.6), 0.0, 4.0)
	if laggy < 3.0: return
	laggy = 0.0
	var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
	elif play.world.moon.shadow_enabled: play.world.moon.shadow_enabled = false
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
func to_game() -> void:
	mode = "game"
	areas.clear()
	hud.clear()
	pads.forget()
	if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func go_on() -> void: through(func () -> void:
	play.load_(kept)
	play.ease_ = set_.ease
	play.hard()
	to_game())
func start(e: int) -> void:
	set_.ease = e
	through(func () -> void:
		play.fresh()
		play.ease_ = set_.ease
		play.hard()
		to_game()
		keep_night())
func fight(id: String) -> void: through(func () -> void:
	play.ease_ = set_.ease
	play.hard()
	to_game()
	play.fight(id))
func to_menu(p := "main") -> void: through(func () -> void:
	if play.trial == "" and mode != "end": keep_night()
	mode = "menu"
	hud.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	play.load_(kept)
	menu.open("main")
	if p != "main": menu.go(p))
func leave() -> void:
	if mode != "menu": keep_night()
	keep_save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func pause() -> void:
	if mode != "game": return
	mode = "pause"
	menu.open("pause")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func resume() -> void:
	mode = "game"
	pads.forget()
	hud.note = {}
	if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func stand_up() -> void:
	play.you.kneel(false)
	resume()
func where() -> String:
	for a: Array in AREAS: if play.you.position.z > a[0]: return a[1]
	return "Lamp Rock"
func told(what: String, more: Variant) -> void:
	match what:
		"keep": if mode != "menu": keep_night()
		"rest":
			if not hud.ban.is_empty() and DisplayServer.get_name() != "headless":
				hud.told("lit", "")
				await get_tree().create_timer(2.0).timeout
				if mode != "game" or play.you.state != "kneel": return
			mode = "rest"
			menu.open("rest")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		"through":
			var id: String = more
			through(func () -> void: play.enter(id))
		"dead": hud.banner("YOU FELL", Color(0.80, 0.12, 0.10), 3.4)
		"woken":
			if play.trial != "":
				mode = "over"
				menu.open("lost")
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else: through(func () -> void:
				play.arrive()
				play.you.kneel(false)
				areas.clear()
				hud.clear())
		"beaten":
			var f: Node3D = more
			hud.banner({bellward = "THE BELL IS STILL", maren = "THE CHOIR IS SILENT", king = "THE FIRST KEEPER RESTS"}[f.kind], Color(1.0, 0.80, 0.42), 4.5)
			sounds.tune("")
			sounds.soon(0.5, "won", 0.0)
			if play.trial != "":
				var b: Dictionary = best.get(f.kind, {})
				var clean: bool = play.touched == 0
				hud.result = {time = play.trial_t, best = b.is_empty() or play.trial_t < b.time, clean = clean}
				best[f.kind] = {time = minf(play.trial_t, b.get("time", INF)), clean = clean or b.get("clean", false)}
				if best.size() == 3: cups.win("trials")
				keep_save()
				get_tree().create_timer(5.0).timeout.connect(func () -> void:
					if mode == "game" and play.trial == f.kind and play.boss == null:
						mode = "over"
						menu.open("won")
						Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
		"ended":
			mode = "end"
			menu.open("end")
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			keep_night()
	hud.told(what, more)
# ---- every picture
func _process(dt: float) -> void:
	ease_off(dt)
	dt = minf(dt, 0.05)
	clock += dt
	steer_menu()
	if then.is_valid():
		curtain = move_toward(curtain, 1.0, dt * 3.0)
		if curtain >= 1.0:
			var f := then
			then = Callable()
			f.call()
	else: curtain = move_toward(curtain, 0.0, dt * 1.6)
	match mode:
		"game", "over", "end", "rest":
			pads.near = play.danger > 0.0 or play.you.gaze() != null
			var w := pads.read(dt) if mode == "game" and not then.is_valid() else {}
			var turn := Vector2.ZERO
			if mode == "game" and not w.is_empty():
				if w.lock: play.lock_on()
				if w.turn != 0.0 and play.you.lock: play.switch(w.turn)
				var k: float = 0.55 + set_.stick * 0.42
				var l: Vector2 = w.look
				l = l * (0.35 + 0.65 * l.length())
				turn = Vector2(l.x * k * dt, l.y * k * 0.62 * dt) + Vector2(w.mouse.x, -w.mouse.y) * 0.00055 * set_.mouse
				if set_.invert: turn.y = -turn.y
			play.you.wish = w
			play.tick(dt, turn)
			if mode == "game":
				var a := where()
				if not a in areas and play.trial == "" and play.boss == null:
					areas.append(a)
					hud.place(a)
		"menu": title(dt)
	music()
	sounds.step(dt)
	hud.tick(dt)
func music() -> void:
	var t := "menu"
	if mode != "menu":
		t = ""
		if play.ending >= 4.0: t = "dawn"
		elif play.boss and play.boss.awake and play.boss.alive() and play.you.alive(): t = "boss2" if play.boss.phase == 2 else "boss"
	if t != tune:
		tune = t
		sounds.tune(t)
	sounds.airs(play.cam.position, mode)
# Behind the menu: the town by night, looked at from a few good places.
const VIEWS := [[Vector3(-2.3, 2.9, 17.2), Vector3(-1.7, 2.6, 15.9), Vector3(-4.6, 4.4, -8.0)], [Vector3(-7.5, 6.6, -48.5), Vector3(-5.2, 7.4, -50.2), Vector3(1.6, 8.0, -70.0)], [Vector3(13.0, 11.5, -272.0), Vector3(10.0, 12.0, -278.0), Vector3(0.0, 18.0, -340.0)], [Vector3(-3.5, 9.2, -99.5), Vector3(-1.0, 9.6, -101.0), Vector3(1.0, 9.0, -120.0)]]
func title(dt: float) -> void:
	var t := fmod(clock, 56.0) / 14.0
	var q: Array = VIEWS[int(t)]
	var g := t - floorf(t)
	var c: Camera3D = play.cam
	c.fov = 50.0
	c.look_at_from_position((q[0] as Vector3).lerp(q[1], g), q[2])
	c.make_current()
	hud.veil = maxf(0.0, maxf(1.0 - g * 12.0, (g - 0.93) * 14.0)) if clock > 3.0 else 0.0
	play.you.fig.step(dt)
	play.fog_clock += dt
	play.look_around(dt)
	play.fx.step(dt)
	play.world.step(dt, c.position)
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
			if menu.rows[menu.at].get("turns", false): menu.turn(-1 if p.x < h[2] else 1)
			else: menu.press()
		return
func steer_menu() -> void:
	if mode == "game":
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
