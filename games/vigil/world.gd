extends Node3D
# What the town looks like: its stones, the sea, the moon, lamps and mist.
const Figure := preload("res://figure.gd")
const NAMES := ["brick", "stone", "cobble", "tile", "wood", "iron", "glow", "cloth", "earth", "dark"]
const MOON := Vector3(0.22, 0.42, -0.88)
var land: RefCounted
var env := Environment.new()
var sky: ShaderMaterial
var moon := DirectionalLight3D.new()
var mats: Array[ShaderMaterial] = []
var chunks: Array[Node3D] = []
var middles: Array[Vector3] = []
var near: Array[OmniLight3D] = []           # a few real lights, moved to the lamps close by
var pools: Array[MeshInstance3D] = []
var water: Array[ShaderMaterial] = []
var rings: Array[Vector4] = [Vector4(), Vector4(), Vector4(), Vector4(), Vector4(), Vector4()]
var ring_next := 0
var fires: Array[Node3D] = []
var light := false                          # lighter graphics
var fog_goal := 1.0
var great: MeshInstance3D
var beam: MeshInstance3D
func plain(on: bool) -> void:
	for m: ShaderMaterial in mats: m.set_shader_parameter("plain", on)
func clear(d: float) -> void:          # nothing thin between the eye and you
	for m: ShaderMaterial in mats: m.set_shader_parameter("clear", d)
func setup(l: RefCounted, lighter := false) -> void:
	land = l
	light = lighter
	var noise := Figure.noise()
	for i in NAMES.size():
		var m := ShaderMaterial.new()
		m.shader = preload("res://glow.gdshader") if i == 6 else preload("res://town.gdshader")
		if i != 6:
			m.set_shader_parameter("kind", i)
			m.set_shader_parameter("grain", noise)
			var file := {8: "stone"}.get(i, NAMES[i]) as String
			if ResourceLoader.exists("res://art/%s.jpg" % file):
				m.set_shader_parameter("skin", load("res://art/%s.jpg" % file))
				m.set_shader_parameter("relief", load("res://art/%s_n.jpg" % file))
			m.set_shader_parameter("wet", [0.6, 0.55, 0.95, 0.85, 0.5, 0.0, 0.0, 0.0, 0.7, 0.0][i])
			m.set_shader_parameter("depth", [1.3, 0.8, 1.6, 1.4, 1.0, 1.0, 1.0, 1.0, 1.2, 1.0][i])
		mats.append(m)
	var at := 0
	for c: Array in land.head.chunks:
		var mesh := ArrayMesh.new()
		for s: Array in c:
			var n := int(s[1])
			var d := Marshalls.base64_to_raw(land.lines[at]).decompress(int(s[3]), FileAccess.COMPRESSION_DEFLATE)
			at += 1
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = d.slice(0, n * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = d.slice(n * 12, n * 24).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV] = d.slice(n * 24, n * 32).to_vector2_array()
			var col := PackedColorArray()
			col.resize(n)
			for i in n: col[i] = Color8(d[n * 32 + i * 4], d[n * 32 + i * 4 + 1], d[n * 32 + i * 4 + 2])
			a[Mesh.ARRAY_COLOR] = col
			a[Mesh.ARRAY_CUSTOM0] = d.slice(n * 36, n * 52).to_float32_array()
			a[Mesh.ARRAY_INDEX] = d.slice(n * 52).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mats[int(s[0])])
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if not light else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		chunks.append(m)
		middles.append(mesh.get_aabb().get_center())
	land.lines.clear()
	sea()
	air()
func sheet(x: float, y: float, z: float, w: float, d: float, cut: int, swell: float, clear: float) -> ShaderMaterial:
	var p := PlaneMesh.new()
	p.size = Vector2(w, d)
	p.subdivide_width = cut
	p.subdivide_depth = cut
	var m := ShaderMaterial.new()
	m.shader = preload("res://water.gdshader")
	m.set_shader_parameter("grain", Figure.noise())
	m.set_shader_parameter("swell", swell)
	m.set_shader_parameter("clear", clear)
	p.material = m
	var i := MeshInstance3D.new()
	i.mesh = p
	i.position = Vector3(x, y, z)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	pools.append(i)
	return m
func sea() -> void:
	sheet(0, -0.3, -170, 1800, 1800, 110, 0.32, 1.0)
	for w: Array in land.head.marks.water: water.append(sheet(w[0], w[1], w[2], w[3], w[4], 0, 0.0, 0.55))
func air() -> void:
	sky = ShaderMaterial.new()
	sky.shader = preload("res://sky.gdshader")
	sky.set_shader_parameter("grain", Figure.noise())
	sky.set_shader_parameter("moon", MOON)
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_128
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5f7fa6")
	env.ambient_light_energy = 1.1
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.25
	env.tonemap_white = 5.0
	env.fog_enabled = true
	env.fog_light_color = Color("2f4a60")
	env.fog_density = 0.011
	env.fog_sky_affect = 0.12
	env.fog_height = 1.5
	env.fog_height_density = 0.05
	env.fog_sun_scatter = 0.25
	env.glow_enabled = not light
	env.glow_intensity = 0.55
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	moon.light_color = Color("a9c8ee")
	moon.light_energy = 0.95
	moon.shadow_enabled = not light
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 48.0
	moon.shadow_blur = 1.4
	moon.shadow_normal_bias = 1.6
	add_child(moon)
	moon.look_at_from_position(Vector3(MOON.x, MOON.y * 1.35, MOON.z) * 10.0, Vector3.ZERO)
	for i in 4:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.62, 0.30)
		o.omni_range = 8.5
		o.light_energy = 0.0
		o.omni_attenuation = 1.3
		o.light_specular = 1.2
		add_child(o)
		near.append(o)
# The nearest lamps get a real light, so that whoever walks past is lit by them.
func step(dt: float, eye: Vector3) -> void:
	var list: Array = land.head.lamps
	var best: Array = []
	for l: Array in list:
		var d := eye.distance_squared_to(Vector3(l[0], l[1], l[2]))
		if d < 900.0: best.append([d, l])
	best.sort_custom(func (a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in near.size():
		var o := near[i]
		if i >= best.size(): o.light_energy = move_toward(o.light_energy, 0.0, dt * 4.0); continue
		var l: Array = best[i][1]
		var p := Vector3(l[0], l[1], l[2])
		if o.position.distance_squared_to(p) > 0.01:
			o.light_energy -= dt * 8.0
			if o.light_energy > 0.0: continue
			o.position = p
			o.light_color = Color(l[4], l[5], l[6])
			o.light_energy = 0.0
		var full := float(l[3]) * 1.5 * (0.93 + 0.07 * sin(Time.get_ticks_msec() * 0.011 + i * 2.0))
		o.light_energy = move_toward(o.light_energy, full, dt * 6.0)
	for i in chunks.size(): chunks[i].visible = eye.distance_to(middles[i]) < (95.0 if light else 230.0)
	for i in 6:
		if rings[i].w > 0.0:
			rings[i].z += dt * 5.0
			rings[i].w = maxf(0.0, rings[i].w - dt * 0.9)
	for m in water: m.set_shader_parameter("ring", rings)
func ripple(p: Vector3, big := 0.6) -> void:
	rings[ring_next] = Vector4(p.x, p.z, 0.1, big)
	ring_next = (ring_next + 1) % 6
