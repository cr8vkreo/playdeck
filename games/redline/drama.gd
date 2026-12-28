extends Node3D
# The big things that go wrong on the road of an endless run, one at a time, each with a cause you can see coming: a log lorry whose chains let go, a car
# carrier that sheds what it carries, a pile-up, power poles that pull each other down, a tanker that folds up and burns, an aeroplane that has to come
# down on the road. One half of the road always stays open.
const Shade := preload("shade.gd"); const Car := preload("car.gd")
const NAMES := {logs = ["LOGS ON THE ROAD", "The chains of that lorry have let go"], carrier = ["CARS COMING LOOSE", "The carrier is losing its load"], pile = ["PILE-UP AHEAD", "Somebody has lost control"], poles = ["POLES COMING DOWN", "They pull each other over"], tanker = ["TANKER ACROSS THE ROAD", "Keep to the open side"], plane = ["EMERGENCY LANDING", "It is coming down on the road"]}
const WHERE := {coast = ["logs", "poles", "plane", "carrier", "tanker", "pile"], canyon = ["plane", "logs", "tanker", "poles", "carrier", "pile"], neon = ["tanker", "carrier", "pile", "poles"], snow = ["logs", "pile", "tanker", "carrier", "poles"], works = ["tanker", "pile", "carrier", "logs"]}
const LIES := 1.69          # a fallen pole lies on the rail with its top on the road
const ROLL := {logs = 700.0, carrier = 700.0, pile = 420.0, poles = 420.0, tanker = 640.0, plane = 700.0}          # how much road it needs
var race: Node3D; var road: RefCounted; var big: Dictionary = {}; var o := {}; var due := 900.0; var deck: Array = []; var nodes := {}; var seen: Array = []; var over_: Array = []; var clock := 0.0; var luck := RandomNumberGenerator.new(); var smoke := 0.0
func piece(mesh: Mesh, m: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = m; i.visible = false; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
func coat(c: Color) -> ShaderMaterial: return race.world.shade.mat(Shade.VAN, "", {lift = 0.35, tint = Vector4(c.r, c.g, c.b, 1.0)})
func under(i: Node3D, wide: float, z0: float, z1: float) -> void: var sh := MeshInstance3D.new(); sh.mesh = PlaneMesh.new(); sh.material_override = race.dark_mat(); sh.sorting_offset = 6; i.add_child(sh); sh.scale = Vector3(wide, 1, (z1 - z0) * 0.56); sh.position = Vector3(0, 0.04, (z0 + z1) * 0.5)
func build(r: Node3D) -> void:          # everything is there before the start
	race = r; road = r.road; luck.seed = randi(); big = Car.read("../world/heavy"); deck = WHERE.get(road.info.theme, WHERE.neon).duplicate(); deck.shuffle(); due = r.me.total + luck.randf_range(700.0, 950.0)
	var red := coat([Color("b8341f"), Color("2f5f8f"), Color("d8d2c2")].pick_random()); nodes.logger = piece(big.logger, red); under(nodes.logger, 1.75, -5.5, 5.0); nodes.carrier = piece(big.carrier, coat(Color("d6d8da"))); under(nodes.carrier, 1.75, -6.2, 6.2)
	nodes.tractor = piece(big.tractor, red); under(nodes.tractor, 1.7, -3.1, 3.2); nodes.tank = piece(big.tank, coat(Color.WHITE)); under(nodes.tank, 1.7, -9.0, 0.6)
	var bark := coat(Color.WHITE); nodes.logs = []; for i in 8: nodes.logs.append(piece(big.log, bark))
	if deck.has("plane"):
		nodes.plane = piece(big.plane, coat(Color.WHITE)); under(nodes.plane, 2.4, -4.4, 3.8); nodes.props = []; for s: float in [-1.0, 1.0]: var b := MeshInstance3D.new(); b.mesh = big.blades; b.material_override = bark; nodes.plane.add_child(b); b.position = Vector3(s * 1.75, 1.20, 2.12); nodes.props.append(b)
	var wood: ShaderMaterial = race.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.3}); nodes.poles = []; nodes.wires = []; var line := BoxMesh.new(); line.size = Vector3(0.05, 0.05, 1.0); var black := StandardMaterial3D.new(); black.albedo_color = Color("121417"); black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 5: nodes.poles.append(piece(race.world.props.pole, wood)); if i > 0: nodes.wires.append(piece(line, black))
	for q: Array in road.objects: if q[0] in ["gantry", "arch", "lights", "gallery", "gallerylit", "portal", "mono"]: over_.append(near_s(Vector3(q[1], q[2], q[3])))
func near_s(p: Vector3) -> float:
	var best := 1e12; var at := 0.0; var s := 0.0
	while s < road.len:
		var q: Vector3 = road.mid(s) - p; q.y = 0.0
		if q.length_squared() < best: best = q.length_squared(); at = s
		s += 12.0
	return at
func high() -> float: return nodes.poles[0].mesh.get_aabb().end.y
# ---- when and where
func step(dt: float) -> void:
	clock += dt
	if o.is_empty():
		if race.me.total > due and race.stage >= 1 and race.me.wrecked <= 0.0 and race.me.d < 500.0 and race.sprint == null: choose()
		return
	o.t += dt; call(o.kind, dt); var g: float = road.gap(race.me.s, o.s); if o.has("far") and g < -130.0 or o.t > 60.0 or o.state == "off": finish()
func choose() -> void:
	for i in deck.size():
		var k: String = deck[i]; if begin(k): deck.remove_at(i); deck.append(k); return
	due = race.me.total + 60.0
func bent(s0: float, s1: float) -> float:
	var m := 0.0
	for i in int((s1 - s0) / 10.0) + 1: m = maxf(m, absf(road.num(road.k, s0 + i * 10.0)))
	return m
func free_(s0: float, s1: float) -> bool:
	var m: float = road.lap((s0 + s1) * 0.5); var half := (s1 - s0) * 0.5
	for e: Dictionary in race.events.spots: if absf(road.gap(m, e.s)) < half + (60.0 if e.state != "quiet" else 12.0 if e.kind in ["train", "tram", "swing"] else -999.0): return false
	if race.fix and race.fix.near(m, half + 30.0): return false
	return not race.law_.posts.any(func(p: Dictionary) -> bool: return absf(road.gap(m, p.s)) < half + 14.0)
# What else could happen on that piece of road waits until this is over.
func holds(s: float) -> bool: return not o.is_empty() and road.gap(o.s, s) > -90.0 and road.gap(o.s, s) < (330.0 if o.state != "way" or o.kind in ["poles", "pile", "plane"] else 170.0)
func spare(t: Dictionary, g: float) -> bool: return not (race.others.big(t.kind) or t.has("stalled") or t.gone > 0.0 or g > -45.0 and g < 290.0)          # out of sight
func begin(k: String) -> bool:
	var me: RefCounted = race.me; var ahead := 460.0 if k in ["poles", "pile"] else 380.0; var side := 1.0 if luck.randf() < 0.5 else -1.0; var H: float = road.half
	match k:
		"poles", "pile":
			var s0: float = me.s + ahead; if not free_(s0 - 10.0, s0 + 130.0) or bent(s0 - 10.0, s0 + 130.0) > 0.010 or tunnel(s0 - 20.0, s0 + 150.0): return false
		"plane":
			var s0: float = me.s + me.v * 5.0 + 120.0; if me.v < 30.0 or not free_(s0 - 20.0, s0 + 230.0) or bent(s0 - 80.0, s0 + 50.0) > 0.0075 or bent(s0 + 50.0, s0 + 200.0) > 0.0125 or tunnel(s0 - 220.0, s0 + 280.0) or over_.any(func(q: float) -> bool: return road.gap(road.lap(s0 - 100.0), q) > 0.0 and road.gap(road.lap(s0 - 100.0), q) < 350.0): return false
		_:
			if tunnel(me.s + ahead, me.s + ahead + 420.0): return false
			if k == "carrier" and race.others.all.filter(func(t: Dictionary) -> bool: return spare(t, road.gap(me.s, t.s))).size() < 3: return false
	o = {kind = k, state = "way", t = 0.0, s = road.lap(me.s + ahead), d = side * H * 0.52, side = side, v = 21.0, hz = []}; seen.append(k)
	if race.way: race.way.front = maxf(race.way.front, me.total + ahead + ROLL[k]); race.way.load_wait = 45.0
	call("set_" + k); return true
func tunnel(s0: float, s1: float) -> bool:
	for i in int((s1 - s0) / 15.0) + 1:
		if road.inside(s0 + i * 15.0): return true
	return false
func finish() -> void:
	for h: Dictionary in o.hz: race.hazards.erase(h)
	for t: Dictionary in o.get("cars", []): if t.has("ride"): t.erase("ride"); race.others.place(t, 640.0)
	for n: Variant in nodes.values(): for i: Node3D in (n if n is Array else [n]): if i.get_parent() == self: i.visible = false
	o = {}; due = race.me.total + luck.randf_range(650.0, 1000.0) * maxf(0.55, 1.0 - race.stage * 0.035)
func let_go() -> void:
	if race and not o.is_empty(): for h: Dictionary in o.hz: race.hazards.erase(h)
	o = {}; race = null
func call_out() -> void: o.state = "go"; o.t = 0.0; o.far = true; race.told.emit("drama", [o.kind, road.at(o.s, o.d, 1.0)] + NAMES[o.kind])
func hazard(long: float, half: float, tall: float, why: String) -> Dictionary: var h := {s = o.s, long = long, d0 = o.d - half, d1 = o.d + half, high = tall, v = 0.0, u = 0.0, why = why, mover = true}; race.hazards.append(h); o.hz.append(h); return h
func lay(h: Dictionary, s: float, d: float, half: float, u := 0.0, v := 0.0) -> void: h.s = road.lap(s); h.d0 = d - half; h.d1 = d + half; h.u = u; h.v = v
func stand(n: Node3D, s: float, d: float, yaw := 0.0, y := 0.0) -> void: n.visible = true; n.transform = Transform3D(road.frame(s) * Basis(Vector3.UP, -yaw), road.at(s, clampf(d, -road.half - 1.5, road.half + 1.5), y))
func ahead_() -> float: return road.gap(race.me.s, o.s)
# A heavy one on its way: keeps its lane, and its place in the traffic.
func roll(dt: float) -> void:
	var v0: float = 21.0
	for t: Dictionary in race.others.all: if not t.has("ride") and absf(t.d - o.d) < 2.4: var q: float = road.gap(o.s, t.s); if q > 0.0 and q < 26.0 + o.v * 0.5: v0 = minf(v0, maxf(2.0, t.v * t.dir * 0.9)); if t.gone <= 0.0 and t.dir > 0.0 and q < 14.0: t.want = maxf(t.want, 24.0)
	o.v = move_toward(o.v, v0, dt * 5.0); o.s = road.lap(o.s + o.v * dt / maxf(0.5, 1.0 - road.num(road.k, o.s) * o.d))
func ready_() -> bool:
	var g := ahead_(); var eta: float = g / maxf(6.0, race.me.v - o.v); if g > 190.0 or g < 40.0 or eta > 6.5 and g > 120.0 or tunnel(o.s - 40.0, o.s + 60.0): return false
	if o.kind == "tanker": return free_(o.s - 15.0, o.s + 60.0) and not race.events.spots.any(func(e: Dictionary) -> bool: return e.kind in ["train", "tram", "swing"] and road.gap(o.s, e.s) > -40.0 and road.gap(o.s, e.s) < 130.0)
	return not race.events.spots.any(func(e: Dictionary) -> bool: var q: float = road.gap(o.s, e.s); return q > -50.0 and q < 110.0 and (e.state != "quiet" or e.kind in ["train", "tram", "swing"]))
# ---- logs
func set_logs() -> void:
	o.hz = []; o.h = hazard(10.2, 1.28, 3.0, "Into a lorry"); o.logs = []
	for i in 8: o.logs.append({on = true, x = [-0.72, 0.0, 0.72, -0.72, 0.0, 0.72, -0.36, 0.36][i], y = [1.50, 1.50, 1.50, 2.14, 2.14, 2.14, 2.74, 2.74][i], z = -1.9 + (i % 3) * 0.12, roll = i * 1.7, yaw = 0.0, wait = [2.6, 3.1, 2.2, 1.7, 2.0, 1.2, 0.0, 0.45][i]})
func logs(dt: float) -> void:
	roll(dt); var n: MeshInstance3D = nodes.logger; stand(n, o.s, o.d); lay(o.h, o.s, o.d, 1.28, o.v)
	if o.state == "way":
		if ready_(): call_out(); race.told.emit("creak", road.at(o.s, o.d, 2.0)); race.fx.sparks((n.transform * Vector3(o.side * -1.2, 2.4, -2.0)), road.vec(road.T, o.s) * o.v, 14, 4.0)
		elif ahead_() < 30.0: o.far = true
	var H: float = road.half; 
	for i in 8:
		var l: Dictionary = o.logs[i]; var m: MeshInstance3D = nodes.logs[i]
		if l.on:
			m.visible = true; m.transform = n.transform * Transform3D(Basis(Vector3(0, 0, 1), l.roll), Vector3(l.x, l.y, l.z))
			if o.state == "go" and o.t > l.wait:
				l.on = false; var out: float = -o.side if i in [6, 4, 1] else o.side; l.s = road.lap(o.s + l.z); l.d = o.d - l.x; l.y -= 0.32; l.u = o.v * luck.randf_range(0.60, 0.80); l.w = out * luck.randf_range(3.2, 5.0); l.vy = 1.4; l.to = clampf([-o.side * (H - 0.9), o.side * (H * 0.18), 0.0][[6, 4, 1].find(i)] if i in [6, 4, 1] else o.side * luck.randf_range(H * 0.2, H - 0.9), -H + 0.8, H - 0.8); l.spin = luck.randf_range(-0.05, 0.05) * H; l.h = hazard(6.4, 0.4, 0.72, "Into a log"); l.h.loose = l
				if i == 1: l.to = o.side * H * 0.35
			continue
		l.vy -= 13.0 * dt; l.y += l.vy * dt; var down := false
		if l.y <= 0.0: l.y = 0.0; down = true; l.hit = l.vy; l.vy = -l.vy * 0.34 if l.vy < -1.6 else 0.0; if l.hit < -1.6: race.told.emit("log", road.at(l.s, l.d, 0.3)); race.fx.dust(road.at(l.s, l.d, 0.2), 2, 2.0);
		l.u = move_toward(l.u, 0.0, dt * (6.5 if down else 0.5)); l.s = road.lap(l.s + l.u * dt); var left: float = l.to - l.d; l.w = move_toward(l.w, clampf(left * 1.6, -5.5, 5.5), dt * 9.0); l.d += l.w * dt; l.roll += l.w * dt / 0.33; l.yaw += l.spin * dt * clampf(l.u * 0.08, 0.0, 1.0)
		m.transform = Transform3D(road.frame(l.s) * Basis(Vector3.UP, -l.yaw) * Basis(Vector3(0, 0, 1), l.roll), road.at(l.s, clampf(l.d, -H - 1.0, H + 1.0), l.y + 0.33)); var a := absf(sin(l.yaw)); lay(l.h, l.s, l.d, 0.33 + a * 3.2, l.u, l.w); l.h.long = 6.4 * cos(l.yaw) + 0.6
	if o.has("far"): rear()
# How far the last thing of it lies behind: only when all of it is gone may the next one come.
func rear() -> void:
	for l: Dictionary in o.logs:
		if not l.on and road.gap(race.me.s, l.s) > -120.0: return
	if ahead_() < -120.0 or ahead_() > 420.0: o.state = "off"
# Somebody drove into something that can still move: it is knocked on, and the car keeps most of what it is.
func struck(h: Dictionary, c: RefCounted, fast: float) -> bool:
	if fast > 46.0 or not h.has("loose"): return false
	var l: Dictionary = h.loose; if h.get("felt", -9.0) > clock - 0.5: return true
	h.felt = clock; l.u = maxf(l.u, c.v * 0.75); l.w = signf(l.d - c.d + 0.01) * 4.0; l.to = clampf(l.d + signf(l.d - c.d + 0.01) * 3.0, -road.half + 0.8, road.half - 0.8); l.vy = 2.5; l.spin = luck.randf_range(-3.0, 3.0); c.dent(1.9, clampf(l.d - c.d, -0.7, 0.7), Vector2(-1.0, 0.0), minf(fast * 0.55, 19.0)); c.take(-fast * 0.30, signf(c.d - l.d + 0.01) * 1.6, 1.4, 0.0); c.bodyv.y += 1.6; c.tell_(); c.say("wall", minf(fast * 0.6, 16.0)); race.fx.sparks(road.at(l.s, l.d, 0.5), road.vec(road.T, c.s) * c.v * 0.6, 14, 5.0); return true
# ---- the carrier
func set_carrier() -> void:
	o.h = hazard(12.4, 1.28, 3.4, "Into a lorry"); o.cars = []; var at := [[1.10, -3.4], [1.10, 1.5], [2.90, -3.0], [2.90, 1.6]]
	for t: Dictionary in race.others.all:
		var g: float = road.gap(race.me.s, t.s); if o.cars.size() >= 4: break
		if not spare(t, g): continue
		var a: Array = at[o.cars.size()]; t.ride = true; t.gone = 0.0; t.shell = null; t.deck = a[0]; t.z = a[1]; t.back = 0.0; t.wait = [0.0, 1.5, 2.9, 4.2][o.cars.size()]; t.dents = []; t.mat.set_shader_parameter("hurt", 0); t.shadow.visible = false; t.dir = 1.0; o.cars.append(t)
func carrier(dt: float) -> void:
	roll(dt); var n: MeshInstance3D = nodes.carrier; stand(n, o.s, o.d); lay(o.h, o.s, o.d, 1.28, o.v)
	if o.state == "way":
		if o.cars.is_empty(): o.far = true
		elif ready_(): call_out(); race.told.emit("creak", road.at(o.s, o.d, 2.0))
		elif ahead_() < 30.0: o.far = true
	for t: Dictionary in o.cars:
		if not t.has("ride"): continue
		if o.state == "go" and o.t > t.wait: t.back += dt * 7.5; t.z -= t.back * dt; if randf() < dt * 20.0: race.fx.sparks(n.transform * Vector3(0.8 if randf() < 0.5 else -0.8, t.deck, t.z - 1.5), road.vec(road.T, o.s) * o.v * 0.7, 3, 2.5)
		var tip := clampf((-5.4 - t.z) * 0.28, 0.0, 0.42); t.s = road.lap(o.s + t.z); t.d = o.d; t.v = o.v; t.node.transform = n.transform * Transform3D(Basis(Vector3(1, 0, 0), -tip), Vector3(0, t.deck - tip * 1.2, t.z)); t.node.visible = true
		if t.z < -7.2: t.erase("ride"); var f: Transform3D = t.node.transform; race.others.loosen(t, road.vec(road.T, o.s) * (o.v - t.back) + road.vec(road.R, o.s) * -o.side * luck.randf_range(-1.0, 1.6), f.basis.x * -0.7 + Vector3.UP * luck.randf_range(-0.5, 0.5)); t.shell.p += f.origin - road.at(t.s, t.d) + Vector3.UP * 0.1; race.told.emit("fell", f.origin)
	if o.has("far") and ahead_() < -120.0 or ahead_() > 520.0 and o.has("far"): o.state = "off"
# ---- a pile-up: the first loses a tyre, the others cannot stop
func set_pile() -> void:
	o.cars = []; var i := 0; var H: float = road.half
	for t: Dictionary in race.others.all:
		var g: float = road.gap(race.me.s, t.s); if o.cars.size() >= 5: break
		if t.has("stalled") or t.kind == 7 or g > -70.0 and g < 330.0: continue
		race.others.place(t, 460.0 - i * 9.5); t.s = road.lap(race.me.s + 470.0 - i * 10.5); t.dir = 1.0; t.d = o.side * H * [0.5, 0.5, 0.06, 0.5, 0.06][i]; t.home = t.d; t.to = t.d; t.v = 22.0; t.want = 22.0; t.node.transform = Transform3D(race.others.frame(t), road.at(t.s, t.d)); o.cars.append(t); i += 1
	if o.cars.size() < 3: o.state = "off"
func pile(dt: float) -> void:
	var a: Dictionary = o.cars[0]
	if o.state == "way":
		o.s = a.s; o.d = a.d; if a.gone > 0.0: o.state = "off"; return
		if ahead_() < 205.0 and ahead_() / maxf(8.0, race.me.v - a.v) < 6.0:
			call_out(); var T: Vector3 = road.vec(road.T, a.s); var R: Vector3 = road.vec(road.R, a.s); race.told.emit("blown", road.at(a.s, a.d, 0.4)); for i in 6: race.fx.puff(road.at(a.s, a.d, 0.4), T * 14.0 + Vector3(randf_range(-2, 2), 2, randf_range(-2, 2)), 0.8, 3.0, 0.9, Color(0.75, 0.75, 0.77), 0.6)
			race.others.loosen(a, T * a.v * 0.95 - R * o.side * 1.2 + Vector3.UP * 0.8, Vector3(0, o.side * 2.6, 0) + T * o.side * 1.6); o.next = 0.55; o.i = 1
		elif ahead_() < 40.0: o.far = true
		return
	if o.has("i") and o.i < o.cars.size() and o.t > o.next:
		var t: Dictionary = o.cars[o.i]; o.i += 1; o.next = o.t + luck.randf_range(0.30, 0.55); if t.gone > 0.0 or t.has("stalled"): return
		var T: Vector3 = road.vec(road.T, t.s); var R: Vector3 = road.vec(road.R, t.s); var q := 1.0 if o.i % 2 else -1.0; for i in 5: race.fx.puff(road.at(t.s, t.d, 0.2), T * 6.0 + Vector3.UP, 0.9, 3.4, 1.1, Color(0.7, 0.7, 0.72), 0.5)
		race.others.loosen(t, T * t.v * 0.9 + R * o.side * q * 1.6, Vector3(0, q * luck.randf_range(1.0, 2.4), 0)); race.told.emit("skid", road.at(t.s, t.d, 0.4))
	for t: Dictionary in o.cars:          # what slides rubs itself to a stop on the side it started from: one side of the road stays a way through
		if t.gone > 0.0 and t.shell and t.shell.v.length() > 0.6: var over: float = -o.side * t.d - (road.half - 5.6); if over > 0.0: t.shell.v += road.vec(road.R, t.s) * o.side * minf(over, 2.0) * 11.0 * dt
	if a.gone > 0.0 and o.t > 1.8:
		if not o.has("lit"): o.lit = true; race.fx.boom(a.node.position + Vector3.UP * 0.6, 0.8); race.told.emit("boomed", a.node.position)
		else: race.fx.burn(a.node.position + Vector3.UP * 0.5, dt * 0.6)
	if a.gone <= 0.0: o.state = "off"
	else: o.s = a.s
# ---- poles
func set_poles() -> void:
	o.poles = []; var H: float = road.half; o.d = o.side * (H + 1.7)
	for i in 5: o.poles.append({s = road.lap(o.s + i * 31.0), a = 0.0, w = 0.0, lean = luck.randf_range(-0.22, 0.22), hit = false})
	o.first = null
	for t: Dictionary in race.others.all:
		var g: float = road.gap(race.me.s, t.s); if race.others.big(t.kind) or t.has("stalled") or g > -70.0 and g < 330.0: continue
		race.others.place(t, 380.0); t.s = road.lap(o.s - 74.0); t.dir = 1.0; t.d = o.side * H * 0.5; t.home = t.d; t.to = t.d; t.v = 0.6; t.want = 0.6; t.shadow.visible = true; o.first = t; break
func poles(dt: float) -> void:
	var tall := high(); var H: float = road.half; var tops: Array = []; var g := ahead_(); var t: Variant = o.first
	if o.state == "way" and g / maxf(12.0, race.me.v) < 5.4:
		call_out(); if t != null and t.gone <= 0.0 and absf(road.gap(t.s, o.s)) < 110.0: t.want = 27.0; t.v = 24.0; race.others.loosen(t, road.vec(road.T, t.s) * 25.0 + road.vec(road.R, t.s) * o.side * 2.3 + Vector3.UP * 0.4, Vector3(0, o.side * -0.5, 0)); race.told.emit("skid", road.at(t.s, t.d, 0.4))
	for i in 5:
		var p: Dictionary = o.poles[i]; var n: MeshInstance3D = nodes.poles[i]; n.visible = true
		if o.state == "go" and i < 4:
			if p.w == 0.0 and (i == 0 and o.t > 1.4 or i > 0 and o.poles[i - 1].a > 0.42): p.w = 0.55; race.told.emit("creak", road.at(p.s, o.d, 3.0)); if i == 0: race.fx.dust(road.at(p.s, o.side * (H + 1.0), 0.4), 4, 3.0); race.fx.sparks(road.at(p.s, o.side * (H + 1.5), 0.8), Vector3.UP * 4.0, 14, 5.0); race.told.emit("fell", road.at(p.s, o.d, 1.0))
			if p.w != 0.0 and not p.hit:
				p.w += 1.9 * sin(maxf(p.a, 0.12)) * dt; p.a += p.w * dt
				if p.a > LIES: p.a = LIES; p.hit = true; race.told.emit("log", road.at(p.s, 0.0, 0.3)); race.fx.dust(road.at(p.s, o.side * H * 0.4, 0.2), 6, 5.0); race.fx.sparks(road.at(p.s, o.side * 0.8, 0.4), Vector3.UP * 5.0, 26, 7.0); race.fx.puff(road.at(p.s, o.side * 1.0, 0.8), Vector3.ZERO, 0.8, 4.0, 0.14, Color(4.0, 6.0, 10.0), 1.0, "fire"); var h := hazard(0.7, 1.0, 0.62, "Into a power pole"); var tip: float = o.d - o.side * tall * cos(p.lean); lay(h, p.s, (tip + o.side * H) * 0.5, absf(o.side * H - tip) * 0.5); p.h = h
			elif p.hit and randf() < dt * 1.6: race.fx.sparks(road.at(p.s, o.d - o.side * (tall - 0.8), 0.35), Vector3.UP * 3.0, 8, 4.0)
		var f: Basis = road.frame(p.s); n.transform = Transform3D(f * Basis(Vector3.UP, p.lean) * Basis(Vector3(0, 0, 1), -p.a * o.side), road.at(p.s, o.side * (H + 1.5), maxf(-0.15, 1.1 - 1.1 / maxf(0.1, tan(p.a)) if p.a < 1.55 else 1.1 + 1.1 * (p.a - PI * 0.5))) + road.vec(road.R, p.s) * o.side * 0.2); tops.append(n.transform * Vector3(0, tall - 0.5, 0))
	for i in 4: var w: MeshInstance3D = nodes.wires[i]; var a: Vector3 = tops[i]; var b: Vector3 = tops[i + 1]; w.visible = true; w.transform = Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, a.distance_to(b))), (a + b) * 0.5)
	if g < -125.0 and road.gap(race.me.s, o.poles[4].s) < -60.0: o.state = "off"
# ---- the tanker
func set_tanker() -> void: o.h = hazard(6.2, 1.26, 3.4, "Into a tanker"); o.parts = [hazard(3.6, 1.26, 3.0, "Into a tanker"), hazard(3.6, 1.26, 3.0, "Into a tanker"), hazard(3.6, 1.26, 3.0, "Into a tanker")]; o.fold = 0.0; o.tip = 0.0; o.turn = 0.0; nodes.tank.material_override.set_shader_parameter("tint", Vector4(1, 1, 1, 1))
func tanker(dt: float) -> void:
	var H: float = road.half; var fx: Node3D = race.fx; var T: Vector3 = road.vec(road.T, o.s)
	if o.state == "way":
		roll(dt); if ready_() and bent(o.s, o.s + 45.0) < 0.012: call_out(); race.told.emit("blown", road.at(o.s, o.d, 0.5))
		elif ahead_() < 30.0: o.far = true
	else:
		var t: float = o.t; o.v = move_toward(o.v, 0.0, dt * 5.6); o.s = road.lap(o.s + o.v * dt); o.fold = asin(clampf((2.0 * H - 11.2) / 8.6, 0.15, 0.68)) * smoothstep(0.1, 2.6, t); o.turn = 0.42 * smoothstep(0.3, 2.4, t); o.tip = 1.5 * pow(clampf((t - 1.2) / 1.0, 0.0, 1.0), 2.0); o.d = lerpf(o.side * H * 0.52, o.side * (H - 1.75), smoothstep(0.0, 2.4, t))
		if o.v > 1.0: smoke -= dt; if smoke <= 0.0: smoke = 0.035 if not fx.low else 0.08; var p: Vector3 = nodes.tank.transform * Vector3(randf_range(-1, 1), 0.2, randf_range(-8.5, -5.0)); fx.puff(p, T * o.v * 0.4 + Vector3.UP * 1.2, 1.1, 4.0, 1.4, Color(0.62, 0.62, 0.64), 0.5); if t > 2.0: fx.sparks(p, T * o.v * 0.7 + Vector3.UP * 1.5, 5, 5.0)
		if t > 2.15 and not o.has("down"): o.down = true; race.told.emit("fell", nodes.tank.position); fx.dust(nodes.tank.transform * Vector3(0, 0.5, -5.0), 8, 6.0); fx.sparks(nodes.tank.transform * Vector3(0, 0.5, -5.0), T * o.v, 34, 8.0)
		var mid: Vector3 = nodes.tank.transform * Vector3(0, 1.6, -4.5)
		if t > 5.2 and not o.has("lit"):
			o.lit = true; fx.boom(mid, 2.6); race.told.emit("boomed", mid); nodes.tank.material_override.set_shader_parameter("tint", Vector4(0.10, 0.09, 0.085, 1.0))
			for c: RefCounted in race.racers + race.cops: if c.wrecked <= 0.0 and c.d < 500.0 and absf(road.gap(c.s, o.s)) < 22.0: c.take(0.0, -o.side * 2.4, 0.8, 0.0); c.bodyv.y += 1.2; c.tell_()
		elif o.has("lit"): fx.burn(mid + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), dt * 1.6)
		elif o.has("down") and randf() < dt * 20.0: fx.burn(mid - Vector3.UP, dt * 0.8)
	stand(nodes.tractor, o.s, o.d, o.turn * 0.6 * o.side); lay(o.h, o.s, o.d, 1.26 + absf(sin(o.turn)) * 1.4, o.v)
	# the tank hangs on the hook behind the cab, swings out over the road and falls on its side
	var hook: Vector3 = nodes.tractor.transform * Vector3(0, 0, -1.7); var yaw: float = -o.fold * o.side; var f: Basis = road.frame(o.s) * Basis(Vector3.UP, yaw); var over: float = o.side; var edge := Vector3(over * 1.18, 0, 0); var b := f * Basis(Vector3(0, 0, 1), -over * o.tip); nodes.tank.visible = true; nodes.tank.transform = Transform3D(b, hook + f * edge - b * edge + Vector3.UP * 0.02 * o.tip)
	for i in 3: var z: float = [-1.0, -4.4, -7.8][i]; var c: Vector3 = nodes.tank.transform * Vector3(0, 1.5, z); var rel: Vector3 = c - road.mid(o.s); var ds: float = rel.dot(T); lay(o.parts[i], o.s + ds, rel.dot(road.vec(road.R, o.s)), 1.2 * cos(o.fold) + 1.7 * sin(o.fold) + 0.5 * sin(minf(o.tip, 1.5)), o.v); o.parts[i].long = 3.4 * cos(o.fold) + 2.4 * sin(o.fold)
	if o.has("far") and ahead_() < -120.0: o.state = "off"
# ---- the aeroplane: a straight line down to the road, a run-out along it, and into the rail
func set_plane() -> void:
	var me: RefCounted = race.me; var far: float = me.v * 5.0 + 120.0; o.s1 = road.lap(me.s + far); o.x = -far - 110.0; o.v = 88.0; o.air = true; o.y = 40.0; o.roll_ = 0.0; o.spin = 1.0; o.d = o.side * 0.4; o.s = o.s1; o.n = 0
	for t: Dictionary in race.others.all: var g: float = road.gap(o.s1, t.s); if t.dir > 0.0 and g > -30.0 and g < 270.0: if road.gap(me.s, t.s) > 300.0: race.others.place(t, far + 330.0)
func plane(dt: float) -> void:
	var n: MeshInstance3D = nodes.plane; var H: float = road.half; var fx: Node3D = race.fx; n.visible = true; o.n += 1
	if o.state == "way" and o.t > 0.3: call_out()
	o.x += o.v * dt; var pitch := 0.0
	if o.air:
		var left: float = -o.x; var eta: float = maxf(0.4, (road.gap(race.me.s, o.s1) - 34.0) / maxf(18.0, race.me.v)); o.v = move_toward(o.v, clampf(left / eta, 46.0, 88.0), dt * 24.0); o.y = maxf(0.0, left * 0.062 + 26.0 * pow(clampf(left / 420.0, 0.0, 1.0), 2.0)); pitch = 0.10 * smoothstep(170.0, 20.0, left); o.roll_ = sin(clock * 1.9) * 0.10 * clampf(left / 90.0, 0.0, 1.0)
		var T: Vector3 = road.vec(road.T, o.s1); var p: Vector3 = road.at(o.s1, o.d) - T * left + Vector3.UP * o.y; n.transform = Transform3D(road.frame(o.s1) * Basis(Vector3(1, 0, 0), -pitch) * Basis(Vector3(0, 0, 1), o.roll_), p); o.s = road.lap(o.s1 + o.x)
		if o.x >= 0.0:
			o.air = false; o.y = 0.0; o.h = [hazard(8.4, 0.75, 2.4, "Into an aeroplane"), hazard(2.4, 4.8, 1.5, "Into an aeroplane")]; race.told.emit("fell", p); for q: float in [-1.75, 1.75]: for i in 6: fx.puff(n.transform * Vector3(q, 0.2, 0.2), T * 20.0 + Vector3(randf_range(-2, 2), 2, randf_range(-2, 2)), 0.7, 3.4, 0.9, Color(0.8, 0.8, 0.82), 0.6)
			fx.sparks(p, T * o.v * 0.6, 22, 6.0)
	else:
		o.v = move_toward(o.v, 0.0, dt * (10.0 if o.v > 38.0 else 7.0 if o.v > 9.0 else 5.0)); o.s = road.lap(o.s1 + o.x); var was: float = o.d; o.d = move_toward(o.d, o.side * (H * 0.80), dt * clampf(o.v * 0.10, 0.0, 2.4)); var yaw := clampf((o.d - was) / maxf(dt, 0.001) / maxf(o.v, 4.0), -0.25, 0.25); o.yaw = lerpf(o.get("yaw", 0.0), yaw, 1.0 - exp(-dt * 4.0)); o.roll_ = lerpf(o.roll_, 0.07 * o.side if o.v < 34.0 else 0.0, 1.0 - exp(-dt * 3.0)); stand(n, o.s, o.d, o.yaw); n.transform.basis = n.transform.basis * Basis(Vector3(0, 0, 1), o.roll_)
		lay(o.h[0], o.s, o.d, 0.75, o.v); lay(o.h[1], o.s + 0.2, o.d, 4.85, o.v)
		if absf(o.roll_) > 0.05 and o.v > 2.0 and o.n % 2 == 0: fx.sparks(n.transform * Vector3(-o.side * 4.7, 1.0, 0.1), road.vec(road.T, o.s) * o.v * 0.8, 3, 3.0)
	o.spin = maxf(0.0, o.spin - dt * (0.02 if o.air else 0.10)); nodes.props[0].rotation.z += dt * 38.0 * o.spin; nodes.props[1].rotation.z += dt * 5.0 * clampf(o.v / 60.0, 0.0, 1.0)
	var e: Vector3 = n.transform * Vector3(1.75, 1.35, 1.2); if o.n % (2 if not fx.low else 4) == 0 and (o.v > 1.0 or randf() < 0.5): fx.puff(e, road.vec(road.T, o.s) * o.v * 0.25 + Vector3.UP * 1.2, 0.8, 3.6, 1.7, Color(0.07, 0.07, 0.075), 0.62); if randf() < 0.4: fx.puff(e, road.vec(road.T, o.s) * o.v * 0.8 + Vector3.UP, 0.6, 1.2, 0.3, Color(2.3, 0.9, 0.25), 0.8, "fire")
	if o.has("far") and road.gap(race.me.s, o.s) < -120.0 and not o.air: o.state = "off"
