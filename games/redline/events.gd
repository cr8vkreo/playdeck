extends Node3D
# The set pieces: things beside the road that can be brought down on whoever is under them. Also the ramps.
const Shade := preload("shade.gd")
const TOLD := {drop = "CRANE DROP", tanker = "TANKER", tower = "TOPPLE", spire = "ROCKFALL", lift = "LAUNCH RAMP"}
var race: Node3D; var road: RefCounted; var ramps: Array = []; var spots: Array = []; var mat: ShaderMaterial; var rocky: ShaderMaterial
func piece(what: String, m: ShaderMaterial, t: Transform3D) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = race.world.props[what]; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.transform = t; add_child(i); return i
func build(r: Node3D) -> void:
	race = r; road = r.road; var P: Dictionary = r.world.props; mat = r.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.3}); rocky = r.world.shade.mat(Shade.PROP + "", ", cull_disabled", {lift = 0.2, bright = 0.0}); assert(P.has("crane"))
	for q: Array in road.info.ramps: var n := piece("ramp", mat, Transform3D(road.frame(q[0]), road.at(q[0], q[1], 0.02))); ramps.append({s = float(q[0]), d = float(q[1]), up = 1.0, node = n})
	for e: Dictionary in road.info.events:
		var o := {kind = e.kind, s = float(e.s), side = float(e.side), t = -1.0, wait = 0.0, by = null, parts = [], hit = false}; var f: Basis = road.frame(o.s); var H: float = road.half
		match o.kind:
			"drop":
				var turn := Basis(Vector3.UP, PI) if o.side < 0.0 else Basis(); var c := piece("crane", mat, Transform3D(f * (turn if o.side < 0.0 else Basis(Vector3.UP, 0.0)) * Basis.from_scale(Vector3(1, 1, 1)), road.at(o.s, o.side * (H + 6.0), -0.5))); if o.side > 0.0: c.basis = f * Basis(Vector3.UP, PI)
				else: c.basis = f
				o.over = -o.side * 1.0; o.parts = [c, tinted("container", Color("d8421e"))]; place_box(o, 26.0, 0.0)
			"tanker": o.parts = [piece("tanker", mat, Transform3D(f, road.at(o.s, o.side * (H + 4.3), -0.3)))]
			"tower", "spire": o.foot = Vector3(road.at(o.s, o.side * (H + 9.0)).x, 0, road.at(o.s, o.side * (H + 9.0)).z); o.foot.y = minf(road.ground(o.foot.x, o.foot.z), road.at(o.s, 0).y + 1.0) - 0.3; o.parts = [piece("tower", mat, Transform3D(f, o.foot)) if o.kind == "tower" else tinted("spire", Color("b0643c"))]; o.parts[0].transform = Transform3D(f, o.foot)
			"lift": var n := piece("ramp", mat, Transform3D(f, road.at(o.s, 0, -3.0))); n.visible = false; o.ramp = {s = o.s, d = 0.0, up = 0.0, node = n}; o.parts = [n]; ramps.append(o.ramp)
		spots.append(o)
func tinted(what: String, c: Color) -> MultiMeshInstance3D: var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = race.world.props[what]; m.instance_count = 1; m.set_instance_transform(0, Transform3D()); m.set_instance_color(0, c); var i := MultiMeshInstance3D.new(); i.multimesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
func place_box(o: Dictionary, h: float, tilt: float) -> void: o.parts[1].transform = Transform3D(road.frame(o.s) * Basis(Vector3.UP, 0.22 + tilt), road.at(o.s, o.over, h))
func lift(s: float, d: float) -> float:
	var h := 0.0
	for r: Dictionary in ramps: if r.up > 0.0 and absf(d - r.d) < 3.9: var u: float = road.gap(r.s, s); if u >= 0.0 and u <= 14.0: h = maxf(h, 2.7 * pow(u / 14.0, 1.5) * r.up)
	return h
func busy_at(s: float) -> bool: return spots.any(func(o: Dictionary) -> bool: return absf(road.gap(o.s, s)) < 60.0) or ramps.any(func(r: Dictionary) -> bool: return absf(road.gap(r.s, s)) < 110.0)
# What you could set off right now: ahead of you, and somebody near it.
func chance(me: RefCounted) -> Dictionary:
	if not race.street or me == null or me.charge < 1.0 or me.wrecked > 0.0 or me.done: return {}
	for o: Dictionary in spots:
		if o.t >= 0.0 or o.wait > 0.0: continue
		var g: float = road.gap(me.s, o.s); if g < 45.0 or g > 270.0: continue
		if o.kind == "lift": return o
		for c: RefCounted in race.racers + race.cops: if c != me and c.wrecked <= 0.0 and not c.done: var lead: float = road.gap(c.s, o.s); if lead > c.v * 0.35 and lead < c.v * 1.7 or absf(lead) < 12.0: return o
	return {}
func fire(o: Dictionary, by: RefCounted) -> void: o.t = 0.0; o.by = by; o.hit = false; by.charge = maxf(0.0, by.charge - 1.0); race.told.emit("event", [o, by])
func ruin(o: Dictionary, reach: float, d0: float, d1: float, why: String, high := 3.0) -> void:
	for c: RefCounted in race.racers + race.cops: if c != o.by and c.wrecked <= 0.0 and absf(road.gap(c.s, o.s)) < reach and c.d > d0 and c.d < d1 and c.y < road.at(o.s, c.d).y + high: c.wreck(Vector3(0, 9, 0), why, o.by)
func step(dt: float) -> void:
	if race.kind == "race" and race.me != null and not race.me.done and race.clock > 12.0:       # rivals use them too, now and then
		for o: Dictionary in spots: if o.t < 0.0 and o.wait <= 0.0 and o.kind != "lift": var g: float = road.gap(race.me.s, o.s); if g > race.me.v * 1.0 and g < race.me.v * 1.5 and randf() < dt * (0.10 + 0.08 * race.level): for c: RefCounted in race.racers: if c != race.me and c.wrecked <= 0.0 and road.gap(o.s, c.s) > 15.0 and road.gap(o.s, c.s) < 160.0: c.charge = 1.0; fire(o, c); break
	for o: Dictionary in spots:
		o.wait = maxf(0.0, o.wait - dt); if o.t < 0.0: continue
		var was: float = o.t; o.t += dt; var t: float = o.t; var H: float = road.half; var f: Basis = road.frame(o.s); var fx: Node3D = race.fx
		match o.kind:
			"drop":
				var h := maxf(0.05, 26.0 - 32.0 * t * t); place_box(o, h, minf(t, 0.9) * 0.35)
				if h <= 0.06 and not o.hit: o.hit = true; ruin(o, 8.0, o.over - 2.7, o.over + 2.7, "Under a container"); race.hazards.append({s = o.s, long = 12.0, d0 = o.over - 2.0, d1 = o.over + 2.0, high = 2.5, until = race.clock + 13.0, by = o.by, why = "Into a container"}); fx.dust(road.at(o.s, o.over), 14, 6.0); fx.sparks(road.at(o.s, o.over, 0.4), Vector3.UP * 4.0, 26, 12.0); race.told.emit("crash", road.at(o.s, o.over))
			"tanker":
				if t > 0.55 and not o.hit:
					o.hit = true; var p: Vector3 = road.at(o.s, o.side * (H + 3.0), 2.0); fx.boom(p, 2.2); fx.debris(p, Vector3.UP * 16.0, 26, 0); ruin(o, 15.0, -99.0, 99.0, "Caught in the blast", 9.0); race.told.emit("blast", p); for c: RefCounted in race.racers + race.cops: var g: float = absf(road.gap(c.s, o.s)); if g < 34.0 and c.wrecked <= 0.0: c.take(0.0, -o.side * (34.0 - g) * 0.22, randf_range(-0.6, 0.6), 0.0); c.tell_(); c.bodyv.y += 3.0
					race.hazards.append({s = o.s + 2.0, long = 9.0, d0 = o.side * H - 3.6, d1 = o.side * H + 3.6, high = 2.5, until = race.clock + 13.0, by = o.by, why = "Burning wreck"})
				if o.hit: var k := minf((t - 0.55) / 0.7, 1.0); o.parts[0].transform = Transform3D(f * Basis(Vector3.UP, o.side * 1.0 * k) * Basis(Vector3(0, 0, 1), o.side * 1.5 * k), road.at(o.s, o.side * (H + 4.3 - 4.6 * k), 0.8 * k + 5.0 * sin(k * PI))); if t < 9.0: fx.burn(road.at(o.s, o.side * (H - 0.5), 1.5), dt)
			"tower", "spire":
				var fall := minf(1.0, pow(t / 1.35, 2.4)); o.parts[0].transform = Transform3D(f * Basis(Vector3(0, 0, 1), -o.side * fall * 1.50 * -1.0), o.foot + Vector3(0, fall * 0.8, 0)); if t < 1.3 and randf() < dt * 20.0: fx.dust(o.foot, 2, 4.0)
				if fall >= 1.0 and not o.hit:
					o.hit = true; var lo := -H + 5.2 if o.side > 0.0 else -99.0; var hi := H - 5.2 if o.side < 0.0 else 99.0; ruin(o, 6.5, lo, hi, "Under the tower" if o.kind == "tower" else "Under the rocks", 5.0); race.hazards.append({s = o.s, long = 7.0, d0 = maxf(lo, -H - 2.0), d1 = minf(hi, H + 2.0), high = 4.0, until = race.clock + 13.0, by = o.by, why = "Into the wreckage"}); for i in 5: fx.dust(road.at(o.s, o.side * (H - i * 3.2)), 8, 7.0)
					fx.debris(road.at(o.s, 0, 1.0), Vector3.UP * 7.0, 20, 2); race.told.emit("crash", road.at(o.s, 0))
			"lift":
				o.parts[0].visible = true; o.ramp.up = minf(1.0, t / 0.5); o.parts[0].transform = Transform3D(f, road.at(o.s, 0, 0.02 - 2.9 * (1.0 - o.ramp.up)))
				if not o.hit: o.hit = true; race.told.emit("crash", road.at(o.s, 0)); fx.dust(road.at(o.s + 8.0, 0), 10, 5.0)
		if t > 15.0:
			o.t = -1.0; o.wait = 6.0
			match o.kind:
				"drop": place_box(o, 26.0, 0.0)
				"tanker": o.parts[0].transform = Transform3D(f, road.at(o.s, o.side * (H + 4.3), -0.3))
				"tower", "spire": o.parts[0].transform = Transform3D(f, o.foot)
				"lift": o.ramp.up = 0.0; o.parts[0].visible = false
