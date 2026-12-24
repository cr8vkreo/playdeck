extends "works.gd"
# The yard: a covered firing line, a hundred metres of dirt, and next to it a course of plywood rooms.
# -z is down the range. The course has its own plan: u to the right, v ahead, from GATE.
const Target := preload("target.gd")
const Gun := preload("gun.gd")
const Arsenal := preload("arsenal.gd")
const GATE := Vector3(24, 0, 1)
const SPOTS := {line = [Vector3(0, 0, -0.1), 0.0], gate = [Vector3(27.0, 0, 3.4), 0.0], wall = [Vector3(0, 0, 3.6), PI]}
# the figures of the course: u, v, turn (degrees, 0 looks back at the gate), friend, group
const CAST := [[4.7, 10.8, -8, 0, 0], [1.3, 7.2, 10, 0, 0], [11.4, 11.6, 20, 0, 1], [15.2, 9.0, 0, 1, 1], [20.6, 4.2, 65, 0, 1], [17.4, 14.6, 15, 0, 1], [8.6, 1.4, 130, 0, 1], [23.0, 13.2, 40, 0, 2],
	[15.4, 26.4, -10, 0, 3], [22.4, 22.6, 20, 0, 3], [19.2, 27.0, 0, 1, 3], [1.4, 18.0, 90, 0, 4], [8.6, 26.9, 80, 0, 4], [6.4, 21.6, 90, 1, 4], [5.0, 17.0, 110, 0, 4], [7.6, 36.6, 50, 0, 5], [12.6, 29.4, 100, 0, 5], [19.0, 36.4, 80, 0, 5], [16.0, 33.4, 90, 1, 5], [22.6, 29.6, 95, 0, 5]]
# walking into one of these brings the next group up: u0 v0 u1 v1 group
const TRIPS := [[-1.0, 5.6, 6.2, 12.0, 1], [5.6, 0.0, 14.0, 16.0, 1], [13.0, 0.0, 24.0, 16.0, 2], [17.5, 13.6, 24.0, 28.0, 3], [14.0, 22.5, 18.0, 26.8, 4], [0.0, 16.0, 14.2, 28.0, 4], [0.0, 25.4, 5.0, 38.0, 5]]
const END := [21.4, 28.0, 24.0, 38.0]
var env := Environment.new()
var sun := DirectionalLight3D.new()
var targets: Array = []
var cast: Array = []            # the course's
var range_: Array = []          # the range's
var shelf := {}                 # weapon -> where it hangs
var hung := {}
func at_(u: float, v: float, y := 0.0) -> Vector3: return GATE + Vector3(u, y, -v)

func build() -> void:
	luck.seed = 77; light(); ground(); line(); course(); far_away(); finish(); shoot_at()
func light() -> void:
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = preload("shaders/sky.gdshader"); sm.set_shader_parameter("grain", Kit.picture("grain")); var turn := Vector3(deg_to_rad(-43), deg_to_rad(-68), 0); sm.set_shader_parameter("sun_at", Basis.from_euler(turn).z); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("b4bfd0"); env.ambient_light_energy = 0.74; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.04; env.adjustment_enabled = true; env.adjustment_contrast = 1.16; env.adjustment_saturation = 1.22
	env.fog_enabled = true; env.fog_light_color = Color("cfc7b6"); env.fog_density = 0.0016; env.fog_sky_affect = 0.0; env.fog_light_energy = 0.9
	sun.rotation = turn; sun.light_color = Color("fff0d9"); sun.light_energy = 1.95; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 46.0; sun.directional_shadow_split_1 = 0.22; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.shadow_blur = 1.0; add_child(sun)
func berm(from: Vector3, to: Vector3, wide: float, high: float) -> void:
	var q := pile("dirt"); var d := (to - from); var n := int(d.length() / 1.8); var side := Vector3(d.z, 0, -d.x).normalized(); var k0 := q.p.size(); var cols := 9; var noise := FastNoiseLite.new(); noise.seed = 5; noise.frequency = 0.16; var tris := PackedVector3Array()
	for j in n + 1:
		var o := from.lerp(to, j / float(n)); var end := smoothstep(0.0, 0.05, j / float(n)) * smoothstep(0.0, 0.05, 1.0 - j / float(n))
		for c in cols:
			var x := (c / float(cols - 1) - 0.5) * 2.0; var y := (1.0 - pow(absf(x), 1.35)) * high * lerpf(0.35, 1.0, end); var p := o + side * x * wide * 0.5; y *= 1.0 + 0.30 * noise.get_noise_2d(p.x, p.z); p += side * noise.get_noise_2d(p.z * 1.7, p.x) * 0.5; p.y = maxf(y, 0.0) - (0.05 if c == 0 or c == cols - 1 else 0.0)
			q.p.append(p); q.uv.append(Vector2(j * 1.8, (c * wide / cols) * 1.35) / 4.0); var e := (x * 0.5 + 0.5); q.c.append(Color(Color(1.0, 0.98, 0.92) * (0.80 + 0.22 * noise.get_noise_2d(p.x * 3.0, p.z * 3.0)) * (0.74 if c == 0 or c == cols - 1 else 1.0), 0.5 if c == 0 or c == cols - 1 else 1.0)); q.n.append(Vector3.UP); var t := d.normalized(); q.t.append_array([t.x, t.y, t.z, 1.0])
	for j in n: for c in cols - 1:
		var a := k0 + j * cols + c; var b := a + cols
		for t: Array in [[a, b, a + 1], [a + 1, b, b + 1]]:
			var nn := (q.p[t[2]] - q.p[t[0]]).cross(q.p[t[1]] - q.p[t[0]]); if nn.y < 0.0: t = [t[0], t[2], t[1]]
			q.i.append_array(t); for z: int in t: tris.append(q.p[z])
	for j in n + 1: for c in cols:
		var a := k0 + j * cols + c; var l: Vector3 = q.p[a + (1 if c < cols - 1 else 0)] - q.p[a - (1 if c > 0 else 0)]; var m: Vector3 = q.p[a + (cols if j < n else 0)] - q.p[a - (cols if j > 0 else 0)]; var nn := m.cross(l).normalized(); q.n[a] = nn if nn.y > 0 else -nn
	var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(tris); solid("dirt", s, Transform3D.IDENTITY)
func ground() -> void:
	var q := Pile.new(); var w := Color(1, 1, 1, 1); var r := 420.0; q.quad(Vector3(-r, 0, r), Vector3(r, 0, r), Vector3(r, 0, -r), Vector3(-r, 0, -r), Vector3.UP, Vector2(0, 0), Vector2(r / 2.0, 0), Vector2(r / 2.0, -r / 2.0), Vector2(0, -r / 2.0), w, w)
	var m := MeshInstance3D.new(); m.mesh = bake(q); m.material_override = skin_of("dirt", 1.0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); var s := BoxShape3D.new(); s.size = Vector3(400, 2, 400); solid("dirt", s, Transform3D(Basis(), Vector3(0, -1, 0)))
	berm(Vector3(-17.5, 0, -2), Vector3(-17.5, 0, -112), 7.0, 3.6); berm(Vector3(17.5, 0, -2.5), Vector3(17.5, 0, -112), 7.0, 3.4); berm(Vector3(-22, 0, -112), Vector3(23, 0, -112), 11.0, 6.5)
	# a fence nobody sees, so nobody wanders off
	for e: Array in [[Vector3(16, 5, 8.2), Vector3(80, 10, 1)], [Vector3(-15.4, 5, 2), Vector3(1, 10, 14)], [Vector3(49.5, 5, -20), Vector3(1, 10, 60)], [Vector3(-18.6, 5, -56), Vector3(1, 10, 116)], [Vector3(36, 5, -39.5), Vector3(28, 10, 1)], [Vector3(20.6, 5, -58), Vector3(1, 10, 113)]]: var x := BoxShape3D.new(); x.size = e[1]; solid("none", x, Transform3D(Basis(), e[0]))
	bodies.none.collision_layer = LAYER * 2
	tufts()
func tufts() -> void:
	var st := PackedVector3Array(); var nn := PackedVector3Array(); var cc := PackedColorArray()
	for k in 11:
		var a := luck.randf() * TAU; var r := luck.randf() * 0.10; var o := Vector3(cos(a) * r, 0, sin(a) * r); var h := luck.randf_range(0.10, 0.30); var lean := Vector3(cos(a), 0, sin(a)) * luck.randf_range(0.03, 0.15); var w := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * 0.010; var mid := o + lean * 0.35 + Vector3(0, h * 0.6, 0)
		for p: Array in [[o - w, 0.45], [mid - w * 0.7, 0.8], [o + w, 0.45], [o + w, 0.45], [mid - w * 0.7, 0.8], [mid + w * 0.7, 0.8], [mid - w * 0.7, 0.8], [o + lean + Vector3(0, h, 0), 1.1], [mid + w * 0.7, 0.8]]: st.append(p[0]); nn.append(Vector3(0, 1, 0.2).normalized()); cc.append(Color(0.52, 0.47, 0.27) * p[1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = st; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = cc; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = 900
	for i in mm.instance_count:
		var z := -luck.randf_range(3.0, 104.0); var x := (luck.randf_range(10.5, 14.6) if luck.randf() < 0.7 else luck.randf_range(0.0, 10.0)) * (1.0 if luck.randf() < 0.5 else -1.0)
		if i > 700: z = -112.0 + luck.randf_range(3.5, 7.0); x = luck.randf_range(-14, 14)
		if i > 780: x = luck.randf_range(-15, 50); z = luck.randf_range(9, 26)
		var s := luck.randf_range(0.6, 1.7); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3(s, s * luck.randf_range(0.7, 1.2), s)), Vector3(x, 0, z))); mm.set_instance_color(i, Color(1, 1, 1) * luck.randf_range(0.75, 1.15))
	var q := MultiMeshInstance3D.new(); q.multimesh = mm; var k := StandardMaterial3D.new(); k.vertex_color_use_as_albedo = true; k.cull_mode = BaseMaterial3D.CULL_DISABLED; k.roughness = 0.9; k.metallic_specular = 0.2; q.material_override = k; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(q)
func sign_(text: String, at: Vector3, yaw: float, size := 0.36, tone := Color("17181c"), board := Color.TRANSPARENT) -> void:
	var b := Basis(Vector3.UP, yaw)
	if board.a > 0: box("paint", at, Vector3(text.length() * size * 0.52 + 0.22, size * 1.25, 0.03), board, {yaw = yaw, low = false, skirt = false})
	var l := Label3D.new(); l.text = text; l.font = Kit.bold(); l.font_size = 96; l.pixel_size = size / 96.0; l.modulate = tone; l.outline_size = 0; l.shaded = true; l.double_sided = false; l.position = at + b * Vector3(0, 0, 0.018); l.rotation.y = yaw; l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; add_child(l)
func line() -> void:
	var grey := Color(1.06, 1.03, 0.98); var wood := Color(0.86, 0.82, 0.76); var post := Color(0.20, 0.22, 0.24)
	box("concrete", Vector3(9, 0.0, 2.9), Vector3(44, 0.05, 9.0), grey, {solid = false, low = false, skirt = false}); box("concrete", Vector3(9, 1.5, 7.6), Vector3(44.4, 3.0, 0.30), grey * 0.96)
	for x: float in [-13, -6.5, 0, 6.5, 13]: box("paint", Vector3(x, 1.6, 2.5), Vector3(0.14, 3.2, 0.14), post); box("paint", Vector3(x, 0.03, 2.5), Vector3(0.30, 0.04, 0.30), post * 1.4, {solid = false}); box("paint", Vector3(x, 3.16, 4.9), Vector3(0.10, 0.16, 5.6), post, {solid = false})
	box("paint", Vector3(0, 3.14, 2.5), Vector3(26.4, 0.18, 0.12), post); box("ribs", Vector3(0, 3.33, 4.8), Vector3(27.4, 0.05, 6.2), Color(0.62, 0.64, 0.66), {pitch = -0.045, turn = true}); for z: float in [3.6, 5.2, 6.8]: box("ply", Vector3(0, 3.24, z), Vector3(26.6, 0.09, 0.06), wood * 0.8, {solid = false, turn = true})
	for x: float in [-9.8, -4.2, 4.2, 9.8]:
		if absf(x) < 5: bags(Vector2(x - 1.9, -1.35), Vector2(x + 1.9, -1.35), 6)
		else:
			box("ply", Vector3(x, 0.93, -1.3), Vector3(3.6, 0.05, 0.75), wood, {turn = true}); for i: float in [-1.0, 1.0]: for j: float in [-1.0, 1.0]: box("ply", Vector3(x + i * 1.65, 0.45, -1.3 + j * 0.28), Vector3(0.09, 0.90, 0.09), wood * 0.8, {solid = false})
			box("ply", Vector3(x, 0.25, -1.3), Vector3(3.3, 0.04, 0.5), wood * 0.75, {turn = true, solid = false, low = false})
	# ammunition on the tables
	for q: Array in [[-10.9, 0.0], [-10.55, 0.4], [9.2, 0.1], [10.8, -0.3]]: box("paint", Vector3(q[0], 1.045, -1.3), Vector3(0.28, 0.18, 0.15), Color(0.23, 0.26, 0.17), {yaw = q[1], low = false, solid = false}); box("paint", Vector3(q[0], 1.145, -1.3), Vector3(0.29, 0.025, 0.16), Color(0.19, 0.22, 0.14), {yaw = q[1], low = false, solid = false})
	for i in 5: sign_(str(i + 1), Vector3(-11.4 + i * 5.7, 2.98, 2.43), PI, 0.30, Color("17181c"), Color("e8b41c")); sign_(str(i + 1), Vector3(-11.4 + i * 5.7, 2.98, 2.57), 0.0, 0.30, Color("17181c"), Color("e8b41c"))
	# the wall of weapons
	for x: float in [-2.6, 2.6]: var o := OmniLight3D.new(); o.position = Vector3(x, 2.7, 5.7); o.omni_range = 4.2; o.light_energy = 1.5; o.light_color = Color("ffe3b8"); o.omni_attenuation = 1.0; add_child(o); box("paint", Vector3(x, 2.98, 5.7), Vector3(1.3, 0.05, 0.14), Color(1.6, 1.5, 1.3), {solid = false, low = false})
	box("ply", Vector3(0, 1.62, 7.40), Vector3(8.4, 1.9, 0.06), Color(0.95, 0.92, 0.86), {low = false}); box("paint", Vector3(0, 2.62, 7.38), Vector3(8.6, 0.10, 0.12), post, {solid = false}); box("paint", Vector3(0, 0.62, 7.30), Vector3(8.6, 0.10, 0.30), post, {solid = false}); box("paint", Vector3(0, 0.31, 7.32), Vector3(8.4, 0.62, 0.24), post * 1.3)
	var spots := {rifle = Vector3(-2.75, 2.02, 7.30), smg = Vector3(0.10, 2.02, 7.30), sniper = Vector3(2.75, 2.02, 7.30), shotgun = Vector3(-1.75, 1.22, 7.30), pistol = Vector3(1.75, 1.26, 7.30)}
	for id: String in spots:
		var g := Gun.new(); add_child(g); g.build(id); g.rotation = Vector3(0, PI / 2, 0); g.position = spots[id]; shelf[id] = spots[id] + Vector3(0, 0, -0.05); hung[id] = g; sign_(Arsenal.ALL[id].name, spots[id] + Vector3(0, -0.36 if id != "pistol" else -0.30, 0.05), PI, 0.10, Color("f4efe2"))
		for x: float in [-0.12, 0.12]: box("paint", spots[id] + Vector3(x, -0.02, 0.05), Vector3(0.015, 0.015, 0.09), Color(0.6, 0.6, 0.6), {solid = false, low = false})
	container(Vector3(-13.4, 0, 0.9), PI / 2, Color(0.30, 0.45, 0.46)); container(Vector3(17.6, 0, 1.4), 0.12, Color(0.58, 0.27, 0.18), 6.06); container(Vector3(17.2, 2.6, 1.6), 0.05, Color(0.70, 0.55, 0.24), 6.06)
	for p: Array in [[-11.6, 5.9, 0], [-10.9, 6.4, 0], [-11.3, 5.2, 1], [12.0, 6.2, 1], [14.2, 4.4, 0], [21.6, 2.8, 2]]: barrel(Vector3(p[0], 0, p[1]), [Color(0.24, 0.30, 0.20), Color(0.62, 0.22, 0.12), Color(0.70, 0.55, 0.16)][p[2]])
	crate(Vector3(-8.9, 0, 6.5), Vector3(1.1, 0.8, 0.9), 0.1); crate(Vector3(-9.0, 0.81, 6.5), Vector3(0.7, 0.5, 0.6), -0.2); crate(Vector3(8.4, 0, 6.4), Vector3(1.2, 0.9, 1.0), -0.12); for i in 4: tire(Vector3(10.4, 0.2 * i, 6.5)); shade(Vector2(10.4, 6.5), Vector2(0.22, 0.22), 0.3, 0.4); var ts := CylinderShape3D.new(); ts.radius = 0.33; ts.height = 0.8; solid("bag", ts, Transform3D(Basis(), Vector3(10.4, 0.4, 6.5)))
	for q: Array in [[10, "10"], [25, "25"], [50, "50"], [75, "75"], [100, "100"]]: for x: float in [-13.1, 13.1]: box("ply", Vector3(x, 0.75, -q[0]), Vector3(0.10, 1.5, 0.10), wood); sign_(q[1], Vector3(x, 1.55, -q[0] + 0.07), 0.0, 0.62, Color("17181c"), Color("f1ece0"))
	for q: Array in [[-3.5, -16.5, 0.06], [6.2, -23.4, -0.1], [-7.4, -31.0, 0.15], [2.6, -45.0, 0.0], [-4.0, -63.0, 0.05]]: barrier(Vector3(q[0], 0, q[1]), q[2])
	crate(Vector3(8.6, 0, -38.0), Vector3(1.6, 1.2, 1.2), 0.3); crate(Vector3(-9.6, 0, -47.0), Vector3(1.4, 1.1, 1.1), -0.4); for q: Array in [[9.8, -52.0], [10.3, -52.7], [-2.6, -81.0], [4.4, -66.0]]: barrel(Vector3(q[0], 0, q[1]), Color(0.62, 0.22, 0.12) if q[0] > 0 else Color(0.24, 0.30, 0.20))
	bags(Vector2(-1.5, -52.6), Vector2(3.4, -52.6), 3); bags(Vector2(3.4, -76.0), Vector2(7.0, -76.0), 3); container(Vector3(-9.6, 0, -84.0), 0.3, Color(0.30, 0.45, 0.46))
	bodies.steel.collision_layer = LAYER
func wall(u0: float, v0: float, u1: float, v1: float, h := 2.6, y := 0.0) -> void:
	var a := at_(u0, v0); var b := at_(u1, v1); var d := b - a; var yaw := -atan2(d.z, d.x); var t := luck.randf_range(0.90, 1.04); box("ply", (a + b) * 0.5 + Vector3(0, y + h * 0.5, 0), Vector3(d.length() + 0.10, h, 0.10), Color(1, 0.97, 0.92) * t, {yaw = yaw, fit = true, low = y < 0.05})
	if y + h > 2.4: box("ply", (a + b) * 0.5 + Vector3(0, y + h + 0.03, 0), Vector3(d.length() + 0.14, 0.06, 0.16), Color(0.80, 0.74, 0.66), {yaw = yaw, solid = false, turn = true, low = false})
func post(u: float, v: float, tone := Color(0.93, 0.70, 0.10), h := 2.6) -> void: box("paint", at_(u, v, h * 0.5), Vector3(0.18, h, 0.18), tone, {solid = false})
func course() -> void:
	# round the outside
	wall(0, 0, 0, 16); wall(0, 16, 0, 38); wall(24, 0, 24, 16); wall(24, 16, 24, 28); wall(24, 28, 24, 38); wall(0, 38, 12, 38); wall(12, 38, 24, 38); wall(6, 0, 15, 0); wall(15, 0, 24, 0); post(0, 0); post(6, 0); box("paint", at_(3, 0, 2.68), Vector3(6.3, 0.30, 0.16), Color(0.93, 0.70, 0.10), {solid = false}); sign_("THE COURSE", at_(3, -0.10, 2.60), 0.0, 0.24)
	# the alley, and the way out of it on the right
	wall(6, 0, 6, 6.6); wall(6, 8.6, 6, 16); wall(6, 6.6, 6, 8.6, 0.5, 2.1); wall(0, 12, 6, 12); post(6, 6.6, Color(0.80, 0.74, 0.66), 2.1); post(6, 8.6, Color(0.80, 0.74, 0.66), 2.1); crate(at_(4.6, 9.7), Vector3(1.0, 0.9, 0.8), 0.1); barrel(at_(1.4, 6.3), Color(0.24, 0.30, 0.20)); barrel(at_(0.8, 6.6), Color(0.62, 0.22, 0.12)); bags(Vector2(at_(0.2, 3.6).x, at_(0, 3.6).z), Vector2(at_(2.3, 3.6).x, at_(0, 3.6).z), 4)
	# the open yard with things to go round
	container(at_(12.4, 6.0), PI / 2, Color(0.30, 0.45, 0.46)); barrier(at_(9.4, 10.6), 0.2); barrier(at_(17.4, 11.6), -0.1); crate(at_(18.6, 6.4), Vector3(1.4, 1.1, 1.2), 0.25); crate(at_(18.4, 6.3, 1.11), Vector3(0.8, 0.6, 0.7), 0.5); barrel(at_(20.0, 5.2), Color(0.70, 0.55, 0.16)); barrel(at_(22.6, 11.6), Color(0.24, 0.30, 0.20)); for i in 3: tire(at_(8.2, 2.6, 0.2 * i)); shade(Vector2(at_(8.2, 2.6).x, at_(8.2, 2.6).z), Vector2(0.22, 0.22), 0.2, 0.4)
	wall(6, 16, 19, 16); wall(20.8, 16, 24, 16); wall(19, 16, 20.8, 16, 0.5, 2.1); post(19, 16, Color(0.80, 0.74, 0.66), 2.1); post(20.8, 16, Color(0.80, 0.74, 0.66), 2.1)
	# the two rooms
	wall(14, 16, 14, 23.6); wall(14, 25.4, 14, 28); wall(14, 23.6, 14, 25.4, 0.5, 2.1); post(14, 23.6, Color(0.80, 0.74, 0.66), 2.1); post(14, 25.4, Color(0.80, 0.74, 0.66), 2.1); wall(18.0, 20.4, 24, 20.4, 1.05); crate(at_(22.6, 25.0), Vector3(1.2, 1.0, 1.0), 0.2); bags(Vector2(at_(16.4, 24.4).x, at_(0, 24.4).z), Vector2(at_(18.4, 24.4).x, at_(0, 24.4).z), 5)
	wall(0, 16, 6, 16); wall(0, 28, 1.8, 28); wall(3.6, 28, 14, 28); wall(14, 28, 24, 28); wall(1.8, 28, 3.6, 28, 0.5, 2.1); post(1.8, 28, Color(0.80, 0.74, 0.66), 2.1); post(3.6, 28, Color(0.80, 0.74, 0.66), 2.1); wall(9.0, 16, 9.0, 21.4); wall(4.0, 24.2, 7.8, 24.2, 1.05); barrel(at_(1.4, 22.4), Color(0.62, 0.22, 0.12)); crate(at_(10.6, 25.0), Vector3(1.1, 0.9, 1.1), 0.0)
	# the long run home: a wall to go over and a bar to go under
	wall(9.6, 28, 9.6, 34.0, 1.0); wall(9.6, 34.0, 9.6, 38, 2.6); barrier(at_(5.6, 34.6), PI / 2 + 0.2); wall(14.6, 32.0, 14.6, 38, 2.6); wall(14.6, 28, 14.6, 32.0, 1.35, 1.25); box("paint", at_(14.6, 30.0, 1.27), Vector3(0.16, 0.10, 4.0), Color(0.93, 0.70, 0.10), {solid = false, low = false}); crate(at_(18.6, 32.0), Vector3(1.2, 1.0, 1.0), 0.3); barrel(at_(19.6, 35.2), Color(0.70, 0.55, 0.16))
	for v: float in [29.0, 31.0, 33.0, 35.0, 37.0]: box("paint", at_(21.4, v, 0.018), Vector3(0.35, 0.03, 1.0), Color(0.95, 0.94, 0.90), {solid = false, low = false, skirt = false})
	sign_("FINISH", at_(23.92, 33.0, 2.0), -PI / 2, 0.5, Color("17181c"), Color("e8b41c")); box("concrete", at_(12, 19, 0.005), Vector3(24, 0.03, 38), Color(0.92, 0.88, 0.82), {solid = false, low = false, skirt = false})
	container(at_(27.4, 9.0), PI / 2, Color(0.58, 0.27, 0.18), 12.2); container(at_(27.4, 24.0), PI / 2, Color(0.70, 0.55, 0.24), 12.2); container(at_(27.4, 10.0, 2.6), PI / 2, Color(0.30, 0.45, 0.46), 12.2); container(at_(6.0, 40.6), 0.0, Color(0.30, 0.45, 0.46), 12.2); container(at_(19.0, 40.6), 0.0, Color(0.58, 0.27, 0.18), 12.2); container(at_(18.0, 40.6, 2.6), 0.0, Color(0.70, 0.55, 0.24), 12.2)
func hills() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var noise := FastNoiseLite.new(); noise.seed = 9; noise.frequency = 1.0
	for lay: Array in [[760.0, 118.0, Color(0.44, 0.43, 0.47), 0.70, 2.2], [560.0, 62.0, Color(0.42, 0.35, 0.29), 0.48, 3.7], [400.0, 20.0, Color(0.38, 0.34, 0.22), 0.26, 6.1]]:
		var n := 180; var prev := []
		for i in n + 1:
			var a := TAU * i / n; var o := Vector3(cos(a), 0, sin(a)); var h: float = lay[1] * (0.45 + 0.75 * absf(noise.get_noise_2d(o.x * lay[4], o.z * lay[4])) * 1.6 + 0.16 * noise.get_noise_2d(o.x * lay[4] * 6.0, o.z * lay[4] * 6.0)); var c: Color = lay[2]; var now := [o * lay[0] + Vector3(0, -4, 0), o * (lay[0] + 40.0) + Vector3(0, h, 0), Color(c * 0.92, lay[3] + 0.14), Color(c, lay[3]), i / float(n) * 14.0]
			if i > 0: for q: Array in [[prev[0], prev[2], prev[4], 1.0], [now[1], now[3], now[4], 0.0], [now[0], now[2], now[4], 1.0], [prev[0], prev[2], prev[4], 1.0], [prev[1], prev[3], prev[4], 0.0], [now[1], now[3], now[4], 0.0]]: st.set_color(q[1]); st.set_uv(Vector2(q[2], q[3])); st.add_vertex(q[0])
			prev = now
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var k := ShaderMaterial.new(); k.shader = preload("shaders/hill.gdshader"); k.set_shader_parameter("grain", Kit.picture("grain")); k.set_shader_parameter("haze", Color(0.80, 0.79, 0.76)); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
func far_away() -> void:
	hills()
	# a hangar, a water tower and a mast behind the far bank
	var g := Color(0.50, 0.53, 0.54); box("ribs", Vector3(-34, 5.5, -150), Vector3(34, 11, 22), g, {solid = false, skirt = false, low = false}); box("ribs", Vector3(34, 4.5, -168), Vector3(26, 9, 20), Color(0.56, 0.40, 0.32), {solid = false, skirt = false, low = false}); box("concrete", Vector3(-30, 3.2, -138.8), Vector3(12, 6.4, 0.4), Color(0.30, 0.31, 0.32), {solid = false, skirt = false, low = false})
	for x: float in [-2.4, 2.4]: for z: float in [-2.4, 2.4]: box("paint", Vector3(8 + x, 9, -156 + z), Vector3(0.35, 18, 0.35), Color(0.55, 0.56, 0.56), {solid = false, skirt = false, low = false})
	lathe("paint", Transform3D(Basis(), Vector3(8, 17, -156)), [[0.2, 0, 0.6], [4.2, 1.4, 0.8], [4.6, 2.4, 1], [4.6, 7.0, 1], [4.4, 7.4, 1.1], [0.0, 9.6, 1.1]], 24, Color(0.78, 0.76, 0.70), false); for y in 9: box("paint", Vector3(-58, 3 + y * 4.0, -170), Vector3(1.6 - y * 0.12, 0.18, 0.18), Color(0.7, 0.3, 0.22) if y % 2 else Color(0.85, 0.85, 0.85), {solid = false, skirt = false, low = false})
	for x: float in [-0.7, 0.7]: box("paint", Vector3(-58 + x * 0.8, 20, -170), Vector3(0.16, 40, 0.16), Color(0.7, 0.66, 0.62), {solid = false, skirt = false, low = false})
	for i in 14: container(Vector3(-70 + i * 9.6 + luck.randf_range(-2, 2), 0, 38 + luck.randf_range(-6, 14)), luck.randf_range(-0.3, 0.3), [Color(0.30, 0.45, 0.46), Color(0.58, 0.27, 0.18), Color(0.70, 0.55, 0.24), Color(0.5, 0.52, 0.52)][i % 4], 12.2)
func add_target(kind: String, at: Vector3, yaw := 0.0, how := {}) -> Node3D:
	var t := Target.new(); t.position = at; t.rotation.y = yaw; add_child(t); t.build(kind, how); targets.append(t); return t
func shoot_at() -> void:
	for q: Array in [[-6.0, -12.0], [-1.6, -20.0], [3.4, -28.0], [8.2, -20.5], [-4.6, -40.0], [1.2, -53.6], [5.2, -77.0], [-3.4, -96.0]]: range_.append(add_target("foe", Vector3(q[0], 0, q[1]), 0.0, {again = 2.6}))
	range_.append(add_target("foe", Vector3(0, 0, -34.0), 0.0, {again = 2.6, rail = 7.0}))
	for q: Array in [[-8.6, -35.0, 0.26], [7.6, -60.0, 0.26], [-6.6, -74.0, 0.24], [0.8, -104.0, 0.30]]: range_.append(add_target("gong", Vector3(q[0], 0, q[1]), 0.0, {r = q[2]}))
	for q: Array in [[-9.8, -10.0], [-7.9, -15.0]]: range_.append(add_target("paper", Vector3(q[0], 0, q[1])))
	box("ply", Vector3(8.4, 1.18, -13.0), Vector3(3.0, 0.07, 0.24), Color(0.86, 0.82, 0.76), {turn = true}); for x: float in [-1.35, 1.35]: box("ply", Vector3(8.4 + x, 0.58, -13.0), Vector3(0.10, 1.16, 0.10), Color(0.70, 0.66, 0.60))
	finish(); var rack := []
	for i in 6: var t := add_target("plate", Vector3(7.15 + i * 0.5, 1.22, -13.0), 0.0, {r = 0.115}); rack.append(t); range_.append(t)
	for t: Node3D in rack: t.mates = rack
	for q: Array in CAST: var t := add_target("friend" if q[3] else "foe", at_(q[0], q[1]), deg_to_rad(q[2]), {again = 0.0, hidden = true}); t.group = q[4]; cast.append(t)
func home() -> Vector3: return SPOTS.line[0]
func floor_kind(p: Vector3) -> String: return "stone" if p.x > -13 and p.x < 31 and p.z > -1.7 or (p.x > GATE.x and p.x < GATE.x + 24 and p.z < GATE.z and p.z > GATE.z - 38) else "dirt"
func step(dt: float) -> void: for t: Node3D in targets: t.step(dt)
# where a bullet ends: the nearest of the walls and the targets
func trace(from: Vector3, dir: Vector3, far := 400.0, only_walls := false) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * far, LAYER); var h := get_world_3d().direct_space_state.intersect_ray(q); var out := {at = from + dir * far, normal = -dir, kind = "", d = far, target = null}
	if not h.is_empty(): out.at = h.position; out.normal = h.normal; out.kind = h.collider.get_meta("kind"); out.d = from.distance_to(h.position)
	if only_walls: return out
	for t: Node3D in targets:
		var r: Dictionary = t.ray(from, dir, out.d)
		if not r.is_empty(): out.merge(r, true); out.target = t
	return out
