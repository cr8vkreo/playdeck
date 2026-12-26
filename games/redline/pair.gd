extends RefCounted
# Two people and one chase: who sits where, what each of them sees, and how the match stands. On one screen (two halves), or on two computers through the
# launcher (wire.gd keeps the cars together). A match has two rounds; in the second one the badge changes hands.
const Pursuit := preload("pursuit.gd"); const Wire := preload("wire.gd"); const Cam := preload("cam.gd"); const Pads := preload("pads.gd"); const Shop := preload("shop.gd"); const Car := preload("car.gd"); const Hunt := preload("hunt.gd"); const Menu := preload("menu.gd"); const Gauge := preload("gauge.gd"); const Signs := preload("signs.gd")
const BLUE := Color("2fb6ff"); const RED := Color("ff2f3a"); const GOLD := Color("ffc02e"); const GREEN := Color("3df08a"); const ICE := Color("eef3f8")
const LONE := 8.0          # seconds without a word from the other computer, then it is over
const PATIENCE := 40.0          # how long one waits for the other one to load the road
const REST := {x = 0.0, gas = 0.0, stop = 0.0, brake = false, hand = false, shift = 0, again = false, boost = 0, view = false, look = false, call = false}
var ring: Node3D; var net := false; var first := 0; var run := 0; var runs: Array = [{}, {}]; var wins := [0, 0]; var seats := [Pads.LEFT, Pads.RIGHT]; var looks: Array = []; var views: Array = []; var spot := 0; var flip := false; var dice := 0; var told := false
var note := ""; var note_t := 0.0; var robots: Array = []          # for the checks: who drives instead of the hands
# the other computer
var room: Object; var theirs := {}; var ready := false; var nth := 0; var hold := false; var hold_t := 0.0; var in_ := false; var their_in := -1; var go_in := -1.0; var state := {}; var look_t := 0.0; var wanted := ""; var waits := false; var slow_t := 0.0
func dress() -> void:
	if looks.is_empty(): looks = [ring.look.duplicate(), take("kite" if ring.look.car != "kite" else "wasp")]; looks[1].paint = 2 if looks[0].paint != 2 else 5
func take(id: String) -> Dictionary: var l: Dictionary = ring.look.duplicate() if ring.shop.has(id) else Shop.fresh(id); l.car = id; return l
func seat() -> int: return room.side if net and room else 0
func badge() -> int: return (first + run) % 2          # who wears it in this round
func runner() -> int: return 1 - badge()
func name_(i: int) -> String:
	if not net: return "PLAYER %d" % (i + 1)
	if room == null: return "YOU" if i == 0 else "THEY"
	return clean(room.nickname if i == room.side else room.peer_name, "YOU" if i == room.side else "THEY")
static func clean(s: Variant, other := "") -> String: var t := String(s).strip_edges().replace("\n", " ").left(16).to_upper() if s is String else ""; return t if t != "" else other
func live() -> bool: return ring.kind == "pursuit" and ring.race != null and ring.mode != "menu" and not views.is_empty()
func say(t: String) -> void: note = t; note_t = 6.0
# ---- one round
func set_out() -> void:          # a new match on one screen
	net = false; run = 0; runs = [{}, {}]; told = false; roll(); ring.start("pursuit")
func roll() -> void: spot = (spot + randi_range(1, 3)) % 4; flip = randf() < 0.5; dice = randi() % 1000000000
func fill(how: Dictionary) -> void:
	dress(); var c: Dictionary = car_of(badge()); var q := Hunt.suit("interceptor", c, ring.shop.spec(ring.look.car)); how.look = q[0]; how.spec = q[1]; var l: Dictionary = car_of(runner()); how.look2 = l; how.spec2 = Pursuit.getaway(l.car); how.aids = [ring.aids(), ring.aids()]; how.spot = spot
	if net: how.seed = dice
func car_of(i: int) -> Dictionary: return looks[0 if i == seat() else 1] if net else looks[i]
func open() -> void:
	close(); var race: Node3D = ring.race; robots = []; slow_t = 0.0
	if net:
		var w := Wire.new(); w.latency = room.latency / 1000.0; w.set_up(race, badge() == seat(), room.side == 0, tell_, quick_); views = [view(w.mine, seat(), ring.cam, ring.pads, Rect2(0, 0, 1, 1))]; in_ = true; hold = true; hold_t = 0.0; go_in = -1.0; tell_({k = "in"}); both_in(); return
	var top: Viewport = ring.get_viewport()
	for i in 2:
		var p := Pads.new(); p.only = [seats[i]]; p.forget(); var cam := Cam.new(); cam.far = 4200.0; var box := SubViewportContainer.new(); box.stretch = true; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; var s := SubViewport.new(); s.world_3d = top.find_world_3d(); s.render_target_update_mode = SubViewport.UPDATE_ALWAYS; s.audio_listener_enable_3d = false; s.positional_shadow_atlas_size = 0
		box.add_child(s); s.add_child(cam); ring.hud.get_parent().add_child(box); ring.hud.get_parent().move_child(box, i); cam.make_current(); var v := view(race.me if i == badge() else race.them, i, cam, p, Rect2(0, i * 0.5, 1, 0.5)); v.box = box; views.append(v)
	top.disable_3d = true; fit(); quality()
func view(c: RefCounted, seat_: int, cam: Camera3D, pads: RefCounted, part: Rect2) -> Dictionary: return {c = c, seat = seat_, cam = cam, pads = pads, part = part, box = null, eye = mini(1, ring.set_.view), raw = 60.0, first = true, text = "", sub = "", tone = ICE, age = 9.0, red = 0.0, needle = 0.0, gauge = Gauge.new(), look = false, touch = 9.0}
func close() -> void:
	for v: Dictionary in views: if v.box: v.box.queue_free()
	var had := views.size() > 1; views = []; hold = false; in_ = false
	if had: ring.get_viewport().disable_3d = false; ring.cam.make_current()
func fit() -> void:
	var s: Vector2 = ring.get_viewport().get_visible_rect().size
	for v: Dictionary in views: if v.box: v.box.position = v.part.position * s + Vector2(0, 2 if v.part.position.y > 0.0 else 0); v.box.size = v.part.size * s - Vector2(0, 2)
func screens() -> Array: return views.filter(func(v: Dictionary) -> bool: return v.box != null).map(func(v: Dictionary) -> Viewport: return v.box.get_child(0))
func quality() -> void:          # two pictures cost more than one: a step softer from the start
	for s: SubViewport in screens(): s.msaa_3d = Viewport.MSAA_DISABLED if ring.set_.low or ring.set_.safe > 1 else Viewport.MSAA_2X; s.scaling_3d_scale = 0.75 if ring.set_.low else 1.0
# ---- driving
func drive(dt: float) -> void:
	var race: Node3D = ring.race; var duo: RefCounted = race.duo; ring.box.beat(dt); ring.cam.h_offset = 0.0; ring.cam.v_offset = 0.0; fit(); var on: bool = ring.mode == "race"; var w: Array = [REST, REST]
	for v: Dictionary in views:
		var q: Dictionary = v.pads.drive(dt, ring.set_.auto, ring.set_.manual, true) if on else REST.duplicate(); v.age += dt; v.touch += dt; v.red = maxf(0.0, v.red - dt * 1.6); v.look = q.look
		if q.view: v.eye = (v.eye + 1) % (3 if v.box == null else 2); if v.box == null: ring.set_.view = v.eye
		if q.again and race.go > 1.0 and v.c.wrecked <= 0.0 and not duo.over: v.c.back(); v.cam.reset()
		if duo.over: q.gas = 0.0; q.boost = 0; q.stop = 0.35; q.call = false
		w[0 if v.c == race.me else 1] = q
	if hold:
		waiting_(dt); if not live(): return
	else:
		if race.wire and race.wire.silent > LONE: gone_("The connection to %s was lost" % name_(1 - seat()).capitalize()); return
		slow_t = maxf(0.0, slow_t - dt); ring.slow = lerpf(ring.slow, 0.42 if slow_t > 0.0 and not net else 1.0, 1.0 - exp(-dt * 9.0)); race.guard = false
		if not robots.is_empty(): w = [robots[0].call(race.me, dt), robots[1].call(race.them, dt)]
		if race.wire: race.wire.latency = lerpf(race.wire.latency, clampf(room.latency / 1000.0, 0.0, 1.0), 0.05)
		race.wish2 = w[1]; race.step(dt * ring.slow, w[0])
	var world: Node3D = ring.world; var line := 0.01
	for v: Dictionary in views:
		var c: RefCounted = v.c; var cam: Camera3D = v.cam; cam.fov = v.raw; var n: Node3D = race.looks[c].car; var dark: bool = world.look.night > 0.5 or ring.road.inside(c.s); n.light("lamps", 1.0 if dark else 0.35)
		if v.box == null: world.line.set_shader_parameter("me", c.s); world.line.set_shader_parameter("speed", c.v); line = ring.reach(); n.visible = n.visible and not (v.eye == 2 and c.wrecked <= 0.0 and race.go > 0.0 and on)
		var two := "" if v == views[0] else "2"; var p: Vector3 = n.global_position; world.road_mat.set_shader_parameter("lampcar" + two, Vector4(p.x, p.y + 0.6, p.z, 1.6 if dark and c.wrecked <= 0.0 else 0.0)); world.road_mat.set_shader_parameter("lampdir" + two, n.global_basis.z.normalized())
		if c.wrecked > 0.0: cam.wreck(ring.road, c, dt * ring.slow, v.first); v.first = false
		elif race.go < -1.6: cam.intro(ring.road, c, clampf((race.go + 3.6) / 2.0, 0.0, 1.0)); v.first = true
		else: cam.behind(ring.road, c, dt, v.eye, v.look, ring.set_.low); v.first = true
		v.raw = cam.fov; if v.box: cam.fov = v.raw * 0.74
		if ring.set_.rumble and on and c.wrecked <= 0.0 and Engine.get_process_frames() % 6 == 0: var q: float = maxf(c.skid * 0.35, maxf(0.30 if c.abs_on > 0.0 else 0.0, c.gutter * 0.4 * clampf(c.v / 20.0, 0.0, 1.0))); if q > 0.06: v.pads.rumble(q, q * 0.4, 0.12)
	world.line.set_shader_parameter("reach", line)
	if on or net: ring.sounds.drive(race, dt, clampf(ring.slow * 1.1, 0.4, 1.0))
	if run == 1 and not told and not duo.over and duo.t > float(runs[badge()].get("secs", 999.0)) + 0.05: told = true; for v: Dictionary in views: put(v, "LONGER THAN %s" % name_(badge()) if v.c == race.them else "THEY ARE IN FRONT NOW", "", GOLD)
	if ring.gone > 0.0: race.done_at = race.clock if race.done_at < 0.0 else race.done_at; ring.gone += dt; if ring.gone > 4.2: round_over()
func round_over() -> void:
	if ring.gone < 0.0: return
	if run == 0:
		if not net: ring.gone = -99.0; run = 1; told = false; roll(); ring.through(ring.begin.bind("pursuit"))
		elif room and room.side == 0: ring.gone = -99.0; send_out(1)
		return
	ring.gone = -99.0; var q := Pursuit.winner(runs); if q >= 0: wins[q] += 1
	ready = false; ring.over(); send()
# ---- what happens to whom
func of(c: RefCounted) -> Array: return views.filter(func(v: Dictionary) -> bool: return v.c == c)
func put(v: Dictionary, t: String, sub := "", c := ICE) -> void: v.text = t; v.sub = sub; v.tone = c; v.age = 0.0
func jolt(c: RefCounted, cam: float, a: float, b: float, t: float) -> bool:
	var l := of(c); for v: Dictionary in l:
		if cam > 0.0: v.cam.kick(cam)
		if ring.set_.rumble: v.pads.rumble(a, b, t)
	return not l.is_empty()
func far(c: RefCounted) -> float: return views.reduce(func(a: float, v: Dictionary) -> float: return minf(a, absf(ring.road.gap(v.c.s, c.s))), 999.0)
func ear(p: Vector3) -> float: return views.reduce(func(a: float, v: Dictionary) -> float: return minf(a, v.cam.global_position.distance_to(p)), 9999.0)
# Gives true when nobody else has to hear about it.
func heard(what: String, more: Variant) -> bool:
	var race: Node3D = ring.race; var s: Node = ring.sounds; var cop: RefCounted = race.me; var run_: RefCounted = race.them; var c: RefCounted = more[0] if more is Array and not more.is_empty() and more[0] is RefCounted else null
	match what:
		"p_over":
			ring.gone = 0.01; var r := {away = more[0], why = more[1], secs = snappedf(more[2], 0.1), hurt = snappedf(more[3], 0.001)}; runs[runner()] = r; s.play("gain" if more[0] else "felled"); s.duck = 1.6; slow_t = 0.0 if more[0] else 1.1; var how: String = "%s   ·   %s" % [more[1], clock_(r.secs)]
			for v: Dictionary in views: put(v, ("YOU GOT AWAY" if more[0] else "CAUGHT") if v.c == run_ else ("THEY GOT AWAY" if more[0] else "YOU GOT THEM"), how, GREEN if (v.c == run_) == more[0] else RED)
		"p_call": s.play("radio", 6.0); for v: Dictionary in of(cop): put(v, "ROADBLOCK CALLED", "At the post in %d m" % more, BLUE)
		"p_block": s.play("radio", 5.0); for v: Dictionary in views: put(v, "ROADBLOCK AHEAD" if v.c == run_ else "ROADBLOCK IS UP", "Find the gap" if v.c == run_ else "Drive them into it", BLUE)
		"p_no": s.play("no", -4.0); for v: Dictionary in of(cop): put(v, String(more), "", ICE)
		"p_unit": s.play("yelp", 2.0); for v: Dictionary in of(cop): put(v, "NEXT UNIT", "You take over from another patrol", BLUE); v.cam.reset()
		"launch", "launch2": var q: RefCounted = cop if what == "launch" else run_; if jolt(q, 0.5, 0.2, 0.4, 0.2): s.play("light"); for v: Dictionary in of(q): put(v, "PERFECT START", "", GOLD)
		"slag", "slag2": var q: RefCounted = cop if what == "slag" else run_; if jolt(q, 0.4, 0.7, 0.9, 0.7): s.play("splash", -4.0, 0.8); for v: Dictionary in of(q): put(v, "SPUN OUT", "Slag under the wheels", RED)
		"spiked", "spiked2": if jolt(run_, 0.4, 0.8, 0.8, 0.4): s.play("pop", 6.0); for v: Dictionary in of(run_): put(v, "SPIKES", "Hold on until they are out", RED)
		"close": if more.size() > 2 and jolt(more[2], 0.0, 0.1, 0.0, 0.05): s.play("whoosh", 1.0, 1.2)
		"land": if jolt(c, clampf(more[1] * 0.07, 0.1, 0.8), 0.4, 0.6, 0.18): s.play("thump", clampf(more[1] * 0.6 - 12.0, -10.0, 0.0), 0.8)
		"air": if not of(c).is_empty(): s.play("whoosh", 0.0, 0.8)
		"wall": if jolt(c, clampf(more[1] * 0.06, 0.1, 0.8), 0.5, 0.5, 0.15) or far(c) < 70.0: s.play("knock" if more[1] < 6.0 else "crunch", clampf(more[1] - 10.0, -8.0, 0.0))
		"crunch": if jolt(c, clampf(more[1] * 0.06, 0.08, 0.8), 0.7, 0.4, 0.15) or far(c) < 70.0: s.play("roll" if more[1] < 9.0 else "crush", clampf(more[1] * 0.9 - 12.0, -13.0, 0.0), 1.0, 0.12)
		"thump": var a := jolt(more[0], clampf(more[2] * 0.05, 0.1, 0.6), 0.6, 0.5, 0.15); var b := jolt(more[1], clampf(more[2] * 0.05, 0.1, 0.6), 0.6, 0.5, 0.15); if a or b: s.play("thump", clampf(more[2] - 8.0, -8.0, 2.0)); s.play("knock", -6.0)
		"traffic": var q := far(c); if q < 90.0: s.play("crush", -q * 0.22); s.play("glass", -6.0 - q * 0.22); jolt(c, 0.6, 0.6, 0.8, 0.25)
		"wreck":
			if not of(c).is_empty() or far(c) < 160.0: s.play("crush"); s.play("smash", -5.0); s.play("glass", -4.0)
			jolt(c, 1.3, 1.0, 1.0, 0.6); for v: Dictionary in of(c): v.red = 0.7; v.first = true; if v.c == cop: put(v, String(c.crash.get("why", "")).to_upper(), "", RED)
		"saved": jolt(c, 0.3, 0.2, 0.2, 0.1)
		"back": for v: Dictionary in of(c): v.cam.reset()
		"scrap", "works_loose", "torn", "glass", "signal", "rumble", "horn", "creak", "swell", "gust", "burst", "rock", "splash", "count", "go", "load", "log", "fell", "blown", "skid", "boomed", "barrel": return false
	return true
static func clock_(t: float) -> String: return "%d:%04.1f" % [int(t / 60.0), fmod(t, 60.0)]
# ---- the other computer
func online(r: Object) -> void:
	if r == room:
		if room: send()
	else:
		if room and room.heard.is_connected(hear): room.heard.disconnect(hear)
		if room and room.arrived.is_connected(send): room.arrived.disconnect(send)
		var was: bool = net and (live() or ring.menu.name() == "pair"); room = r; theirs = {}; ready = false; wins = [0, 0]
		if room: room.heard.connect(hear); room.arrived.connect(send); send()
		elif was: gone_("The chase is over: they left")
	refill()
func tell_(d: Dictionary) -> void: d.r = nth; if room: room.tell(d)
func quick_(d: Dictionary) -> void:
	d.r = nth; if room == null or not room.together(): return
	if room.get("link") != null and room.link.has_method("send_fast"): room.link.send_fast({t = "game", id = room.here, d = d})
	else: room.tell(d)
func here() -> bool: return net and ring.menu.name() in ["pair", "tracks", "rides", "over"] and ring.mode in ["menu", "over"]
func send() -> void:
	if room == null: return
	dress(); var l: Dictionary = looks[0]; room.tell({k = "p", car = l.car, paint = l.paint, livery = l.livery, mark = l.mark, ready = ready and here(), here = here(), track = ring.track, first = first})
static func whole(v: Variant, n: int) -> bool: return (v is float or v is int) and is_finite(v) and v == floorf(v) and v >= 0 and v < n
static func car_ok(d: Variant) -> bool: return d is Dictionary and d.get("car") is String and d.car in Shop.ALL and whole(d.get("paint"), 12) and whole(d.get("livery"), 6) and whole(d.get("mark"), 12)
static func car_in(d: Dictionary) -> Dictionary: return {car = d.car, paint = int(d.paint), livery = int(d.livery), mark = int(d.mark)}
static func road_ok(v: Variant) -> bool: return v is String and Menu.TRACKS.any(func(q: Array) -> bool: return q[0] == v)
func hear(d: Dictionary) -> void:
	if room == null: return
	if d.is_empty():
		var was := not theirs.is_empty(); theirs = {}; ready = false; if net and ring.kind == "pursuit" and ring.mode in ["race", "pause", "over"]: gone_("%s left the game" % name_(1 - seat()).capitalize())
		elif was: refill()
		return
	match d.get("k"):
		"p":
			if not car_ok(d) or not d.get("ready") is bool or not d.get("here") is bool or not road_ok(d.get("track")) or not whole(d.get("first"), 2): return
			dress(); theirs = {ready = d.ready, here = d.here, car = car_in(d)}; var idle: bool = net and not (live() and ring.mode != "over"); if idle: looks[1] = theirs.car
			if idle and room.side == 1: ring.track = d.track; first = int(d.first)
			refill(); start_()
		"go":
			if room.side == 0 or not net or not road_ok(d.get("track")) or not whole(d.get("first"), 2) or not whole(d.get("run"), 2) or not whole(d.get("spot"), 4) or not d.get("flip") is bool or not whole(d.get("dice"), 1000000000) or not whole(d.get("n"), 1000000000) or not d.get("cars") is Array or d.cars.size() != 2 or not d.cars.all(car_ok): return
			ring.track = d.track; first = int(d.first); spot = int(d.spot); flip = d.flip; dice = int(d.dice); looks = [car_in(d.cars[1]), car_in(d.cars[0])]; away(int(d.run), int(d.n))
		"in": if whole(d.get("r"), 1000000000): their_in = int(d.r); both_in()
		"run": if whole(d.get("r"), 1000000000) and int(d.r) == nth and hold: let_go_()
		"q": if net and live(): gone_("%s stopped the chase" % name_(1 - seat()).capitalize(), false)
		_: if net and live() and ring.race.wire and whole(d.get("r"), 1000000000) and int(d.r) == nth: ring.race.wire.hear(d)
# Both are ready: the first computer says what is played, and both begin.
func start_() -> void:
	if room == null or room.side != 0 or not net or not ready or not theirs.get("ready", false) or not here(): return
	if ring.mode == "over": first = 1 - first
	send_out(0)
func send_out(run_: int) -> void:
	dress(); if theirs.has("car") and run_ == 0: looks[1] = theirs.car
	roll(); var n := randi() % 1000000000; room.tell({k = "go", run = run_, first = first, track = ring.track, spot = spot, flip = flip, dice = dice, n = n, cars = [looks[0], looks[1]]}); away(run_, n)
func away(run_: int, n: int) -> void:
	run = run_; nth = n; told = false; if run == 0: runs = [{}, {}]
	ready = false; ring.start("pursuit")
func both_in() -> void:
	if not (in_ and hold and their_in == nth and room and room.side == 0) or go_in >= 0.0: return
	tell_({k = "run"}); go_in = clampf(room.latency / 2000.0, 0.0, 0.4)
func let_go_() -> void: hold = false; ring.race.go = -4.6; ring.race.wire.silent = 0.0
func waiting_(dt: float) -> void:
	hold_t += dt; if go_in >= 0.0: go_in -= dt; if go_in < 0.0: let_go_(); return
	if hold_t > PATIENCE: gone_("%s never arrived at the start" % name_(1 - seat()).capitalize())
func quit() -> void: if net and room and live(): tell_({k = "q"})
# Back to where the two of them choose, or to the page where one looks for somebody.
func gone_(why: String, say_so := true) -> void:
	if say_so and room and net and live(): tell_({k = "q"})
	say(why); ready = false; ring.through(func() -> void: ring.back_now(); ring.menu.trail = ["main", "police", "net"] + (["pair"] if room else []); ring.menu.fill(); send())
# ---- the pages: what the launcher knows about friends, lobbies and strangers
func can() -> bool: return ring.launcher.has("net") and ring.launcher.has("act")
func act(what: String, arg: Variant = null) -> void: if can(): ring.launcher.act.call(what, arg); look()
func look() -> void: if can(): state = ring.launcher.net.call()
func tick(dt: float) -> void:
	note_t = maxf(0.0, note_t - dt); if ring.mode == "race" or not ring.menu.name() in ["net", "lobbies", "mates", "stranger", "pair"]: return
	look_t -= dt; if look_t > 0.0: return
	look_t = 0.3; if ring.menu.name() != "pair": look(); refill()
	if ring.menu.name() == "net" and room and theirs.get("here", false): ring.menu.go("pair")
func refill() -> void:
	var m: RefCounted = ring.menu; if not m.name() in ["net", "lobbies", "mates", "pair", "over"]: return
	var was: String = id_(m.rows[m.at]) if m.at < m.rows.size() else ""; m.fill(); for i in m.rows.size(): if id_(m.rows[i]) == was: m.at = i
static func id_(q: Dictionary) -> String: return "%s %s" % [q.key, q.get("id", q.get("n", ""))]
func rows(page: String) -> Array:
	var o: Array = []; var how: String = state.get("how", ""); var word: String = state.get("word", "")
	match page:
		"net":
			if not can(): return [{key = "done", name = "BACK", hint = "Start Redline from CR8V Station to play over the internet"}]
			for i in mini(2, state.get("asks", []).size()): var a: Dictionary = state.asks[i]; o.append({key = "ask", n = i, name = "LET %s IN" % clean(a.name) if a.kind == "knock" else "JOIN %s" % clean(a.name) if a.kind == "party" else "ADD %s" % clean(a.name), hint = {friend = "Wants to be friends", knock = "Wants to join you", party = "Wants you in their party. Your microphone turns on"}.get(a.kind, "")})
			if room: o.append({key = "pair", name = "TO THE CHASE", hint = "%s is connected" % clean(room.peer_name, "Somebody").capitalize()})
			elif state.get("blocked", "") == "":
				o.append({key = "quick", name = "STOP LOOKING" if how == "quick" else "QUICK PLAY", hint = word if how == "quick" else "The first player who is looking for a chase right now"}); o.append({key = "look", name = "FIND A LOBBY", hint = "See who has one open, and pick"}); o.append({key = "host", name = "CLOSE MY LOBBY" if how == "host" else "OPEN A LOBBY", hint = word if how == "host" else "Anybody who is looking can join"})
			var on: int = state.get("friends", []).filter(func(f: Dictionary) -> bool: return f.on).size(); o.append({key = "mates", name = "INVITE A FRIEND", hint = "%d online. Whoever says yes comes straight in here" % on})
			if not state.get("party", []).is_empty(): o.append({key = "off", name = "LEAVE THE PARTY", hint = "You go on alone"})
		"mates":
			for f: Dictionary in state.get("friends", []).slice(0, 7): o.append({key = "mate", id = f.id, name = clean(f.name, "FRIEND"), hint = "Is with you" if f.inside else "Invited. Press again to take it back" if f.asked else "Online. Press to invite" if f.on else "Not online"})
			o.append({key = "add", name = "ADD A FRIEND", hint = "With their friend code. Yours is %s" % state.get("code", "...")})
		"lobbies":
			for l: Dictionary in state.get("lobbies", []).slice(0, 7): o.append({key = "lobby", n = l.n, name = clean(l.name, "LOBBY"), hint = String(l.line).left(60) if String(l.line) != "" else "Open for anybody"})
			o.append({key = "relook", name = "SEARCH AGAIN", hint = word})
		"stranger": o = [{key = "known", name = "GO AHEAD", hint = "You only see this once"}]
	o.append({key = "done", name = "BACK", hint = ""})
	return o
# Strangers connect to each other directly. That is said once before the first time.
func begin(what: String) -> void:
	if not state.get("known", false): wanted = what; ring.menu.go("stranger"); return
	match what:
		"look":
			if state.get("how", "") != "look": act("look")
			ring.menu.go("lobbies")
		"host": act("host", "Two-player police chase"); refill()
		_: act(what); refill()
func press(q: Dictionary) -> bool:
	match q.key:
		"quick", "look", "host": begin(q.key)
		"known": act("known"); ring.menu.trail.pop_back(); state.known = true; begin(wanted)
		"relook": act("again" if state.get("how", "") == "look" else "look"); refill()
		"lobby": act("join", q.n)
		"mate": act("invite", q.id); refill()
		"add": act("add")
		"off": act("leave"); refill()
		"ask": if q.n < state.get("asks", []).size(): act("yes", state.asks[q.n]); refill()
		_: return false
	return true
func left(page: String) -> void:
	if page == "lobbies" and state.get("how", "") == "look": act("stop")
	if page == "net": net = false; if waits and ring.launcher.has("stay"): waits = false; ring.launcher.stay.call()
	if page == "pair" and net: ready = false; send.call_deferred()
func enter(page: String) -> void:
	dress()
	match page:
		"couch": net = false; wins = [0, 0]; first = randi() % 2; settle(); ring.menu.go("pair")
		"net": act("open"); ring.menu.go("net"); if room: go_pair()
func go_pair() -> void:
	net = true; first = 0 if room.side == 1 else first; if theirs.has("car"): looks[1] = theirs.car
	ring.menu.trail = ["main", "police", "net", "pair"]; ring.menu.at = 0; ring.menu.fill(); for i in ring.menu.rows.size(): if ring.menu.rows[i].key == "pgo": ring.menu.at = i
	send()
func lobby() -> void:
	if room == null: return
	if ring.mode != "menu": ring.back_now()
	waits = false; dress(); go_pair()
func waiting(on: bool) -> void:
	waits = on; if on and ring.mode == "menu" and not ring.menu.name() in ["net", "pair"]: look(); ring.menu.trail = ["main", "police", "net"]; ring.menu.fill()
# ---- who drives with what
func hands() -> Array: return Pads.all() + [Pads.LEFT, Pads.RIGHT]
func settle() -> void:          # controllers first, then the halves of the keyboard; what still fits stays
	var all := hands(); for i in 2: if not seats[i] in all or i == 1 and seats[1] == seats[0]: seats[i] = -9
	var free := all.filter(func(d: int) -> bool: return not d in seats)
	for i in 2: if seats[i] == -9 or seats[i] < 0 and not free.is_empty() and free[0] >= 0: seats[i] = free.pop_front()
func next_hand(i: int) -> void:
	var all := hands(); var n := all.size(); var at := all.find(seats[i]); for j in range(1, n + 1): var d: int = all[(at + j) % n]; if d != seats[1 - i]: seats[i] = d; return
	seats = [seats[1], seats[0]]
# Somebody picks up a controller that nobody has: they take the first seat at the keyboard.
func join(d: int) -> bool:
	if net or d in seats: return false
	for i in 2: if seats[i] < 0: seats[i] = d; return true
	return false
func hand_(i: int) -> String:
	var d: int = seats[i]; if d == Pads.LEFT: return "KEYBOARD, LEFT HALF"
	if d == Pads.RIGHT: return "KEYBOARD, ARROWS"
	return "CONTROLLER %d" % (Pads.all().find(d) + 1)
func keys_(i: int) -> String:
	if seats[i] == Pads.LEFT: return "W A S D, Space brakes by hand, Shift nitro, E roadblock, hold R: back on road"
	if seats[i] == Pads.RIGHT: return "Arrows, comma brakes by hand, stop nitro, Enter roadblock, hold L: back on road"
	return Signs.say("R2 gas, L2 brake, B or X hand brake, A or R1 nitro") + ", D-pad up roadblock"
