extends Node3D
# What there is to do on the island. Nobody else is out here, nothing has to be won: it watches what you do and tells you how good it was.
const Race := preload("race.gd"); const Racer := preload("racer.gd"); const Shade := preload("shade.gd")
# name, what for, metres up the map, metres to the right, which way the car looks
const SPOTS := [
	["RUNWAY", "1.5 km, flat and straight. Top speed", 172.0, -335.0, 0.0],
	["SLALOM", "Three rows of cones, three widths", 176.0, -214.0, 0.0],
	["DRIFT YARD", "The harbour: circles, eights, tight gaps", 200.0, 180.0, 0.5],
	["THE BOWL", "A round banked wall. Ride it", 740.0, 270.0, 0.0],
	["THE SNAKE", "A dry channel. Weave up its walls", 726.0, 4.0, -0.75],
	["OLD TOWN", "Narrow streets, square corners", 1146.0, 60.0, 0.0],
	["BROKEN BRIDGE", "22 metres of nothing. Bring speed", 1306.0, 240.0, 0.06],
	["MOUNTAIN PASS", "Hairpins up to the observatory", 1628.0, 65.5, 0.0],
	["THE SUMMIT", "The top. Two ways down", 1960.0, 172.0, 2.6],
	["DIRT LOOP", "Loose ground, soft bends, no walls", 1840.0, -300.0, 0.4]]
const ZONES := [["RUNWAY", 120.0, 1720.0, -362.0, -308.0], ["AIRFIELD", 380.0, 1180.0, -308.0, -146.0], ["SLALOM", 160.0, 540.0, -240.0, -140.0], ["DRIFT YARD", 105.0, 485.0, 120.0, 432.0], ["THE BOWL", 660.0, 820.0, 220.0, 380.0], ["OLD TOWN", 1000.0, 1312.0, -40.0, 256.0], ["BROKEN BRIDGE", 1400.0, 1600.0, 225.0, 282.0], ["THE SNAKE", 706.0, 1000.0, -56.0, 218.0], ["CANAL", 1440.0, 1560.0, -40.0, 420.0]]
const LINES := [430.0, 830.0, 1230.0]; const LANES := [-222.0, -191.0, -160.0]; const GATES := ["TIGHT", "MEDIUM", "WIDE"]; const START := 190.0; const END := 505.0
var race: Node3D; var road: RefCounted; var world: Node3D; var me: RefCounted; var best := {}; var zone := ""; var clock := 0.0; var was := Vector3.ZERO
var cones: Array = []; var awake: Array = []
var row := {}; var climb := {}; var tour := {}; var dash := {}; var slide := {}; var hop := {}; var fast := 0.0; var way: Dictionary = {}
static func home(road_: RefCounted, c: RefCounted, i: int) -> void: var q: Array = SPOTS[i]; c.put(road_, q[2], q[3], 0.0); c.turned = q[4]; c.tell_(); c.dry.clear(); c.body = Vector3.ZERO; c.bodyv = Vector3.ZERO; c.gear = 1
func set_up(r: Node3D) -> void:
	race = r; road = r.road; world = r.world; me = r.me; for q: Array in road.info.roads: if not way.has(q[0]): way[q[0]] = q
	var n := [0, 0]
	for q: Array in road.cones: var drum := int(q[2]) == -2; var k := int(drum); cones.append({s = q[1], d = q[0], drum = drum, i = n[k], row = int(q[2]), p = Vector3.ZERO, v = Vector3.ZERO, b = Basis(), w = Vector3.ZERO, t = 0.0, down = false, hit = 0.0}); n[k] += 1; stand(cones[-1])
func stand(o: Dictionary) -> void: o.p = road.at(o.s, o.d); o.v = Vector3.ZERO; o.w = Vector3.ZERO; o.b = road.frame(o.s, o.d) * Basis(Vector3.UP, o.i * 1.7); o.down = false; o.t = 0.0; show_(o)
func show_(o: Dictionary) -> void: (world.drum_mm if o.drum else world.cone_mm).set_instance_transform(o.i, Transform3D(o.b, o.p))
func tell(a: String, b := "", good := false) -> void: race.told.emit("r_say", [a, b, good])
# A record: true when it is a new one. low = less is better.
func mark(k: String, x: float, low := false) -> bool:
	var old: float = best.get(k, 0.0); if old > 0.0 and (x >= old if low else x <= old): return false
	best[k] = snappedf(x, 0.001); race.told.emit("r_best", k); return true
static func time_(t: float) -> String: return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)] if t >= 60.0 else "%.2f s" % t
func step(dt: float) -> void:
	clock += dt; walls(); loose(dt); where_(); if me.nitro < 1.0 and me.burn == 0: me.nitro = minf(1.0, me.nitro + dt * 0.035)
	var now := Vector3(me.s, me.d, 0.0); if absf(now.x - was.x) + absf(now.y - was.y) > 12.0: give_up()          # it was put somewhere else
	runway(); slalom(dt); hill(dt); round_(dt); sliding(dt); was = now
func give_up() -> void: row = {}; climb = {}; tour = {}; dash = {}; slide = {}
func where_() -> void:
	var n := "SOLANO ISLAND"; for q: Array in ZONES: if me.s > q[1] and me.s < q[2] and me.d > q[3] and me.d < q[4]: n = q[0]; break
	if n == "SOLANO ISLAND":
		if me.y > 100.0: n = "THE SUMMIT"
		elif me.s > 1640.0 and me.d > 0.0 and me.y > 12.0: n = "MOUNTAIN PASS"
		elif me.s > 1760.0 and me.d < 40.0 and road.dot_(me.s, me.d).a > 0.47: n = "DIRT LOOP"
	if n != zone: zone = n
# ---- how fast
func runway() -> void:
	if zone != "RUNWAY": dash = {}; fast = 0.0; return
	if me.v < 0.6: dash = {t = clock, on = true}
	elif dash.get("on", false):
		if absf(me.slip) > 0.8 or me.u < 0.0: dash = {}; return
		if me.v >= 27.78 and not dash.has("a"): dash.a = clock - dash.t; tell("0-100   %s" % time_(dash.a), "", mark("dash_100", dash.a, true))
		if me.v >= 55.56 and not dash.has("b"): dash.b = clock - dash.t; dash.on = false; tell("0-200   %s" % time_(dash.b), "", mark("dash_200", dash.b, true))
	fast = maxf(fast, me.v)
	for l: float in LINES: if (was.x - l) * (me.s - l) < 0.0 and absf(me.s - was.x) < 6.0 and me.v > 30.0: var top: float = me.v; race.told.emit("r_trap", [top, mark("speed", top)])
# ---- round the cones: on alternate sides, from line to line, either way
func slalom(dt: float) -> void:
	if row.is_empty():
		for i in 3:
			var up_: bool = was.x < START and me.s >= START; var down: bool = was.x > END and me.s <= END; if not (up_ or down) or absf(me.s - was.x) > 6.0 or absf(me.d - LANES[i]) > 12.5 or me.v < 3.0: continue
			var all := cones.filter(func(o: Dictionary) -> bool: return o.row == i); all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s < b.s if up_ else a.s > b.s); for o: Dictionary in all: stand(o)
			row = {lane = i, up = up_, t = 0.0, all = all, at = 0, side = 0.0, bad = 0, hit = 0}; race.told.emit("r_go", 0); return
		return
	row.t += dt; if absf(me.d - LANES[row.lane]) > 15.4 or me.s < START - 14.0 or me.s > END + 14.0 or row.t > 90.0: row = {}; return
	while row.at < row.all.size() and (me.s > row.all[row.at].s) == row.up:
		var side: float = signf(me.d - LANES[row.lane]); if side == row.side: row.bad += 1; race.told.emit("r_miss", 0)
		row.side = side; row.at += 1
	row.hit = row.all.reduce(func(n: int, o: Dictionary) -> int: return n + int(o.down), 0)
	if me.s > END if row.up else me.s < START:
		var t: float = row.t + row.hit + row.bad * 2.0; var bits := []; if row.hit > 0: bits.append("%d cone%s hit, +%d s" % [row.hit, "s" if row.hit > 1 else "", row.hit])
		if row.bad > 0: bits.append("%d missed, +%d s" % [row.bad, row.bad * 2])
		tell("%s   %s" % [GATES[row.lane], time_(t)], "   ".join(bits) if not bits.is_empty() else "Clean", mark("slalom_%d" % row.lane, t, true)); row = {}
# ---- up the mountain and down the other side
func near_(p: Array, r: float) -> bool: return Vector2(me.d - p[0], me.s - p[1]).length() < r
func hill(dt: float) -> void:
	var pass_: Array = way["pass"][3]; var north: Array = way["north side"][3]
	if climb.is_empty():
		if near_(pass_[3], 9.0) and cos(me.turned) > 0.3 and me.v > 4.0 and was.x < me.s: climb = {t = 0.0, name = "UP THE PASS", key = "climb", to = pass_[-3], at = 0, line = pass_}
		elif near_(north[4], 9.0) and me.v > 4.0 and me.y > 90.0 and Vector2(sin(me.turned), cos(me.turned)).dot(Vector2(north[6][0] - north[4][0], north[6][1] - north[4][1])) > 0.0: climb = {t = 0.0, name = "DOWN THE NORTH SIDE", key = "north", to = north[-3], at = 0, line = north}
		if not climb.is_empty(): race.told.emit("r_go", 0)
		return
	climb.t += dt; var i: int = climb.at; while i < climb.line.size() - 1 and Vector2(climb.line[i + 1][0] - me.d, climb.line[i + 1][1] - me.s).length() < Vector2(climb.line[i][0] - me.d, climb.line[i][1] - me.s).length() + 0.5: i += 1
	climb.at = i; if not near_(climb.line[i], 34.0): climb = {}; return          # left the road
	if near_(climb.to, 13.0) and i > climb.line.size() - 7: tell("%s   %s" % [climb.name, time_(climb.t)], "", mark(climb.key, climb.t, true)); climb = {}
# ---- once round the island on the ring road, either way
func round_(dt: float) -> void:
	var r: Array = way["ring"][3]; var n := r.size()
	if tour.is_empty():
		for i in [0, n / 4, n / 2, n * 3 / 4]: if near_(r[i], 8.0) and me.v > 12.0: var a: Array = r[(i + 1) % n]; var way_ := 1 if Vector2(sin(me.turned), cos(me.turned)).dot(Vector2(a[0] - r[i][0], a[1] - r[i][1])) > 0.0 else -1; tour = {t = 0.0, from = i, at = i, way = way_, done = 0}; return
		return
	tour.t += dt; for q in 3:
		var next: int = posmod(tour.at + tour.way, n); if Vector2(r[next][0] - me.d, r[next][1] - me.s).length() < Vector2(r[tour.at][0] - me.d, r[tour.at][1] - me.s).length(): tour.at = next; tour.done += 1
	if not near_(r[tour.at], 40.0): tour = {}; return
	if tour.done >= n: tell("ROUND THE ISLAND   %s" % time_(tour.t), "", mark("tour", tour.t, true)); tour = {}
# ---- how long it slid, how far it flew
func sliding(dt: float) -> void:
	var on: bool = absf(me.slip) > 0.20 and me.v > 7.0 and not me.air and me.wrecked <= 0.0 and me.u > 0.0
	if on:
		if slide.is_empty(): slide = {t = 0.0, m = 0.0, turn = 0.0, off = 0.0, side = signf(me.slip), was = me.psi, most = 0.0}
		if signf(me.slip) != slide.side: slide.side = signf(me.slip); slide.turn = 0.0
		slide.t += dt; slide.m += me.v * dt; slide.off = 0.0; slide.most = maxf(slide.most, absf(me.slip)); slide.turn += wrapf(me.psi - slide.was, -PI, PI); slide.was = me.psi
		if absf(slide.turn) > TAU: slide.turn = 0.0; slide.laps = slide.get("laps", 0) + 1; race.told.emit("r_ring", slide.laps)
	elif not slide.is_empty():
		slide.off += dt; slide.was = me.psi; if slide.off > 0.8 or me.v < 4.0: end_slide()
func end_slide() -> void:
	if slide.t > 2.0: tell("%d m sideways" % int(slide.m), "%.1f s,  %d degrees" % [slide.t, int(rad_to_deg(slide.most))], mark("slide", slide.m))
	slide = {}
func landed(c: RefCounted, _hard: float) -> void:
	if hop.is_empty(): return
	var far := Vector2(c.d - hop.d, c.s - hop.s).length(); var over: bool = (hop.s - 1500.0) * (c.s - 1500.0) < 0.0 and absf(c.d - 252.0) < 14.0; if far > 9.0: tell(("ACROSS THE GAP   " if over else "JUMP   ") + "%d m" % int(far), "%d km/h" % int(hop.v * 3.6), mark("jump", far))
	hop = {}
func lifted(c: RefCounted) -> void: hop = {s = c.s, d = c.d, v = c.v}
# ---- what stands: boxes that do not move
func walls() -> void:
	if me.wrecked > 0.0: return
	for again in 2:
		var any := false
		for q: Array in road.near(me.s, me.d, 3.2):
			if me.y > q[6] or me.y + 1.2 < q[5]: continue
			var o: Array = Race.meet(Vector2(0.0, me.d), me.turned, Racer.LONG, Racer.WIDE, Vector2(q[0] - me.s, q[1]), q[2], q[3], q[4]); if o.is_empty(): continue
			any = true; blow(o[0], o[1], o[2], 1.0)
		if not any: break
func blow(n: Vector2, deep: float, at: Vector2, whole: float) -> void:          # n: from the car into the thing
	var ra := at - Vector2(0.0, me.d); me.s -= n.x * deep; me.d -= n.y * deep; var v: Vector2 = Race.flat_speed(me) + Vector2(-ra.y, ra.x) * me.r; var vn := v.dot(n); if vn <= 0.0: return
	var j := vn * 1.10 * whole / (1.0 + pow(ra.cross(n), 2.0) / Racer.INERTIA); var t := Vector2(-n.y, n.x); var f := clampf(-v.dot(t) / (1.0 + pow(ra.cross(t), 2.0) / Racer.INERTIA), -0.22 * j, 0.22 * j); var p := -n * j + t * f; me.take(p.x, p.y, ra.x, -ra.y); me.tell_(); if vn < 0.8: return
	me.dent(ra.x, ra.y, -n, minf(vn * 0.75, 24.0)); if vn > 1.6: me.say("wall", vn)
	race.fx.sparks(road.at(me.s + ra.x, me.d + ra.y, 0.6), road.along(0.0, 0.0) * v.x * 0.5 + road.across(0.0, 0.0) * v.y * 0.5, int(clampf(vn * 1.6, 2.0, 18.0)), 5.0); if vn > 9.0: me.bodyv.y += 0.6
# ---- cones and drums
func loose(dt: float) -> void:
	var c := cos(me.turned); var n := sin(me.turned); var mv: Vector2 = Race.flat_speed(me)
	for o: Dictionary in cones:
		var g := Vector2(-o.p.x - me.d, o.p.z - me.s); var far := g.length_squared(); if far < 12.0 and o.hit <= 0.0 and absf(me.y - o.p.y) < 1.2:
			var a := g.y * c + g.x * n; var b := -g.y * n + g.x * c; var wide: float = 0.30 if o.drum else 0.17
			if absf(a) < Racer.LONG + wide and absf(b) < Racer.WIDE + wide:
				var at: Vector2 = mv + Vector2(-(b * c + a * n), a * c - b * n) * me.r; var hard: float = at.length(); if hard < 0.6: continue
				var side := signf(b + 0.001) * randf_range(0.10, 0.45); var go: Vector2 = at * randf_range(0.75, 1.05) + Vector2(-n, c) * side * hard; o.v = Vector3(-go.y, minf(1.0 + hard * randf_range(0.10, 0.22), 7.0), go.x) * (0.62 if o.drum else 1.0); o.w = Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)).normalized() * minf(hard * 0.9, 14.0); o.hit = 0.35; o.t = 0.0
				if not o.down: race.told.emit("cone" if not o.drum else "barrel", o.p if o.drum else 0)
				if not awake.has(o): awake.append(o)
				o.down = true; if o.drum: me.take(-mv.x * 0.02, -mv.y * 0.02, a, 0.0)
	for o: Dictionary in awake.duplicate(): fly(o, dt)
func fly(o: Dictionary, dt: float) -> void:
	o.hit -= dt; o.t += dt; var still: bool = o.v.length_squared() < 0.02 and o.w.length_squared() < 0.05
	if still:
		if o.t > 14.0 and Vector2(-o.p.x - me.d, o.p.z - me.s).length() > 45.0 and row.is_empty(): awake.erase(o); stand(o)
		return
	o.v.y -= 9.81 * dt; o.p += o.v * dt; var l: float = o.w.length(); if l > 0.02: o.b = (Basis(o.w / l, l * dt) * o.b).orthonormalized()
	var tall_: float = 0.88 if o.drum else 0.74; var wide: float = 0.29 if o.drum else 0.19; var up_: Vector3 = o.b.y; var low := minf(0.0, up_.y * tall_) - wide * sqrt(maxf(0.0, 1.0 - up_.y * up_.y)); var g: float = road.ground(o.p.x, o.p.z)
	if o.p.y + low < g:
		o.p.y = g - low; if o.v.y < 0.0: o.v.y = -o.v.y * 0.28 if o.v.y < -1.2 else 0.0
		var k := exp(-dt * (1.4 if o.drum else 3.2)); o.v.x *= k; o.v.z *= k; var roll := Vector3(o.v.z, 0, -o.v.x) / wide; o.w = o.w.lerp(roll if absf(up_.y) < 0.5 else Vector3(0, o.w.y * 0.9, 0), 1.0 - exp(-dt * 6.0))
		if absf(up_.y) > 0.12 and absf(up_.y) < 0.985: var fall := up_.cross(Vector3.UP if up_.y > 0.86 else Vector3(up_.x, 0, up_.z).normalized()); o.w += fall * dt * 34.0          # it stands up again, or lies down
		if Vector2(o.v.x, o.v.z).length() < 0.12 and (absf(up_.y) < 0.13 or up_.y > 0.98): o.v = Vector3.ZERO; o.w = Vector3.ZERO
	show_(o)
