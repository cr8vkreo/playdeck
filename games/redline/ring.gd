extends Node3D
# Redline. One endless run over three roads, and races beside it. Nine cars, a garage, rivals, and the police.
const Light := preload("res://light.gd")
const Road := preload("road.gd"); const Signs := preload("signs.gd"); const Stage := preload("stage.gd"); const HOME := "neon"          # the menu plays in the city at night
const World := preload("world.gd"); const Race := preload("race.gd"); const Car := preload("car.gd"); const Shade := preload("shade.gd"); const Mind := preload("mind.gd"); const Cam := preload("cam.gd"); const Menu := preload("menu.gd"); const Hud := preload("hud.gd"); const Pads := preload("pads.gd"); const Sounds := preload("sounds.gd"); const Kit := preload("kit.gd")
const Cups := preload("cups.gd"); const School := preload("school.gd"); const Drift := preload("drift.gd"); const Tandem := preload("tandem.gd"); const Field := preload("field.gd"); const Roam := preload("roam.gd"); const Play := preload("play.gd"); const Box := preload("box.gd"); const Shop := preload("shop.gd"); const Den := preload("den.gd"); const Pair := preload("pair.gd"); var pair := Pair.new()          # two people, one chase
const SAVE := "user://redline.cfg"; const ROAM := ["speed", "dash_100", "dash_200", "slalom_0", "slalom_1", "slalom_2", "climb", "north", "tour", "slide", "jump"]          # what is kept from the island
const PLACES := preload("play.gd").SPOTS; var ride := ""; var spot := 0          # the car you took there, and where it stood at the start
var launcher := {}               # filled by CR8V Station: {home = Callable, ...}
var set_ := {sound = 90, music = 60, rumble = true, low = false, line = 2, assist = 1, tcs = 1, esc = true, stops = false, manual = false, ghost = true, auto = false, police = true, traffic = true, view = 0, cuts = true, kmh = true, safe = 0, loose = false}
var box := Box.new(); var card := ("%s, OpenGL %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()]).left(110)
var look := {car = "vesper", paint = 0, livery = 0, mark = 9}; var track := "coast"; var level := 1; var kind := "race"; var best := {}; var won := {}; var wins := 0
var beat_ := "interceptor"; var shop := Shop.new(); var foe := -1; var prize_car := ""; var den: Node3D; var den_look := {}; var den_wait := 0.0; var paid_medal := 0
var mode := "menu"; var world: Node3D; var road: RefCounted; var race: Node3D; var stand_at := 0.0; var stand: Node3D; var stage: Node3D; var stand_shadow: MeshInstance3D; var cam := Cam.new(); var menu := Menu.new(); var hud := Hud.new(); var pads := Pads.new(); var sounds := Sounds.new()
var wipe := 1.0; var then := Callable(); var since := 0.0; var nav := {}; var lately_pad := false; var smooth_before := 0; var scale_before := 1.0; var laggy := 0.0; var orbit := 0.6
var cups := Cups.new(); var wrecks := 0; var downs := 0; var watch: RefCounted; var watch_t := 0.0; var watched := 9.0; var slow := 1.0; var held := 0.0; var told_first := false; var fresh_best := false; var last_kind := ""; var looked := false; var stop_ := 0.0; var gone := 0.0; var street := true; var test := 0; var moved := false; var hunted := 0.0; var record_ := 0.0; var medals := {}; var why_lost := ""; var tape: Array = []; var old := []; var old_look := {}; var shade_car: Node3D; var gap_ := 0.0; var gap_age := 9.0; var wrong := 0.0; var slid := {}; var beat := {}; var duel := {local = 0, run = 0, runs = [], sums = [0.0, 0.0]}; var pass_bends: Array = []
# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	var known := Pads.met.erase(device); if not here and (known or device in pair.seats and kind == "pursuit") and mode == "race" and not pair.net: pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready() -> void:
	Input.joy_connection_changed.connect(unplugged); pair.ring = self
	smooth_before = get_viewport().msaa_3d; scale_before = get_viewport().scaling_3d_scale; keep_load(); if DisplayServer.get_name() != "headless" and box.wake(): set_.safe = mini(2, set_.safe + 1); keep_save()
	box.safe = set_.safe; Shade.safe = set_.safe; add_child(sounds); add_child(cam); cam.make_current(); cam.far = 4200.0; pads.forget(); var layer := CanvasLayer.new(); add_child(layer); hud.ring = self; layer.add_child(hud); menu.ring = self; lay(HOME); show_car(); apply(); cups.wake(self); menu.open("main"); sounds.tune("song_menu")
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
func _exit_tree() -> void:
	pair.online(null); box.close()
	clear_race(); if is_instance_valid(world) and world.shade: world.shade.all.clear()
	get_viewport().msaa_3d = smooth_before; get_viewport().scaling_3d_scale = scale_before
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: box.close()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "race" and not (kind == "pursuit" and pair.net) and DisplayServer.get_name() != "headless": pause()
# ---- what is kept
func keep_load() -> void:
	var f := ConfigFile.new(); if f.load(SAVE) != OK: return
	for k: String in set_: var v: Variant = f.get_value("set", k, set_[k]); if typeof(v) == typeof(set_[k]): set_[k] = v
	set_.sound = clampi(set_.sound, 0, 100); set_.music = clampi(set_.music, 0, 100); for k: String in ["line", "assist", "view", "tcs", "safe"]: set_[k] = clampi(set_[k], 0, 2)
	shop.read(f)
	if f.get_value("play", "build", 0) != Box.BUILD: set_.safe = 0          # the plain picture was for the build that needed it
	var c: Variant = f.get_value("car", "car", "vesper"); if c is String and shop.has(c): look.car = c
	for q: Array in [["paint", 11], ["livery", 5], ["mark", 11]]: var v: Variant = f.get_value("car", q[0], look[q[0]]); if v is int: look[q[0]] = clampi(v, 0, q[1])
	var t: Variant = f.get_value("play", "track", "coast"); if t is String and Menu.TRACKS.any(func(q: Array) -> bool: return q[0] == t): track = t
	var o: Variant = f.get_value("play", "ride", ""); if o is String and o in Shop.ALL: ride = o
	var l: Variant = f.get_value("play", "level", 1); if l is int: level = clampi(l, 0, 2)
	var w: Variant = f.get_value("play", "wins", 0); if w is int: wins = maxi(0, w)
	for q: Dictionary in School.TESTS: var v: Variant = f.get_value("school", q.id, 0.0); if v is float and is_finite(v) and v > 1.0: medals[q.id] = v
	for k: String in ["race", "clean", "time"]: for q: Array in Menu.TRACKS: var v: Variant = f.get_value("best", k + "_" + q[0], 0.0); if v is float and is_finite(v) and v > 0.0: best[k + "_" + q[0]] = v
	for i in range(1, 100): var v: Variant = f.get_value("slide", "bend_%d" % i, 0); if v is int and v > 0: slid[i] = mini(v, 100)
	for q: Dictionary in Tandem.LOCALS: var v: Variant = f.get_value("slide", "beat_" + q.id, -999.0); if v is float and is_finite(v) and v > -900.0: beat[q.id] = v
	for k: String in ["run", "run_score", "run_time", "chain", "hunt"] + ROAM: var v: Variant = f.get_value("best", k, 0.0); if v is float and is_finite(v) and v > 0.0: best[k] = v
func keep_save() -> void:
	var f := ConfigFile.new(); shop.keep(f); for k: String in set_: f.set_value("set", k, set_[k])
	for k: String in look: f.set_value("car", k, look[k])
	for k: String in best: f.set_value("best", k, best[k])
	for k: String in medals: f.set_value("school", k, medals[k])
	for k: int in slid: f.set_value("slide", "bend_%d" % k, slid[k])
	for k: String in beat: f.set_value("slide", "beat_" + k, beat[k])
	f.set_value("play", "ride", ride); f.set_value("play", "track", track); f.set_value("play", "level", level); f.set_value("play", "build", Box.BUILD); f.set_value("play", "wins", wins); f.save(SAVE)
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0); var v := get_viewport(); v.msaa_3d = Viewport.MSAA_DISABLED if set_.low or set_.safe > 1 else Viewport.MSAA_4X; v.scaling_3d_scale = Light.scale(v, scale_before) if set_.low else scale_before; laggy = 0.0
	box.safe = set_.safe; Shade.safe = set_.safe
	if world: world.env.glow_enabled = not set_.low and set_.safe < 2; world.thin(set_.low); world.line.set_shader_parameter("only", 1.0 if set_.line == 1 else 0.0)
	if race: race.fx.low = set_.low; if race.play: race.gear_up(set_.loose, aids())
	if race and not race.play and race.duo == null: race.aid(aids())
	if race and race.duo: for c: RefCounted in [race.me, race.them]: race.aid(aids(), c)
	if race: race.police = set_.police if kind == "race" else kind in ["run", "hunt", "pursuit"]
	pair.quality()
func aids() -> Dictionary: return {steer = set_.assist, tcs = set_.tcs, esc = int(set_.esc), brakes = set_.stops, manual = set_.manual}
func key_() -> String: return "versus" if foe >= 0 else "clean" if kind == "race" and not street else kind
func leave() -> void:
	keep_save(); if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
static func clocked(t: float) -> String: return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)] if t > 0.0 else "--:--"
func record_text(k: String, id: String) -> String: var b: float = best.get(k + "_" + id, 0.0); return "" if b <= 0.0 else "BEST LAP " + clocked(b)
static func far_text(m: float) -> String: return "%.1f KM" % (m * 0.001)
func where_text() -> String:
	if kind == "roam" and mode != "menu": return "Solano Island"
	if sliding(): return "Kuromori Pass"
	for q: Array in Menu.TRACKS: if q[0] == (road.id if kind == "run" and mode != "menu" else track): return q[1].capitalize()
	return ""
func sliding() -> bool: return kind in ["drift", "tandem"] and mode != "menu"
func new_duel(i: int) -> void: duel = {local = i, run = 0, runs = [], sums = [0.0, 0.0]}
func know_bends() -> void: if pass_bends.is_empty(): pass_bends = Drift.bends_of(road if road.id == "pass" else Road.new().read("pass"))
# ---- setting the stage
func through(f: Callable) -> void:
	if DisplayServer.get_name() == "headless": f.call(); return
	if not then.is_valid(): then = f; sounds.play("whoosh")
func clear_race() -> void: pair.close(); shade_car = null; watch = null; slow = 1.0; if race: race.let_go(); race.free(); race = null
func lay(id: String, over := false) -> void:
	den_out()
	if world and road.id == id and road.flip == over: return
	stage = null; if world: world.shade.all.clear(); world.free()
	var isle := id == "roam"; road = (Field if isle else Road).new().read(id, over); world = (Roam if isle else World).new(); add_child(world); world.build(road); world.thin(set_.low); world.env.glow_enabled = not set_.low and set_.safe < 2; world.line.set_shader_parameter("only", 1.0 if set_.line == 1 else 0.0); stand = null
func show_car() -> void:
	stand_at = {coast = 0.925, canyon = 0.30, neon = 0.9945, hollow = 0.10, works = 0.10}.get(road.id, 0.1) * road.len; stand = Car.new(); world.add_child(stand); stand.dress(look, true, world.shade); stand.light("solid", 1.0); stand.stands(road, stand_at, 0.5); stand_shadow = world.show_mesh(PlaneMesh.new(), world.shade.mat(Shade.SHADOW, ", blend_mix, depth_draw_never"), 6); var s := stand_at; var b: Basis = road.frame(s) * Basis(Vector3.UP, 0.5); stand.transform = Transform3D(b, road.at(s, 0.5)); stand_shadow.transform = Transform3D(b * Basis.from_scale(Vector3(1.25, 1, 2.6)), road.at(s, 0.5, 0.03)); stand.steer = 0.32; stand.pose(); var l: Color = road.light(s, 0.5); stand.light("gain", world.look.gain); stand.light("shade", maxf(0.75, l.r) * world.look.shade); stand.light("near_col", Vector3(l.r, l.g, l.b) * world.look.night * 0.8); stand.light("lamps", 1.0); world.line.set_shader_parameter("reach", 0.01); world.road_mat.set_shader_parameter("lampcar", Vector4.ZERO); world.road_mat.set_shader_parameter("cops", [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
	if road.id == HOME: stage = Stage.new(); world.add_child(stage); stage.build(self, stand)
func redress() -> void: if stand: stand.dress(look, true, world.shade); stand.light("solid", 1.0); stand.stands(road, stand_at, 0.5); stand.light("gain", world.look.gain); stand.light("lamps", 1.0); stand.pose()
# The garage is a place of its own: the road is put away while you are in it.
func den_in() -> void:
	if den: return
	den = Den.new(); add_child(den); den_look = look.duplicate(); den.build(look, set_.low or set_.safe > 0); den.look_from(cam, "far", 1.0); world.visible = false; cam.h_offset = 0.0; cam.v_offset = 0.0
func den_out() -> void:
	if den == null: return
	den.shade.all.clear(); den.free(); den = null; if is_instance_valid(world): world.visible = true
	redress()
func fitted() -> void:
	if den: den.lit = 0.4
	if Shop.PARTS.all(func(p: Array) -> bool: return shop.step(look.car, p[0]) == 3): cups.win("built")
func den_step(dt: float) -> void:
	var q: Dictionary = menu.rows[menu.at] if menu.at < menu.rows.size() else {}; var want := look.duplicate(); var n: String = menu.name(); var eye := "far"
	match q.get("key"):
		"car":
			eye = "cars"; want.car = q.id; if not shop.has(q.id): want = Shop.fresh(q.id)
		"rival": var o: Dictionary = Shop.RIVALS[q.n]; eye = "cars"; if shop.open_(q.n): want = {car = o.car, paint = o.paint, livery = o.livery, mark = o.mark}
		"ride": eye = "cars"; want.car = q.id; if not shop.has(q.id): want = Shop.fresh(q.id)
		"part": eye = q.id
		"paint", "livery", "mark": eye = "paint"; want[q.key] = q.n
		_: eye = {colours = "paint", cars = "cars", rivals = "cars"}.get(n, "far")
	if want != den_look: den_look = want; den_wait = 0.16
	den_wait -= dt; if den_wait <= 0.0 and den.car.look != den_look: den.wear(den_look)
	den.look_from(cam, eye, dt); var k := 1.0 - exp(-dt * 4.0); cam.h_offset = lerpf(cam.h_offset, {cars = -0.9, rides = -0.9, colours = -0.9, garage = 0.35}.get(n, 0.0), k); cam.v_offset = lerpf(cam.v_offset, -0.28 if n == "garage" else 0.0, k)
# One against one, on their road. Win, and the keys are yours.
func versus(i: int) -> void: foe = i; track = Shop.RIVALS[i].track; start("versus")
func to_menu() -> void: through(back_now)
func back_now() -> void: box.close(); clear_race(); lay(HOME); show_car(); mode = "menu"; menu.open("main"); sounds.tune("song_menu"); since = 0.0; keep_save()
func start(k: String) -> void:
	if k != "versus": foe = -1
	through(begin.bind(k))
# At the end of a road the next one begins: another place, the same car as it is, the same run. The police turn back there.
func cross_over() -> void:
	var o: Node3D = race; var me: RefCounted = o.me; var node: Node3D = o.looks[me].car; var next := ""; for i in Menu.TRACKS.size(): if Menu.TRACKS[i][0] == road.id: next = Menu.TRACKS[(i + 1) % Menu.TRACKS.size()][0]
	var c := {total = me.total, v = clampf(me.v, 24.0, 62.0), nitro = me.nitro, hurt = me.hurt, stage = o.stage, score = o.score, heat = maxf(0.4, o.heat - 0.6), clock = o.clock, near_miss = o.near_miss, felled = o.felled, cop_felled = o.cop_felled, best_drift = o.best_drift, chain = o.way.chain, car = node.state()}
	begin("run", c, next); moved = true
func begin(k: String, carry := {}, place := "") -> void:
	if k == "versus": track = Shop.RIVALS[foe].track; k = "race"
	else: foe = -1
	shop.got.clear(); prize_car = ""; paid_medal = School.medal(test, medals.get(School.TESTS[test].id, 0.0)); street = k in ["race", "run", "hunt", "pursuit"]; if carry.is_empty(): hunted = 0.0; record_ = best.get("run", 0.0); moved = false
	kind = "race" if k == "clean" else k; var slides := kind in ["drift", "tandem"]; var exam: Dictionary = School.TESTS[test] if k == "test" else {}; if k == "test": kind = "time"
	box.begin("%s on %s" % [key_() if k != "test" else "test %d" % test, "the island" if kind == "roam" else "pass" if slides else place if place != "" else track]); clear_race(); why_lost = ""; tape.clear(); old.clear(); gap_age = 9.0; wrong = 0.0; deal(); lay("roam" if kind == "roam" else "pass" if slides else place if place != "" else track if exam.is_empty() else exam.track, kind in ["run", "hunt"] and route % 2 == 1 or kind == "pursuit" and pair.flip); if stand: stand.queue_free(); stand_shadow.queue_free(); stand = null; if stage: stage.queue_free(); stage = null
	if carry.is_empty(): wrecks = 0
	downs = 0; race = Race.new(); add_child(race); race.told.connect(heard); var how := {kind = kind, spot = route / 2, street = street, test = exam, laps = (2 if street else 3) if kind == "race" else 3, look = look if exam.is_empty() else {car = exam.car, paint = look.paint, livery = look.livery, mark = look.mark}, level = level, police = set_.police if kind == "race" else kind in ["run", "hunt", "pursuit"], traffic = (set_.traffic or kind in ["run", "hunt", "pursuit"]) and street, aid = aids(), carry = carry, scores = slid, local = duel.local, first = duel.run == 0}
	if exam.is_empty(): how.spec = shop.spec(look.car)
	if kind == "hunt": var s := Race.Hunt.suit(beat_, look, how.spec); how.look = s[0]; how.spec = s[1]
	if kind == "pursuit": pair.fill(how)
	if kind == "roam":
		if ride == "": ride = look.car
		how.look = look.duplicate() if shop.has(ride) else Shop.fresh(ride); how.look.car = ride; how.spec = shop.spec(ride) if shop.has(ride) else Shop.same(ride, 1); how.spot = spot; how.loose = set_.loose
	if foe >= 0: how.merge({foe = Shop.RIVALS[foe], field = 2, start = 1, level = 1}, true)
	race.set_up(world, how); race.set_meta("top", best.get("chain", 0.0)); race.set_meta("had", duel.runs[0] if duel.run == 1 else [0.0, 0.0]); race.fx.low = set_.low; race.helper = Mind.new(); race.helper.race = race; race.helper.skill = 0.92; if race.play: race.play.best = best.duplicate()
	world.line.set_shader_parameter("reach", reach()); world.line.set_shader_parameter("only", 1.0 if set_.line == 1 else 0.0); mode = "race"; since = 0.0; watched = 9.0; stop_ = 0.0; gone = 0.0; if slides and duel.run == 0 and not shown and race.go < -3.0: shown = true; race.go -= cam.SHOT * 3.0
	hud.start(); pads.forget(); sounds.gear = 1; sounds.voice(race.me_car()); sounds.tune("song_race"); cam.reset(); fresh_best = false; if kind == "time" and exam.is_empty(): old_read()
	if kind == "pursuit": pair.open()
var scrap_said := 0
var shown := false          # the pictures of the mountain, once each time the game is opened
# No two runs in a row are the same road: as it is or as in a mirror, and from one of four places along it. The last three are not dealt again.
const ROUTES := 8; var route := 0; var dealt: Array = []; var fixed := -1
func deal() -> void:
	if fixed >= 0: route = fixed; return
	var left := range(ROUTES).filter(func(i: int) -> bool: return not i in dealt); route = left.pick_random(); dealt.append(route); if dealt.size() > 3: dealt.pop_front()
func reach() -> float: return 170.0 if set_.line > 0 and not kind in ["drift", "tandem", "roam"] else 0.01
# The island: go somewhere, take another car, set it up for grip or for sliding.
func take_ride(id: String) -> void:          # every car is yours here; on the island you stay where you are
	ride = id; keep_save(); if mode != "pause": spot = 0; start("roam"); return
	var me: RefCounted = race.me; var at := [me.s, me.d, me.turned]; through(func() -> void: begin("roam"); race.me.put(road, at[0], at[1], 0.0); race.me.turned = at[2]; race.me.tell_(); race.go = 1.0; cam.reset())
func go_to(i: int) -> void: spot = i; race.play.home(road, race.me, i); race.play.give_up(); cam.reset(); resume()
func set_up_() -> void: set_.loose = not set_.loose; race.gear_up(set_.loose, aids()); sounds.play("shift", 3.0); hud.say("SET UP TO SLIDE" if set_.loose else "SET UP FOR GRIP", Color("2fb6ff"))
func next_track() -> void: for i in Menu.TRACKS.size(): if Menu.TRACKS[i][0] == track: track = Menu.TRACKS[(i + 1) % Menu.TRACKS.size()][0]; start(key_()); return
func pause() -> void:
	if kind == "pursuit" and gone > 0.0: return
	mode = "pause"; menu.open("pause"); sounds.pick()
func resume() -> void: mode = "race"; pads.forget(); world.line.set_shader_parameter("reach", reach()); sounds.pick(true); keep_save()
# ---- what the race calls out
func rumble(a: float, b: float, t: float) -> void: if set_.rumble: pads.rumble(a, b, t)
func earned(what: String, more: Variant) -> void:
	var me: RefCounted = race.me
	match what:
		"d_link": if more >= 6: cups.win("linked")
		"d_bend": if range(1, race.bends.size() + 1).all(func(i: int) -> bool: return slid.get(i, 0) >= 60): cups.win("mountain")
		"launch": cups.win("launch")
		"rolled": cups.win("roll")
		"wreck": wrecks += 1
		"felled":
			if more[1] != me or more[0] == me: return
			if more[0].who == "cop": cups.win("cop")
			elif more[0].who == "rival": downs += 1; cups.win("takedown"); if downs >= 3 and kind == "race": cups.win("three_down")
		"clear": cups.win("lost_them")
		"cut": var l: Dictionary = road.lane_near(me.s); if cups.one_of("cuts", "%s_%d" % [road.id, road.lanes.find(l)]) >= 6: cups.win("scenery"); cups.keep()
		"close": if kind == "run" and race.near_miss >= 25: cups.win("needle")
		"all_cones": cups.win("cones")
		"caught": if more[0] * 3.6 >= 250.0: cups.win("flashed")
		"gate": if more >= 16: cups.win("far")
		"finish": if more == 1 and kind == "race":
			if not street: cups.win("circuit")
			cups.win("first_win"); if cups.add("wins") >= 10: cups.win("ten_wins")
			if wrecks == 0: cups.win("clean")
			if level == 2: cups.win("top_level")
			if cups.one_of("tracks", track) >= 3: cups.win("every_track")
			cups.keep()
func far_of(c: RefCounted) -> float: return absf(road.gap(race.me.s, c.s))
func heard(what: String, more: Variant) -> void:
	if kind == "pursuit" and pair.heard(what, more): return
	var me: RefCounted = race.me; hud.heard(what, more); earned(what, more); if what in ["go", "wreck", "felled", "pull", "chase", "signal", "horn", "swell", "burst", "gust", "creak", "gate", "finish"]: box.note(what)
	match what:
		"count": sounds.play("beep", 0.0, 1.0, 0.0)
		"go": sounds.play("go", 0.0, 1.0, 0.0); rumble(0.2, 0.4, 0.3)
		"launch": sounds.play("light"); cam.kick(0.5)
		"drift": pass
		"snap": pass
		"air": sounds.play("whoosh", 0.0, 0.8)
		"land": cam.kick(clampf(more[1] * 0.07, 0.1, 0.8)); sounds.play("thump", clampf(more[1] * 0.6 - 12.0, -10.0, 0.0), 0.8); rumble(0.4, 0.6, 0.18)
		"rolled": sounds.play("gain")
		"wall":
			if more[1] > 2.5: me.set_meta("bumped", true)
			sounds.play("knock" if more[1] < 6.0 else "crunch", clampf(more[1] - 10.0, -8.0, 0.0)); cam.kick(clampf(more[1] * 0.06, 0.1, 0.8)); rumble(0.5, 0.5, 0.15)
		"other_wall", "other_crunch": var q := far_of(more[0]); if q < 70.0: sounds.play("knock" if what == "other_wall" else "crunch", -4.0 - q * 0.25)
		"crunch": sounds.play("roll" if more[1] < 9.0 else "crush", clampf(more[1] * 0.9 - 12.0, -13.0, 0.0), 1.0, 0.12); cam.kick(clampf(more[1] * 0.06, 0.08, 0.8)); rumble(0.7, 0.4, 0.15)
		"thump":
			if more[0] == me or more[1] == me: sounds.play("thump", clampf(more[2] - 8.0, -8.0, 2.0)); sounds.play("knock", -6.0); cam.kick(clampf(more[2] * 0.05, 0.1, 0.6)); rumble(0.6, 0.5, 0.15)
			elif far_of(more[0]) < 60.0: sounds.play("knock", -8.0 - far_of(more[0]) * 0.2)
		"traffic": var q := far_of(more[0]); if q < 90.0: sounds.play("crush", -q * 0.22); sounds.play("glass", -6.0 - q * 0.22); if more[0] == me: cam.kick(0.6); rumble(0.6, 0.8, 0.25)
		"close": sounds.play("whoosh", 2.0, 1.2)
		"squeeze": sounds.play("whoosh", 2.0, 1.2)
		"cone": sounds.play("knock", -7.0, 1.7, 0.15); rumble(0.25, 0.0, 0.06)
		"caught": sounds.play("shift", 4.0, 1.6)
		"oil": sounds.play("splash", -9.0, 1.4)
		"barrel": loud_at("metal", more, -2.0)
		"knocked": sounds.play("metal"); cam.kick(0.6); rumble(0.7, 0.6, 0.2)
		"load": loud_at("creak", more, 6.0)
		"drama": rumble(0.2, 0.3, 0.3); if more[0] == "plane": loud_at("gust", more[1], 8.0); loud_at("prop", more[1], 8.0)
		"log": loud_at("knock", more, 6.0); loud_at("rock", more, 2.0)
		"fell": loud_at("crunch", more, 7.0); loud_at("crush", more, 4.0)
		"blown": loud_at("pop", more, 14.0); loud_at("skid", more, 5.0)
		"skid": loud_at("skid", more, 5.0)
		"boomed": loud_at("boom", more, 10.0); rumble(0.7, 0.6, 0.5)
		"empty": sounds.play("pop")
		"wreck": sounds.play("crush"); sounds.play("smash", -5.0); sounds.play("glass", -4.0); sounds.duck = 2.6; cam.kick(1.3); rumble(1.0, 1.0, 0.6); watch = null; told_first = true; watched = 0.0; fast_ = me.crash.from
		"scrap": if Time.get_ticks_msec() > scrap_said: scrap_said = Time.get_ticks_msec() + 130; sounds.play("metal", -20.0 + minf(10.0, float(more) * 0.16), randf_range(1.2, 1.7)); rumble(0.15, 0.0, 0.08)
		"works_loose", "torn": var q := far_of(more[0]); if q < 60.0: sounds.play("metal", (-9.0 if what == "torn" else -13.0) - q * 0.25, randf_range(0.7, 1.0))
		"glass": var q := far_of(more); if q < 60.0: sounds.play("glass", -6.0 - q * 0.25, 1.1)
		"saved": sounds.play("light", -4.0, 0.8); cam.kick(0.3)
		"cut": sounds.play("whoosh", 0.0, 0.8)
		"signal": pass
		"rumble": loud_at("rumble", more, 6.0)
		"horn": loud_at("bell" if more[1] else "horn", more[0], 8.0)
		"creak": loud_at("creak", more, 4.0)
		"swell", "gust": loud_at("gust", more, 6.0)
		"burst": loud_at("splash", more, 6.0); loud_at("boom", more, -4.0)
		"rock": loud_at("rock", more, 5.0); for v: Dictionary in pair.views if kind == "pursuit" else [{cam = cam}]: var q: float = v.cam.global_position.distance_to(more); if q < 60.0: v.cam.kick(0.5 - q * 0.007)
		"splash": sounds.play("splash" if more == 0 else "gust"); cam.kick(0.4); rumble(0.5, 0.4, 0.25)
		"pull": loud_at("yelp", more, 8.0)
		"gate": sounds.play("gate", 3.0)
		"h_call": sounds.play("radio", 6.0)
		"h_rob": sounds.play("radio", 6.0)
		"h_flee": sounds.tune("song_chase"); sounds.play("yelp", 2.0)
		"h_go": sounds.tune("song_chase"); sounds.play("yelp", 2.0)
		"h_got": sounds.play("gain", 3.0); sounds.play("radio", 2.0); sounds.tune("song_race"); rumble(0.4, 0.5, 0.25); best.hunt = maxf(best.get("hunt", 0.0), more[0]); cups.win("arrest"); if more[0] >= 10: cups.win("sheriff")
		"h_gone": sounds.play("no", 2.0); sounds.tune("song_race")
		"h_done": sounds.play("boom", -8.0)
		"h_down": sounds.play("radio", 6.0); sounds.play("no", -2.0)
		"h_mate": sounds.play("radio", 4.0); sounds.play("yelp", -2.0)
		"h_block": sounds.play("radio", 6.0)
		"h_no": sounds.play("no", -4.0)
		"h_over": gone = 0.01
		"fix_near": sounds.play("radio", 2.0)
		"fix_work": loud_at("shift", more, 6.0); loud_at("light", more, 2.0)
		"fix_done": sounds.play("gain")
		"spent": sounds.play("boom", -4.0); me.frozen = true; me.fuel = false; gone = 0.01
		"sprint": sounds.play("radio", 4.0)
		"sprint_won": sounds.play("gain" if more else "no")
		"felled":
			var c: RefCounted = more[0]; var q := far_of(c); if c != me and q < 160.0: sounds.play("smash", -q * 0.15); if q < 60.0: sounds.play("metal", -6.0 - q * 0.15)
			if more[1] == me and c != me:
				sounds.play("felled"); rumble(0.6, 0.9, 0.35); if set_.cuts and watched > 7.0 and not me.air and me.wrecked <= 0.0 and q < 90.0 and not me.done: watch = c; watch_t = 1.35; told_first = true; watched = 0.0
		"slag": sounds.play("splash", -4.0, 0.8); rumble(0.7, 0.9, 0.7)
		"spiked": sounds.play("pop", 6.0); sounds.play("knock"); rumble(0.8, 0.8, 0.4)
		"chase": sounds.tune("song_chase"); sounds.play("radio", 6.0); sounds.play("yelp")
		"clear": sounds.play("gain"); sounds.tune("song_race")
		"block": sounds.play("radio", 6.0); sounds.play("warn", -4.0)
		"busted": sounds.play("metal"); sounds.play("yelp", 3.0); stop_ = 2.3; me.frozen = true; if kind == "run": gone = 0.01
		"lap":
			sounds.play("beep", 0.0, 1.5); if kind == "time" and test_on(): return
			var k := "%s_%s" % [key_(), track]; if kind == "time": keep_tape(more[1], best.get(k, 0.0) <= 0.0 or more[1] < best[k])
			if best.get(k, 0.0) <= 0.0 or more[1] < best[k]: best[k] = more[1]; fresh_best = true
		"r_say": if more[2]: sounds.play("gain", -2.0)
		"r_best": best[more] = race.play.best[more]
		"r_go": sounds.play("beep", -2.0, 1.2, 0.0)
		"r_trap": sounds.play("shift", 4.0, 1.6)
		"r_miss": sounds.play("no", -6.0)
		"r_ring": sounds.play("light", -4.0, 1.3)
		"dive": sounds.play("splash", 2.0); cam.reset(); rumble(0.7, 0.7, 0.4)
		"d_clip": world.clipped(more.n); sounds.play("light", -6.0, 1.5); rumble(0.15, 0.1, 0.08)
		"d_edge": sounds.play("light", -4.0, 1.9)
		"d_bend": slid[more[0]] = maxi(more[1], slid.get(more[0], 0)); if more[1] >= 60: sounds.play("gain", -9.0, 0.9 + more[1] * 0.003)
		"d_bank": if more > best.get("chain", 0.0): best.chain = float(more); fresh_best = true
		"d_lost": sounds.play("no", -2.0)
		"d_touch": rumble(0.7, 0.4, 0.2)
		"kick": sounds.play("pop", -3.0, 0.7); rumble(0.4, 0.2, 0.08)
		"run_done": sounds.play("gain", 2.0); gone = 0.01; duel.runs.append(more); duel.sums[0] += more[0]; duel.sums[1] += more[1]; duel.run += 1
		"finish": sounds.play("gain", 3.0); sounds.duck = 2.0; gone = 0.01; if more == 1 and kind == "race": wins += 1
# ---- one picture
func _process(dt: float) -> void:
	dt = minf(dt, 0.05); since += dt; ease_off(dt); curtain(dt); steer(); pair.tick(dt); sounds.beat(dt, mode == "pause")
	match mode:
		"menu": showroom(dt)
		"race", "over": drive(dt)
		"pause":
			if kind == "pursuit" and pair.net: drive(dt)          # the other one drives on
			else: sounds.quiet(dt)
	hud.tick(dt)
func curtain(dt: float) -> void:
	if then.is_valid():
		wipe = minf(1.0, wipe + dt * 4.0)
		if wipe >= 1.0: var f := then; then = Callable(); f.call()
	else: wipe = maxf(0.0, wipe - dt * 2.6)
func showroom(dt: float) -> void:
	sounds.quiet(dt); var inside: bool = menu.name() in Menu.DEN
	if inside != (den != null) and not then.is_valid(): through(den_in if inside else den_out)
	if den: den_step(dt); return
	orbit += dt * 0.10; world.tick(dt); if stand == null: return
	if stage: stage.look(cam, dt, menu.rows[menu.at].key if menu.dial() and menu.at < menu.rows.size() else "", menu.dial()); return
	var a := orbit; var p: Vector3 = stand.global_position + Vector3.UP * 0.55; cam.global_position = p + Vector3(sin(a), 0, cos(a)) * 6.4 + Vector3.UP * (0.55 + 0.35 * sin(a * 0.7)); cam.fov = 44.0; cam.near = 0.1; cam.look_at(p); cam.h_offset = lerpf(cam.h_offset, -1.75 if menu.dial() else 0.0, 1.0 - exp(-dt * 5.0)); cam.v_offset = lerpf(cam.v_offset, 0.1, 1.0 - exp(-dt * 5.0))
func drive(dt: float) -> void:
	if kind == "pursuit": pair.drive(dt); return
	box.beat(dt); cam.h_offset = 0.0; cam.v_offset = 0.0; var me: RefCounted = race.me; watched += dt; var w: Dictionary = pads.drive(dt, set_.auto, set_.manual, street or race.judge != null or race.play != null) if mode == "race" else {x = 0.0, gas = 0.0, brake = false, stop = 0.0, hand = false, shift = 0, again = false, boost = 0, view = false, look = false, call = false}
	if kind == "run":
		if race.chase: hunted += dt; if hunted >= 240.0: cups.win("long_night")
		if me.total - race.run_from > road.len * 1.6 and me.wrecked <= 0.0 and gone <= 0.0 and not then.is_valid() and me.d < 500.0: var o := race; through(cross_over); if race != o: return
	if w.again and race.go > 1.0 and me.wrecked <= 0.0 and not me.done and stop_ <= 0.0: race.once_more() if race.judge else me.back(); cam.reset(); why_lost = "You had to be put back" if test_on() else ""
	if race.go < -3.6 and race.go > -3.0 - cam.SHOT * 3.0 and (w.gas > 0.5 or w.hand or w.boost): race.go = -3.6          # whoever wants to drive drives
	if w.view: set_.view = (set_.view + 1) % 3
	if race.play and w.call: set_up_()
	if stop_ > 0.0: stop_ -= dt; w.gas = 0.0; w.boost = 0; if stop_ <= 0.0: me.frozen = false; if gone <= 0.0: me.ghost = 2.5
	var want := 1.0
	if watch:
		watch_t -= dt; want = 0.42
		if watch_t <= 0.0 or watch.wrecked <= 0.05 or me.wrecked > 0.0: watch = null; cam.reset(); pads.gas_for = 0.0
	elif me.wrecked > 0.0 and fast_ > 17.0: want = 0.10 if watched < 0.07 else 0.36 if watched < 0.95 else 1.0          # the blow itself, then time to see it
	slow = want if want < slow else lerpf(slow, want, 1.0 - exp(-dt * 3.2)); race.guard = watch != null; race.step(dt * slow, w); laptime(dt * slow, me); var n: Node3D = race.looks[me].car
	world.line.set_shader_parameter("me", me.s); world.line.set_shader_parameter("speed", me.v); var dark: bool = world.look.night > 0.5 or road.inside(me.s); var f: Basis = road.frame(me.s, me.d) * Basis(Vector3.UP, -me.psi - me.slip); var p: Vector3 = n.global_position; world.road_mat.set_shader_parameter("lampcar", Vector4(p.x, p.y + 0.6, p.z, 1.6 if dark and me.wrecked <= 0.0 else 0.0)); world.road_mat.set_shader_parameter("lampdir", f.z); if world.look.has("beams"): world.beams(race); n.light("lamps", 1.0 if dark else 0.35); n.visible = n.visible and not (set_.view == 2 and watch == null and me.wrecked <= 0.0 and race.go > 0.0 and mode == "race" and not me.done)
	if watch: cam.wreck(road, watch, dt, told_first, true); told_first = false
	elif me.wrecked > 0.0: cam.wreck(road, me, dt * slow, told_first); told_first = false
	elif race.go < -3.6: cam.film(road, race.go + 3.6 + cam.SHOT * 3.0)
	elif race.go < -1.6 and kind != "x": cam.intro(road, me, clampf((race.go + 3.6) / 2.0, 0.0, 1.0))
	elif me.done or gone > 0.0 and stop_ <= 0.0: finale(dt, me)
	else: cam.behind(road, me, dt, set_.view, w.look, set_.low); world.line.set_shader_parameter("reach", reach())
	sounds.drive(race, dt, clampf(slow * 1.1, 0.4, 1.0)) if mode == "race" else sounds.quiet(dt)
	if gone > 0.0 and race.done_at < 0.0: race.done_at = race.clock
	if gone > 0.0 and mode == "race": gone += dt; if gone > (2.6 if not kind in ["run", "hunt"] else 3.0): over()
func loud_at(what: String, p: Vector3, up: float) -> void: var q := cam.global_position.distance_to(p) if kind != "pursuit" else pair.ear(p); if q < 320.0: sounds.play(what, up - q * 0.055)
var fast_ := 0.0
func test_on() -> bool: return race != null and not race.test.is_empty()
# Time trials: your best lap drives with you, and tells you what you gained or lost. Tests: did you do it.
func laptime(dt: float, me: RefCounted) -> void:
	gap_age += dt; wrong = wrong + dt if race.play == null and me.v > 4.0 and absf(me.turned) > 1.8 and me.wrecked <= 0.0 else 0.0
	if set_.rumble and me.wrecked <= 0.0 and Engine.get_process_frames() % 6 == 0: var q: float = maxf(me.skid * 0.35, maxf(0.30 if me.abs_on > 0.0 else 0.0, me.gutter * 0.4 * clampf(me.v / 20.0, 0.0, 1.0))); if q > 0.06: pads.rumble(q, q * 0.4, 0.12)
	if test_on(): exam(me); return
	if kind != "time" or race.go < 0.0 or me.done: return
	var t: float = me.time - me.lap_from if me.lap >= 0 else me.time; var p: float = me.total - maxi(0, me.lap) * road.len; while tape.size() <= int(t * 10.0) and tape.size() < 3000: tape.append([snappedf(p, 0.01), snappedf(me.d, 0.01), snappedf(me.turned, 0.001)])
	if old.size() < 20 or not set_.ghost:
		if shade_car: shade_car.visible = false
		return
	if shade_car == null: shade_car = Car.new(); race.add_child(shade_car); shade_car.dress(old_look, false, world.shade); shade_car.light("gain", world.look.gain); shade_car.light("thin", 0.55); shade_car.light("solid", 1.0)
	var u := t * 10.0; var i := clampi(int(u), 0, old.size() - 2); var a: Array = old[i]; var b: Array = old[i + 1]; var f := clampf(u - i, 0.0, 1.0); var s: float = lerpf(a[0], b[0], f); var d: float = lerpf(a[1], b[1], f); shade_car.visible = u < old.size() and absf(road.gap(me.s, road.lap(s))) < 400.0; shade_car.global_transform = Transform3D(road.frame(s) * Basis(Vector3.UP, -lerp_angle(a[2], b[2], f)), road.at(s, d)); shade_car.spin += dt * 60.0; shade_car.pose()
	var lo := 0; var hi := old.size() - 1
	while hi - lo > 1:
		var m := (lo + hi) / 2; if old[m][0] < p: lo = m
		else: hi = m
	gap_ = t - (lo + clampf((p - old[lo][0]) / maxf(0.1, old[hi][0] - old[lo][0]), 0.0, 1.0)) * 0.1
func keep_tape(t: float, good: bool) -> void:
	if good and tape.size() > 100: old = tape.duplicate(); old_look = look.duplicate(); if shade_car: shade_car.queue_free(); shade_car = null
	if good and old.size() > 100: var f := FileAccess.open("user://ghost_%s.txt" % track, FileAccess.WRITE); if f: f.store_string(JSON.stringify({time = t, look = old_look, tape = old}))
	tape = []
func old_read() -> void:
	old = []; var path := "user://ghost_%s.txt" % track; if not FileAccess.file_exists(path) or FileAccess.open(path, FileAccess.READ).get_length() > 400000: return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)); if not j is Dictionary or not j.get("tape") is Array or not j.get("look") is Dictionary: return
	var l: Dictionary = j.look; var car_: Variant = l.get("car"); if not car_ is String or not car_ in Shop.ALL: return
	for q: Variant in j.tape: if not q is Array or q.size() != 3 or not q.all(func(e: Variant) -> bool: return e is float and is_finite(e)): return
	old = j.tape.slice(0, 3000); old_look = {car = car_, paint = 0, livery = 0, mark = 9}; for q: Array in [["paint", 11], ["livery", 5], ["mark", 11]]: var v: Variant = l.get(q[0]); if v is float: old_look[q[0]] = clampi(int(v), 0, q[1])
func exam(me: RefCounted) -> void:
	if gone > 0.0 or race.go < 0.0: return
	var e: Dictionary = race.test; if me.wrecked > 0.0 or me.has_meta("bumped"): why_lost = "You hit the wall"
	elif e.box > 0.0 and me.total > e.run + e.box: why_lost = "You went past the box"
	var there: bool = me.total >= e.run and (e.box <= 0.0 or me.v < 0.5)
	if why_lost == "" and not there: return
	gone = 0.8; if why_lost != "": hud.shout("NOT THIS TIME", why_lost); sounds.play("no", 4.0); return
	var t: float = me.time; var m := School.medal(test, t); fresh_best = medals.get(e.id, 0.0) <= 0.0 or t < medals[e.id]; if fresh_best: medals[e.id] = t
	hud.shout(School.MEDALS[m] if m > 0 else "TOO SLOW", clocked(t), Color(School.COLOURS[m])); sounds.play("gain" if m > 0 else "no", 3.0); var n := 0; var g := 0; for i in School.TESTS.size(): var q := School.medal(i, medals.get(School.TESTS[i].id, 0.0)); n += int(q > 0); g += int(q == 3)
	if n == School.TESTS.size(): cups.win("licence")
	if g == School.TESTS.size(): cups.win("all_gold")
func finale(dt: float, me: RefCounted) -> void: world.line.set_shader_parameter("reach", 0.01); orbit += dt * 0.35; var p: Vector3 = me.where().origin + Vector3.UP * 0.6; var h: Vector3 = road.vec(road.T, me.s); var a := atan2(h.x, h.z) + 0.6 + sin(orbit) * 0.5; var q := p + Vector3(sin(a), 0, cos(a)) * 6.2 + Vector3.UP * 0.7; cam.global_position = q; cam.fov = 48.0; cam.look_at(p); cam.reset()
func over() -> void:
	if kind == "tandem":
		if duel.run == 1: gone = -99.0; through(begin.bind("tandem")); return
		var by: float = duel.sums[0] - duel.sums[1]; var id: String = Tandem.LOCALS[duel.local].id; beat[id] = maxf(by, beat.get(id, -999.0)); if by > 0.0: cups.win("tandem"); if id == "noct": cups.win("nocturne")
	mode = "over"; since = 0.0; box.close()
	if kind == "run":
		fresh_best = race.me.total > best.get("run", 0.0); for q: Array in [["run", race.me.total], ["run_score", race.score], ["run_time", race.ran()]]: if q[1] > best.get(q[0], 0.0): best[q[0]] = q[1]
	wages(); keep_save(); menu.open("over"); sounds.tune("song_menu")
# What a drive pays. No coins on the road: you are paid for how you drove.
func wages() -> void:
	if kind == "pursuit": return
	var me: RefCounted = race.me
	if foe >= 0:
		if me.place == 1 and me.done and shop.beat(foe):
			prize_car = Shop.RIVALS[foe].car; cups.win("keys"); if shop.beaten.size() == Shop.RIVALS.size(): cups.win("all_keys")
		elif me.place != 1: shop.pay("For showing up", 600)
	elif kind == "race" and me.done: shop.pay(["First", "Second", "Third"][me.place - 1] if me.place < 4 else "Place %d" % me.place, int([5000, 3200, 2200, 1500, 1100, 800, 600, 500][clampi(me.place - 1, 0, 7)] * [0.7, 1.0, 1.5][level]))
	elif kind == "run": shop.pay("%.1f km" % (me.total * 0.001), int(me.total * 0.001 * 340.0)); shop.pay("Points", int(race.score / 30.0))
	elif kind == "hunt": var n: int = race.hunt.got.size(); shop.pay("%d taken down" % n, 600 * n + 75 * n * (n - 1)); shop.pay("Points", int(race.score / 30.0))
	elif test_on(): var m := School.medal(test, me.time) if why_lost == "" else 0; if m > paid_medal: shop.pay(School.MEDALS[m].capitalize(), [0, 800, 2000, 4500][m] - [0, 800, 2000, 4500][paid_medal])
	elif kind == "time" and fresh_best: shop.pay("New best lap", 1200)
	elif kind == "tandem": shop.pay("Won" if duel.sums[0] > duel.sums[1] else "Good company", 1500 + 700 * duel.local if duel.sums[0] > duel.sums[1] else 500)
	if kind in ["race", "run"]: shop.pay("%d takedowns" % race.felled if race.felled != 1 else "1 takedown", race.felled * 200); shop.pay("%d patrol cars" % race.cop_felled if race.cop_felled != 1 else "1 patrol car", race.cop_felled * 250)
# ---- pressing things outside play
func _input(e: InputEvent) -> void:
	Pads.meet(e); Signs.meet(e); if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: lately_pad = true
	elif e is InputEventKey or e is InputEventMouseButton: lately_pad = false
	if then.is_valid() or e is InputEventJoypadMotion or e.is_pressed() and e.is_echo(): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1; var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if mode == "race":
		if (key == KEY_ESCAPE or btn == JOY_BUTTON_START) and gone <= 0.0: pause()
		return
	if e is InputEventMouse: mouse(e); return
	if mode == "over" and since < 0.7: return
	if btn >= 0 and mode == "menu" and menu.name() == "pair" and pair.join(e.device): sounds.pick(true); menu.fill(); return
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
	for d: int in [-1] + Pads.all():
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
	laggy = 0.0; var v := get_viewport(); var two: Array = pair.screens() if kind == "pursuit" else []; if not two.is_empty(): ease_two(two); return
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif world.env.glow_enabled: world.env.glow_enabled = false
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
	elif v.msaa_3d != Viewport.MSAA_DISABLED: v.msaa_3d = Viewport.MSAA_DISABLED
	elif v.scaling_3d_scale > 0.6: v.scaling_3d_scale = 0.6
func ease_two(all: Array) -> void:
	var v: SubViewport = all[0]; var soft := v.msaa_3d == Viewport.MSAA_DISABLED; var thin := v.scaling_3d_scale
	if soft and world.env.glow_enabled: world.env.glow_enabled = false; return
	for s: SubViewport in all:
		if not soft: s.msaa_3d = Viewport.MSAA_DISABLED
		elif thin > 0.8: s.scaling_3d_scale = 0.75
		elif thin > 0.6: s.scaling_3d_scale = 0.6
# ---- for CR8V Station: a line to somebody else who has the same game open
func online(room: Object) -> void:
	if room and is_instance_valid(presents): presents.cut()          # somebody waits
	pair.online(room)
func lobby() -> void: pair.lobby()
func waiting(on: bool) -> void: pair.waiting(on)
func in_bout() -> bool: return mode != "menu"
