extends RefCounted
# The other people on the road: saloons, hatches, pickups, vans, taxis, buses and lorries that are only on their way home. In the endless run some of them come towards you, on their own side.
const Shade := preload("shade.gd"); const Racer := preload("racer.gd"); const Body := preload("body.gd"); const Car := preload("car.gd")
const KINDS := ["saloon", "hatch", "lorry", "suv", "pickup", "courier", "taxi", "bus"]
const SIZE := [[2.36, 0.93, 1450.0], [1.92, 0.88, 1150.0], [4.98, 1.25, 7500.0], [2.28, 0.97, 1950.0], [2.44, 0.97, 2050.0], [2.28, 0.95, 1600.0], [2.36, 0.93, 1500.0], [5.28, 1.27, 9500.0]]          # half as long, half as wide, kilograms
const MIX := {coast = [0, 1, 3, 0, 2, 5, 1, 0, 4, 7, 3], canyon = [4, 0, 3, 2, 4, 5, 0, 2, 3, 1], neon = [6, 0, 7, 1, 6, 3, 5, 0, 2, 6, 1, 3], snow = [3, 4, 0, 2, 3, 5, 0, 1, 2], works = [2, 5, 4, 0, 3, 1, 5, 0, 4, 1]}          # who drives here
const COLOURS := ["8a9099", "d9dbdc", "16181b", "2b3a55", "5c1218", "3c4046", "b8b3a4", "24443a", "7d1f14", "a9b7c0", "20262d", "c6c9cb"]
var race: Node3D; var road: RefCounted; var all: Array = []; var oncoming := 0.0; var brisk := 1.0; var tall: Array = []; var from := 0; var shut: Array = []; var beat := 0
static func big(k: int) -> bool: return k == 2 or k == 7
func build(r: Node3D, n: int) -> void:
	race = r; road = r.road; from = randi() % 11; tall.resize(KINDS.size()); for k in KINDS.size(): tall[k] = shape(k).get_aabb().end.y if big(k) else 1.5
	for k: int in MIX.get(road.info.theme, MIX.coast): coat(k, Color.WHITE)          # everything is ready before the start, nothing is fetched in the middle of a drive
	for i in n: more(160.0 + i * 95.0 + randf() * 40.0)
static func shape(k: int) -> Mesh: return Car.read("../world/heavy")[KINDS[k]] if big(k) else Car.read(KINDS[k]).far
func more(ahead: float) -> void:
	var i := all.size(); var mix: Array = MIX.get(road.info.theme, MIX.coast); var k: int = mix[(i + from) % mix.size()]; var hex: String = COLOURS.pick_random(); if k == 6: hex = "f0b400"
	if k == 5 and randf() < 0.6: hex = "e6e8e9"
	if k == 7: hex = ["c23a22", "2f6f8f", "e6e2d4"].pick_random()
	var c := Color(hex); var t := {s = 0.0, d = 0.0, v = 22.0, dir = 1.0, kind = k, gone = 0.0, node = null, shell = null, seen = false, wild = 0.0, hue = c, turn_ = 0.0}
	var mi := MeshInstance3D.new(); mi.mesh = shape(k); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; t.mat = coat(k, c); mi.material_override = t.mat
	race.add_child(mi); t.node = mi; tall[k] = mi.mesh.get_aabb().end.y; var sh := MeshInstance3D.new(); sh.mesh = PlaneMesh.new(); sh.material_override = race.dark_mat(); sh.sorting_offset = 6; mi.add_child(sh); t.shadow = sh; sh.scale = Vector3(SIZE[k][1] * 1.38, 1, SIZE[k][0] * 1.16); sh.position.y = 0.04; place(t, ahead); all.append(t)
func coat(k: int, c: Color) -> ShaderMaterial:
	if big(k): return race.world.shade.mat(Shade.VAN, "", {lift = 0.35, tint = Vector4(c.r, c.g, c.b, 1.0)})
	var info: Dictionary = Car.read(KINDS[k]).info; var skin: String = "saloon" if k == 6 else KINDS[k]; var l := c.srgb_to_linear(); return race.world.shade.mat(Shade.CAR, ", cull_disabled", {coat = Shade.pic("cars/%s_coat" % skin), lampmap = Shade.pic("cars/%s_lamp" % skin), paint = Vector3(l.r, l.g, l.b), second = Vector3(0.02, 0.02, 0.022), metal = 0.5 if k != 5 else 0.1, gain = race.world.look.gain, solid = 1.0, dirt = randf() * 0.55, axles = Vector4(info.axles[0], info.axles[1], info.rim[0], info.rim[1])})
# Light on it, wheels that turn, brake lamps: for what is near enough to be looked at.
func shine(t: Dictionary, dt: float, g: float) -> void:
	if big(t.kind) or g > 260.0: return
	t.turn_ = fmod(t.turn_ + t.v * dt / 0.33, TAU); t.mat.set_shader_parameter("roll_", t.turn_); var on := 1.0 if t.v < t.get("was_v", t.v) - dt * 2.0 or t.v < 0.5 else 0.0; t.was_v = t.v; t.red = lerpf(t.get("red", 0.0), on, 1.0 - exp(-dt * 9.0)); t.mat.set_shader_parameter("brake", t.red)
	if Engine.get_process_frames() % 4 == all.find(t) % 4: t.mat.set_shader_parameter("shade", road.light(t.s, clampf(t.d, -road.half, road.half)).r * race.world.look.shade); t.mat.set_shader_parameter("street", Vector4(t.s, t.d, road.half, 1.0)); t.mat.set_shader_parameter("ahead", road.vec(road.T, t.s))
func place(t: Dictionary, ahead: float) -> void:
	t.s = road.lap((race.me.s if race.me else 0.0) + ahead + (race.head() if race.me else 0.0)); t.dir = -1.0 if randf() < oncoming else 1.0; var h: float = road.half; var w := (h - 0.45) / 3.0; t.d = w * ([0.5, 1.5, 2.5][randi() % 3]) * (t.dir if oncoming > 0.0 or randf() < 0.6 else -1.0)          # three lanes each way
	for turn in 6:          # not inside another one
		if all.all(func(o: Dictionary) -> bool: return o == t or absf(o.d - t.d) > 2.3 or absf(road.gap(o.s, t.s)) > 16.0): break
		t.s = road.lap(t.s + 19.0)
	t.gen = t.get("gen", 0) + 1; stand(t, t.s, t.d, randf_range(20.0, 28.0) * brisk, t.dir)
func stand(t: Dictionary, s: float, d: float, v: float, dir: float) -> void:
	t.s = s; t.d = d; t.v = v; t.dir = dir; t.erase("net"); t.erase("stalled"); t.erase("ride"); t.erase("mine"); t.erase("seen2"); t.erase("aside"); t.home = t.d; t.to = t.d; t.wait = 0.0; t.want = t.v; t.gone = 0.0; t.seen = false; t.wild = 0.0; t.shell = null; t.dents = []; t.shadow.visible = true; t.mat.set_shader_parameter("hurt", 0); t.mat.set_shader_parameter("lamps", 1.0); t.node.transform = Transform3D(frame(t), road.at(t.s, t.d))
func dent(t: Dictionary, at: Vector3, way: Vector3, hard: float) -> void:
	if hard < 1.5 or t.dents.size() >= 6: return
	t.dents.append([at, way.normalized(), clampf(0.35 + hard * 0.03, 0.4, 1.1), clampf(hard * 0.022, 0.03, 0.5)]); var a: Array = []; var b: Array = []; for o: Array in t.dents: a.append(Vector4(o[0].x, o[0].y, o[0].z, o[2])); b.append(Vector4(o[1].x, o[1].y, o[1].z, o[3]))
	while a.size() < (6 if big(t.kind) else 10): a.append(Vector4(0, 0, 0, 1)); b.append(Vector4.ZERO)
	t.mat.set_shader_parameter("dents", a); t.mat.set_shader_parameter("shoves", b); t.mat.set_shader_parameter("hurt", t.dents.size())
func frame(t: Dictionary) -> Basis: var f: Basis = road.frame(t.s); return f if t.dir > 0.0 else f * Basis(Vector3.UP, PI)
func loosen(t: Dictionary, vel: Vector3, spin: Vector3) -> void:
	var z: Array = SIZE[t.kind]; var h: float = tall[t.kind]; var q := Body.new().car({size = [-z[1] - 0.10, 0.2, -z[0], z[1] + 0.10, h, z[0]], track = [z[1] - 0.12, z[1] - 0.12], axles = [z[0] * 0.62, -z[0] * 0.62]}, z[2]) as RefCounted
	q.heart = Vector3(0, 0.62 if not big(t.kind) else 1.1, 0); for i in q.pts.size(): q.pts[i] = q.pts[i] + Vector3(0, 0.50, 0) - q.heart
	q.inv = Body.turning(Vector3(z[1], h * 0.45, z[0])); q.trip = 1.4; q.place(road, t.s, t.d, Transform3D(frame(t), road.at(t.s, t.d))); q.v = vel; q.w = spin; if race.wire: race.wire.loosened(t, vel, spin)
	t.shell = q; t.gone = 1.0; t.shadow.visible = false; t.mat.set_shader_parameter("lamps", 0.0)
# What lies on the road ahead of you, and where the way past it is: [where, the middle of the free side, which side is shut].
func look_ahead() -> void:
	var me: RefCounted = race.me; var bits: Array = []; shut.clear(); if race.kind == "race": return
	for h: Dictionary in race.hazards:
		if h.get("soft", false) and not h.has("slag") or h.has("works") or h.get("u", 0.0) > 2.0 or h.d1 - h.d0 < 0.9: continue
		var g: float = road.gap(me.s, h.s); if g > -25.0 and g < 340.0 + race.head(): bits.append([g, h.d0, h.d1])
	for t: Dictionary in all: if t.gone > 0.0 and not t.has("ride") and t.shell and t.shell.v.length() < 6.0: var g: float = road.gap(me.s, t.s); if g > -25.0 and g < 340.0 + race.head(): bits.append([g, t.d - 1.5, t.d + 1.5])
	bits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var i := 0
	while i < bits.size():
		var here: Array = [bits[i]]; i += 1
		while i < bits.size() and bits[i][0] - here[-1][0] < 20.0: here.append(bits[i]); i += 1
		var mid := 0.0; for b: Array in here: mid += (b[0] as float) / here.size()
		var by: Array = here.duplicate(); by.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1]); var x: float = -road.half; var best := 0.0; var at := 0.0
		for b: Array in by:
			if b[1] - x > best: best = b[1] - x; at = (b[1] + x) * 0.5
			x = maxf(x, b[2])
		if road.half - x > best: best = road.half - x; at = (road.half + x) * 0.5
		if best > 2.6: shut.append([road.lap(me.s + mid), at, -1.0 if at > 0.0 else 1.0])
# Whoever is not through yet waits behind what lies there, at the edge, and leaves the free side to you. Gives back how fast it may go, or -1.
func give_way(t: Dictionary) -> float:
	for b: Array in shut:
		var q: float = road.gap(t.s, b[0]) * t.dir; var z: float = SIZE[t.kind][0]
		if q < 9.0 + z or q > 105.0: continue
		if q < 34.0 and t.v > 15.0 and absf(t.d - b[1]) < 1.8 and t.dir > 0.0: return -1.0          # already on its way through
		var edge: float = b[2] * (road.half - SIZE[t.kind][1] - 0.35); if absf(t.to - edge) > 0.1 and beside(t, edge): t.to = edge
		return maxf(0.0, (q - 22.0 - z) * 0.45) if absf(t.d - edge) < 1.0 else clampf((q - 16.0 - z) * 0.5, 3.0 if q > 18.0 + z else 0.0, 14.0)
	return -1.0
func beside(t: Dictionary, d: float) -> bool:          # nobody next to it on the way over
	for c: RefCounted in race.racers + race.cops: if absf(road.gap(t.s, c.s) * t.dir) < 7.0 + SIZE[t.kind][0] and (c.d - t.d) * (d - t.d) > 0.0: return false
	for o: Dictionary in all: if o != t and absf(road.gap(t.s, o.s)) < SIZE[o.kind][0] + SIZE[t.kind][0] + 1.5 and (o.d - t.d) * (d - t.d) > 0.0 and absf(o.d - t.d) < absf(d - t.d) + 2.2: return false
	return true
# One that has been knocked over goes on by itself until it lies still.
func tumbling(t: Dictionary, dt: float) -> void:
	var q: RefCounted = t.shell
	if q.v.length() > 0.7 and absf(t.d) < road.half - 1.5 and not (race.drama and t in race.drama.o.get("cars", [])): q.v += road.vec(road.R, t.s) * (1.0 if t.d >= 0.0 else -1.0) * 6.5 * dt          # it runs out towards the edge, not in the middle
	q.step(dt); t.s = road.lap(q.s); t.d = q.d; t.node.transform = q.where()
	for n: Array in q.news:
		dent(t, n[0], n[1], n[2]); if n[2] > 5.0: race.fx.sparks(n[3], q.v * 0.5, 6, 4.0)
		if n[2] > 4.0: race.fx.scrap.burst(n[3], q.v * 0.7, clampi(int(n[2] * 0.35), 1, 5), t.hue, [1.0, -1.0, 0.0][randi() % 3], t.s, t.d)
		if n[2] > 7.0: race.fx.shards(n[3], q.v * 0.6, 8)
	q.news.clear(); for x: Vector3 in q.rubs: if randf() < dt * 30.0: race.fx.sparks(x, q.v * 0.7, 2, 2.5)
# Two computers, and the other one leads the traffic: here everybody only drives where they are said to be.
func follow(dt: float) -> void:
	for t: Dictionary in all:
		if t.gone > 0.0: tumbling(t, dt); continue
		t.s = road.lap(t.s + t.dir * t.v * dt / maxf(0.4, 1.0 - road.num(road.k, t.s) * t.d)); if t.has("net"): t.net = road.lap(t.net + t.dir * t.v * dt); var g: float = road.gap(t.s, t.net); t.s = road.lap(t.s + (g if absf(g) > 30.0 else g * (1.0 - exp(-dt * 4.0))))
		shine(t, dt, race.near_to(t.s)); drift(t, dt); meetings(t, road.gap(race.me.s, t.s), dt)
func drift(t: Dictionary, dt: float) -> void:
	t.wild = move_toward(t.wild, 0.0, dt * 0.8); var f := frame(t); var was: float = t.d; t.d = move_toward(t.d, t.to, dt * clampf(0.3 + t.v * 0.5, 0.0, 3.0)); t.lean = lerpf(t.get("lean", 0.0), clampf(atan2((t.d - was) / dt * t.dir, maxf(t.v, 2.0)), -0.45, 0.45), 1.0 - exp(-dt * 6.0)); t.turn = t.lean - sin(race.show_t * 9.0) * t.wild * 0.10; t.node.transform = Transform3D(f * Basis(Vector3.UP, -t.turn), road.at(t.s, t.d))
func step(dt: float) -> void:
	if race.wire and not race.wire.keeper: follow(dt); return
	var me: RefCounted = race.me; beat += 1; if beat % 6 == 0: look_ahead()
	for t: Dictionary in all:
		if t.has("ride"): continue          # it stands on the car carrier
		if t.gone > 0.0:
			tumbling(t, dt); var g: float = road.gap(me.s, t.s); if g < -170.0 + race.tail(): place(t, randf_range(520.0, 900.0))
			continue
		t.s = road.lap(t.s + t.dir * t.v * dt / maxf(0.4, 1.0 - road.num(road.k, t.s) * t.d)); var g: float = road.gap(me.s, t.s); if g < -160.0 + race.tail(): place(t, randf_range(520.0, 900.0)); continue
		shine(t, dt, race.near_to(t.s))
		drift(t, dt)
		if t.has("stalled"): t.v = move_toward(t.v, 0.0, dt * 6.0); meetings(t, g, dt); continue
		var slow: float = t.want; var on := INF          # brakes for what stands in its lane
		for o: Dictionary in all: if o != t and absf(o.d - t.d) < 2.0: var q: float = road.gap(t.s, o.s) * t.dir; if q > 0.0 and q < (16.0 if o.gone <= 0.0 else 55.0): slow = minf(slow, minf(o.v + 1.0 if o.dir == t.dir else 0.0, maxf(0.0, (q - SIZE[o.kind][0] - SIZE[t.kind][0] - 2.5) * 0.9)) if o.gone <= 0.0 else maxf(0.0, (q - 12.0) * 0.6)); on = o.d if o.gone > 0.0 else on
		for c: RefCounted in race.racers + race.cops: if absf(c.d - t.d) < 2.2 and c.v < 14.0: var q: float = road.gap(t.s, c.s) * t.dir; if q > 0.0 and q < 50.0: slow = minf(slow, maxf(0.0, (q - 10.0) * 0.6)); on = c.d
		for h: Dictionary in race.hazards: if t.d > h.d0 - 1.2 and t.d < h.d1 + 1.2: var q: float = road.gap(t.s, h.s) * t.dir; if q > 0.0 and q < 55.0: slow = minf(slow, maxf(0.0, (q - 9.0 - h.long * 0.5) * 0.6) + maxf(0.0, h.get("u", 0.0) * t.dir * 0.8))
		for q: Array in ahead(t): slow = minf(slow, maxf(0.0, (q[0] - 14.0) * 0.6)); on = q[1]; if absf(t.to - on) < 3.3: change(t, on)
		if race.fix and race.fix.shuts(t): t.to = race.fix.side * road.half * 0.36
		var give := give_way(t) if not shut.is_empty() else -1.0
		if give >= 0.0: slow = minf(slow, give); t.wait = 0.0; t.v = move_toward(t.v, slow, dt * (11.0 if slow < t.v else 4.0)); meetings(t, g, dt); continue
		slow = round_it(t, on, slow, dt); t.v = move_toward(t.v, slow, dt * (11.0 if slow < t.v else 4.0)); meetings(t, g, dt)
# Roadworks and broken-down vans are seen from far off: it changes over before it gets there, if the other lane is free.
func ahead(t: Dictionary) -> Array:
	var out: Array = []
	for o: Dictionary in all: if o.has("stalled") and o != t and absf(o.d - t.d) < 2.7: var q: float = road.gap(t.s, o.s) * t.dir; if q > 0.0 and q < 75.0: out.append([q, o.d])
	for h: Dictionary in race.hazards: if h.has("works") and t.d > h.d0 - 1.3 and t.d < h.d1 + 1.3: var q: float = road.gap(t.s, h.s) * t.dir; if q > 0.0 and q < 75.0: out.append([q, (h.d0 + h.d1) * 0.5])
	return out
func change(t: Dictionary, on: float) -> void:
	for side: float in ([1.0, -1.0] if on < 0.0 else [-1.0, 1.0]): var d: float = on + side * (road.half - 0.45) / 3.0; if absf(d) < road.half - 1.2 and clear(t, d, 45.0): t.to = d; return
# Something stands in its lane: waits a moment, then drives round it if there is room beside it, and goes back to its own lane behind it.
func round_it(t: Dictionary, on: float, slow: float, dt: float) -> float:
	if on < INF and t.v < 3.0: t.wait += dt
	elif on == INF: t.wait = maxf(0.0, t.wait - dt)
	if on < INF and t.wait > 1.0:
		if absf(t.to - on) < 2.6:
			for side: float in ([1.0, -1.0] if on * t.dir < 0.0 else [-1.0, 1.0]):
				var d: float = on + side * t.dir * 3.5
				if absf(d) < road.half - 1.3 and clear(t, d, 40.0): t.to = d; break
		if absf(t.to - on) >= 2.6: return maxf(slow, 2.2)
	elif on == INF and t.wait <= 0.0 and t.to != t.home and clear(t, t.home, 30.0): t.to = t.home
	return slow
func clear(t: Dictionary, d: float, far: float) -> bool:
	for c: RefCounted in race.racers + race.cops: if absf(c.d - d) < 2.4: var q: float = road.gap(t.s, c.s) * t.dir; if q > -7.0 and q < far: return false
	for o: Dictionary in all: if o != t and absf(o.d - d) < 2.4: var q: float = road.gap(t.s, o.s) * t.dir; if q > -8.0 and q < far * (2.0 if o.dir != t.dir else 1.0): return false
	for h: Dictionary in race.hazards: if d > h.d0 - 1.3 and d < h.d1 + 1.3: var q: float = road.gap(t.s, h.s) * t.dir; if q > -5.0 and q < far: return false
	return true
func meetings(t: Dictionary, _g: float, _dt: float) -> void:
	var z: Array = SIZE[t.kind]; var m: float = z[2]
	for c: RefCounted in race.racers + race.cops:
		if c.d > 500.0 or c.y > road.at(t.s, t.d).y + tall[t.kind] or race.wire and c == race.wire.other: continue
		var q: float = road.gap(c.s, t.s); var side: float = absf(c.d - t.d); if absf(q) > z[0] + 3.0 or side > 4.0: continue
		if c == race.me and not t.seen and c.wrecked <= 0.0 and q < 0.0:
			t.seen = true; var rush: float = c.v - t.v * t.dir; if side < 3.1 and rush > 12.0: race.close_call(t.dir < 0.0, side, c)
		if c == race.them and not t.has("seen2") and c.wrecked <= 0.0 and q < 0.0:
			t.seen2 = true; if side < 3.1 and c.v - t.v * t.dir > 12.0: race.close_call(t.dir < 0.0, side, c)
		var o: Array = race.contact.between(race.contact.thing(0, c), race.contact.thing(2, t)); if o.is_empty(): continue
		var n: Vector2 = o[0]; var ma: float = c.spec.kg; var close: float = (race.speed_of(c) - Vector2(t.v * t.dir, 0.0)).dot(n); var at: Vector3 = road.at(c.s + o[2].x, o[2].y, 0.6)
		if c.wrecked <= 0.0: c.s = road.lap(c.s - n.x * o[1]); c.d -= n.y * o[1]
		if close < 0.3: continue
		if c.ghost > 0.0: c.take(-n.x * close, -n.y * close, 0.0, 0.0); continue
		if (race.human(c) or race.hunt and c in race.hunt.gang) and race.street and not big(t.kind) and t.dir > 0.0 and absf(n.x) > 0.6 and close > 8.0 and close < 48.0 and c.u > 14.0 and road.gap(c.s, t.s) > 0.0: race.contact.launch(c, t, close, at); continue
		var j: float = close * 1.12 / (1.0 / ma + 1.0 / m); var way: Vector3 = road.vec(road.T, t.s) * n.x + road.vec(road.R, t.s) * n.y; var arm: Vector2 = o[2] - Vector2(q, t.d)
		race.shove(c, o[2] - Vector2(0.0, c.d), -n * j / ma, close * m / (ma + m) * 1.25); dent(t, Vector3(-arm.y * t.dir, 0.7, arm.x * t.dir), Vector3(-n.y * t.dir, 0.0, n.x * t.dir), close * ma / (ma + m) * 1.25)
		if close > 3.0: race.fx.scrap.burst(at, road.vec(road.T, t.s) * t.v * t.dir * 0.6 + way * 2.0, clampi(int(close * 0.6), 1, 9), t.hue, signf(arm.x * t.dir), t.s, t.d)
		race.fx.sparks(at, road.vec(road.T, c.s) * c.v * 0.6, int(clampf(close * 1.6, 3.0, 22.0)), 5.0); if close > 6.0: race.fx.shards(at, road.vec(road.T, c.s) * c.v * 0.5, int(clampf(close, 6.0, 18.0)))
		var hard: float = close * m / (ma + m); if hard > 9.5 and c.wrecked <= 0.0 and c.ghost <= 0.0: c.tell_(); c.wreck(Vector3(0, 1.0 + minf(close * 0.05, 2.5), 0), "Head on" if t.dir < 0.0 else ["Into a lorry", "Into a bus"][int(t.kind == 7)] if big(t.kind) else "Into traffic", null, Vector3(randf_range(-0.6, 0.6), 0, randf_range(-1.0, 1.0)))
		elif c.wrecked <= 0.0: c.say("wall", close)
		if close * ma / (ma + m) > 3.2: var vel: Vector3 = road.vec(road.T, t.s) * t.v * t.dir + way * j / m; loosen(t, vel + Vector3.UP * minf(close * 0.05, 2.0), Vector3.UP * (arm.x * n.y - arm.y * n.x) * -1.0 * j / m * 0.35); race.told.emit("traffic", [c, at, close])
		else: t.v = maxf(3.0, t.v + n.x * t.dir * j / m); t.wild = 1.0
