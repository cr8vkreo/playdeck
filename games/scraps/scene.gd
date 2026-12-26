extends Node3D
# Behind the level: hills cut out of card and felt, clouds of cotton on threads, light.
const Make := preload("make.gd"); const Props := preload("props.gd")
const LOOKS := {
	meadow = {earth = Color("8a5a3c"), grass = Color("6cc04a"), card = Color("d3a06a"), wood = Color("b9824f"), seam = Color("fff1d6"), high = Color("58b7f0"), low = Color("d8f3ff"), fog = Color("bfe6fa"), hills = ["4c9f4f", "78bf62", "a5d79a", "c4e8d6"], sun = Color("fff2d8"), power = 1.0, from = Vector3(-46, -32, 0), sky = Color("a9d6ff"), fill = 0.45, orb = Color("ffd34d"), cloud = Color("ffffff"), extra = "meadow"},
	canyon = {earth = Color("a8553a"), grass = Color("f0a04b"), card = Color("dba873"), wood = Color("9b6a44"), seam = Color("ffe9c4"), high = Color("f58a5c"), low = Color("ffe3ae"), fog = Color("ffcf9c"), hills = ["b7573f", "d67b4e", "eda168", "f8c791"], sun = Color("ffdcae"), power = 1.0, from = Vector3(-34, 38, 0), sky = Color("ffc79c"), fill = 0.42, orb = Color("ff6f4e"), cloud = Color("fff0dc"), extra = "canyon"},
	night = {earth = Color("3a3560"), grass = Color("6f63c9"), card = Color("8d7196"), wood = Color("7a5668"), seam = Color("ffe3a3"), high = Color("141433"), low = Color("4a3d7c"), fog = Color("393166"), hills = ["2c2852", "3a3468", "4b427f", "5b5096"], sun = Color("ffdfae"), power = 0.85, from = Vector3(-50, 25, 0), sky = Color("7d7ad8"), fill = 0.40, orb = Color("fff0b8"), cloud = Color("8378c4"), extra = "night"},
	snow = {earth = Color("6f8db5"), grass = Color("f4f8ff"), card = Color("c9a77f"), wood = Color("9c7b66"), seam = Color("ff8f9f"), high = Color("5d8fd8"), low = Color("eaf4ff"), fog = Color("dcebfb"), hills = ["8fb0d8", "a9c6e6", "c5dbf1", "dfecf9"], sun = Color("fff6ea"), power = 0.8, from = Vector3(-42, -28, 0), sky = Color("bcd8ff"), fill = 0.48, orb = Color("fff7dc"), cloud = Color("ffffff"), extra = "snow"}}
var sun := DirectionalLight3D.new(); var env := WorldEnvironment.new(); var made: Array = []; var look := {}; var drift: Array = []; var clock := 0.0; var sky: MeshInstance3D; var orb: Node3D
func _ready() -> void: add_child(sun); add_child(env); env.environment = Environment.new()
func solid(mesh: Mesh, p: Vector3, on: Node3D = self) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = Make.stuff(); n.position = p; on.add_child(n); return n
# Without shadows the renderer adds the sun in one go with the rest, which comes out darker: made up for here, so both pictures have the same colours.
func lighter(low: bool) -> void:
	sun.shadow_enabled = not low; if look.is_empty(): return
	sun.light_energy = look.power * (2.1 if low else 1.0); env.environment.ambient_light_energy = look.fill * (1.7 if low else 1.0)
func build(theme: String, w: float, h: float, low := false, bare := false) -> void:
	for n: Node in made: n.queue_free()
	made.clear(); drift.clear(); sky = null; orb = null; look = LOOKS[theme]; var luck := RandomNumberGenerator.new(); luck.seed = hash(theme) + int(w); var e := env.environment
	e.background_mode = Environment.BG_COLOR; e.background_color = look.low; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = look.sky.lerp(Color.WHITE, 0.45); e.ambient_light_energy = look.fill; e.fog_enabled = true; e.fog_light_color = look.fog; e.fog_density = 0.0; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 46.0; e.fog_depth_end = 150.0; e.fog_depth_curve = 0.8; e.fog_density = 0.86; e.fog_sky_affect = 0.0; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.tonemap_exposure = 1.0; e.tonemap_white = 5.0
	sun.light_color = look.sun; sun.light_energy = look.power; sun.rotation_degrees = look.from; sun.shadow_enabled = not low; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.directional_shadow_max_distance = 72.0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_opacity = 0.72; sun.shadow_blur = 1.6
	lighter(low)
	if bare: return
	var q := QuadMesh.new(); q.size = Vector2(520, 240); sky = MeshInstance3D.new(); sky.mesh = q; var m := ShaderMaterial.new(); m.shader = preload("sky.gdshader"); m.set_shader_parameter("high", look.high); m.set_shader_parameter("low", look.low); m.set_shader_parameter("noise", Make.noise()); sky.material_override = m; sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sky); made.append(sky)
	# Hills in four depths, each a sheet with a seam along its edge.
	for d in 4:
		var z := [-7.0, -15.0, -27.0, -44.0][d] as float; var line := PackedVector2Array(); var from := -30.0 - d * 14.0; var to := w + 30.0 + d * 14.0; var x := from; var tall: float = [2.2, 4.6, 8.0, 13.0][d]; var a := luck.randf() * 9.0; var jag: bool = theme == "canyon"; var step := 0.7 + d * 0.35
		while x <= to:
			var y: float = tall + sin(x * 0.10 / (1.0 + d * 0.5) + a) * tall * 0.34 + sin(x * 0.27 / (1.0 + d * 0.4) + a * 2.0) * tall * 0.18
			if jag: y = roundf(y / 1.3) * 1.3 + 0.18 * sin(x * 3.0)
			if theme == "night": y = tall * (0.75 + 0.5 * fmod(absf(sin(floorf(x / (4.0 + d * 1.6)) * 12.9 + a) * 43.7), 1.0))
			line.append(Vector2(x, y)); x += step if theme != "night" else 0.35 + d * 0.15
		var edge := line.duplicate(); line.append(Vector2(to, -14)); line.append(Vector2(from, -14)); var b := Make.new(); b.add(strip(edge, -14.0, 0.5), Transform3D.IDENTITY, Color(look.hills[d]).darkened(0.20).lerp(look.low, 0.06 + d * 0.03), 0)
		# The seam runs along a little below the edge.
		var seam := Color(look.hills[d]).lightened(0.35); var gap := 0.0; var width := 0.10 + d * 0.05; var i := 1
		while i < edge.size():
			var p := edge[i - 1]; var r := edge[i]; gap += 1.0
			if absf(r.y - p.y) < step * 1.4 and int(gap) % 2 == 0: var g := (r - p); b.add(seam_bit(g.length() * 0.85, width), Make.at(Vector3((p.x + r.x) * 0.5, (p.y + r.y) * 0.5 - 0.38 - d * 0.14, 0.52), Vector3.ONE, Vector3(0, 0, g.angle())), seam, 0)
			i += 1
		if theme == "night" and d < 3: for k in int(w * 0.5): var px := luck.randf_range(from, to); var j := clampi(int((px - from) / (0.35 + d * 0.15)), 0, edge.size() - 1); var py := edge[j].y - luck.randf_range(0.7, tall * 0.7); b.add(Make.block(Vector3(0.32 + d * 0.1, 0.42 + d * 0.12, 0.05), 0.02, 1), Make.at(Vector3(edge[j].x, py, 0.5)), Color("ffd27a") if luck.randf() < 0.75 else Color("ff9d6b"), 4)
		var n := solid(b.done(), Vector3(0, -2.0, z)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; made.append(n)
		if d < 2: trees(theme, edge, z, d, luck)
	# Clouds hang from above.
	var c := Make.new(); for k in 7: c.add(Make.ball(0.5, 14), Make.at(Vector3(-1.5 + k * 0.5, 0.25 * sin(k * 1.3) + (0.35 if k in [2, 3, 4] else 0.0), 0.1 * cos(k * 2.0)), Vector3.ONE * (0.8 + 0.7 * sin((k + 1) / 8.0 * PI))), look.cloud, 0)
	for x: float in [-0.9, 0.9]: c.add(Make.rod(0.014, 0.014, 40.0, 5), Make.at(Vector3(x, 20.4, 0)), look.cloud.darkened(0.15), 5)
	var cm: ArrayMesh = c.done(); var many := int(w / 11.0) + 6
	for k in many: var z := luck.randf_range(-34.0, -9.0); var n := solid(cm, Vector3(-16.0 + (w + 32.0) * k / many + luck.randf_range(-3, 3), luck.randf_range(h * 0.62, h + 6.0), z)); n.scale = Vector3.ONE * luck.randf_range(0.8, 1.8) * (1.0 - z * 0.02); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; drift.append([n, n.position, luck.randf() * TAU]); made.append(n)
	orb = Node3D.new(); add_child(orb); made.append(orb); var o := Make.new()
	if theme == "night": o.add(Make.cut(Props.shape(10)[0], 0.1), Make.at(Vector3.ZERO, Vector3(16, 16, 6)), look.orb, 4)
	else: Props.button(o, 7.0, look.orb, 1)
	o.add(Make.rod(0.07, 0.07, 80.0, 5), Make.at(Vector3(0, 46.0, 0)), look.cloud, 5); solid(o.done(), Vector3.ZERO, orb).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if theme == "night": bulbs(w, h, luck)
# One stitch of a far seam: two triangles are plenty.
static func seam_bit(long: float, wide: float) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(long, wide); return q
func strip(edge: PackedVector2Array, floor_: float, thick: float) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	for q: Vector2 in edge: v.append(Vector3(q.x, floor_, thick)); v.append(Vector3(q.x, q.y, thick)); n.append(Vector3.BACK); n.append(Vector3.BACK)
	for i in edge.size() - 1: var k := i * 2; ix.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	for i in edge.size() - 1: var p := edge[i]; var q := edge[i + 1]; var d := (q - p).normalized(); var o := Vector3(-d.y, d.x, 0); var f := v.size(); for z: Array in [[p, thick], [q, thick], [p, 0.0], [q, 0.0]]: v.append(Vector3(z[0].x, z[0].y, z[1])); n.append(o)
	for i in edge.size() - 1: var f := edge.size() * 2 + i * 4; ix.append_array(PackedInt32Array([f, f + 2, f + 1, f + 1, f + 2, f + 3]))
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func trees(theme: String, edge: PackedVector2Array, z: float, d: int, luck: RandomNumberGenerator) -> void:
	var b := Make.new()
	match theme:
		"meadow": b.add(Make.rod(0.13, 0.10, 1.4, 10), Make.at(Vector3(0, 0.6, 0)), Color("9c6b45"), 3); b.add(Make.ball(0.9, 18), Make.at(Vector3(0, 1.9, 0), Vector3(1, 1.05, 0.55)), Color("4fae57"), 0); b.add(Make.ball(0.6, 14), Make.at(Vector3(0.55, 1.5, 0.12), Vector3(1, 1, 0.5)), Color("6cc566"), 0); for q: Vector2 in [Vector2(-0.3, 2.2), Vector2(0.2, 1.7), Vector2(0.6, 1.4), Vector2(-0.45, 1.6)]: b.add(Make.ball(0.09, 10), Make.at(Vector3(q.x, q.y, 0.48)), Color("ff6b5e"), 1)
		"canyon": b.add(Make.pill(0.32, 2.4), Make.at(Vector3(0, 1.0, 0)), Color("4f9d78"), 0); for s: int in [-1, 1]: b.add(Make.pill(0.18, 0.9), Make.at(Vector3(s * 0.62, 1.1 + s * 0.2, 0)), Color("4f9d78"), 0); b.add(Make.pill(0.15, 0.6), Make.at(Vector3(s * 0.4, 0.8 + s * 0.2, 0), Vector3.ONE, Vector3(0, 0, PI / 2)), Color("4f9d78"), 0); b.add(Make.ball(0.16, 10), Make.at(Vector3(0.05, 2.25, 0.05)), Color("ff5d8f"), 0)
		"night": b.add(Make.rod(0.06, 0.08, 2.6, 8), Make.at(Vector3(0, 1.1, 0)), Color("6a5a8c"), 3); b.add(Make.rod(0.55, 0.16, 0.5, 16), Make.at(Vector3(0, 2.45, 0)), Color("e0705a"), 0); b.add(Make.ball(0.24, 12), Make.at(Vector3(0, 2.2, 0)), Color("ffe7a6"), 4)
		_: for k in 4: b.add(Make.rod(1.0 - k * 0.22, 0.12, 0.85, 14), Make.at(Vector3(0, 0.8 + k * 0.55, 0), Vector3(1, 1, 0.6)), Color("5c9a8b").lerp(Color.WHITE, k * 0.17), 0); b.add(Make.rod(0.12, 0.12, 0.6, 8), Make.at(Vector3(0, 0.2, 0)), Color("8a6248"), 3)
	var mesh: ArrayMesh = b.done(); var strips := {}; var i := luck.randi_range(2, 6); var each := 30.0 + d * 12.0
	while i < edge.size() - 2:
		var c := floori(edge[i].x / each); if not strips.has(c): strips[c] = []
		strips[c].append(edge[i]); i += luck.randi_range(5, 15)
	for c: int in strips:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = mesh; var where: Array = strips[c]; mm.instance_count = where.size(); for k in where.size(): mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * luck.randf_range(0.7, 1.25) * (1.0 + d * 0.5)), Vector3(where[k].x, where[k].y - 0.35, 0.25))); mm.set_instance_custom_data(k, Color(luck.randf(), 0, 0)); mm.set_instance_color(k, Color.WHITE)
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; var s := Make.stuff(); s.set_shader_parameter("sway", 0.012); n.material_override = s; n.position = Vector3(0, -2.0, z); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); made.append(n)
# A string of lamps through the workshop.
func bulbs(w: float, h: float, luck: RandomNumberGenerator) -> void:
	var b := Make.new(); var x := -12.0; var tones := ["ffd27a", "ff8a6b", "7ce0c3", "8fb4ff", "ff9fd0"]; var i := 0
	while x < w + 12.0:
		var long := 9.0; var top := h - 2.0 + luck.randf_range(-1, 1)
		for k in 9: var t := k / 9.0; var q := Vector3(x + long * t, top - 4.0 * 1.5 * t * (1.0 - t), 0); var r := Vector3(x + long * (t + 1.0 / 9.0), top - 6.0 * (t + 1.0 / 9.0) * (1.0 - t - 1.0 / 9.0), 0); b.add(Make.rod(0.02, 0.02, q.distance_to(r), 5), Make.at((q + r) * 0.5, Vector3.ONE, Vector3(0, 0, atan2(r.y - q.y, r.x - q.x) + PI / 2)), Color("20202b"), 5); b.add(Make.ball(0.14, 10), Make.at(q + Vector3(0, -0.18, 0), Vector3(1, 1.25, 1)), Color(tones[i % 5]), 4); i += 1
		x += long
	var n := solid(b.done(), Vector3(0, 0, -4.5)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; made.append(n)
func step(dt: float, cam: Vector3) -> void:
	clock += dt; if sky: sky.position = Vector3(cam.x, cam.y * 0.6 + 14.0, -95.0)
	if orb: orb.position = Vector3(cam.x * 0.93 + 17.0, cam.y * 0.85 + 16.0, -70.0); orb.rotation.z = sin(clock * 0.3) * 0.05
	for q: Array in drift: q[0].position = q[1] + Vector3(sin(clock * 0.11 + q[2]) * 1.6, sin(clock * 0.5 + q[2]) * 0.18, 0); q[0].rotation.z = sin(clock * 0.4 + q[2]) * 0.03
