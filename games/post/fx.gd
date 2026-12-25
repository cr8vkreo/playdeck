extends Node3D
# What flies about: dust from his soles, sparks, paper, and his round shadow on the floor.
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
var spot: MeshInstance3D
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
func twinkle(at: Vector3) -> void: put(FLASH, at + Vector3(luck.randf_range(-0.8, 0.8), luck.randf_range(-0.7, 0.7), luck.randf_range(-0.8, 0.8)), Vector3(0, 0.3, 0), Color(1.0, 0.86, 0.45, 0.9), luck.randf_range(0.05, 0.13), luck.randf_range(0.4, 0.8), {add = 1.0, grow = 0.6})
func trail(at: Vector3, way: Vector3) -> void:          # his soles on the cable
	for i in many(3): put(DROP, at, -way * luck.randf_range(1.0, 4.0) + any() * 1.4 + Vector3(0, 1.2, 0), Color(1.0, 0.72, 0.30, 1.0), 0.013, luck.randf_range(0.18, 0.42), {add = 1.0, fall = 7.0})
const HUES := [Color(1.0, 0.62, 0.10), Color(0.62, 0.25, 1.0), Color(0.10, 0.80, 0.80), Color(1.0, 0.25, 0.45)]
func party(at: Vector3, k: int) -> void:
	var c: Color = HUES[k % 4]
	ring_(at, 2.4, Color(c, 0.6))
	for i in many(18): put(DROP, at + Vector3(0, 0.6, 0), Vector3(luck.randfn() * 2.2, luck.randf_range(3.0, 6.5), luck.randfn() * 2.2), HUES[(k + i) % 4], 0.03, luck.randf_range(0.7, 1.2), {add = 0.7, fall = 9.0})
func step(dt: float) -> void:
	if show_ == null: return
	var h: Node3D = game.hero
	var f: Array = game.room.floor_at(h.feet, 0.12, h.feet.y + 0.1, game.room.near(h.feet))
	spot.global_position = Vector3(h.feet.x, float(f[0]) + 0.016, h.feet.z)
	spot.scale = Vector3.ONE * clampf(1.0 - (h.feet.y - float(f[0])) * 0.09, 0.45, 1.0)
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
