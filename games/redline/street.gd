extends Node3D
# What the street puts in your way in an endless run, and what it pays you for. Roadworks behind a slant of cones, a van that has broken down and lost its
# oil, a lorry whose barrels come loose. There is always room to go past. Cones pay when you plough through them, speed cameras pay for how fast you were,
# and near misses and tight gaps build a chain that multiplies all of it. A crash or a hard knock ends the chain.
const Shade := preload("shade.gd")
const LAST := 6.0                    # seconds a chain lives without anything new
const LIMIT := 80.0                  # what the sign says
const OIL := """shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never; float n(vec2 p) { return sin(p.x * 3.1 + sin(p.y * 2.3) * 1.7) * 0.5 + sin(p.y * 4.7 + p.x * 1.9) * 0.5; }
void fragment() { vec2 p = (UV - 0.5) * 2.0; float r = length(p) + n(UV * 3.0) * 0.12 + n(UV * 9.0) * 0.04; float a = 1.0 - smoothstep(0.66, 0.84, r); vec3 film = 0.5 + 0.5 * cos(6.283 * (n(UV * 4.0) * 0.5 + r + vec3(0.0, 0.33, 0.67))); float edge = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0); ALBEDO = vec3(0.008, 0.009, 0.011) + film * 0.035 * smoothstep(0.35, 0.75, r) + vec3(0.10, 0.12, 0.15) * edge; ALPHA = a * 0.88; }"""
const GLOW := """shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float r = length(UV - 0.5) * 2.0; float k = max(0.0, 1.0 - r); ALBEDO = vec3(1.0, 0.42, 0.04) * k * k * 1.3; }"""
var race: Node3D
var road: RefCounted
var things: Array = []               # {kind, m (how far along the run), s, d, ...}
var front := 140.0                   # laid up to here
var shapes := {}
var cones := MultiMesh.new()
var chain := 0
var chain_t := 0.0
var slip := 0.0                      # oil still on the tyres
var load_ := {}                      # the lorry that is losing its barrels
var load_wait := 14.0
var next_eye := 420.0
var clock := 0.0
var last_kind := ""
var lines := 0
var count := {}                      # cones taken of each line
var luck := RandomNumberGenerator.new()
var oil_code := Shader.new()
var glow := ShaderMaterial.new()
var dark := false                    # at night cones, boards and triangles throw the headlights back
func mult() -> int: return mini(5, 1 + chain / 2)
func build(r: Node3D) -> void:
	race = r
	road = r.road
	luck.seed = randi()
	oil_code.code = OIL
	glow.shader = Shader.new()
	glow.shader.code = GLOW
	dark = race.world.look.night > 0.5
	cones.transform_format = MultiMesh.TRANSFORM_3D
	cones.mesh = cone()
	cones.instance_count = 90
	cones.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = cones
	mi.material_override = paint()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-9000, -900, -9000), Vector3(18000, 1800, 18000))
	add_child(mi)
	shapes = {wall = barrier(), eye = eye(), sign = triangle(), warn = warn(), board = board(), digger = digger()}
# ---- shapes
static func hull(t: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array, c: Color) -> void:          # a tube of flat sides between two outlines
	var m := Vector3.ZERO
	for p in a: m += p / a.size() * 0.5
	for p in b: m += p / b.size() * 0.5
	var quad := func (q: Array) -> void:
		var n: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).normalized()
		if n.dot((q[0] as Vector3) - m) < 0.0: n = -n
		for i: int in ([0, 1, 2, 0, 2, 3] if q.size() > 3 else [0, 1, 2]):
			t.set_normal(n)
			t.set_color(c)
			t.add_vertex(q[i])
	for i in a.size(): quad.call([a[i], a[(i + 1) % a.size()], b[(i + 1) % a.size()], b[i]])
	for i in range(1, a.size() - 1):
		quad.call([a[0], a[i], a[i + 1]])
		quad.call([b[0], b[i], b[i + 1]])
static func box(t: SurfaceTool, at: Vector3, half: Vector3, c: Color) -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		a.append(at + Vector3(e.x * half.x, -half.y, e.y * half.z))
		b.append(at + Vector3(e.x * half.x, half.y, e.y * half.z))
	hull(t, a, b, c)
static func ring(y: float, r: float, n: int) -> PackedVector3Array:
	var a := PackedVector3Array()
	for i in n: a.append(Vector3(cos(TAU * i / n) * r, y, sin(TAU * i / n) * r))
	return a
static func made() -> SurfaceTool:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	return t
static func cone() -> ArrayMesh:                        # 75 cm, two white bands, a square black foot
	var t := made()
	box(t, Vector3(0, 0.02, 0), Vector3(0.20, 0.02, 0.20), Color(0.06, 0.06, 0.065))
	var orange := Color(0.92, 0.20, 0.035, 0.5)
	var white := Color(0.86, 0.86, 0.84, 0.45)
	var at := [[0.04, 0.150], [0.24, 0.116], [0.36, 0.096], [0.47, 0.077], [0.57, 0.060], [0.75, 0.030]]
	for i in 5: hull(t, ring(at[i][0], at[i][1], 10), ring(at[i + 1][0], at[i + 1][1], 10), white if i in [1, 3] else orange)
	return t.commit()
static func barrier() -> ArrayMesh:                     # 3.4 m of concrete across the lane, with a striped board on it
	var t := made()
	var grey := Color(0.46, 0.45, 0.43, 0.90)
	var out := [[0.0, 0.31], [0.08, 0.31], [0.33, 0.17], [0.86, 0.09]]
	for i in 3:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			a.append(Vector3(e.x * 1.7, out[i][0], e.y * out[i][1]))
			b.append(Vector3(e.x * 1.7, out[i + 1][0], e.y * out[i + 1][1]))
		hull(t, a, b, grey)
	for x: float in [-1.3, 1.3]: box(t, Vector3(x, 1.02, 0), Vector3(0.03, 0.22, 0.03), Color(0.30, 0.31, 0.33))
	var w := 0.425
	for i in 8:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		var x := -1.7 + i * w
		for q: Array in [[a, -0.02], [b, 0.02]]:
			for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: q[0].append(Vector3(clampf(x + e.x * w + e.y * 0.2 - 0.1, -1.7, 1.7), 0.98 + e.y * 0.30, -0.05 + q[1]))
		hull(t, a, b, Color(0.72, 0.045, 0.035, 0.4) if i % 2 else Color(0.88, 0.88, 0.86, 0.45))
	return t.commit()
static func triangle() -> ArrayMesh:                    # the red triangle a driver sets up behind the car
	var t := made()
	var p := [Vector3(-0.24, 0.05, 0), Vector3(0.24, 0.05, 0), Vector3(0, 0.46, 0)]
	for i in 3:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 3]
		var m := Vector3(0, 0.187, 0)
		var z := Vector3(0, 0, 0.012)
		hull(t, PackedVector3Array([a - z, b - z, b.lerp(m, 0.34) - z, a.lerp(m, 0.34) - z]), PackedVector3Array([a + z, b + z, b.lerp(m, 0.34) + z, a.lerp(m, 0.34) + z]), Color(0.98, 0.10, 0.06, 0.0))
	box(t, Vector3(0, 0.02, 0.05), Vector3(0.22, 0.012, 0.09), Color(0.12, 0.12, 0.13))
	return t.commit()
static func warn() -> ArrayMesh:                        # an orange diamond on two legs: roadworks ahead
	var t := made()
	for x: float in [-0.35, 0.35]: box(t, Vector3(x, 0.75, 0.03), Vector3(0.035, 0.75, 0.035), Color(0.36, 0.37, 0.39))
	for q: Array in [[0.98, 0.0, Color(0.05, 0.05, 0.05, 0.6)], [0.90, 0.02, Color(1.0, 0.34, 0.02, 0.0)]]:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for e: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
			a.append(Vector3(e.x * q[0], 2.0 + e.y * q[0], -0.03 - q[1]))
			b.append(Vector3(e.x * q[0], 2.0 + e.y * q[0], 0.01 - q[1]))
		hull(t, a, b, q[2])
	box(t, Vector3(0, 2.0, -0.07), Vector3(0.08, 0.36, 0.01), Color(0.04, 0.04, 0.04, 0.6))
	box(t, Vector3(0, 1.48, -0.07), Vector3(0.08, 0.08, 0.01), Color(0.04, 0.04, 0.04, 0.6))
	return t.commit()
static func board() -> ArrayMesh:                       # the trailer with the arrow of lamps
	var t := made()
	box(t, Vector3(0, 0.55, 0.3), Vector3(0.75, 0.10, 0.9), Color(0.92, 0.45, 0.03, 0.7))
	for x: float in [-0.85, 0.85]: hull(t, wheel(x - 0.1, 0.34, 0.3), wheel(x + 0.1, 0.34, 0.3), Color(0.05, 0.05, 0.055))
	box(t, Vector3(0, 1.1, 0.1), Vector3(0.06, 0.5, 0.06), Color(0.3, 0.31, 0.33))
	box(t, Vector3(0, 2.25, 0.04), Vector3(1.35, 0.75, 0.05), Color(0.03, 0.03, 0.035, 0.8))
	box(t, Vector3(0, 3.03, 0.04), Vector3(1.40, 0.03, 0.08), Color(0.92, 0.45, 0.03, 0.7))
	return t.commit()
static func wheel(x: float, r: float, z: float) -> PackedVector3Array:
	var a := PackedVector3Array()
	for i in 10: a.append(Vector3(x, r + cos(i * TAU / 10.0) * r, z + sin(i * TAU / 10.0) * r))
	return a
static func digger() -> ArrayMesh:                      # it stands with its arm on a heap of earth
	var t := made()
	var y := Color(0.93, 0.56, 0.04, 0.6)
	var iron := Color(0.09, 0.09, 0.10, 0.8)
	for x: float in [-0.95, 0.95]: box(t, Vector3(x, 0.42, 0), Vector3(0.27, 0.42, 1.65), iron)
	box(t, Vector3(0, 1.35, 0.35), Vector3(1.15, 0.45, 1.35), y)
	box(t, Vector3(-0.6, 2.15, -0.25), Vector3(0.5, 0.75, 0.65), Color(0.10, 0.13, 0.16, 0.2))
	box(t, Vector3(-0.6, 2.94, -0.25), Vector3(0.56, 0.05, 0.72), y)
	for q: Array in [[Vector3(0.35, 1.5, -0.9), Vector3(0.35, 3.7, -2.7), 0.19], [Vector3(0.35, 3.7, -2.7), Vector3(0.35, 1.3, -4.3), 0.14]]:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		var way: Vector3 = (q[1] - q[0]).normalized()
		var n := way.cross(Vector3.RIGHT).normalized()
		for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var o: Vector3 = Vector3.RIGHT * e.x * q[2] + n * e.y * q[2] * 1.6
			a.append(q[0] + o)
			b.append(q[1] + o * 0.75)
		hull(t, a, b, y)
	box(t, Vector3(0.35, 0.95, -4.35), Vector3(0.5, 0.36, 0.34), iron)
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for i in 9:
		var a := i * TAU / 9.0
		low.append(Vector3(cos(a) * (1.45 + 0.15 * sin(i * 2.7)), -0.05, -5.0 + sin(a) * 1.5))
		high.append(Vector3(0.1 + cos(a) * 0.3, 0.95 + 0.1 * sin(i * 1.9), -5.0 + sin(a) * 0.35))
	hull(t, low, high, Color(0.20, 0.13, 0.08, 0.95))
	return t.commit()
static func eye() -> ArrayMesh:                         # a speed camera on its post, looking back down the road
	var t := made()
	hull(t, ring(0.0, 0.07, 8), ring(2.9, 0.06, 8), Color(0.33, 0.35, 0.37))
	box(t, Vector3(0, 0.03, 0), Vector3(0.18, 0.03, 0.18), Color(0.25, 0.26, 0.27))
	box(t, Vector3(0, 3.25, 0.05), Vector3(0.24, 0.36, 0.30), Color(0.58, 0.60, 0.61))
	box(t, Vector3(0, 3.64, 0.0), Vector3(0.28, 0.03, 0.38), Color(0.40, 0.42, 0.44))
	box(t, Vector3(0, 3.42, -0.26), Vector3(0.18, 0.11, 0.02), Color(0.85, 0.87, 0.90))
	box(t, Vector3(0, 3.10, -0.26), Vector3(0.10, 0.10, 0.03), Color(0.02, 0.02, 0.03))
	return t.commit()
# ---- laying things down
func here(m: float) -> float: return road.lap(race.me.s + m - race.me.total)
func quiet(s: float, wide: float) -> bool:               # nothing else of the road is going on there
	for e: Dictionary in race.events.spots: if absf(road.gap(e.s, s)) < 95.0 + wide: return false
	if race.fix and race.fix.near(s, wide): return false
	for l: Dictionary in road.lanes: if road.gap(l.s0, s) > -wide - 25.0 and road.gap(s, l.s1) > -wide - 25.0: return false
	for o: Dictionary in race.law_.posts: if absf(road.gap(o.s, s)) < 45.0 + wide: return false
	return not race.hazards.any(func (h: Dictionary) -> bool: return absf(road.gap(h.s, s)) < 40.0 + wide)
func piece(mesh: Mesh, mat: Material, t: Transform3D, under: Node3D = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.transform = t
	(self if under == null else under).add_child(i)
	return i
var coat: ShaderMaterial
var drum: ShaderMaterial
func paint() -> ShaderMaterial:                          # one for all of them
	if coat == null: coat = race.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.35, bright = 1.1 if dark else 0.0})
	return coat
func bulb(at: Vector3, size: float, under: Node3D = null) -> Array:
	var l := StandardMaterial3D.new()
	l.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var b := SphereMesh.new()
	b.radius = size
	b.height = size * 2.0
	b.radial_segments = 8
	b.rings = 4
	var i := piece(b, l, Transform3D(Basis(), at), under)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (3.4 if dark else 1.2)
	var h := piece(q, glow, Transform3D(), i)
	h.sorting_offset = 9
	return [i, l, h]
func lay() -> void:
	var st: int = race.stage
	var m := front
	if m > next_eye:
		var s := here(m)
		next_eye = m + luck.randf_range(900.0, 1500.0)
		if quiet(s, 0.0) and not road.inside(s) and absf(road.num(road.k, s)) < 0.004: camera(m, 1.0 if luck.randf() < 0.5 else -1.0)
	var can_be: Array = ["line", "works", "line"] + (["works2"] if st >= 4 else [])
	can_be = can_be.filter(func (k: String) -> bool: return k != last_kind)
	var kind: String = can_be[luck.randi() % can_be.size()]
	var long := 330.0 if kind == "works2" else 190.0 if kind == "works" else 75.0
	var site: Vector2 = {works = Vector2(145.0, 40.0), works2 = Vector2(215.0, 110.0)}.get(kind, Vector2(37.5, 37.5))          # its middle and half its length; the signs ahead of it may stand anywhere
	if not quiet(here(m + site.x), site.y):
		front += 45.0
		return
	last_kind = kind
	var h: float = road.half
	var side := 1.0 if luck.randf() < 0.5 else -1.0
	match kind:
		"line":                                          # the edge of the road is closed off
			lines += 1
			for i in 9: put_cone(m + i * 8.0, side * (h - 2.6 + 0.3 * sin(i * 1.3)), lines, 9)
		"works": works(m + 95.0, side * (h - 1.35), 6)          # only ever the outside lane, and told from far off
		"works2": for i in 2: works(m + 95.0 + i * 140.0, side * (1.0 if i == 0 else -1.0) * (h - 1.35), 6)
	front = m + long + luck.randf_range(110.0, 220.0) * maxf(0.42, 1.0 - st * 0.06)
func put_cone(m: float, d: float, line := 0, of := 0) -> void: things.append({kind = "cone", m = m, s = here(m), d = d, y = 0.0, v = 0.0, wide = 0.15, line = line, of = of})
# A slant of cones from the kerb that closes the lane, then concrete.
func works(m: float, d: float, n: int) -> void:
	lines += 1
	var edge: float = signf(d) * (road.half - 0.6)
	for i in n: put_cone(m + i * 7.0, lerpf(edge, d - signf(d) * 1.4, i / float(n - 1)), lines, n)
	var at := m + n * 7.0 + 7.0
	var s := here(at)
	var f: Basis = road.frame(s)
	var mat := paint()
	var o := {kind = "works", m = at, s = s, d = d, nodes = [piece(shapes.wall, mat, Transform3D(f, road.at(s, d, 0.0)))], lamps = [], h = {s = s, long = 1.0, d0 = d - 1.72, d1 = d + 1.72, high = 1.28, v = 0.0, why = "Into the roadworks", mover = true, works = true}}
	for q: float in [-1.5, 1.5]:
		var b := bulb(road.at(s, d, 0.0) + f * Vector3(q, 1.36, -0.05), 0.09)
		o.nodes.append(b[0])
		o.lamps.append(b)
	o.nodes.append(piece(race.world.props.crates, mat, Transform3D(f * Basis.from_scale(Vector3(0.7, 0.55, 0.7)), road.at(s + 2.4, d + 0.3, 0.0))))
	race.hazards.append(o.h)
	things.append(o)
	# the site: signs far ahead, an arrow of lamps at the taper, a digger at work behind the concrete, cones along the open side
	var out := signf(d)
	for q: float in [-85.0, -42.0]:
		var p := here(m + q)
		o.nodes.append(piece(shapes.warn, mat, Transform3D(road.frame(p), road.at(p, out * (road.half - 0.35), 0.0))))
		var b := bulb(road.at(p, out * (road.half - 0.35), 0.0) + road.frame(p) * Vector3(0, 3.12, 0), 0.11)
		o.nodes.append(b[0])
		o.lamps.append(b)
	var bs := here(at - 4.5)
	var bf: Basis = road.frame(bs)
	var bp: Vector3 = road.at(bs, d, 0.0)
	o.nodes.append(piece(shapes.board, mat, Transform3D(bf, bp)))
	var over_: Vector3 = -road.vec(road.R, bs) * out        # the way that is open
	for q: Vector2 in [Vector2(-0.95, 0), Vector2(-0.45, 0), Vector2(0.05, 0), Vector2(0.55, 0.42), Vector2(0.55, -0.42), Vector2(1.0, 0)]:
		var b := bulb(bp + over_ * q.x + bf * Vector3(0, 2.25 + q.y, -0.08), 0.10)
		b[2].scale = Vector3.ONE * 0.45
		o.nodes.append(b[0])
		o.lamps.append(b)
	var ds := here(at + 11.0)
	o.nodes.append(piece(shapes.digger, mat, Transform3D(road.frame(ds), road.at(ds, d + out * 0.2, 0.0))))
	o.h2 = {s = ds, long = 9.0, d0 = d - 1.5, d1 = d + 1.5, high = 2.6, v = 0.0, why = "Into the roadworks", mover = true, works = true}
	race.hazards.append(o.h2)
	for i in 5: put_cone(at + 3.0 + i * 5.0, d - out * 1.95)
# Somebody's van has given up. Warning lights, a triangle behind it, and now and then what ran out of it.
func stall(m: float, d: float) -> void:
	for t: Dictionary in race.others.all:
		var g: float = road.gap(race.me.s, t.s)
		if g > -60.0 and g < 420.0 or t.has("stalled"): continue
		race.others.place(t, m - race.me.total)
		t.s = here(m)
		t.d = d
		t.dir = 1.0
		t.home = d
		t.to = d
		t.v = 0.0
		t.want = 0.0
		t.stalled = true
		t.node.transform = Transform3D(race.others.frame(t), road.at(t.s, t.d))
		var o := {kind = "stall", m = m, s = t.s, d = d, t = t, nodes = [], lamps = []}
		var b: AABB = t.node.mesh.get_aabb()
		for x: float in [b.position.x + 0.10, b.end.x - 0.10]:
			var l := bulb(Vector3(x, 0.95, b.position.z - 0.01), 0.085, t.node)
			o.nodes.append(l[0])
			o.lamps.append(l)
		var back := here(m - 26.0)
		o.nodes.append(piece(shapes.sign, paint(), Transform3D(road.frame(back), road.at(back, d, 0.0))))
		things.append(o)
		if race.stage >= 2 and luck.randf() < 0.5:
			var to: float = clampf(d - signf(d) * luck.randf_range(1.5, 3.4), -road.half + 1.6, road.half - 1.6)
			var s := here(m - 7.0)
			var q := QuadMesh.new()
			q.size = Vector2(4.6, 9.5)
			q.orientation = PlaneMesh.FACE_Y
			var mat := ShaderMaterial.new()
			mat.shader = oil_code
			things.append({kind = "oil", m = m - 7.0, s = s, d = to, long = 3.6, wide = 1.5, nodes = [piece(q, mat, Transform3D(road.frame(s), road.at(s, to, 0.03)))]})
		return
func camera(m: float, side: float) -> void:
	var s := here(m)
	var d: float = side * (race.world.edge_at(s, side) + 0.95)
	things.append({kind = "eye", m = m, s = s, d = d, nodes = [piece(shapes.eye, paint(), Transform3D(road.frame(s), road.at(s, d, 0.0)))]})
func barrel(m: float, d: float, v: float) -> Dictionary:
	if drum == null: drum = race.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.35, bright = 0.9 if dark else 0.0, tint = Vector4(1.0, 0.72, 0.45, 0.6)})
	var o := {kind = "barrel", m = m, s = here(m), d = d, y = 1.4, v = v, vy = 1.0, w = 0.0, roll = 0.0, wide = 0.46, nodes = [piece(race.world.props.barrel, drum, Transform3D())]}
	put(o)
	things.append(o)
	return o
func put(o: Dictionary) -> void:                         # it rolls on its side, so its axle lies across the road
	var f: Basis = road.frame(o.s)
	o.nodes[0].transform = Transform3D(f * Basis(Vector3(1, 0, 0), o.roll) * Basis(Vector3(0, 0, 1), PI * 0.5), road.at(o.s, o.d, o.y + 0.31)) * Transform3D(Basis(), Vector3(0, -0.46, 0))
func gone(o: Dictionary) -> void:
	if o.has("h"): race.hazards.erase(o.h)
	if o.has("h2"): race.hazards.erase(o.h2)
	for n: Variant in o.get("nodes", []): if is_instance_valid(n): n.queue_free()
	things.erase(o)
# ---- points
func link() -> void:
	chain += 1
	chain_t = LAST
func worth(p: float) -> float: return p * mult()
func near(head_on: bool) -> float:
	link()
	var p := worth(300.0 if head_on else 150.0)
	race.score += p
	return p
func broken() -> void:
	if chain >= 2: race.told.emit("chain_lost", mult())
	chain = 0
	chain_t = 0.0
func step(dt: float) -> void:
	clock += dt
	var me: RefCounted = race.me
	while front < me.total + 430.0: lay()
	chain_t -= dt
	if chain_t <= 0.0: chain = 0
	if me.wrecked > 0.0 and chain > 0: broken()
	if slip > 0.0:
		slip -= dt
		me.wet = race.slick * (0.45 if slip > 0.35 else lerpf(1.0, 0.45, maxf(0.0, slip) / 0.35))
	hauling(dt)
	var k := 0
	var on := fmod(clock * 1.5, 1.0) < 0.5
	for o: Dictionary in things.duplicate():
		if o.kind == "stall": o.s = o.t.s
		var g: float = road.gap(me.s, o.s)
		if g < -45.0 or g > 900.0 or o.kind == "stall" and not o.t.has("stalled"):
			gone(o)
			continue
		var side: float = absf(o.d - me.d)
		var before: float = o.get("g", g)
		o.g = g
		match o.kind:
			"cone":
				var t := Transform3D(road.frame(o.s), road.at(o.s, o.d, 0.0)) if not o.has("fly") else o.form as Transform3D
				if not o.has("fly"): hit(o, g, before, dt)
				else:
					fly(o, dt)
					if o.t > 2.4:
						gone(o)
						continue
				if k < cones.instance_count and g < 300.0:
					cones.set_instance_transform(k, t)
					k += 1
			"works", "stall":
				for l: Array in o.lamps:
					if not is_instance_valid(l[2]): continue
					l[1].albedo_color = Color(1.0, 0.55, 0.08) if on else Color(0.20, 0.09, 0.02)
					l[2].visible = on
				if o.kind == "works" and before > 0.0 and g <= 0.0 and me.v > 24.0 and me.wrecked <= 0.0 and me.d < 500.0 and side - 1.72 - 0.95 > 0.0 and side - 1.72 - 0.95 < 1.2: race.told.emit("squeeze", near(false))
			"oil": for c: RefCounted in race.racers + race.cops: if c.wrecked <= 0.0 and c.ghost <= 0.0 and c.v > 8.0 and absf(road.gap(c.s, o.s)) < o.long + 1.5 and absf(o.d - c.d) < o.wide + 0.5 and c.get_meta("oiled", 0.0) < clock:
				c.set_meta("oiled", clock + 2.5)
				if c == me:
					slip = 0.9
					race.told.emit("oil", 0)
				c.take(0.0, (signf(o.d - c.d + 0.01) if absf(c.x) < 0.15 else -signf(c.x)) * minf(1.4, c.v * 0.028), 1.0, 0.0)
				c.tell_()
			"eye": if before > 0.0 and g <= 0.0 and me.wrecked <= 0.0 and me.d < 500.0 and me.v * 3.6 > LIMIT * 1.6:
				link()
				var p := worth(snappedf((me.v * 3.6 - LIMIT) * 3.0, 10.0))
				race.score += p
				race.heat += 0.05
				race.fx.puff(road.at(o.s, o.d, 3.3), Vector3.ZERO, 0.6, 3.0, 0.12, Color(6.0, 7.5, 9.0), 1.0, "fire")
				race.told.emit("caught", [me.v, p])
			"barrel":
				if o.has("fly"):
					fly(o, dt)
					o.nodes[0].transform = o.form
					if o.t > 2.6:
						gone(o)
						continue
				else:
					o.v = move_toward(o.v, 0.0, dt * 4.0)
					o.vy -= 14.0 * dt
					o.y += o.vy * dt
					if o.y < 0.0:
						if o.vy < -2.0: race.told.emit("barrel", road.at(o.s, o.d, 0.4))
						o.y = 0.0
						o.vy = -o.vy * 0.4 if o.vy < -1.5 else 0.0
					o.s = road.lap(o.s + o.v * dt)
					o.d += o.w * dt * minf(1.0, o.v * 0.1)
					if absf(o.d) > road.half - 0.6:
						o.d = clampf(o.d, 0.6 - road.half, road.half - 0.6)
						o.w *= -0.5
					o.roll += o.v * dt / 0.31
					put(o)
					hit(o, g, before, dt)
	cones.visible_instance_count = k
# A cone or a barrel that somebody drives into flies on ahead of the car.
func hit(o: Dictionary, g: float, before: float, dt: float) -> void:
	var cone: bool = o.kind == "cone"
	for c: RefCounted in race.racers + race.cops:
		if c.wrecked > 0.0 or c.ghost > 0.0 or c.d > 500.0 or o.y > 1.2 or absf(o.d - c.d) > o.wide + 0.95: continue
		var q: float = g if c == race.me else road.gap(c.s, o.s)
		if q > 2.35 or q < -2.2 and not (c == race.me and before > 0.0 and q > -10.0): continue
		var ahead: Vector3 = road.along(c.s, c.d)
		o.form = Transform3D(road.frame(o.s), road.at(o.s, o.d, 0.0)) if cone else o.nodes[0].transform
		o.fly = ahead * c.v * randf_range(0.80, 1.12) + road.across(c.s, c.d) * signf(o.d - c.d + 0.01) * randf_range(1.0, 5.0) + Vector3.UP * randf_range(2.0, 5.5)
		o.axis = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized()
		o.t = 0.0
		if cone: c.take(-c.v * 0.004, 0.0, 0.0, 0.0)
		else:
			c.dent(1.9, clampf(o.d - c.d, -0.7, 0.7), Vector2(-1.0, 0.0), minf(c.v * 0.20, 9.0))
			c.take(-c.v * 0.10, signf(c.d - o.d + 0.01) * 0.8, 0.7, 0.0)
			race.fx.sparks(road.at(o.s, o.d, 0.5), ahead * c.v * 0.7, 8, 4.0)
		c.tell_()
		if c == race.me and not cone:
			broken()
			race.told.emit("knocked", o.kind)
		elif c == race.me:
			chain_t = maxf(chain_t, 2.5) if chain > 0 else 0.0
			race.score += worth(25.0)
			count[o.line] = count.get(o.line, 0) + 1
			race.told.emit("cone", count[o.line])
			if count[o.line] == o.of:
				link()
				var p := worth(50.0 * o.of)
				race.score += p
				race.told.emit("all_cones", p)
		return
	if not cone and before > 0.0 and g <= 0.0 and not o.has("seen"):
		o.seen = true
		var room: float = absf(o.d - race.me.d) - o.wide - 0.95
		if room > 0.0 and room < 0.9 and race.me.v > 24.0 and race.me.wrecked <= 0.0 and race.me.d < 500.0: race.told.emit("squeeze", near(false))
func fly(o: Dictionary, dt: float) -> void:
	o.fly.y -= 14.0 * dt
	o.t += dt
	var p: Vector3 = o.form.origin + o.fly * dt
	var s: float = road.lap(o.s + (o.fly as Vector3).dot(road.along(o.s, 0.0)) * dt)
	o.s = s
	var low: float = road.at(s, clampf((p - road.mid(s)).dot(road.vec(road.R, s)), -road.half - 3.0, road.half + 3.0)).y + 0.12
	if p.y < low:
		p.y = low
		o.fly = Vector3(o.fly.x * 0.72, absf(o.fly.y) * 0.38, o.fly.z * 0.72)
	o.form = Transform3D(Basis(o.axis, minf(14.0, (o.fly as Vector3).length() * 0.55) * dt) * (o.form as Transform3D).basis, p)
# A lorry in front of you whose ropes have given way.
func hauling(dt: float) -> void:
	var me: RefCounted = race.me
	if load_.is_empty():
		load_wait -= dt
		if load_wait > 0.0 or race.stage < 2 or me.d > 500.0 or me.wrecked > 0.0: return
		for t: Dictionary in race.others.all:
			var g: float = road.gap(me.s, t.s)
			if race.others.big(t.kind) and t.dir > 0.0 and t.gone <= 0.0 and not t.has("stalled") and t.v > 10.0 and g > 60.0 and g < 170.0 and quiet(t.s, 0.0):
				load_ = {t = t, n = 3 + mini(5, race.stage / 2), next = 0.9}
				race.told.emit("load", road.at(t.s, t.d, 2.0))
				return
		load_wait = 1.0
		return
	var t: Dictionary = load_.t
	load_.next -= dt
	if load_.n <= 0 or t.gone > 0.0 or road.gap(me.s, t.s) < 25.0 or road.gap(me.s, t.s) > 330.0:
		load_ = {}
		load_wait = luck.randf_range(18.0, 36.0)
	elif load_.next <= 0.0:
		load_.next = luck.randf_range(0.6, 1.1)
		load_.n -= 1
		var o := barrel(me.total + road.gap(me.s, t.s) - 5.6, t.d + luck.randf_range(-0.5, 0.5), t.v * 0.55)
		o.w = luck.randf_range(-4.0, 4.0)
func let_go() -> void:
	for o: Dictionary in things.duplicate(): gone(o)
	load_ = {}
	race = null
