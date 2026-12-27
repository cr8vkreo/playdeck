extends Node3D
# Off the Block. A child's bedroom at night, a toy as big as your hand, and eight gold records to find.
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const Play := preload("res://play.gd")
const Menu := preload("res://menu.gd")
const Hud := preload("res://hud.gd")
const Pads := preload("res://pads.gd")
const Sounds := preload("res://sounds.gd")
const SAVE := "user://post.cfg"
var launcher := {}                   # filled by the launcher: {home = Callable, feedback = Callable, ...}
var set_ := {sound = 90, music = 60, stick = 5, mouse = 5, invert = false, rumble = true, hints = true, low = false}
var kept := {}                       # what was found: {records, beats, time}
var over := false                    # the whole song was there once
var mode := "menu"                   # menu, game, pause, done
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
	add_child(play)
	play.build()
	play.told.connect(told)
	play.begin(kept)
	play.pose()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.ring = self
	layer.add_child(hud)
	menu.ring = self
	apply()
	menu.open("main")
	sounds.parts(play.parts())
	sounds.sing()
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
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
	var l: Variant = f.get_value("block", "records", [])
	var n: Variant = f.get_value("block", "beats", [])
	kept = {records = l if l is Array else [], beats = n if n is Array else [], time = num(f.get_value("block", "time", 0.0), 0.0, 999999.0)}
	over = f.get_value("block", "over", false) == true
func begun() -> bool: return not kept.get("records", []).is_empty() or kept.get("beats", []).size() > 0 or kept.get("time", 0.0) > 20.0
func keep_save() -> void:
	var f := ConfigFile.new()
	for k: String in set_: f.set_value("set", k, set_[k])
	for k: String in kept: f.set_value("block", k, kept[k])
	f.set_value("block", "over", over)
	f.save(SAVE)
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0)
	var v := get_viewport()
	Light.picture(v, set_.low, scale_before)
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
	var first := not begun()
	play.begin(kept)
	sounds.parts(play.parts())
	sounds.quiet = 0.0
	hud.clear()
	pads.forget()
	mode = "game"
	if first: play.arrive()
	catch_mouse(true))
func fresh() -> void:
	kept = {}
	keep_save()
	start()
func home() -> void: through(func () -> void:
	play.home()
	resume())
func stay() -> void: through(func () -> void:
	play.stay()
	resume())
func to_menu() -> void:
	keep()
	through(func () -> void:
		play.begin(kept)
		play.pose()
		hud.clear()
		sounds.hush()
		sounds.parts(play.parts())
		mode = "menu"
		catch_mouse(false)
		menu.open("main"))
func keep() -> void:
	kept = play.kept()
	keep_save()
func leave() -> void:
	if mode == "pause": keep()
	else: keep_save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func pause() -> void:
	if mode != "game": return
	mode = "pause"
	sounds.hush()
	sounds.quiet = 1.0
	keep()
	menu.open("pause")
	sounds.play("page", -6.0)
	catch_mouse(false)
func resume() -> void:
	mode = "game"
	sounds.quiet = 0.0
	pads.forget()
	catch_mouse(true)
func told(what: String, more: Variant) -> void:
	if mode == "menu": return
	match what:
		"record":
			sounds.under = 2.0
			sounds.parts(play.parts())
			keep()
		"beat": if more % 10 == 0: keep()
		"done":
			over = true
			keep()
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
# Behind the title: him on the rug, the room, the block.
const VIEWS := [[Vector3(10.6, 1.0, 1.4), Vector3(10.0, 1.25, 1.9), Vector3(6.9, 1.0, 2.1), Vector3(6.9, 1.0, 2.0)], [Vector3(14.0, 15.0, 11.5), Vector3(9.0, 12.0, 12.0), Vector3(-3, 5, -5), Vector3(-5, 5, -5)], [Vector3(-3.4, 2.4, 9.0), Vector3(-1.2, 1.9, 8.4), Vector3(0.6, 1.9, 0.0), Vector3(1.6, 1.8, 0.0)]]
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
	play.room.beat = play.beat()
	play.room.step(dt)
	play.hero.tick(dt)
	play.fx.step(dt)
# ---- pressing things outside play
func _input(e: InputEvent) -> void:
	Pads.meet(e)
	Signs.meet(e)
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
