extends Node3D
# Sparks, embers, spray, mist and the trail a blade leaves. All in one mesh each.
const MOST := 420
const SOFT := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec4 c; varying float kind;
void vertex() { c = COLOR; kind = INSTANCE_CUSTOM.x; MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p); float a = smoothstep(1.0, 0.0, d);
	if (kind < 0.5) { a = pow(a, 1.6); ALBEDO = c.rgb * (1.0 + 2.5 * smoothstep(0.5, 0.0, d)); }
	else { float n = texture(grain, UV * 0.35 + c.rg * 3.0 + TIME * 0.02).r; a *= smoothstep(0.25, 0.75, n + a * 0.35); ALBEDO = c.rgb; }
	ALPHA = clamp(a * c.a, 0.0, 1.0);
}"""
const RIBBON := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
void fragment() { float e = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y); ALBEDO = COLOR.rgb; ALPHA = COLOR.a * UV.x * UV.x * (0.35 + 0.65 * e) * (0.4 + 0.6 * UV.y); }"""
const RING := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap; uniform vec3 tone = vec3(1.0); uniform float life = 1.0; uniform float fire = 0.0;
void fragment() { float n = texture(grain, vec2(UV.x * 9.0, UV.y * 0.5 - TIME * (0.5 + fire))).r; float u = UV.y; float a = smoothstep(0.0, 0.15, u) * pow(1.0 - u, 1.6) * smoothstep(0.30, 0.75, n + (1.0 - u) * 0.35); ALBEDO = tone * (1.0 + 2.0 * (1.0 - u) * fire); ALPHA = a * life; }"""
const FLAME := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap; uniform vec3 tone = vec3(1.0, 0.5, 0.16); uniform float life = 1.0; uniform float seed = 0.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz) * INV_VIEW_MATRIX[0].xyz, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]); }
void fragment() { vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float n = texture(grain, vec2(UV.x * 0.5 + seed, p.y * 0.35 + 0.5 - TIME * 0.9)).g; p.x += (n - 0.5) * p.y * 1.3; float w = 0.62 * (1.0 - p.y) * smoothstep(-0.05, 0.22, p.y); float a = smoothstep(w, w * 0.25, abs(p.x)) * smoothstep(0.24, 0.55, n + (1.0 - p.y) * 0.42); ALBEDO = mix(tone, vec3(1.0, 0.85, 0.5), a * (1.0 - p.y) * 0.7) * 1.15; ALPHA = a * life; }"""
var mm := MultiMesh.new()
var p: PackedVector3Array = []
var v: PackedVector3Array = []
var c: PackedColorArray = []
var t: PackedFloat32Array = []       # left, all
var all: PackedFloat32Array = []
var z: PackedFloat32Array = []       # size
var grow: PackedFloat32Array = []
var drag: PackedFloat32Array = []
var heavy: PackedFloat32Array = []
var kind: PackedByteArray = []       # 0 light, 1 smoke
var long: PackedByteArray = []       # stretched along its way
var next := 0
var luck := RandomNumberGenerator.new()
var trails := {}                     # fighter -> {mesh, node, pts}
var rings: Array = []
var flames: Array = []
var few := false
var game: Node
var ring_shader: Shader
var flame_shader: Shader
func _ready() -> void:
	luck.seed = 4
	for a: Variant in [p, v]: a.resize(MOST)
	c.resize(MOST)
	for a: Variant in [t, all, z, grow, drag, heavy]: a.resize(MOST)
	kind.resize(MOST)
	long.resize(MOST)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SOFT
	m.set_shader_parameter("grain", game.Figure.noise())
	q.material = m
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MOST
	mm.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 200, 1000))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	ring_shader = Shader.new()
	ring_shader.code = RING
	flame_shader = Shader.new()
	flame_shader.code = FLAME
func one(at: Vector3, vel: Vector3, col: Color, life: float, size: float, more := 0.0, slow := 1.0, g := 0.0, smoke := false, stretch := false) -> void:
	var i := next
	next = (next + 1) % MOST
	p[i] = at
	v[i] = vel
	c[i] = col
	t[i] = life
	all[i] = life
	z[i] = size
	grow[i] = more
	drag[i] = slow
	heavy[i] = g
	kind[i] = 1 if smoke else 0
	long[i] = 1 if stretch else 0
func rnd(k := 1.0) -> Vector3: return Vector3(luck.randf_range(-1, 1), luck.randf_range(-1, 1), luck.randf_range(-1, 1)) * k
func sparks(at: Vector3, n := 16, col := Color(1.0, 0.75, 0.38)) -> void:
	for i in (n / 2 if few else n): one(at, rnd(4.5) + Vector3(0, 1.5, 0), col, luck.randf_range(0.18, 0.45), luck.randf_range(0.035, 0.06), 0.0, 1.5, 12.0, false, true)
	one(at, Vector3.ZERO, Color(col, 0.9), 0.12, 0.7, 2.0)
func cut(at: Vector3, dir: Vector3, wet: bool) -> void:            # what the drowned are full of: brine and dark
	for i in (5 if few else 10): one(at, dir * luck.randf_range(1, 4) + rnd(1.6) + Vector3(0, 1.0, 0), Color(0.035, 0.06, 0.08, 0.9) if wet else Color(0.35, 0.02, 0.02, 0.9), luck.randf_range(0.3, 0.6), luck.randf_range(0.05, 0.12), 0.0, 1.0, 11.0, true)
	for i in 2: one(at + rnd(0.1), dir * 1.2 + rnd(0.4), Color(0.05, 0.08, 0.10, 0.55) if wet else Color(0.28, 0.03, 0.03, 0.5), 0.5, 0.35, 1.2, 3.0, 0.0, true)
	one(at, Vector3.ZERO, Color(1.0, 0.92, 0.75, 0.8), 0.10, 0.55, 3.0)
func dust(at: Vector3, big := 1.0, col := Color(0.32, 0.36, 0.40, 0.30)) -> void:
	for i in int((4 if few else 8) * minf(2.0, big + 0.4)):
		var a := luck.randf() * TAU
		one(at + Vector3(cos(a) * 0.2, 0.1, sin(a) * 0.2), Vector3(cos(a), 0.35, sin(a)) * luck.randf_range(0.6, 1.8) * big, col, luck.randf_range(0.5, 1.0), 0.3 * big + 0.15, 0.9 * big, 2.5, -0.2, true)
func spray(at: Vector3, n := 8, big := 1.0) -> void:
	for i in (n / 2 if few else n): one(at, Vector3(luck.randf_range(-1, 1) * 1.3, luck.randf_range(1.2, 3.0), luck.randf_range(-1, 1) * 1.3) * big, Color(0.6, 0.75, 0.85, 0.5), luck.randf_range(0.3, 0.55), 0.045 * big + 0.02, 0.0, 0.6, 10.0)
func mist(at: Vector3, n := 20) -> void:
	for i in (n / 2 if few else n): one(at + rnd(0.6) + Vector3(0, luck.randf_range(0.2, 2.0), 0), rnd(0.8) + Vector3(0, 0.4, 0), Color(0.55, 0.75, 0.85, 0.30), luck.randf_range(0.6, 1.3), 0.7, 1.0, 1.5, 0.0, true)
func embers(at: Vector3, n := 6, col := Color(1.0, 0.5, 0.15)) -> void:
	for i in n: one(at + rnd(0.15), rnd(0.8) + Vector3(0, 1.0, 0), col, luck.randf_range(0.5, 1.2), luck.randf_range(0.03, 0.06), 0.0, 0.8, -1.0)
func souls(at: Vector3, n := 20) -> void:
	for i in n: one(at + rnd(0.5) + Vector3(0, luck.randf() * 1.2, 0), rnd(0.5) + Vector3(0, 1.4, 0), Color(1.0, 0.80, 0.45), luck.randf_range(0.9, 2.2), luck.randf_range(0.04, 0.09), 0.0, 0.6, -1.4)
func gather(at: Vector3, col: Color) -> void:
	for i in 26:
		var d := rnd(1.0).normalized() * luck.randf_range(1.4, 2.4)
		one(at + d, -d * 1.6, col, 0.6, 0.07, 0.0, 0.0, 0.0, false, true)
func gleam(at: Vector3, col := Color(1.0, 0.95, 0.8)) -> void: one(at, Vector3.ZERO, col, 0.28, 0.9, 1.5)
func torus(at: Vector3, r: float, col: Color, tall: float, life: float, fire: bool) -> Dictionary:
	var n := MeshInstance3D.new()
	var m := ShaderMaterial.new()
	m.shader = ring_shader
	m.set_shader_parameter("grain", game.Figure.noise())
	m.set_shader_parameter("tone", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("fire", 1.0 if fire else 0.0)
	n.mesh = band()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	add_child(n)
	var o := {node = n, mat = m, r = r, tall = tall, life = life, all = life}
	rings.append(o)
	return o
static var _band: ArrayMesh
static func band() -> ArrayMesh:
	if _band: return _band
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var P := PackedVector3Array()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for i in 49:
		var g := i / 48.0 * TAU
		P.append(Vector3(cos(g), 0, sin(g)))
		U.append(Vector2(i / 48.0, 0))
		P.append(Vector3(cos(g) * 0.97, 1, sin(g) * 0.97))
		U.append(Vector2(i / 48.0, 1))
		if i < 48: I.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	a[Mesh.ARRAY_VERTEX] = P
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_INDEX] = I
	_band = ArrayMesh.new()
	_band.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _band
func flame(at: Vector3, size: float, life := -1.0, col := Color(1.0, 0.45, 0.13)) -> Node3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.5, 0)
	n.mesh = q
	var m := ShaderMaterial.new()
	m.shader = flame_shader
	m.set_shader_parameter("grain", game.Figure.noise())
	m.set_shader_parameter("seed", luck.randf())
	m.set_shader_parameter("tone", Vector3(col.r, col.g, col.b))
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3(size * 0.9, size * 1.5, 1)
	add_child(n)
	n.global_position = at
	if life > 0.0: flames.append({node = n, mat = m, life = life, all = life, size = size})
	return n
func trail(f: Node3D, on: bool, col: Color) -> void:
	if not trails.has(f):
		if not on: return
		var n := MeshInstance3D.new()
		n.mesh = ImmediateMesh.new()
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = RIBBON
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 200.0
		add_child(n)
		trails[f] = {node = n, pts = []}
	var r: Dictionary = trails[f]
	if on:
		var b: Array[Vector3] = f.fig.blade("r", 0.45, {sword = 0.98, great = 1.42, spear = 1.42, bell = 1.2, tide = 1.32, ember = 1.7, axe = 0.7, rust = 0.8}.get(f.fig.hands.r[3], 1.0))
		r.pts.append([b[0], b[1], 0.0, col])
func step(dt: float) -> void:
	for i in MOST:
		if t[i] <= 0.0: continue
		t[i] -= dt
		if t[i] <= 0.0:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		v[i] *= maxf(0.0, 1.0 - drag[i] * dt)
		v[i].y -= heavy[i] * dt
		p[i] += v[i] * dt
		var g := t[i] / all[i]
		var s := z[i] + grow[i] * (all[i] - t[i])
		var b: Basis = game.cam.global_transform.basis
		if long[i]:
			var e: Vector3 = v[i] if v[i].length() > 0.01 else Vector3.UP
			var y := e.normalized()
			var x: Vector3 = y.cross(b.z).normalized()
			b = Basis(x * s, y * (s + minf(0.5, e.length() * 0.05)), x.cross(y) * s)
		else: b = b.scaled_local(Vector3(s, s, s))
		mm.set_instance_transform(i, Transform3D(b, p[i]))
		var q := c[i]
		q.a *= minf(1.0, g * 2.0)
		mm.set_instance_color(i, q)
		mm.set_instance_custom_data(i, Color(kind[i], 0, 0, 0))
	for o: Dictionary in rings:
		o.life -= dt
		if o.life <= 0.0:
			o.node.queue_free()
			continue
		o.node.scale = Vector3(maxf(0.05, o.r), o.tall, maxf(0.05, o.r))
		o.mat.set_shader_parameter("life", clampf(o.life / o.all * 1.6, 0.0, 1.0))
	rings = rings.filter(func (o: Dictionary) -> bool: return o.life > 0.0)
	for o: Dictionary in flames:
		o.life -= dt
		if o.life <= 0.0:
			o.node.queue_free()
			continue
		var g := clampf((o.all - o.life) * 7.0, 0.0, 1.0) * clampf(o.life * 4.0, 0.0, 1.0)
		o.node.scale = Vector3(o.size * (0.6 + 0.4 * g), o.size * 1.6 * g + 0.01, 1)
	flames = flames.filter(func (o: Dictionary) -> bool: return o.life > 0.0)
	for f: Variant in trails.keys():
		var r: Dictionary = trails[f]
		for q: Array in r.pts: q[2] += dt
		r.pts = r.pts.filter(func (q: Array) -> bool: return q[2] < 0.16)
		var m: ImmediateMesh = r.node.mesh
		m.clear_surfaces()
		if r.pts.size() < 2: continue
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for q: Array in r.pts:
			var g: float = 1.0 - q[2] / 0.16
			for j in 2:
				m.surface_set_color(q[3])
				m.surface_set_uv(Vector2(g, j))
				m.surface_add_vertex(q[j])
		m.surface_end()
func wipe() -> void:
	for i in MOST:
		t[i] = 0.0
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	for o: Dictionary in rings + flames: o.node.queue_free()
	rings.clear()
	flames.clear()
	for f: Variant in trails: trails[f].node.queue_free()
	trails.clear()
