extends Node3D
# Night Post. One room, one postman, one last parcel.
const Play := preload("res://play.gd")
const Menu := preload("res://menu.gd")
const Hud := preload("res://hud.gd")
const Pads := preload("res://pads.gd")
const Sounds := preload("res://sounds.gd")
const SAVE := "user://post.cfg"
var launcher := {}                   # filled by the launcher: {home = Callable, feedback = Callable, ...}
var set_ := {sound = 90, music = 60, stick = 5, mouse = 5, invert = false, rumble = true, hints = true, low = false}
var best := 0.0                      # quickest night, seconds
var most := 0                        # lost letters found in one night
var mode := "menu"                   # menu, game, pause, done
var result := {time = 0.0, letters = 0, stamps = 0, new = false}
var play := Play.new()
var menu := Menu.new()
var hud := Hud.new()
var pads := Pads.new()
var sounds := Sounds.new()
var clock := 0.0
var nav := {}
var laggy := 0.0
var curtain := 1.0
var then := Callable()
var smooth_before := 0
var scale_before := 1.0
func _ready() -> void:
	smooth_before = get_viewport().msaa_3d
	scale_before = get_viewport().scaling_3d_scale
	keep_load()
	add_child(sounds)
	play.ring = self
	play.sounds = sounds
	add_child(play)
	play.build()
	play.told.connect(told)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.ring = self
	layer.add_child(hud)
	menu.ring = self
	apply()
	menu.open("main")
	sounds.tune("night")
func _exit_tree() -> void:
	get_viewport().msaa_3d = smooth_before
	get_viewport().scaling_3d_scale = scale_before
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "game" and DisplayServer.get_name() != "headless": pause()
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
	best = num(f.get_value("night", "best", 0.0), 0.0, 99999.0)
	most = int(num(f.get_value("night", "letters", 0), 0, 3))
func keep_save() -> void:
	var f := ConfigFile.new()
	for k: String in set_: f.set_value("set", k, set_[k])
	f.set_value("night", "best", best)
	f.set_value("night", "letters", most)
	f.save(SAVE)
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0)
	var v := get_viewport()
	v.msaa_3d = Viewport.MSAA_DISABLED if set_.low else Viewport.MSAA_4X
	v.scaling_3d_scale = minf(scale_before, 0.65) if set_.low else scale_before
	play.room.lighter(set_.low)
	play.fx.few = set_.low
# A computer that cannot keep up gets a softer picture, not a slower game.
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.4: return
	laggy = clampf(laggy + (minf(dt, 0.1) if dt > 0.0215 else -dt * 0.6), 0.0, 4.0)
	if laggy < 3.0: return
	laggy = 0.0
	var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif not play.room.few: play.room.lighter(true)
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
func buzz(a: float, b: float, t: float) -> void:
	if not set_.rumble or not pads.by_pad: return
	for d: int in Pads.all(): Input.start_joy_vibration(d, a, b, t)
# The picture goes dark, then it happens.
func through(f: Callable) -> void:
	if DisplayServer.get_name() == "headless":
		f.call()
		return
	if then.is_valid(): return
	then = f
func catch_mouse(on: bool) -> void: if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
func start() -> void: through(func () -> void:
	play.begin()
	hud.clear()
	pads.forget()
	mode = "game"
	catch_mouse(true))
func stay() -> void: through(func () -> void:
	play.stay()
	hud.clear()
	pads.forget()
	mode = "game"
	catch_mouse(true))
func to_menu() -> void: through(func () -> void:
	keep_save()
	play.begin()
	hud.clear()
	sounds.hush()
	mode = "menu"
	catch_mouse(false)
	menu.open("main"))
func leave() -> void:
	keep_save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func pause() -> void:
	if mode != "game": return
	mode = "pause"
	sounds.hush()
	menu.open("pause")
	sounds.play("page", -6.0)
	catch_mouse(false)
func resume() -> void:
	mode = "game"
	pads.forget()
	catch_mouse(true)
func told(what: String, more: Variant) -> void:
	if mode == "menu": return
	if what == "done":
		var n: int = play.room.letters.filter(func (q: Dictionary) -> bool: return q.got).size()
		result = {time = play.time, letters = n, stamps = play.hero.stamps, new = best <= 0.0 or play.time < best}
		if result.new: best = play.time
		most = maxi(most, n)
		keep_save()
		mode = "done"
		menu.open("done")
		catch_mouse(false)
	hud.told(what, more)
func _process(dt: float) -> void:
	ease_off(dt)
	dt = minf(dt, 0.05)
	clock += dt
	steer_menu()
	if then.is_valid():
		curtain = move_toward(curtain, 1.0, dt * 3.6)
		if curtain >= 1.0:
			var f := then
			then = Callable()
			f.call()
	else: curtain = move_toward(curtain, 0.0, dt * 2.2)
	match mode:
		"game", "done":
			var w := pads.read(dt) if mode == "game" and not then.is_valid() else {}
			var turn := Vector2.ZERO
			if not w.is_empty():
				if w.get("back", false): play.cam.behind()
				var k: float = 0.7 + set_.stick * 0.42
				var l: Vector2 = w.look
				l = l * (0.35 + 0.65 * l.length())
				turn = Vector2(l.x * k * dt, l.y * k * 0.62 * dt) + Vector2(w.mouse.x, -w.mouse.y) * 0.00055 * set_.mouse
				if set_.invert: turn.y = -turn.y
				w.way = Basis(Vector3.UP, play.cam.yaw) * Vector3(w.move.x, 0, -w.move.y)
				w.up = w.move.y
			play.hero.wish = w
			# short steps, so that a slow picture never makes him slip through anything
			var n := clampi(ceili(dt / 0.0175), 1, 3)
			for i in n:
				play.tick(dt / n, turn / n)
				if i == 0: for q: String in ["jump", "hand", "roll"]: w[q] = false
		"menu": title(dt)
	sounds.step(dt)
	hud.tick(dt)
# Behind the title: slowly round the hall, and him, waiting by the door.
const VIEWS := [[Vector3(-7.9, 1.05, 1.5), Vector3(-7.2, 1.10, 1.4), Vector3(-6.05, 1.02, 4.7), Vector3(-6.05, 1.02, 4.7)], [Vector3(2.0, 5.2, 6.6), Vector3(-1.0, 4.6, 6.0), Vector3(-5, 1.8, -6), Vector3(-6.0, 1.8, -6)], [Vector3(-8.5, 5.6, 1.0), Vector3(-6.0, 5.2, 0.0), Vector3(8, 3.6, -2.0), Vector3(8, 4.0, 1.5)]]
var view := 0
var view_t := 0.0
func title(dt: float) -> void:
	view_t += dt
	if view_t > 13.0:
		view_t = 0.0
		view = (view + 1) % VIEWS.size()
	var q: Array = VIEWS[view]
	var g := view_t / 13.0
	var c: Camera3D = play.cam
	c.fov = 50.0
	c.look_at_from_position((q[0] as Vector3).lerp(q[1], g), (q[2] as Vector3).lerp(q[3], g))
	hud.veil = clampf(maxf(1.0 - view_t * 1.4, (view_t - 12.3) * 1.5), 0.0, 1.0) if clock > 3.0 else 0.0
	play.hero.wish = {}
	play.room.step(dt)
	play.hero.tick(dt)
	play.fx.step(dt)
# ---- pressing things outside play
func _input(e: InputEvent) -> void:
	Pads.meet(e)
	if e is InputEventMouseMotion and mode == "game" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: pads.mouse += e.relative
	if e is InputEventJoypadMotion or (e.is_pressed() and e.is_echo()): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1
	var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if btn >= 0: pads.by_pad = true
	elif key >= 0: pads.by_pad = false
	if mode == "game":
		if key == KEY_ESCAPE or btn == JOY_BUTTON_START: pause()
		elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: catch_mouse(true)
		return
	if then.is_valid(): return
	if e is InputEventMouse: return mouse(e)
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E] or btn == JOY_BUTTON_A: menu.press()
	elif key in [KEY_ESCAPE, KEY_BACKSPACE] or btn == JOY_BUTTON_B or btn == JOY_BUTTON_START and mode == "pause": menu.back()
func mouse(e: InputEvent) -> void:
	var p: Vector2 = hud.get_local_mouse_position() / hud.k
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: return menu.move(Vector2i(0, -1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		if e.button_index == MOUSE_BUTTON_RIGHT: return menu.back()
	for h: Array in hud.hits:
		if not (h[0] as Rect2).has_point(p): continue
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
