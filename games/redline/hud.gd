extends Control
# Everything flat on the screen: slanted glass, big numbers, one red. Drawn for a height of 1080 and scaled.
const Kit := preload("kit.gd"); const Car := preload("car.gd"); const Racer := preload("racer.gd"); const Menu := preload("menu.gd"); const Stage := preload("events.gd"); const School := preload("school.gd")
const RED := Color("ff2f3a"); const ICE := Color("eef3f8"); const DIM := Color("9aa6b5"); const DARK := Color(0.025, 0.032, 0.048, 0.72); const BLUE := Color("2fb6ff"); const GOLD := Color("ffc02e"); const GREEN := Color("3df08a"); const SK := 0.22
var ring: Node; var k := 1.0; var w := 1920.0; var clock := 0.0; var calls: Array = []; var big_ := {text = "", sub = "", age = 9.0, c = RED}; var path := PackedVector2Array(); var path_of := ""; var box := Rect2(); var show_nitro := 0.0; var needle := 0.0; var count := 0; var count_age := 9.0; var red_ := 0.0; var feed: Array = []; var place_seen := 0; var place_age := 9.0; var split := {text = "", age = 9.0, good = true}
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func start() -> void: calls.clear(); feed.clear(); big_.age = 9.0; count_age = 9.0; split.age = 9.0; place_seen = 0
func tick(dt: float) -> void:
	size = get_viewport_rect().size; position = Vector2.ZERO; k = maxf(0.01, minf(size.y / 1080.0, size.x / 1660.0)); w = size.x / k; clock += dt; big_.age += dt; count_age += dt; place_age += dt; split.age += dt; red_ = maxf(0.0, red_ - dt * 1.6)
	for c: Dictionary in calls + feed: c.age += dt
	while not calls.is_empty() and calls[0].age > 1.7: calls.pop_front()
	while not feed.is_empty() and feed[0].age > 4.5: feed.pop_front()
	queue_redraw()
func say(t: String, c := ICE) -> void: calls.append({text = t, age = 0.0, c = c}); if calls.size() > 4: calls.pop_front()
func shout(t: String, sub := "", c := RED) -> void: big_ = {text = t, sub = sub, age = 0.0, c = c}
func heard(what: String, more: Variant) -> void:
	var me: RefCounted = ring.race.me
	match what:
		"count": count = more; count_age = 0.0
		"go": count = 0; count_age = 0.0
		"launch": say("PERFECT START", GOLD)
		"snap": if more[1] > 1.1 and ring.street: say("DRIFT  %.1f s" % more[1], BLUE)
		"stunt": say(("BARREL ROLL" if more[1][0] > 0 else "FLAT SPIN") + ("  x%d" % (more[1][0] + more[1][1]) if more[1][0] + more[1][1] > 1 else ""), GOLD)
		"jump": say("AIR  %.1f s" % more[1], BLUE)
		"close": say("NEAR MISS", ICE)
		"spiked": shout("SPIKES", "Hold on until they are out", RED)
		"wreck": red_ = 1.0; shout("WRECKED", more[1], RED)
		"felled":
			var c: RefCounted = more[0]; var by: RefCounted = more[1]
			if by == me and c != me: shout("TAKEDOWN" if c.who == "rival" else "PATROL CAR DOWN", c.name + "  ·  " + c.crash.why if c.who == "rival" else "", GOLD)
			elif by != null and by != c: feed.append({a = by.name, b = c.name, age = 0.0, cop = by.who == "cop", me = c == me})
			else: feed.append({a = "", b = c.name, age = 0.0, cop = false, me = c == me})
			while feed.size() > 4: feed.pop_front()
		"chase": shout("POLICE", "They have seen enough", BLUE)
		"clear": shout("YOU LOST THEM" if ring.kind == "race" else "OUT OF SIGHT", "", GREEN)
		"block": shout("ROADBLOCK AHEAD", "Find the gap", BLUE)
		"busted": shout("BUSTED", "%d of 3" % more if ring.kind == "chase" else "", BLUE); red_ = 1.0
		"event":
			if more[1] == me: say(Stage.TOLD[more[0].kind], RED)
			else: shout(Stage.TOLD[more[0].kind], "%s set it off" % more[1].name, RED)
		"lap":
			if ring.test_on(): return
			var b: float = ring.best.get("%s_%s" % [ring.key_(), ring.track], 0.0); split = {text = "LAP  " + ring.clocked(more[1]), age = 0.0, good = b <= 0.0 or more[1] < b}
			if ring.kind == "race" and more[0] == ring.race.laps - 1: shout("LAST LAP", "", ICE)
		"finish": shout(["WINNER", "SECOND", "THIRD"][more - 1] if more < 4 else "FINISHED", "" if ring.kind != "race" else "Place %d of %d" % [more, ring.race.racers.size()], GOLD if more == 1 else ICE)
# ---- letters and glass
func txt(s: String, p: Vector2, sz: int, c: Color, align := 0, f: Font = null) -> void:
	f = Kit.bold() if f == null else f; if align > 0: p.x -= f.get_string_size(s, 0, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func edge(s: String, p: Vector2, sz: int, c: Color, align := 0, thick := 8, f: Font = null) -> void:
	f = Kit.big() if f == null else f; if align > 0: p.x -= f.get_string_size(s, 0, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, thick, Color(0, 0, 0, 0.45 * c.a)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func long(s: String, sz: int, f: Font = null) -> float: return (Kit.bold() if f == null else f).get_string_size(s, 0, -1, sz).x
func flow(s: String, p: Vector2, wide: float, sz: int, c: Color, lines := 3) -> void: draw_multiline_string(Kit.plain(), p, s, HORIZONTAL_ALIGNMENT_LEFT, wide, sz, lines, c)
func lean(on: bool, y := 540.0) -> void:            # everything after this leans, round the height y
	if on: draw_set_transform_matrix(Transform2D(Vector2(k, 0), Vector2(-SK * k, k), Vector2(SK * y * k, 0)))
	else: draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
func slab(r: Rect2, c: Color) -> void: var s := r.size.y * SK; draw_colored_polygon(PackedVector2Array([r.position + Vector2(s, 0), Vector2(r.end.x + s * 0.0, r.position.y), r.end - Vector2(s, 0), Vector2(r.position.x, r.end.y)]), c)
func rim(r: Rect2, c: Color, t := 2.0) -> void: var s := r.size.y * SK; draw_polyline(PackedVector2Array([r.position + Vector2(s, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(s, 0), Vector2(r.position.x, r.end.y), r.position + Vector2(s, 0)]), c, t, true)
func fade_(r: Rect2, a: Color, b: Color, flat := true) -> void: draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, b, a] if flat else [a, a, b, b]))
func _draw() -> void:
	if ring == null or size.y < 10: return
	lean(false)
	match ring.mode:
		"race": field()
		"menu": page()
		"pause": field(); draw_rect(Rect2(0, 0, w, 1600), Color(0.01, 0.015, 0.03, 0.66)); page()
		"over": draw_rect(Rect2(0, 0, w, 1600), Color(0.01, 0.015, 0.03, 0.42)); done()
	if ring.wipe > 0.0: var u: float = ring.wipe; for i in 3: var x := lerpf(-w * 1.5, 0.0, clampf(u * 1.5 - i * 0.18, 0.0, 1.0)); draw_colored_polygon(PackedVector2Array([Vector2(x - 300, 0), Vector2(x + w + 300, 0), Vector2(x + w, 1600), Vector2(x - 500, 1600)]), [RED, Color("7a0f1c"), Color("07090e")][i])
# ---- racing
func field() -> void:
	var race: Node3D = ring.race; var me: RefCounted = race.me; if me == null: return
	var hot: float = race.tinted; if race.chase and hot > 0.02: var b := fmod(clock * 2.4, 1.0) < 0.5; fade_(Rect2(0, 0, 260, 1600), Color(RED if b else BLUE, 0.30 * hot), Color(0, 0, 0, 0)); fade_(Rect2(w - 260, 0, 260, 1600), Color(0, 0, 0, 0), Color(BLUE if b else RED, 0.30 * hot))
	if red_ > 0.0: draw_rect(Rect2(0, 0, w, 1600), Color(0.6, 0.0, 0.02, red_ * 0.30))
	streaks(me)
	if ring.watch or me.wrecked > 0.0 and ring.watched < 1.0: draw_rect(Rect2(0, 0, w, 92), Color(0, 0, 0, 0.92)); draw_rect(Rect2(0, 988, w, 640), Color(0, 0, 0, 0.92)); banner(); return
	if race.go < -1.7: intro(); return
	if ring.gone > 0.0: banner(); return
	corner(race, me); dial(me); map(race, me); board(race, me); law(race); prompt(race, me); banner(); lights()
	for i in calls.size(): var c: Dictionary = calls[calls.size() - 1 - i]; var a := clampf(minf(c.age * 9.0, (1.7 - c.age) * 4.0), 0.0, 1.0); edge(c.text, Vector2(w * 0.5 + (1.0 - clampf(c.age * 8.0, 0.0, 1.0)) * 60.0, 540 - i * 44), 34, Color(c.c, a * (1.0 if i == 0 else 0.6)), 1, 8)
func streaks(me: RefCounted) -> void:
	var a := clampf((me.v - 58.0) / 80.0, 0.0, 0.22) + 0.30 * float(me.burn); if a < 0.03 or me.wrecked > 0.0: return
	var c := Vector2(w * 0.5, 470); for i in 26: var q := fmod(i * 0.618 + floorf(clock * 24.0) * 0.377, 1.0); var t := q * TAU; var d := Vector2(cos(t) * w * 0.62, sin(t) * 640.0); var u := 0.80 + 0.25 * fmod(i * 0.37 + clock * 3.0, 1.0); draw_line(c + d * u, c + d * (u + 0.20), Color(1, 1, 1, a * 0.22), 2.0 + 2.0 * fmod(i * 0.71, 1.0), true)
func lights() -> void:
	if count_age > 1.0: return
	var a := clampf((1.0 - count_age) * 2.5, 0.0, 1.0); var s := int(lerpf(330, 210, clampf(count_age * 5.0, 0.0, 1.0))); edge("GO" if count == 0 else str(count), Vector2(w * 0.5, 470), s, Color(GREEN if count == 0 else ICE, a), 1, 18)
func intro() -> void:
	var u := clampf((ring.race.go + 3.6) * 2.2, 0.0, 1.0); var x := lerpf(-900.0, 90.0, 1.0 - pow(1.0 - u, 3.0)); draw_rect(Rect2(0, 0, w, 76), Color(0, 0, 0, 0.9)); draw_rect(Rect2(0, 1004, w, 640), Color(0, 0, 0, 0.9)); slab(Rect2(x, 700, 860, 190), DARK); draw_rect(Rect2(x + 40, 726, 8, 140), RED); edge(ring.where_text().to_upper(), Vector2(x + 76, 806), 92, ICE, 0, 0); txt({race = "STREET RACE  ·  %d LAPS  ·  %s" % [ring.race.laps, Menu.LEVELS[ring.level][0]], clean = "CIRCUIT RACE  ·  %d LAPS  ·  %s" % [ring.race.laps, Menu.LEVELS[ring.level][0]], chase = "PURSUIT", time = "TIME TRIAL"}[ring.key_()], Vector2(x + 80, 858), 34, DIM)
func corner(race: Node3D, me: RefCounted) -> void:
	if ring.kind == "chase":
		slab(Rect2(40, 36, 420, 132), DARK); txt("SCORE", Vector2(78, 80), 26, DIM); edge(str(int(race.score)), Vector2(72, 146), 64, ICE, 0, 0); for i in 3: slab(Rect2(330 + i * 34, 104, 30, 40), RED if i < race.busts else Color(1, 1, 1, 0.16))
		return
	if ring.test_on():
		var e: Dictionary = race.test; var i: int = ring.test; slab(Rect2(40, 36, 620, 180), DARK); txt("TEST %d  ·  %s" % [i + 1, e.name], Vector2(84, 82), 30, GOLD); edge(ring.clocked(maxf(0.0, me.time) if race.go > 0.0 else 0.001), Vector2(72, 150), 62, ICE, 0, 0); txt("%d m" % int(maxf(0.0, e.run - me.total)), Vector2(610, 148), 44, ICE, 2)
		for q in 3: draw_circle(Vector2(86 + q * 185, 186), 10, Color(School.COLOURS[3 - q])); txt(ring.clocked(e.times[2 - q]), Vector2(104 + q * 185, 196), 26, ICE if me.time < e.times[2 - q] else Color(DIM, 0.5))
		return
	slab(Rect2(40, 36, 470, 132), DARK)
	if ring.kind == "race":
		if place_seen != me.place:
			if place_seen > 0: place_age = 0.0
			place_seen = me.place
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - place_age * 4.0); edge(str(me.place), Vector2(118, 146), int(122 * pop), ICE if me.place > 1 else GOLD, 1, 0); txt("/%d" % race.racers.size(), Vector2(166, 146), 44, DIM)
	else: edge(str(clampi(me.lap + 1, 1, race.laps)), Vector2(118, 146), 122, ICE, 1, 0); txt("/%d" % race.laps, Vector2(166, 146), 44, DIM)
	txt("LAP" if ring.kind == "race" else "BEST", Vector2(262, 84), 26, DIM); txt("%d/%d" % [clampi(me.lap + 1, 1, race.laps), race.laps] if ring.kind == "race" else ring.clocked(ring.best.get("time_" + ring.track, 0.0)), Vector2(338, 86), 34, ICE); txt("TIME", Vector2(254, 138), 26, DIM); txt(ring.clocked(maxf(0.0, race.clock if ring.kind == "race" else race.clock - me.lap_from) if race.go > 0.0 else 0.001), Vector2(332, 140), 34, ICE)
	if ring.kind == "time" and ring.old.size() > 20 and race.go > 1.0 and not me.done: var g: float = ring.gap_; slab(Rect2(w * 0.5 - 110, 36, 220, 62), DARK); txt("%+.2f" % g, Vector2(w * 0.5, 82), 44, GREEN if g <= 0.0 else RED, 1)
	if split.age < 3.0: edge(split.text, Vector2(w * 0.5, 250), 44, Color(GREEN if split.good else GOLD, clampf((3.0 - split.age) * 2.0, 0.0, 1.0)), 1)
func board(race: Node3D, me: RefCounted) -> void:
	if ring.kind == "race":
		for i in race.order.size():
			var c: RefCounted = race.order[i]; var y = 186.0 + i * 37.0; var mine := c == me; slab(Rect2(36 - i * 0.0, y, 300 if not mine else 330, 34), Color(RED, 0.88) if mine else DARK); txt(str(i + 1), Vector2(62, y + 26), 23, ICE if mine else DIM, 1); txt(c.name, Vector2(88, y + 26), 23, ICE)
			var g: float = (c.total - me.total) / maxf(20.0, me.v); txt("OUT" if c.wrecked > 0.0 else "" if mine else "%+.1f" % -g, Vector2(322 if mine else 300, y + 26), 21, DIM if c.wrecked <= 0.0 else GOLD, 2, Kit.plain())
	for i in feed.size():
		var f: Dictionary = feed[feed.size() - 1 - i]; var a := clampf((4.5 - f.age) * 2.0, 0.0, 1.0); var x := w - 50.0; var y := 420.0 + i * 38.0; txt(f.b, Vector2(x, y), 25, Color(RED if f.me else ICE, a), 2); x -= long(f.b, 25) + 12.0; txt("wrecked" if f.a != "" else "", Vector2(x, y), 22, Color(DIM, a), 2, Kit.plain()); x -= long("wrecked", 22, Kit.plain()) + 12.0 if f.a != "" else 0.0; txt(f.a if f.a != "" else "crashed:", Vector2(x, y), 25 if f.a != "" else 22, Color(BLUE if f.cop else ICE if f.a != "" else DIM, a), 2, Kit.bold() if f.a != "" else Kit.plain())
func arc(c: Vector2, r: float, a0: float, a1: float, col: Color, t: float) -> void: draw_arc(c, r, a0, a1, maxi(3, int(absf(a1 - a0) * 16.0)), col, t, true)
# The rev counter: the needle, the red end, what gear, how fast; and what your feet and the helpers are doing.
func dial(me: RefCounted) -> void:
	var v: float = me.v * (3.6 if ring.set_.kmh else 2.237); var c := Vector2(w - 220, 860); var a0 := PI * 0.78; var a1 := PI * 2.12; var top := lerpf(a0, a1, 0.92); draw_circle(c, 176, Color(0.02, 0.026, 0.04, 0.66)); arc(c, 160, a0, top, Color(1, 1, 1, 0.22), 8.0); arc(c, 160, top, a1, Color(RED, 0.95), 8.0); needle = lerpf(needle, clampf(ring.sounds.rpm, 0.0, 1.06) * 0.92, 0.45); var u := lerpf(a0, a1, needle); arc(c, 160, a0, u, RED if needle > 0.89 else ICE, 8.0)
	for i in 9: var q := lerpf(a0, a1, i / 8.0); var d := Vector2(cos(q), sin(q)); draw_line(c + d * 142, c + d * 154, Color(RED if i == 8 else ICE, 0.9), 3.5, true); txt(str(i), c + d * 121 + Vector2(0, 8), 22, RED if i == 8 else DIM, 1)
	var d := Vector2(cos(u), sin(u)); draw_line(c + d * 104, c + d * 162, RED, 6.0, true); var hot: bool = needle > 0.875 and me.gear < 6 and me.gear > 0
	edge("R" if me.gear < 0 else str(me.gear) if ring.race.go > 0.0 else "N", c + Vector2(0, -16), 84, (RED if fmod(clock * 12.0, 1.0) < 0.5 else GOLD) if hot and me.manual else ICE, 1, 0); edge(str(int(v)), c + Vector2(0, 74), 92, ICE, 1, 0); txt("KM/H" if ring.set_.kmh else "MPH", c + Vector2(0, 108), 24, DIM, 1)
	# feet
	var y := 990.0; for q: Array in [[me.gas, GREEN, -164.0], [me.stop, RED, 4.0]]: draw_rect(Rect2(c.x + q[2], y + 52, 160, 10), Color(1, 1, 1, 0.14)); draw_rect(Rect2(c.x + q[2], y + 52, 160 * clampf(q[0], 0.0, 1.0), 10), q[1])
	for q: Array in [["ABS", me.abs_on > 0.0, -116.0], ["TCS", me.tcs_on > 0.0, 116.0]]: if q[1]: txt(q[0], c + Vector2(q[2], 152), 24, GOLD, 1)
	if ring.wrong > 1.0 and big_.age > 2.3 and fmod(clock * 2.0, 1.0) < 0.7: edge("WRONG WAY", Vector2(w * 0.5, 330), 80, RED, 1, 12)
	elif me.lost_for > 2.0: txt("Hold BACK to be put on the road" if ring.lately_pad else "Hold R to be put on the road", Vector2(w * 0.5, 330), 32, ICE, 1)
	if not ring.street: return
	show_nitro = lerpf(show_nitro, me.nitro, 0.3); var r := Rect2(w - 900, 940, 470, 30); slab(r.grow(5), DARK); var n := BLUE if me.burn != 2 else Color("ff7a2a"); if me.burn > 0: n = n.lerp(Color.WHITE, 0.35 + 0.25 * sin(clock * 40.0))
	for i in 20: var f := (i + 1) / 20.0; slab(Rect2(r.position.x + i * 23.5, r.position.y, 25.5, 30), n if show_nitro >= f - 0.025 else Color(1, 1, 1, 0.10))
	txt("NITRO", Vector2(r.position.x - 22, 965), 24, n if me.nitro > 0.05 else DIM, 2)
	for i in 3: var q := Rect2(r.position.x + i * 158 - 6, 986, 156, 14); slab(q, DARK); var f := clampf(me.charge - i, 0.0, 1.0); if f > 0.04: slab(Rect2(q.position, Vector2(156 * f, 14)), RED if f >= 1.0 else Color(RED, 0.5))
	txt("TRACK", Vector2(r.position.x - 26, 1003), 20, RED if me.charge >= 1.0 else DIM, 2)
func map(race: Node3D, me: RefCounted) -> void:
	var road: RefCounted = race.road
	if path_of != road.id:
		path_of = road.id; path = PackedVector2Array(); var i := 0; while i < road.n: path.append(Vector2(road.P[i].x, road.P[i].z) * Vector2(-1, -1)); i += 4
		path.append(path[0]); box = Rect2(path[0], Vector2.ZERO); for p: Vector2 in path: box = box.expand(p)
	var s := 230.0 / maxf(box.size.x, box.size.y); var o := Vector2(180, 910) - box.get_center() * s; var t := PackedVector2Array(); for p: Vector2 in path: t.append(p * s + o)
	draw_polyline(t, Color(0, 0, 0, 0.55), 12.0, true); draw_polyline(t, Color(1, 1, 1, 0.80), 4.5, true)
	for e: Dictionary in race.events.spots: if e.kind != "lift": var q: Vector3 = road.mid(e.s); draw_circle(Vector2(-q.x, -q.z) * s + o, 4.0, Color(RED, 0.9 if e.t < 0.0 and e.wait <= 0.0 else 0.25))
	for c: RefCounted in race.cops + race.racers: if c != me and c.wrecked <= 0.0: var q: Vector3 = road.mid(c.s); var p := Vector2(-q.x, -q.z) * s + o; draw_circle(p, 7.0, Color(0, 0, 0, 0.6)); draw_circle(p, 5.5, (BLUE if fmod(clock * 4.0, 1.0) < 0.5 else RED) if c.who == "cop" else Color("c9d2dc"))
	var m: Vector3 = road.mid(me.s); var h: Vector3 = road.vec(road.T, me.s); var d := Vector2(-h.x, -h.z).normalized(); var p := Vector2(-m.x, -m.z) * s + o; var n := Vector2(-d.y, d.x); draw_colored_polygon(PackedVector2Array([p + d * 17, p - d * 10 + n * 11, p - d * 10 - n * 11]), Color.BLACK); draw_colored_polygon(PackedVector2Array([p + d * 13, p - d * 7 + n * 8, p - d * 7 - n * 8]), RED)
func law(race: Node3D) -> void:
	if not race.chase: return
	var b := fmod(clock * 2.4, 1.0) < 0.5; var x := w * 0.5; slab(Rect2(x - 230, 34, 460, 74), DARK); fade_(Rect2(x - 214, 98, 214, 5), RED if b else Color(RED, 0.2), RED if b else Color(RED, 0.2)); fade_(Rect2(x, 98, 200, 5), BLUE if not b else Color(BLUE, 0.2), BLUE if not b else Color(BLUE, 0.2)); txt("PURSUIT", Vector2(x - 190, 84), 40, ICE, 0, Kit.big())
	for i in 3: star(Vector2(x + 96 + i * 46, 70), 19, GOLD if race.heat >= i + 0.98 or i == 0 else Color(1, 1, 1, 0.18))
	if race.busted > 0.15: slab(Rect2(x - 160, 122, 320, 26), DARK); slab(Rect2(x - 160, 122, 320 * clampf(race.busted / 1.7, 0.03, 1.0), 26), BLUE); txt("THEY HAVE YOU. DRIVE!", Vector2(x, 180), 28, ICE, 1)
	elif race.lost > 0.2: slab(Rect2(x - 160, 122, 320, 26), DARK); slab(Rect2(x - 160, 122, 320 * clampf(race.lost / (5.0 if ring.kind == "race" else 7.0), 0.03, 1.0), 26), GREEN); txt("LOSING THEM", Vector2(x, 180), 28, ICE, 1)
func star(p: Vector2, r: float, c: Color) -> void:
	var a := PackedVector2Array(); for i in 10: var q := r if i % 2 == 0 else r * 0.45; a.append(p + Vector2(sin(i * PI / 5.0), -cos(i * PI / 5.0)) * q)
	draw_colored_polygon(a, c)
func prompt(race: Node3D, me: RefCounted) -> void:
	var o: Dictionary = race.events.chance(me); if not o.is_empty(): var p := 0.5 + 0.5 * sin(clock * 14.0); var t: String = Stage.TOLD[o.kind]; var wide := long(t, 40, Kit.big()) + 150.0; var r := Rect2(w * 0.5 - wide * 0.5, 224, wide, 74); slab(r, Color(RED, 0.75 + 0.25 * p)); rim(r, Color(1, 1, 1, 0.5 + 0.5 * p), 3.0); key(Vector2(r.position.x + 62, 261), "X" if ring.lately_pad else "E"); txt(t, Vector2(r.position.x + 100, 276), 40, ICE, 0, Kit.big())
	elif race.clock < 9.0 and not race.chase and big_.age > 2.3 and ring.kind == "race" and ring.wins == 0 and race.go > 1.0: txt("Sliding, near misses and driving close behind others fill the nitro" if ring.street else "Brake in a straight line, then turn. Full brakes and full lock together push the nose wide", Vector2(w * 0.5, 262), 30, ICE, 1)
func key(p: Vector2, s: String) -> void: draw_circle(p, 25, ICE); txt(s, p + Vector2(0, 12), 34, Color("10141c"), 1, Kit.big())
func banner() -> void:
	if big_.age > 2.3: return
	var a := clampf(minf(big_.age * 8.0, (2.3 - big_.age) * 4.0), 0.0, 1.0); var y := 380.0; var wide := maxf(long(big_.text, 92, Kit.big()), long(big_.sub, 32)) + 150.0; var grow := lerpf(0.2, 1.0, 1.0 - pow(1.0 - clampf(big_.age * 5.0, 0.0, 1.0), 3.0)); var tall := 128.0 if big_.sub == "" else 168.0; slab(Rect2(w * 0.5 - wide * 0.5 * grow, y - 96, wide * grow, tall), Color(DARK, 0.80 * a)); slab(Rect2(w * 0.5 - wide * 0.5 * grow, y - 96, 26, tall), Color(big_.c, a)); slab(Rect2(w * 0.5 + wide * 0.5 * grow - 26 + 0, y - 96, 26, tall), Color(big_.c, a)); txt(big_.text, Vector2(w * 0.5, y), 92, Color(ICE.lerp(big_.c, 0.12), a), 1, Kit.big()); if big_.sub != "": txt(big_.sub, Vector2(w * 0.5, y + 46), 32, Color(DIM, a), 1)
# ---- the pages
func logo(p: Vector2, s: float) -> void:
	txt("CR8V", p + Vector2(6, -132) * s, int(48 * s), ICE, 0, Kit.big()); var x := p.x; edge("RED", Vector2(x, p.y), int(150 * s), RED, 0, 0); x += long("RED", int(150 * s), Kit.big()); edge("LINE", Vector2(x, p.y), int(150 * s), ICE, 0, 0); for i in 22: var u := i / 21.0; slab(Rect2(p.x + 8 * s + i * 27.5 * s, p.y + 20 * s, 30 * s, (10 + 16 * u) * s), RED if u > 0.72 else Color(ICE, 0.25 + 0.5 * u))
func page() -> void:
	var n: String = ring.menu.name(); var all: Array = ring.menu.rects(w); var t: Array = ring.menu.title()
	if ring.mode == "menu":
		if n in ["main", "garage"]: fade_(Rect2(0, 0, 900, 1600), Color(0.01, 0.015, 0.03, 0.86), Color(0.01, 0.015, 0.03, 0.0)); fade_(Rect2(w - 700, 0, 700, 1600), Color(0, 0, 0, 0), Color(0.01, 0.015, 0.03, 0.80 if n == "garage" else 0.35))
		else: draw_rect(Rect2(0, 0, w, 1600), Color(0.01, 0.015, 0.03, 0.70))
	if n == "main": logo(Vector2(92, 300), 1.0); txt("BETA", Vector2(w - 70, 90), 30, DIM, 2)
	elif t[0] != "": edge(t[0], Vector2(w * 0.5 - 780 if n != "garage" else 70.0, 150), 88, ICE, 0, 0); txt(t[1], Vector2(w * 0.5 - 774, 200), 32, DIM, 0, Kit.plain())
	if n == "garage": garage(all); hint(); return
	for i in all.size():
		var r: Rect2 = all[i]; var q: Dictionary = ring.menu.rows[i]; var on: bool = i == ring.menu.at
		match q.key:
			"track": card(r, q, on)
			"test": slab(r, Color(RED, 0.92) if on else DARK); var c := Color(School.COLOURS[q.medal]); draw_circle(r.position + Vector2(404, 88), 46, Color(0, 0, 0, 0.35)); draw_circle(r.position + Vector2(404, 88), 40, Color(c, 1.0 if q.medal > 0 else 0.25)); txt(str(q.n + 1), r.position + Vector2(404, 106), 50, Color("10141c") if q.medal > 0 else DIM, 1, Kit.big()); flow(q.name, r.position + Vector2(62, 84), 280, 42, ICE, 2); flow(q.hint, r.position + Vector2(48, 192), 400, 25, ICE if on else DIM, 2); txt(ring.clocked(q.best) if q.best > 0.0 else "not done yet", r.position + Vector2(34, 278), 28, GOLD if not on else ICE)
			"level": slab(r, Color(RED, 0.92) if on else DARK); edge(q.name, r.position + Vector2(76, 110), 66, ICE, 0, 0); flow(q.hint, r.position + Vector2(66, 160), 380, 30, ICE if on else DIM)
			"": slab(r, DARK); txt(q.name, r.position + Vector2(690, 41), 28, ICE, 0, Kit.plain()); txt(q.pad, r.position + Vector2(50, 41), 28, GOLD if ring.lately_pad else ICE); txt(q.board, r.position + Vector2(400, 41), 28, GOLD if not ring.lately_pad else ICE)
			_:
				slab(r, Color(RED, 0.95) if on else DARK); if q.has("value"): txt(q.name, r.position + Vector2(44, 36 if q.hint != "" else 50), 30, ICE); txt(q.value, Vector2(r.end.x - 46, r.position.y + (36 if q.hint != "" else 50)), 28, ICE if on else GOLD, 2); txt(q.hint, r.position + Vector2(38, 65), 21, Color(ICE, 0.85) if on else DIM, 0, Kit.plain())
				else: txt(q.name, r.position + Vector2(46, r.size.y * 0.5 + 14), 40, ICE, 0, Kit.big())
	if n == "main" and ring.menu.at < ring.menu.rows.size(): var q: Dictionary = ring.menu.rows[ring.menu.at]; if q.hint != "": txt(q.hint, Vector2(98, 1046), 28, ICE, 0, Kit.plain())
	hint()
func hint() -> void: var a := ["A", "B"] if ring.lately_pad else ["ENTER", "ESC"]; var y := 1046.0; txt("%s  Choose      %s  Back" % a, Vector2(w - 70, y), 26, DIM, 2, Kit.plain())
func card(r: Rect2, q: Dictionary, on: bool) -> void:
	var p := Kit.picture("track_" + q.id); draw_rect(r, Color(DARK, 0.9)); if p: draw_texture_rect(p, Rect2(r.position, Vector2(r.size.x, 330)), false, Color.WHITE if on else Color(0.62, 0.64, 0.70))
	draw_rect(Rect2(r.position + Vector2(0, 330), Vector2(r.size.x, 6)), RED if on else Color(1, 1, 1, 0.12)); edge(q.name, r.position + Vector2(28, 404), 50, ICE, 0, 0); flow(q.hint, r.position + Vector2(28, 446), 440, 27, DIM, 2); txt(q.best, r.position + Vector2(28, 536), 28, GOLD); if on: draw_rect(r.grow(5), RED, false, 5.0)
func garage(all: Array) -> void:
	var rows: Array = ring.menu.rows; var x: float = all[5].position.x; txt("PAINT", Vector2(x, 236), 26, DIM); txt("PATTERN", Vector2(x, 450), 26, DIM); txt("PATTERN COLOUR", Vector2(x, 710), 26, DIM)
	for i in all.size():
		var r: Rect2 = all[i]; var q: Dictionary = rows[i]; var on: bool = i == ring.menu.at
		match q.key:
			"car":
				var mine: bool = ring.look.car == q.id; slab(r, Color(RED, 0.95) if on else Color(DARK, 0.85)); if mine: slab(Rect2(r.position, Vector2(34, r.size.y)), GOLD)
				txt(q.name, r.position + Vector2(56, 48), 42, ICE, 0, Kit.big()); txt(q.hint, r.position + Vector2(46, 80), 21, ICE if on else DIM, 0, Kit.plain())
			"paint", "mark":
				var c := Color(Car.PAINTS[q.n]); draw_rect(r, c); draw_rect(r, Color(1, 1, 1, 0.18), false, 2.0); if ring.look[q.key] == q.n: draw_circle(r.get_center(), 13, Color.BLACK); draw_circle(r.get_center(), 10, GOLD)
				if on: draw_rect(r.grow(5), ICE, false, 4.0)
			_: var mine: bool = q.key == "livery" and ring.look.livery == q.n; slab(r, Color(RED, 0.95) if on else DARK); txt(q.name, r.get_center() + Vector2(0, 11), 26 if q.key == "livery" else 38, GOLD if mine and not on else ICE, 1, Kit.bold() if q.key == "livery" else Kit.big()); if mine: rim(r, GOLD, 2.5)
	var id: String = rows[ring.menu.at].id if rows[ring.menu.at].key == "car" else ring.look.car; var s: Dictionary = Racer.SPECS[id]; var y := 880.0; var m := w * 0.5 - 130.0
	for q: Array in [["TOP SPEED", (s.top - 62.0) / 25.0, "%d km/h" % int(s.top * 3.6)], ["POWER", (s.hp - 100.0) / 460.0, "%d hp" % int(s.hp)], ["GRIP", (s.grip - 1.12) / 0.30, "%.2f g" % s.grip], ["WEIGHT", (s.kg - 600.0) / 1250.0, "%d kg" % int(s.kg)]]:
		txt(q[0], Vector2(m - 210, y + 18), 24, ICE, 2); for j in 14: slab(Rect2(m - 180 + j * 30, y, 34, 20), RED if (j + 0.5) / 14.0 < q[1] else Color(1, 1, 1, 0.14))
		txt(q[2], Vector2(m + 262, y + 18), 24, ICE)
		y += 34.0
# ---- afterwards
func done() -> void:
	var race: Node3D = ring.race; var me: RefCounted = race.me; var x := w * 0.5 - 780.0; var all: Array = ring.menu.rects(w)
	if ring.test_on():
		var i: int = ring.test; var e: Dictionary = race.test; var m := School.medal(i, me.time) if ring.why_lost == "" else 0; edge("NOT THIS TIME" if ring.why_lost != "" else School.MEDALS[m] if m > 0 else "TOO SLOW", Vector2(x, 150), 110, Color(School.COLOURS[m]) if m > 0 else ICE, 0, 0); if ring.why_lost != "": txt(ring.why_lost, Vector2(x + 4, 206), 34, DIM)
		facts(Vector2(x, 260), [["YOUR TIME", ring.clocked(me.time) if ring.why_lost == "" else "--:--"], ["YOUR BEST", ring.clocked(ring.medals.get(e.id, 0.0))]]); for q in 3: slab(Rect2(x + 700, 260 + q * 122, 550, 110), DARK); draw_circle(Vector2(x + 780, 315 + q * 122), 30, Color(School.COLOURS[3 - q])); edge(ring.clocked(e.times[2 - q]), Vector2(x + 840, 335 + q * 122), 54, ICE, 0, 0)
	elif ring.kind == "race":
		edge(["YOU WON", "SECOND", "THIRD"][me.place - 1] if me.place < 4 else "PLACE %d" % me.place, Vector2(x, 150), 110, GOLD if me.place == 1 else ICE, 0, 0)
		for i in race.order.size():
			var c: RefCounted = race.order[i]; var y = 210.0 + i * 74.0; var a := clampf(ring.since * 6.0 - i * 0.5, 0.0, 1.0); var mine := c == me; slab(Rect2(x - 60.0 * (1.0 - a), y, 960, 66), Color(RED, 0.9 * a) if mine else Color(DARK, 0.82 * a)); edge(str(i + 1), Vector2(x + 70, y + 50), 46, Color(ICE, a), 1, 0); draw_rect(Rect2(x + 120, y + 17, 32, 32), Color(Car.PAINTS[race.looks[c].car.look.paint], a)); txt(c.name, Vector2(x + 180, y + 46), 36, Color(ICE, a)); txt(Menu.NAMES[race.looks[c].car.look.car], Vector2(x + 440, y + 45), 27, Color(ICE if mine else DIM, a), 0, Kit.plain()); txt(ring.clocked(c.time) if c.done else "still driving", Vector2(x + 900, y + 46), 32 if c.done else 26, Color(ICE, a), 2)
		facts(Vector2(x + 1010, 210), ([["TAKEDOWNS", str(race.felled)], ["PATROL CARS", str(race.cop_felled)]] if ring.street else []) + [["BEST LAP", ring.clocked(me.laps_t.min() if not me.laps_t.is_empty() else 0.0)], ["RACES WON", str(ring.wins)]])
	elif ring.kind == "chase": edge("CAUGHT", Vector2(x, 150), 110, BLUE, 0, 0); facts(Vector2(x, 260), [["SCORE", str(int(race.score))], ["TIME ON THE RUN", ring.clocked(race.clock)], ["PATROL CARS WRECKED", str(race.cop_felled)], ["BEST ON THIS ROAD", str(int(ring.best.get("chase_" + ring.track, 0.0)))]])
	else:
		edge("THREE LAPS", Vector2(x, 150), 110, ICE, 0, 0); var a: Array = []; for i in me.laps_t.size(): a.append(["LAP %d" % (i + 1), ring.clocked(me.laps_t[i])])
		a.append(["BEST ON THIS ROAD", ring.clocked(ring.best.get("time_" + ring.track, 0.0))]); facts(Vector2(x, 260), a)
	if ring.fresh_best: txt("NEW BEST", Vector2(w * 0.5 + 780, 150), 54, GOLD, 2, Kit.big())
	for i in all.size(): var r: Rect2 = all[i]; var on: bool = i == ring.menu.at; slab(r, Color(RED, 0.95) if on else DARK); txt(ring.menu.rows[i].name, r.get_center() + Vector2(0, 14), 38, ICE, 1, Kit.big())
func facts(p: Vector2, a: Array) -> void: for i in a.size(): var y := p.y + i * 122.0; slab(Rect2(p.x, y, 550, 110), DARK); txt(a[i][0], Vector2(p.x + 50, y + 40), 25, DIM); edge(a[i][1], Vector2(p.x + 42, y + 92), 50, ICE, 0, 0)
