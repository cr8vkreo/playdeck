extends Node3D
# What moves beside the road by itself: rocks that come down, a sea that breaks over the wall, a crane at work, a train, a burst pipe, a dust devil. Nobody
# sets it off. Sometimes it happens just before you get there, sometimes not. Two lamps blink a good while before; whoever watches the road gets through.
const Shade := preload("shade.gd")
const WHY := {rocks = "Into a rock", swing = "Under a crane", train = "Hit by a train", tram = "Hit by a tram", slide = "Into an avalanche", spill = "Into liquid slag"}
const NEED := {rocks = 3.4, wave = 1.6, swing = 4.2, train = 3.9, tram = 3.7, burst = 2.4, twister = 5.0, slide = 3.6, spill = 3.6}          # how long before you are there it has to begin
var race: Node3D; var road: RefCounted; var spots: Array = []; var mat: ShaderMaterial; var odds := 0.55; var clock := 0.0; var last := -20.0
const Street := preload("street.gd")
# The ladle that hangs beside the road and pours: the kettle on its frame, the stream, and the light it throws.
func kettle(o: Dictionary, H: float) -> void:
	var w: Node3D = race.world; if not w.has_meta("pour"): var m_: ShaderMaterial = w.shade.mat(Shade.STEEL, ", cull_disabled", {ground = Shade.pic("art/ground"), skin = 0.10, pace = 11.0}); w.clocked.append(m_); w.set_meta("pour", m_)
	var hot: ShaderMaterial = w.get_meta("pour"); var iron := Color(0.16, 0.14, 0.13, 0.7); var t := Street.made(); var f: Basis = road.frame(o.s); var R: Vector3 = road.vec(road.R, o.s)
	for q: float in [-1.0, 1.0]: Street.box(t, Vector3(0, 4.3, q * 3.1), Vector3(0.24, 4.6, 0.24), Color(0.62, 0.36, 0.05, 0.6)); Street.box(t, Vector3(0, 7.4, q * 2.45), Vector3(0.2, 0.2, 0.6), iron)
	Street.box(t, Vector3(0, 9.0, 0), Vector3(0.28, 0.28, 3.4), Color(0.62, 0.36, 0.05, 0.6)); var at: Vector3 = road.at(o.s, o.side * (H + 1.0)) + R * o.side * 2.2; at.y = road.at(o.s, o.side * H).y
	show_(t.commit(), mat, Transform3D(f, at)); t = Street.made(); var prof := [[-1.5, 1.05], [-1.3, 1.4], [1.35, 1.75], [1.35, 1.95], [1.6, 1.95]]
	for i in 4: Street.hull(t, Street.ring(prof[i][0], prof[i][1], 14), Street.ring(prof[i + 1][0], prof[i + 1][1], 14), iron if i != 2 else Color(0.30, 0.10, 0.04, 0.6))
	var k := show_(t.commit(), mat, Transform3D(f, at + Vector3.UP * 7.4)); var disc := CylinderMesh.new(); disc.top_radius = 1.6; disc.bottom_radius = 1.6; disc.height = 0.06; disc.radial_segments = 14; var top := show_(disc, hot, Transform3D(Basis(), Vector3(0, 1.62, 0)), k); top.visible = true
	var s_ := SurfaceTool.new(); s_.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10: for j in 8: for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]: var y := (i + q.x) / 10.0; var a := (j + q.y) * TAU / 8.0; var r := lerpf(0.62, 0.34, y); s_.set_normal(Vector3(cos(a), 0, sin(a))); s_.set_uv(Vector2(y * 3.0, (j + q.y) / 8.0)); s_.add_vertex(Vector3(cos(a) * r * 1.35, -y, sin(a) * r + 1.6 * (y - y * y)))
	var run_ := show_(s_.commit(), hot, Transform3D()); run_.visible = false; var gl := QuadMesh.new(); gl.size = Vector2(30, 26); gl.orientation = PlaneMesh.FACE_Y; var gm := ShaderMaterial.new(); gm.shader = Shader.new()
	gm.shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled; uniform float heat = 0.0; void fragment() { float r = length(UV - 0.5) * 2.0; float k = max(0.0, 1.0 - r); ALBEDO = vec3(1.0, 0.30, 0.05) * k * k * heat; }"
	var shine := show_(gl, gm, Transform3D()); shine.visible = false; o.pour = {kettle = k, stream = run_, shine = shine, gm = gm, at = at}
func show_(m: Mesh, q: Material, t: Transform3D, under: Node3D = null) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = q; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.transform = t; (self if under == null else under).add_child(i); return i
# It tips, the stream breaks over the lip, falls and splashes; then the kettle swings back.
func pour(o: Dictionary, t: float, dt: float, H: float) -> void:
	var fx: Node3D = race.fx; var q: Dictionary = o.pour; var f: Basis = road.frame(o.s); var R: Vector3 = road.vec(road.R, o.s); var T: Vector3 = road.vec(road.T, o.s).normalized(); var a := 1.72 * smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(3.3, 4.6, t))
	var axle: Vector3 = q.at + Vector3.UP * 7.4; q.kettle.transform = Transform3D(Basis(T, -o.side * a) * f, axle); var e: Vector3 = -R * o.side; var lip: Vector3 = axle + e * (1.75 * cos(a) + 1.5 * sin(a)) + Vector3.UP * (1.5 * cos(a) - 1.75 * sin(a)); var land: Vector3 = road.at(o.s, o.side * (H - 0.9), 0.05); var n := clampf((t - 0.5) / 0.42, 0.0, 1.0); n *= n; var tail := clampf((t - 3.3) / 0.45, 0.0, 1.0); tail *= tail
	q.stream.visible = t > 0.5 and tail < 1.0; var p0 := lip.lerp(land, tail); var p1 := lip.lerp(land, n); if q.stream.visible: q.stream.transform = Transform3D(Basis(T * 1.0, p0 - p1 + Vector3.UP * 0.02, e), p0)
	q.shine.visible = n > 0.3; q.shine.transform = Transform3D(f, road.at(o.s, o.side * H * 0.75, 0.06)); q.gm.set_shader_parameter("heat", clampf((t - 0.6) * 1.2, 0.0, 1.0) * clampf(1.25 - t * 0.09, 0.45, 1.0) * (0.85 + 0.15 * sin(clock * 17.0)))
	if n >= 1.0 and tail < 0.8:
		if randf() < dt * 45.0: fx.sparks(land + Vector3.UP * 0.2, e * randf_range(-2.0, 7.0) + Vector3.UP * randf_range(3.0, 8.0), 5, 4.0)
		if randf() < dt * 14.0: fx.puff(land, Vector3(randf_range(-1, 1), randf_range(3.0, 6.0), randf_range(-1, 1)), 1.4, 4.5, 1.1, Color(0.42, 0.20, 0.10), 0.36)
func piece(what: String, t: Transform3D, m: ShaderMaterial = null) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = race.world.props[what]; i.material_override = mat if m == null else m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.transform = t; add_child(i); return i
func tinted(what: String, c: Color) -> MeshInstance3D: return piece(what, Transform3D(), race.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.3, tint = Vector4(c.r, c.g, c.b, c.a)}))
func build(r: Node3D) -> void:
	race = r; road = r.road; mat = r.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.3}); var H: float = road.half
	for e: Dictionary in road.info.events:
		var o := {kind = String(e.kind), s = float(e.s), side = float(e.side), state = "quiet", t = 0.0, asked = false, parts = [], hz = [], lamp = r.world.shade.mat(Shade.PROP, "", {bright = 0.0}), foot = Vector3.ZERO, extra = [], sum = 0.0}; var f: Basis = road.frame(o.s)
		for at: float in [-62.0, -7.0]: for q: float in [-1.0, 1.0]:
			var s: float = road.lap(o.s + at); var t := Transform3D(Basis(Vector3.UP, atan2(road.vec(road.T, s).x, road.vec(road.T, s).z)), road.at(s, q * (H + 2.35), -0.1)); piece("signal", t); piece("flash", t, o.lamp)
		match o.kind:
			"swing":
				var out := H + (6.5 if road.id == "coast" else 9.5); o.out = out; o.foot = road.at(o.s, o.side * (H + 2.0), -0.3) + road.vec(road.R, o.s) * o.side * (out - H - 2.0); var b := f * Basis(Vector3.UP, 0.0 if o.side < 0.0 else PI); piece("mast", Transform3D(f, o.foot)); o.parts = [piece("jib", Transform3D(b, o.foot)), piece("girder", Transform3D(f, o.foot)), rope()]; crane(o, 1.45)
			"train", "tram":
				var g: Array = ["loco", "wagon"] if o.kind == "train" else ["tram"]; for n: String in g: o.parts.append(tinted(n, Color("8a4a2e") if n == "wagon" else Color.WHITE))
				for q: float in [-1.0, 1.0]: o.extra.append(piece("gate", Transform3D(f, road.at(o.s - 2.0, q * (H + 1.55), -0.1))))
				for p: Node3D in o.parts: p.visible = false
			"rocks": for i in 3: var n := tinted("rock" if i < 2 else "rock2", {coast = Color("9a8468"), canyon = Color("b0643c"), hollow = Color("747c8a")}.get(road.id, Color.GRAY)); n.visible = false; o.parts.append(n)
			"slide": var n := piece("slide", Transform3D()); n.visible = false; o.parts = [n]
			"spill": o.slag = r.world.shade.mat(Shade.SLAG, ", cull_disabled", {ground = Shade.pic("art/ground")}); var n := piece("spill", Transform3D(), o.slag); n.visible = false; o.parts = [n]; kettle(o, H)
		spots.append(o)
func rope() -> MeshInstance3D: var i := MeshInstance3D.new(); var c := BoxMesh.new(); c.size = Vector3(0.07, 1.0, 0.07); i.mesh = c; i.material_override = race.world.shade.mat(Shade.SHADOW + "", ", cull_disabled", {}); var m := StandardMaterial3D.new(); m.albedo_color = Color("16181c"); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; i.material_override = m; add_child(i); return i
func busy_at(s: float) -> bool: return spots.any(func(o: Dictionary) -> bool: return absf(road.gap(o.s, s)) < 60.0)
func begin(o: Dictionary) -> void: o.state = "warn"; o.t = 0.0; o.sum = 0.0; race.told.emit("signal", road.at(o.s, 0.0, 1.0))
func hazard(o: Dictionary, long: float, d0: float, d1: float, v := 0.0, high := 4.0) -> Dictionary: var h := {s = o.s, long = long, d0 = d0, d1 = d1, high = high, v = v, why = WHY[o.kind], mover = true}; race.hazards.append(h); o.hz.append(h); return h
func clear(o: Dictionary) -> void:
	for h: Dictionary in o.hz: race.hazards.erase(h)
	o.hz.clear()
func step(dt: float) -> void:
	clock += dt; var me: RefCounted = race.first(); var on := fmod(clock * 1.7, 1.0) < 0.5
	for o: Dictionary in spots:
		var g: float = road.gap(me.s, o.s); var eta: float = g / maxf(me.v, 16.0) if g > 0.0 else 99.0; var live: bool = o.state != "quiet"; o.lamp.set_shader_parameter("bright", (5.0 if on else 0.15) if live and o.state != "over" else 0.0)
		match o.state:
			"quiet":
				if g < -40.0 or g > 700.0: o.asked = false
				elif not o.asked and me.d < 500.0 and not me.done and race.go > 0.0 and eta < NEED[o.kind] + 2.8 and eta > NEED[o.kind] + 1.0: o.asked = true; if randf() < odds and not (race.drama and race.drama.holds(o.s)) and not (race.fix and race.fix.near(o.s, 30.0)) and not race.hazards.any(func(h: Dictionary) -> bool: return h.get("law", false) and absf(road.gap(h.s, o.s)) < 150.0) and clock - last > 5.0: last = clock; var z := randi() % 1000000; if race.wire: race.wire.tell("e", {i = spots.find(o), z = z}); o.dice = z; begin(o)
			"warn": o.t += dt; if eta < NEED[o.kind] or g < 0.0 or o.t > 7.0: o.state = "go"; o.t = 0.0; start(o)
			"go": o.t += dt; run(o, dt)
			"over":
				if g < -90.0 or g > 330.0: rest(o)
# The other computer has thrown the dice: the same stone falls here.
func set_off(i: int, z: int) -> void: var o: Dictionary = spots[i]; if o.state == "quiet": last = clock; o.asked = true; o.dice = z; begin(o)
func start(o: Dictionary) -> void:
	if race.wire and o.has("dice"): seed(o.dice)
	var H: float = road.half
	match o.kind:
		"rocks":
			var stop := [o.side * (H - 0.6), o.side * H * 0.42, -o.side * H * 0.10]; o.rock = []; for i in 3: o.rock.append({d = o.side * (H + 9.0 + i * 2.0), y = 9.0 + i * 2.5, v = randf_range(5.6, 7.0) + i * 1.4, vy = 0.0, to = stop[i] + randf_range(-0.4, 0.4), at = randf_range(-5.0, 5.0), r = [1.3, 1.1, 1.0][i], roll = randf() * 6.0, wait = i * 0.28, h = null, slid = 0.0}); o.parts[i].visible = true
			race.told.emit("rumble", road.at(o.s, o.side * H, 3.0))
		"slide", "spill": o.parts[0].visible = true; race.told.emit("rumble", road.at(o.s, o.side * H, 3.0)); race.told.emit("swell", road.at(o.s, o.side * H, 3.0))
		"train", "tram": race.told.emit("horn", [road.at(o.s, 0.0, 2.0), o.kind == "tram"]); for p: Node3D in o.parts: p.visible = true
		"swing": race.told.emit("creak", road.at(o.s, 0.0, 4.0))
		"wave": race.told.emit("swell", road.at(o.s, o.side * H, 1.0))
		"burst": race.told.emit("burst", road.at(o.s, o.side * (H - 2.4), 0.5))
		"twister": o.x = o.side * (H + 16.0); race.told.emit("gust", road.at(o.s, 0.0, 2.0))
func run(o: Dictionary, dt: float) -> void:
	var H: float = road.half; var t: float = o.t; var f: Basis = road.frame(o.s); var fx: Node3D = race.fx; var R: Vector3 = road.vec(road.R, o.s)
	match o.kind:
		"rocks":
			var busy := false
			for i in 3:
				var r: Dictionary = o.rock[i]; var node: Node3D = o.parts[i]; if t < r.wait: busy = true
				elif absf(r.d - r.to) > 0.05 or r.y > 0.02:
					busy = true; var left: float = absf(r.to - r.d); var fast: float = minf(r.v, 0.4 + left * 1.5); r.d = move_toward(r.d, r.to, fast * dt); r.roll += fast * dt / r.r; var floor_y: float = maxf(0.0, (absf(r.d) - H - 1.5) * 0.95) if signf(r.d) == o.side else 0.0; r.vy -= 16.0 * dt; r.y += r.vy * dt
					if r.y <= floor_y:
						r.y = floor_y; if r.vy < -3.0: fx.dust(road.at(o.s + r.at, r.d), 3, 2.5); race.told.emit("rock", road.at(o.s + r.at, r.d))
						r.vy = -r.vy * 0.36 if r.vy < -2.5 else 0.0
					if absf(r.d) < H + 1.5:
						if r.h == null: r.h = hazard(o, r.r * 2.0, 0.0, 0.0); r.h.s = road.lap(o.s + r.at)
						r.h.d0 = r.d - r.r; r.h.d1 = r.d + r.r; r.h.v = signf(r.to - r.d) * fast; r.h.high = r.y + r.r * 1.6
				elif r.h: r.h.v = 0.0
				node.transform = Transform3D(f * Basis(Vector3(0, 0, 1), -r.roll * -o.side * -1.0) * Basis.from_scale(Vector3.ONE * r.r * (0.62 if i < 2 else 0.46)), road.at(o.s + r.at, clampf(r.d, -H - 2.0, H + 2.0), r.y + r.r * 0.75) + R * (r.d - clampf(r.d, -H - 2.0, H + 2.0)))
			if not busy: o.state = "over"
		"spill":          # a slag bank gives way behind the wall: fire first, then the glowing mass crawls over the outer lanes of one side, crusts over and lies there
			pour(o, t, dt, H); o.parts[0].visible = t > 0.85; var u := clampf((t - 0.85) / 1.8, 0.0, 1.0); u = 1.0 - (1.0 - u) * (1.0 - u); var front: float = lerpf(H + 1.0, H * 0.48, u); var wide := H * 0.56 + 4.0; var low_y: float = -0.5 * (1.0 - u)
			o.parts[0].transform = Transform3D(f * Basis(Vector3.UP, 0.0 if o.side < 0.0 else PI) * Basis.from_scale(Vector3(wide / 13.0, lerpf(1.2, 0.30, u), 0.52)), road.at(o.s, o.side * minf(H, front)) + R * o.side * (front + wide * 0.5 - minf(H, front)) + Vector3.UP * low_y); o.slag.set_shader_parameter("heat", clampf(1.28 - t * 0.10, 0.42, 1.1))
			if t < 2.8:
				var a_: Vector3 = road.at(o.s + randf_range(-5.5, 5.5), o.side * minf(front + 0.6, H + 1.5)) + Vector3.UP * 0.5; if randf() < dt * 26.0: fx.sparks(a_, -R * o.side * randf_range(1.0, 6.0) + Vector3.UP * randf_range(1.0, 5.0), 3, 3.0)
				if randf() < dt * 30.0: fx.puff(a_, Vector3(randf_range(-1, 1), randf_range(2.5, 6.0), randf_range(-1, 1)), 1.6, 5.0, randf_range(0.8, 1.5), Color(0.34, 0.17, 0.09), 0.42)
			if t > 0.95: (hazard(o, 10.0, 0.0, 0.0, 0.0, 1.0) if o.hz.is_empty() else null); var h: Dictionary = o.hz[0]; h.soft = true; h.slag = true; h.d0 = minf(o.side * front, o.side * (H + 2.0)); h.d1 = maxf(o.side * front, o.side * (H + 2.0)); h.v = -o.side * 7.0 * (1.0 - u) if u < 1.0 else 0.0
			if t > 7.0: o.state = "over"
		"slide":          # the slope lets go: a white cloud first, then the snow itself pushes over most of one side and stays there
			var u := clampf((t - 0.45) / 1.75, 0.0, 1.0); u = 1.0 - (1.0 - u) * (1.0 - u); var from := H + 26.0; var front: float = lerpf(from, H * 0.08, u); var wide := H + 5.0; var grow := lerpf(0.55, 1.0, u); var low_y: float = maxf(0.0, front + wide * 0.5 - H - 3.0) * 0.45 * (1.0 - u)
			o.parts[0].transform = Transform3D(f * Basis(Vector3.UP, 0.0 if o.side < 0.0 else PI) * Basis.from_scale(Vector3(wide / 13.0, grow * 1.05, 1.0)), road.at(o.s, o.side * minf(H, front)) + R * o.side * (front + wide * 0.5 - minf(H, front)) + Vector3.UP * low_y)
			if t < 2.6: for i in (2 if fx.low else 4): var q := randf_range(-13.0, 13.0); var d: float = front + randf_range(-1.5, 6.0); fx.puff(road.at(o.s + q, o.side * minf(d, H + 1.5)) + R * o.side * maxf(0.0, d - H - 1.5) + Vector3.UP * (0.6 + maxf(0.0, d - H - 1.5) * 0.45), -R * o.side * randf_range(4.0, 12.0) * (1.0 - u * 0.75) + Vector3(randf_range(-1, 1), randf_range(1.0, 4.5), randf_range(-1, 1)), 2.4, 7.0, randf_range(0.8, 1.7), Color(0.90, 0.93, 0.98), 0.60)
			if front < H + 1.5: (hazard(o, 20.0, 0.0, 0.0, 0.0, 1.6) if o.hz.is_empty() else null); var h: Dictionary = o.hz[0]; h.d0 = minf(o.side * front, o.side * (H + 2.0)); h.d1 = maxf(o.side * front, o.side * (H + 2.0)); h.v = -o.side * 9.0 * (1.0 - u) if u < 1.0 else 0.0
			if t > 2.7: o.state = "over"
		"wave":
			var k := t / 2.4; var d0: float = o.side * (H + 1.8); if t < 1.3 and not fx.low or t < 1.3 and randf() < 0.5: for i in 4: fx.puff(road.at(o.s + randf_range(-13, 13), d0, randf_range(0.2, 1.0)), -R * o.side * randf_range(1.5, 7.0) + Vector3(0, randf_range(7, 15) * (1.0 - k * 0.6), 0), 0.9, 3.4, randf_range(0.7, 1.4), Color(0.86, 0.90, 0.94), 0.62)
			for c: RefCounted in race.racers + race.cops: if c.wrecked <= 0.0 and c.d < 500.0 and absf(road.gap(c.s, o.s)) < 14.0 and c.d * o.side > H - 5.0 and t > 0.25 and t < 1.9: c.take(-c.v * 0.10 * dt, -o.side * 7.0 * dt, 0.8, 0.0); c.tell_(); if c == race.me and not o.has("wet"): o.wet = true; race.told.emit("splash", 0)
			if t > 2.4: o.erase("wet"); o.state = "over"
		"swing":
			var a := 1.45; var u := clampf(t / 9.0, 0.0, 1.0); a = lerpf(1.45, 0.10, smoothstep(0.0, 0.36, u)) if u < 0.6 else lerpf(0.10, 1.45, smoothstep(0.62, 1.0, u)); var was: float = o.get("x", 99.0); crane(o, a); if o.hz.is_empty(): hazard(o, 11.0, 0.0, 0.0, 0.0, 2.3)
			var h: Dictionary = o.hz[0]; h.s = road.lap(o.s + o.z); h.d0 = o.x - 0.75; h.d1 = o.x + 0.75; h.v = clampf((o.x - was) / maxf(dt, 0.001), -12.0, 12.0); if u >= 1.0: clear(o); o.state = "over"
		"train", "tram":
			var fast := 21.0; var dir: float = -o.side; var x := -44.0 + fast * t; var len_ := 27.0 if o.kind == "train" else 24.0; var b := Basis(R * dir, Vector3.UP, (R * dir).cross(Vector3.UP)); var y: Vector3 = road.at(o.s, 0.0, 0.02)
			for i in o.parts.size(): var q: float = x - [7.0, 20.6][i] if o.kind == "train" else x - 12.0; o.parts[i].transform = Transform3D(b, y + R * dir * q); o.parts[i].visible = absf(q) < 50.0
			for q: Node3D in o.extra: q.position.y = lerpf(q.position.y, road.at(o.s - 2.0, 0.0).y - (1.5 if t < 5.0 else 0.1), 1.0 - exp(-dt * 6.0))
			var on: bool = x > -H - 2.0 and x - len_ < H + 2.0; if o.hz.is_empty() and x < H: hazard(o, 3.0, 0.0, 0.0, dir * fast, 4.0); o.hz[0].free = race.clock + (H + 2.0 + len_ - x) / fast
			if not o.hz.is_empty(): var h: Dictionary = o.hz[0]; var e0: float = dir * x; var e1: float = dir * (x - len_); h.d0 = clampf(minf(e0, e1), -H - 2.0, H + 2.0); h.d1 = clampf(maxf(e0, e1), -H - 2.0, H + 2.0); if not on and x > 0.0: clear(o)
			if t > 6.0: clear(o); o.state = "over"; for p: Node3D in o.parts: p.visible = false
		"burst":
			var d0: float = o.side * (H - 2.4); if t < 6.0: for i in (1 if fx.low else 2): fx.puff(road.at(o.s + randf_range(-0.5, 0.5), d0 + randf_range(-0.5, 0.5), 0.3), Vector3(randf_range(-1.6, 1.6), randf_range(11, 16), randf_range(-1.6, 1.6)), 0.5, 2.6, randf_range(0.6, 1.1), Color(0.42, 0.50, 0.62), 0.5)
			for c: RefCounted in race.racers + race.cops: if c.wrecked <= 0.0 and t < 6.0 and absf(road.gap(c.s, o.s)) < 3.6 and absf(c.d - d0) < 2.4: c.take(-c.v * 0.5 * dt, signf(c.d - d0 + 0.01) * 22.0 * dt, 0.9, 0.0); c.bodyv.y += 14.0 * dt; c.tell_(); if c == race.me and not o.has("wet"): o.wet = true; race.told.emit("splash", 0)
			if t > 6.5: o.erase("wet"); o.state = "over"
		"twister":
			o.x += -o.side * dt * 3.6; var c0: Vector3 = road.at(o.s + sin(t * 0.7) * 9.0, clampf(o.x, -H - 2.0, H + 2.0)) + R * (o.x - clampf(o.x, -H - 2.0, H + 2.0)); for i in (2 if fx.low else 4): var h := randf() * 13.0; var a := randf() * TAU; var r := 0.7 + h * 0.24; fx.puff(c0 + Vector3(cos(a) * r, h * 0.8, sin(a) * r), Vector3(-sin(a), 0.35, cos(a)) * (6.0 + h * 0.3) - R * o.side * 3.6, 0.8 + h * 0.08, 1.6, randf_range(0.4, 0.8), Color(0.62, 0.40, 0.26), 0.34)
			for c: RefCounted in race.racers + race.cops: if c.wrecked <= 0.0 and c.d < 500.0: var q: float = road.gap(c.s, o.s + sin(t * 0.7) * 9.0); var e: float = o.x - c.d; if absf(q) < 7.0 and absf(e) < 6.0: c.take(0.0, (e * 2.0 + signf(q) * 11.0) * dt, 0.5, 0.0); c.tell_(); c.bodyv += Vector3(randf_range(-1, 1), 1.0, randf_range(-2, 2)) * dt * 9.0; if c == race.me and not o.has("wet"): o.wet = true; race.told.emit("splash", 1)
			if absf(o.x) > H + 17.0 and signf(o.x) != o.side: o.erase("wet"); o.state = "over"
func crane(o: Dictionary, a: float) -> void:          # a = 0: the arm is square over the road
	var f: Basis = road.frame(o.s); var top: Vector3 = o.foot + Vector3(0, 19.8, 0); var reach := 13.0 if road.id == "coast" else 15.5; var side: float = o.side; var arm: Vector3 = (-road.vec(road.R, o.s) * side * cos(a) - road.vec(road.T, o.s) * sin(a)).normalized(); o.parts[0].transform = Transform3D(Basis(-arm, Vector3.UP, (-arm).cross(Vector3.UP)), top); o.x = side * (o.out - reach * cos(a)); o.z = -reach * sin(a)
	var low := lerpf(0.75, 6.0, smoothstep(0.75, 1.35, a)); var p: Vector3 = o.foot + arm * reach; p.y = road.at(road.lap(o.s + o.z), clampf(o.x, -road.half, road.half)).y + low; o.parts[1].transform = Transform3D(f, p); var up: float = top.y + 1.5 - p.y - 1.0; o.parts[2].transform = Transform3D(Basis.from_scale(Vector3(1, up, 1)), p + Vector3(0, 1.0 + up * 0.5, 0))
func rest(o: Dictionary) -> void:
	clear(o); o.state = "quiet"; o.t = 0.0
	if o.kind in ["rocks", "slide", "spill"]: for p: Node3D in o.parts: p.visible = false
	if o.kind == "swing": crane(o, 1.45)
	if o.has("pour"): o.pour.stream.visible = false; o.pour.shine.visible = false; o.pour.kettle.basis = road.frame(o.s)
