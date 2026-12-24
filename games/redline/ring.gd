extends Node3D
# CR8V Redline. Three roads, five cars, seven rivals, and the police.
const Road := preload("road.gd"); const World := preload("world.gd"); const Race := preload("race.gd"); const Car := preload("car.gd"); const Shade := preload("shade.gd"); const Mind := preload("mind.gd"); const Cam := preload("cam.gd"); const Menu := preload("menu.gd"); const Hud := preload("hud.gd"); const Pads := preload("pads.gd"); const Sounds := preload("sounds.gd"); const Kit := preload("kit.gd")
const Cups := preload("cups.gd")
const SAVE := "user://redline.cfg"
var launcher := {}               # filled by CR8V Station: {home = Callable, ...}
var set_ := {sound = 90, music = 60, rumble = true, low = false, line = 2, assist = 1, auto = false, police = true, traffic = true, view = 0, cuts = true, kmh = true}
var look := {car = "vesper", paint = 0, livery = 0, mark = 9}; var track := "coast"; var level := 1; var kind := "race"; var best := {}; var won := {}; var wins := 0
var mode := "menu"; var world: Node3D; var road: RefCounted; var race: Node3D; var stand: Node3D; var stand_shadow: MeshInstance3D; var cam := Cam.new(); var menu := Menu.new(); var hud := Hud.new(); var pads := Pads.new(); var sounds := Sounds.new()
var wipe := 1.0; var then := Callable(); var since := 0.0; var nav := {}; var lately_pad := false; var smooth_before := 0; var scale_before := 1.0; var laggy := 0.0; var orbit := 0.6
var cups := Cups.new(); var wrecks := 0; var downs := 0; var watch: RefCounted; var watch_t := 0.0; var watched := 9.0; var slow := 1.0; var held := 0.0; var told_first := false; var fresh_best := false; var last_kind := ""; var looked := false; var stop_ := 0.0; var gone := 0.0
func _ready() -> void:
	smooth_before = get_viewport().msaa_3d; scale_before = get_viewport().scaling_3d_scale; keep_load(); add_child(sounds); add_child(cam); cam.make_current(); cam.far = 4200.0; var layer := CanvasLayer.new(); add_child(layer); hud.ring = self; layer.add_child(hud); menu.ring = self; lay(track); show_car(); apply(); cups.wake(self); menu.open("main"); sounds.tune("song_menu")
func _exit_tree() -> void:
	clear_race(); if is_instance_valid(world) and world.shade: world.shade.all.clear()
	get_viewport().msaa_3d = smooth_before; get_viewport().scaling_3d_scale = scale_before
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "race" and DisplayServer.get_name() != "headless": pause()
# ---- what is kept
func keep_load() -> void:
	var f := ConfigFile.new(); if f.load(SAVE) != OK: return
	for k: String in set_: var v: Variant = f.get_value("set", k, set_[k]); if typeof(v) == typeof(set_[k]): set_[k] = v
	set_.sound = clampi(set_.sound, 0, 100); set_.music = clampi(set_.music, 0, 100); for k: String in ["line", "assist", "view"]: set_[k] = clampi(set_[k], 0, 2)
	var c: Variant = f.get_value("car", "car", "vesper"); if c is String and c in Car.IDS: look.car = c
	for q: Array in [["paint", 11], ["livery", 5], ["mark", 11]]: var v: Variant = f.get_value("car", q[0], look[q[0]]); if v is int: look[q[0]] = clampi(v, 0, q[1])
	var t: Variant = f.get_value("play", "track", "coast"); if t is String and Menu.TRACKS.any(func(q: Array) -> bool: return q[0] == t): track = t
	var l: Variant = f.get_value("play", "level", 1); if l is int: level = clampi(l, 0, 2)
	var w: Variant = f.get_value("play", "wins", 0); if w is int: wins = maxi(0, w)
	for k: String in ["race", "chase", "time"]: for q: Array in Menu.TRACKS: var v: Variant = f.get_value("best", k + "_" + q[0], 0.0); if v is float and is_finite(v) and v > 0.0: best[k + "_" + q[0]] = v
func keep_save() -> void:
	var f := ConfigFile.new(); for k: String in set_: f.set_value("set", k, set_[k])
	for k: String in look: f.set_value("car", k, look[k])
	for k: String in best: f.set_value("best", k, best[k])
	f.set_value("play", "track", track); f.set_value("play", "level", level); f.set_value("play", "wins", wins); f.save(SAVE)
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0); var v := get_viewport(); v.msaa_3d = Viewport.MSAA_DISABLED if set_.low else Viewport.MSAA_4X; v.scaling_3d_scale = minf(scale_before, 0.7) if set_.low else scale_before; laggy = 0.0
	if world: world.env.glow_enabled = not set_.low; world.line.set_shader_parameter("only", 1.0 if set_.line == 1 else 0.0)
	if race: race.fx.low = set_.low; race.me.assist = help(); race.police = set_.police if kind == "race" else kind == "chase"
func help() -> float: return [0.12, 0.35, 0.62][set_.assist]
func leave() -> void:
	keep_save(); if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
static func clocked(t: float) -> String: return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)] if t > 0.0 else "--:--"
func record_text(k: String, id: String) -> String: var b: float = best.get(k + "_" + id, 0.0); return "" if b <= 0.0 else "BEST %d" % int(b) if k == "chase" else "BEST LAP " + clocked(b)
func where_text() -> String:
	for q: Array in Menu.TRACKS: if q[0] == track: return q[1].capitalize()
	return ""
# ---- setting the stage
func through(f: Callable) -> void:
	if DisplayServer.get_name() == "headless": f.call(); return
	if not then.is_valid(): then = f; sounds.play("whoosh")
func clear_race() -> void: watch = null; slow = 1.0; if race: race.let_go(); race.free(); race = null
func lay(id: String) -> void:
	if world and road.id == id: return
	if world: world.shade.all.clear(); world.free()
	road = Road.new().read(id); world = World.new(); add_child(world); world.build(road); world.env.glow_enabled = not set_.low; world.line.set_shader_parameter("only", 1.0 if set_.line == 1 else 0.0); stand = null
func show_car() -> void:
	stand = Car.new(); world.add_child(stand); stand.dress(look, true, world.shade); stand.light("solid", 1.0); stand_shadow = world.show_mesh(PlaneMesh.new(), world.shade.mat(Shade.SHADOW, ", blend_mix, depth_draw_never"), 6); var s: float = {coast = 0.945, canyon = 0.30, neon = 0.12}[road.id] * road.len; var b: Basis = road.frame(s) * Basis(Vector3.UP, 0.5); stand.transform = Transform3D(b, road.at(s, 0.5)); stand_shadow.transform = Transform3D(b * Basis.from_scale(Vector3(1.25, 1, 2.6)), road.at(s, 0.5, 0.03)); stand.steer = 0.32; stand.pose(); var l: Color = road.light(s, 0.5); stand.light("gain", world.look.gain); stand.light("shade", maxf(0.75, l.r) * world.look.shade); stand.light("near_col", Vector3(l.r, l.g, l.b) * world.look.night * 0.8); stand.light("lamps", 1.0); world.line.set_shader_parameter("reach", 0.01); world.road_mat.set_shader_parameter("lampcar", Vector4.ZERO); world.road_mat.set_shader_parameter("cops", [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
func redress() -> void: if stand: stand.dress(look, true, world.shade); stand.light("solid", 1.0); stand.light("gain", world.look.gain); stand.light("lamps", 1.0); stand.pose()
func to_menu() -> void: through(back_now)
func back_now() -> void: clear_race(); lay(track); show_car(); mode = "menu"; menu.open("main"); sounds.tune("song_menu"); since = 0.0; keep_save()
func start(k: String) -> void: through(begin.bind(k))
func begin(k: String) -> void:
	kind = k; clear_race(); lay(track); if stand: stand.queue_free(); stand_shadow.queue_free(); stand = null
	wrecks = 0; downs = 0; race = Race.new(); add_child(race); race.told.connect(heard); race.set_up(world, {kind = kind, laps = 2 if kind == "race" else 3, look = look, level = level, police = set_.police if kind == "race" else kind == "chase", traffic = set_.traffic and kind != "time", assist = help()}); race.fx.low = set_.low; race.helper = Mind.new(); race.helper.race = race; race.helper.skill = 0.92
	world.line.set_shader_parameter("reach", 170.0 if set_.line > 0 else 0.01); world.line.set_shader_parameter("only", 1.0 if set_.line == 1 else 0.0); mode = "race"; since = 0.0; watched = 9.0; stop_ = 0.0; gone = 0.0; hud.start(); pads.forget(); sounds.gear = 0; sounds.voice(look.car); sounds.tune("song_race" if kind != "chase" else "song_chase"); cam.reset(); fresh_best = false
func next_track() -> void: for i in 3: if Menu.TRACKS[i][0] == track: track = Menu.TRACKS[(i + 1) % 3][0]; start(kind); return
func pause() -> void: mode = "pause"; menu.open("pause"); sounds.pick()
func resume() -> void: mode = "race"; pads.forget(); world.line.set_shader_parameter("reach", 170.0 if set_.line > 0 else 0.01); sounds.pick(true); keep_save()
# ---- what the race calls out
func rumble(a: float, b: float, t: float) -> void: if set_.rumble: pads.rumble(a, b, t)
func earned(what: String, more: Variant) -> void:
	var me: RefCounted = race.me
	match what:
		"launch": cups.win("launch")
		"stunt": if more[1][0] > 0: cups.win("roll")
		"wreck": wrecks += 1
		"felled":
			if more[1] != me or more[0] == me: return
			if more[0].crash.get("why", "") in ["Under a container", "Caught in the blast", "Under the rocks", "Under the tower"]: cups.win("scenery")
			if more[0].who == "cop": cups.win("cop")
			elif more[0].who == "rival": downs += 1; cups.win("takedown"); if downs >= 3 and kind == "race": cups.win("three_down")
		"clear": cups.win("lost_them")
		"finish": if more == 1 and kind == "race":
			cups.win("first_win"); if cups.add("wins") >= 10: cups.win("ten_wins")
			if wrecks == 0: cups.win("clean")
			if level == 2: cups.win("top_level")
			if cups.one_of("tracks", track) >= 3: cups.win("every_track")
			cups.keep()
func far_of(c: RefCounted) -> float: return absf(road.gap(race.me.s, c.s))
func heard(what: String, more: Variant) -> void:
	var me: RefCounted = race.me; hud.heard(what, more); earned(what, more)
	match what:
		"count": sounds.play("beep", 0.0, 1.0, 0.0)
		"go": sounds.play("go", 0.0, 1.0, 0.0); rumble(0.2, 0.4, 0.3)
		"launch": sounds.play("light"); cam.kick(0.5)
		"drift": sounds.play("knock", -10.0, 0.7)
		"snap": sounds.play("light", -6.0, 1.3); cam.kick(0.25)
		"air": sounds.play("whoosh", 0.0, 0.8)
		"land": cam.kick(clampf(more[1] * 0.07, 0.1, 0.8)); sounds.play("thump", clampf(more[1] * 0.6 - 12.0, -10.0, 0.0), 0.8); rumble(0.4, 0.6, 0.18)
		"stunt": sounds.play("gain")
		"wall": sounds.play("knock" if more[1] < 6.0 else "crunch", clampf(more[1] - 10.0, -8.0, 0.0)); cam.kick(clampf(more[1] * 0.06, 0.1, 0.8)); rumble(0.5, 0.5, 0.15)
		"other_wall", "other_crunch": var q := far_of(more[0]); if q < 70.0: sounds.play("knock" if what == "other_wall" else "crunch", -4.0 - q * 0.25)
		"crunch": sounds.play("crunch", -3.0); cam.kick(0.5); rumble(0.7, 0.4, 0.15)
		"thump":
			if more[0] == me or more[1] == me: sounds.play("thump", clampf(more[2] - 8.0, -8.0, 2.0)); sounds.play("knock", -6.0); cam.kick(clampf(more[2] * 0.05, 0.1, 0.6)); rumble(0.6, 0.5, 0.15)
			elif far_of(more[0]) < 60.0: sounds.play("knock", -8.0 - far_of(more[0]) * 0.2)
		"traffic": var q := far_of(more[0]); if q < 90.0: sounds.play("smash", -q * 0.22); if more[0] == me: cam.kick(0.6); rumble(0.6, 0.8, 0.25)
		"close": sounds.play("whoosh", 2.0, 1.2)
		"empty": sounds.play("pop")
		"wreck": sounds.play("smash"); sounds.play("metal", -4.0); sounds.duck = 2.0; cam.kick(1.0); rumble(1.0, 1.0, 0.6); watch = null; told_first = true; watched = 0.0
		"felled":
			var c: RefCounted = more[0]; var q := far_of(c); if c != me and q < 160.0: sounds.play("smash", -q * 0.15); if q < 60.0: sounds.play("metal", -6.0 - q * 0.15)
			if more[1] == me and c != me:
				sounds.play("felled"); rumble(0.6, 0.9, 0.35); if set_.cuts and watched > 7.0 and not me.air and me.wrecked <= 0.0 and q < 90.0 and not me.done: watch = c; watch_t = 1.35; told_first = true; watched = 0.0
		"spiked": sounds.play("pop", 6.0); sounds.play("knock"); rumble(0.8, 0.8, 0.4)
		"chase": sounds.tune("song_chase"); sounds.play("radio", 6.0); sounds.play("yelp")
		"clear": sounds.play("gain"); if kind == "race": sounds.tune("song_race")
		"block": sounds.play("radio", 6.0); sounds.play("warn", -4.0)
		"busted": sounds.play("metal"); sounds.play("yelp", 3.0); stop_ = 2.3; me.frozen = true; if more >= 3 and kind == "chase": gone = 0.01
		"event": sounds.play("warn")
		"crash": var q := cam.global_position.distance_to(more); if q < 260.0: sounds.play("metal", -q * 0.05); sounds.play("boom", -4.0 - q * 0.06); cam.kick(clampf(1.2 - q * 0.008, 0.0, 1.0)); rumble(0.8, 0.8, 0.4)
		"blast": var q := cam.global_position.distance_to(more); if q < 320.0: sounds.play("boom", 3.0 - q * 0.05); cam.kick(clampf(1.5 - q * 0.008, 0.0, 1.2)); rumble(1.0, 1.0, 0.5)
		"lap": sounds.play("beep", 0.0, 1.5); if kind != "chase": var k := "%s_%s" % [kind, track]; if best.get(k, 0.0) <= 0.0 or more[1] < best[k]: best[k] = more[1]; fresh_best = true
		"finish": sounds.play("gain", 3.0); sounds.duck = 2.0; gone = 0.01; if more == 1 and kind == "race": wins += 1
# ---- one picture
func _process(dt: float) -> void:
	dt = minf(dt, 0.05); since += dt; ease_off(dt); curtain(dt); steer(); sounds.beat(dt, mode == "pause")
	match mode:
		"menu": showroom(dt)
		"race", "over": drive(dt)
		"pause": sounds.quiet(dt)
	hud.tick(dt)
func curtain(dt: float) -> void:
	if then.is_valid():
		wipe = minf(1.0, wipe + dt * 4.0)
		if wipe >= 1.0: var f := then; then = Callable(); f.call()
	else: wipe = maxf(0.0, wipe - dt * 2.6)
func showroom(dt: float) -> void:
	sounds.quiet(dt); orbit += dt * 0.10; world.tick(dt); if stand == null: return
	var g := menu.name() == "garage"; var a := orbit if not g else orbit * 1.6; var p: Vector3 = stand.global_position + Vector3.UP * 0.55; cam.global_position = p + Vector3(sin(a), 0, cos(a)) * (6.4 if not g else 5.4) + Vector3.UP * (0.55 + 0.35 * sin(a * 0.7)); cam.fov = 44.0; cam.near = 0.1; cam.look_at(p); cam.h_offset = lerpf(cam.h_offset, -1.15 if menu.name() == "main" else 0.0, 1.0 - exp(-dt * 5.0)); cam.v_offset = lerpf(cam.v_offset, -0.25 if g else 0.1, 1.0 - exp(-dt * 5.0))
func drive(dt: float) -> void:
	cam.h_offset = 0.0; cam.v_offset = 0.0; var me: RefCounted = race.me; watched += dt; var w: Dictionary = pads.drive(dt, set_.auto) if mode == "race" else {x = 0.0, gas = 0.0, brake = false, boost = 0, event = false, view = false, look = false}
	if w.view: set_.view = (set_.view + 1) % 3
	if w.event: var o: Dictionary = race.events.chance(me); if not o.is_empty(): race.events.fire(o, me)
	if stop_ > 0.0: stop_ -= dt; w.gas = 0.0; w.boost = 0; if stop_ <= 0.0: me.frozen = false; if gone <= 0.0: me.v = 20.0; me.ghost = 2.5
	var want := 1.0
	if watch:
		watch_t -= dt; want = 0.42
		if watch_t <= 0.0 or watch.wrecked <= 0.05 or me.wrecked > 0.0: watch = null; cam.reset(); pads.gas_for = 0.0
	elif me.wrecked > 0.0: want = 0.38 if watched < 1.0 else 1.0
	slow = want if want < slow else lerpf(slow, want, 1.0 - exp(-dt * 6.0)); race.guard = watch != null; race.step(dt * slow, w); var n: Node3D = race.looks[me].car
	world.line.set_shader_parameter("me", me.s); world.line.set_shader_parameter("speed", me.v); var dark: bool = world.look.night > 0.5 or road.inside(me.s); var f: Basis = road.frame(me.s) * Basis(Vector3.UP, -me.psi - me.slip); var p: Vector3 = n.global_position; world.road_mat.set_shader_parameter("lampcar", Vector4(p.x, p.y + 0.6, p.z, 1.6 if dark and me.wrecked <= 0.0 else 0.0)); world.road_mat.set_shader_parameter("lampdir", f.z); n.light("lamps", 1.0 if dark else 0.35); n.visible = n.visible and not (set_.view == 2 and watch == null and me.wrecked <= 0.0 and race.go > 0.0 and mode == "race" and not me.done)
	if watch: cam.wreck(road, watch, dt, told_first); told_first = false
	elif me.wrecked > 0.0: cam.wreck(road, me, dt * slow, told_first); told_first = false
	elif race.go < -1.6 and kind != "x": cam.intro(road, me, clampf((race.go + 3.6) / 2.0, 0.0, 1.0))
	elif me.done or gone > 0.0 and stop_ <= 0.0: finale(dt, me)
	else: cam.behind(road, me, dt, set_.view, w.look, set_.low); world.line.set_shader_parameter("reach", 170.0 if set_.line > 0 else 0.01)
	sounds.drive(race, dt, clampf(slow * 1.1, 0.4, 1.0)) if mode == "race" else sounds.quiet(dt)
	if gone > 0.0 and mode == "race": gone += dt; if gone > (2.6 if kind != "chase" else 2.4): over()
func finale(dt: float, me: RefCounted) -> void: world.line.set_shader_parameter("reach", 0.01); orbit += dt * 0.35; var p: Vector3 = me.where().origin + Vector3.UP * 0.6; var h: Vector3 = road.vec(road.T, me.s); var a := atan2(h.x, h.z) + 0.6 + sin(orbit) * 0.5; var q := p + Vector3(sin(a), 0, cos(a)) * 6.2 + Vector3.UP * 0.7; cam.global_position = q; cam.fov = 48.0; cam.look_at(p); cam.reset()
func over() -> void:
	mode = "over"; since = 0.0; if kind == "chase": var k := "chase_" + track; if race.score > best.get(k, 0.0): best[k] = race.score; fresh_best = true
	if kind == "chase" and race.clock >= 240.0: cups.win("long_night")
	keep_save(); menu.open("over"); sounds.tune("song_menu")
# ---- pressing things outside play
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: lately_pad = true
	elif e is InputEventKey or e is InputEventMouseButton: lately_pad = false
	if then.is_valid() or e is InputEventJoypadMotion or e.is_pressed() and e.is_echo(): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1; var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if mode == "race":
		if (key == KEY_ESCAPE or btn == JOY_BUTTON_START) and gone <= 0.0: pause()
		return
	if e is InputEventMouse: mouse(e); return
	if mode == "over" and since < 0.7: return
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or btn == JOY_BUTTON_A: menu.press()
	elif key in [KEY_ESCAPE, KEY_BACKSPACE] or btn == JOY_BUTTON_B or btn == JOY_BUTTON_START and mode == "pause": menu.back()
func mouse(e: InputEvent) -> void:
	var p: Vector2 = hud.make_input_local(e).position / hud.k; if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: menu.back(); return
	var all: Array = menu.rects(hud.w)
	for i in all.size():
		if not all[i].has_point(p): continue
		if menu.at != i: menu.at = i; sounds.pick()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if menu.rows[i].get("turns", false): menu.turn(-1 if p.x < all[i].position.x + all[i].size.x * 0.62 else 1)
			else: menu.press()
		return
func steer() -> void:
	if mode == "race": nav.clear(); return
	for d: int in [-1] + Input.get_connected_joypads():
		var q := pads.raw(d); var v := Vector2i.ZERO; if absf(q.y) > 0.55 and absf(q.y) >= absf(q.x): v.y = int(signf(q.y))
		elif absf(q.x) > 0.55: v.x = int(signf(q.x))
		if v == Vector2i.ZERO: nav.erase(d); continue
		var now := Time.get_ticks_msec(); var o: Dictionary = nav.get(d, {})
		if o.get("v") != v: nav[d] = {v = v, next = now + 330}
		elif now < o.next: continue
		else: o.next = now + 95
		menu.move(v)
# A computer that cannot keep up gets a softer picture, not a slower game.
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.049 or mode != "race": return
	laggy = clampf(laggy + (dt if dt > 0.0215 else -dt * 0.6), 0.0, 4.0); if laggy < 3.0: return
	laggy = 0.0; var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif world.env.glow_enabled: world.env.glow_enabled = false
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
	elif v.msaa_3d != Viewport.MSAA_DISABLED: v.msaa_3d = Viewport.MSAA_DISABLED
	elif v.scaling_3d_scale > 0.6: v.scaling_3d_scale = 0.6
