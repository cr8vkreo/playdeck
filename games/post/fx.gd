extends Node3D
# What flies about: dust from his boots, sparks, letters, dots that show where the parcel would go, and his round shadow on the floor.
const SHOW := preload("res://shaders/fx.gdshader")
const MOST := 260
const PUFF := 0.0
const DROP := 0.125
const RING := 0.25
const FLASH := 0.375
const FLAME := 0.5
var game: Node
var few := false
var all: Array = []                # {p, v, c, s, t, long, k, add, fall, grow, seed, drag, flat}
var show_: MultiMeshInstance3D
var luck := RandomNumberGenerator.new()
var dots: MultiMeshInstance3D
var spot: MeshInstance3D
var sheets: MultiMeshInstance3D
var flying: Array = []               # letters in the air: {p, v, r, s, t}
func _ready() -> void:
	if DisplayServer.get_name() == "headless": return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = QuadMesh.new()
	m.instance_count = MOST
	m.visible_instance_count = 0
	show_ = MultiMeshInstance3D.new()
	show_.multimesh = m
	show_.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 100, 1000))
	show_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_.layers = 4
	var q := ShaderMaterial.new()
	q.shader = SHOW
	show_.material_override = q
	add_child(show_)
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	ball.radial_segments = 10
	ball.rings = 5
	dots = _many(ball, 26, Color(1.0, 0.93, 0.70))
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.30, 0.20)
	sheets = _many(sheet, 90, Color(1.0, 0.95, 0.82))
	(sheets.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	spot = MeshInstance3D.new()
	var round_ := QuadMesh.new()
	round_.orientation = PlaneMesh.FACE_Y
	round_.size = Vector2(0.95, 0.95)
	spot.mesh = round_
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	sm.albedo_texture = gt
	spot.material_override = sm
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spot)
func _many(mesh: Mesh, n: int, c: Color) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = n
	m.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = m
	i.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 30, 100))
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := StandardMaterial3D.new()
	q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.albedo_color = c
	i.material_override = q
	add_child(i)
	return i
func any() -> Vector3: return Vector3(luck.randfn(), luck.randfn(), luck.randfn()) * 0.6
func put(k: float, p: Vector3, v: Vector3, c: Color, s: float, long: float, o := {}) -> void:
	if show_ == null or all.size() >= MOST - 6: return
	all.append({k = k, p = p, v = v, c = c, s = s, t = 0.0, long = long, add = o.get("add", 0.0), fall = o.get("fall", 0.0), grow = o.get("grow", 0.0), drag = o.get("drag", 0.0), flat = o.get("flat", false), wide = o.get("wide", 1.0), seed = luck.randf()})
func many(n: int) -> int: return maxi(1, n / 2) if few else n
func puff(at: Vector3, n: int, big := 1.0) -> void:
	for i in many(n):
		var a := luck.randf_range(0, TAU)
		put(PUFF, at + Vector3(0, 0.05, 0), Vector3(cos(a), 0.35, sin(a)) * luck.randf_range(0.5, 1.7) * big, Color(0.93, 0.86, 0.74, 0.34), luck.randf_range(0.10, 0.19) * big, luck.randf_range(0.30, 0.55), {grow = 1.6, drag = 4.0})
func ring_(at: Vector3, r: float, c := Color(1.0, 0.92, 0.75, 0.5)) -> void: put(RING, at + Vector3(0, 0.04, 0), Vector3.ZERO, c, 0.25, 0.34, {add = 0.6, grow = r * 4.0, flat = true})
func spark(at: Vector3, c := Color(1.0, 0.86, 0.55, 1.0), n := 10) -> void:
	put(FLASH, at, Vector3.ZERO, c, 0.34, 0.12, {add = 1.0, grow = 1.4})
	for i in many(n): put(DROP, at, any() * 3.4, c, 0.014, luck.randf_range(0.14, 0.34), {add = 1.0, fall = 5.0})
func letters(at: Vector3, way: Vector3, n: int) -> void:
	for i in many(n): flying.append({p = at + any() * 0.15, v = way * luck.randf_range(0.6, 1.3) + any() * 1.5, r = any() * 4.0, a = Vector3(luck.randf() * TAU, luck.randf() * TAU, 0.0), s = luck.randf_range(0.7, 1.1), t = 0.0, k = luck.randf() * TAU})
# Where it would fly: {p, v}, or nothing.
func arc(a: Dictionary, o: Dictionary) -> void:
	if dots == null: return
	var m := dots.multimesh
	if a.is_empty():
		m.visible_instance_count = 0
		return
	var room: Node3D = game.room
	var p: Vector3 = a.p
	var v: Vector3 = a.v
	var all: Array = room.solid(o)
	var n := 0
	var go := fmod(game.room.clock * 1.6, 1.0)
	for i in 26 * 3:
		var dt := 0.022
		v.y -= room.FALL * dt
		p += v * dt
		if v.y < 0.0 and p.y <= float(room.floor_at(p, o.r * 0.7, p.y + 0.25, all)[0]) + 0.02 or not room.free_at(p, o.r * 0.5, o.h * 0.6, all): break
		var hit := false
		for h: Dictionary in room.hooks: if h.load == null and (room.on_path(h.s + room.LINE_SPEED * i * dt) as Vector3).distance_to(p + Vector3(0, room.LONG + o.h, 0)) < 0.3: hit = true
		if hit: break
		if i % 3 == int(go * 3.0):
			m.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - i / 110.0)), p + Vector3(0, o.h * 0.5, 0)))
			n += 1
	m.visible_instance_count = n
func step(dt: float) -> void:
	if show_ == null: return
	var h: Node3D = game.hero
	var f: Array = game.room.floor_at(h.feet, 0.12, h.feet.y + 0.1, game.room.solid(h.load_))
	spot.visible = h.state != "hook" or true
	spot.global_position = Vector3(h.feet.x, float(f[0]) + 0.016, h.feet.z)
	spot.scale = Vector3.ONE * clampf(1.0 - (h.feet.y - float(f[0])) * 0.09, 0.45, 1.0)
	var sm := sheets.multimesh
	var many_ := 0
	for q: Dictionary in flying:
		q.t += dt
		q.v.y -= 3.2 * dt
		q.v *= exp(-1.7 * dt)
		q.v += Vector3(sin(q.t * 3.0 + q.k), 0, cos(q.t * 2.6 + q.k)) * dt * 1.6
		q.p += q.v * dt
		var low: float = 0.02
		if q.p.y < low: q.p.y = low
		else: q.a += q.r * dt * exp(-q.t * 0.4)
		if many_ < 90: sm.set_instance_transform(many_, Transform3D(Basis.from_euler(q.a if q.p.y > low + 0.01 else Vector3(-PI * 0.5, q.a.y, 0)).scaled(Vector3.ONE * q.s * minf(1.0, (9.0 - q.t) * 2.0)), q.p))
		many_ += 1
	sm.visible_instance_count = mini(many_, 90)
	flying = flying.filter(func (q: Dictionary) -> bool: return q.t < 8.9)
	var eye: Camera3D = game.cam
	var m := show_.multimesh
	var n := 0
	var left: Array = []
	for d: Dictionary in all:
		d.t += dt
		if d.t >= d.long: continue
		left.append(d)
		d.v.y -= d.fall * dt
		d.v *= maxf(0.0, 1.0 - d.drag * dt)
		d.p += d.v * dt
		if d.fall > 0.0 and d.p.y < 0.015:
			d.p.y = 0.015
			d.v = Vector3.ZERO
		var g: float = d.t / d.long
		var s: float = maxf(0.01, d.s * (1.0 + d.grow * g))
		var b := eye.global_basis
		if d.flat: b = Basis(Vector3.RIGHT, -PI * 0.5)
		var t := Transform3D(b.scaled(Vector3.ONE * s), d.p)
		if d.k == DROP:                     # long in the way it flies
			var v: Vector3 = d.v
			var l := v.length()
			if l > 0.05:
				var up := v / l
				var side := up.cross((eye.global_position - d.p).normalized())
				if side.length() > 0.01:
					side = side.normalized()
					t = Transform3D(Basis(side * s, up * (s + l * 0.022), side.cross(up)), d.p)
		elif d.k == FLAME:
			var side := b.x
			t = Transform3D(Basis(side * s * 0.8, Vector3.UP * s * 1.5, side.cross(Vector3.UP)), d.p)
		m.set_instance_transform(n, t)
		var c: Color = d.c
		c.a *= 1.0 - g * g
		m.set_instance_color(n, c)
		m.set_instance_custom_data(n, Color(d.k, d.add, d.seed, g))
		n += 1
	all = left
	m.visible_instance_count = n
