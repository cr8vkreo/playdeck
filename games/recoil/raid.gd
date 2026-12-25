extends "town.gd"
# Halcyon Yard: where the night freight stops, four miles before the street. The train comes in along x = 0 and goes on
# to -z. A lane between wagons, a signal house to climb through, the yard, a mast, and what lies beyond the gate.
const Rolling := preload("rolling.gd")
const RUST := Color(0.42, 0.20, 0.13); const TEAL := Color(0.16, 0.30, 0.31); const OLIVE := Color(0.27, 0.29, 0.18); const SOOT := Color(0.20, 0.21, 0.23); const OCHRE := Color(0.55, 0.40, 0.15); const STONE := Color(0.62, 0.62, 0.64)
const DECK := 1.17; const MAST := Vector3(17, 0, -33.4); const DOCK := 1.12; const FAR_END := -160.0
const LEGS := [Vector3(15.75, 0, -32.15), Vector3(18.25, 0, -32.15)]
var train := Node3D.new(); var cars: Array = []; var tail := 0.0; var speed := 0.0      # tail: where the middle of the last wagon is
var lamps: Array = []; var mast := Rolling.new(); var beacon: MeshInstance3D; var fell := -1.0; var gate := Node3D.new(); var gate_body: StaticBody3D; var door := Node3D.new(); var door_body: StaticBody3D; var slab: StaticBody3D; var beacon_t := 0.0
var sky_: ShaderMaterial; var rain := MeshInstance3D.new(); var wet_: ShaderMaterial; var bolt := 0.0; var bolt_in := 3.0; var bolt_far := 0.0; var bolts := 0; var fire := OmniLight3D.new(); var shots: Dictionary = {}; var clock := 0.0; var alarm := false; var spin: Array = []; var signal_: MeshInstance3D
func home() -> Vector3: return Vector3(3.2, 0, 56)
func spare() -> Array: return posts.map(func (q: Array) -> Vector3: return q[0])
func floor_kind(p: Vector3) -> String: return "stone" if p.y > 0.3 or p.x > 1.9 and p.x < 9.1 and p.z > 15 and p.z < 24 or p.z < -84 and p.z > -98 else "dirt"
func build() -> void:
	luck.seed = 311; wet = true; grid = 15.0; ways_ = "res://raid/ways.json"; light(); ground(); rails(); lane(); house_(); yard_(); beyond(); country(); far_away(); stand(); finish(); make_mast(); make_train(); drops(); find_ways(); look_outs()
func look_outs() -> void:      # behind things, looking the way somebody comes
	for q: Array in [[9.4, 8.2], [3.6, 5.2], [16.9, 8.0], [9.4, -10.6], [3.6, -14.2], [16.5, -6.0], [9.6, -21.4], [16.6, -21.4], [23.6, -24.0], [14.7, -27.8], [20.6, -27.6], [9.6, 0.1], [23.6, 3.8], [3.4, -28.6], [22.9, -17.6], [10.0, -29.8], [9.0, -34.0], [28.0, -7.4, DOCK], [29.6, -16.2, DOCK], [31.4, -10.8, DOCK], [26.6, -30.6], [10.2, -62.8], [10.8, -77.0], [7.6, -93.6], [9.8, -107.6], [4.2, -62.0]]: posts.append([Vector3(q[0], q[2] if q.size() > 2 else 0.0, q[1]), Vector3(0, 0, 1)])

# ---- the night
func light() -> void:
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); var sky := Sky.new(); sky_ = ShaderMaterial.new(); sky_.shader = preload("shaders/storm.gdshader"); sky_.set_shader_parameter("grain", Kit.picture("grain")); var turn := Vector3(deg_to_rad(-38), deg_to_rad(142), 0); sky_.set_shader_parameter("moon_at", Basis.from_euler(turn).z)
	sky.sky_material = sky_; sky.radiance_size = Sky.RADIANCE_SIZE_64; sky.process_mode = Sky.PROCESS_MODE_QUALITY; env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("7f9cc8"); env.ambient_light_energy = 1.55; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.32; env.adjustment_enabled = true; env.adjustment_contrast = 1.05; env.adjustment_saturation = 1.12
	env.fog_enabled = true; env.fog_light_color = Color("2c3a50"); env.fog_density = 0.010; env.fog_sky_affect = 0.0; env.fog_light_energy = 1.0
	sun.rotation = turn; sun.light_color = Color("9db8ea"); sun.light_energy = 1.15; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 40.0; sun.directional_shadow_split_1 = 0.22; sun.shadow_bias = 0.05; sun.shadow_normal_bias = 1.4; sun.shadow_blur = 1.2; add_child(sun)
static func glow(tone: Color, much: float, wide: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); m.mesh = q; var k := ShaderMaterial.new(); k.shader = preload("shaders/glow.gdshader"); k.set_shader_parameter("tone", tone); k.set_shader_parameter("much", much); k.set_shader_parameter("wide", wide); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 2.0; return m
static func cone(long: float, wide: float, tone: Color, much: float) -> MeshInstance3D:      # hangs down from its origin
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 36
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n; var p := func (t: float, y: float) -> Vector3: var r := lerpf(0.10, wide, y); return Vector3(cos(t) * r, -long * y, sin(t) * r)
		for q: Array in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]: st.set_uv(Vector2(0, q[1])); st.set_normal(Vector3(cos(q[0]), wide / long, sin(q[0])).normalized()); st.add_vertex(p.call(q[0], q[1]))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var k := ShaderMaterial.new(); k.shader = preload("shaders/beam.gdshader"); k.set_shader_parameter("tone", tone); k.set_shader_parameter("much", much); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
# A lamp: light, the glass, and the cone of rain under it. how: {tone, far, much, down (its beam), wide, group}
func lamp(at: Vector3, how := {}) -> Dictionary:
	var tone: Color = how.get("tone", Color(1.0, 0.72, 0.38)); var l := OmniLight3D.new(); l.position = at + Vector3(0, -0.25, 0); l.omni_range = how.get("far", 10.0) * 1.25; l.light_energy = how.get("much", 3.2) * 1.5; l.light_color = tone; l.omni_attenuation = 1.15; l.light_specular = 1.0; add_child(l); var parts: Array = [l]
	var g := glow(tone, how.get("glass", 1.0), how.get("wide", 0.9)); g.position = at; add_child(g); parts.append(g)
	if how.has("down"): var c := cone(how.down, how.down * 0.55, tone, 0.34); c.position = at; add_child(c); parts.append(c)
	var q := {at = at, parts = parts, much = l.light_energy, on = 1.0, group = how.get("group", ""), flick = how.get("flick", 0.0), lit = true}; lamps.append(q); return q
func post_lamp(at: Vector3, yaw: float, how := {}) -> void:      # on a wooden pole with an arm
	var b := Basis(Vector3.UP, yaw); var h: float = how.get("high", 5.6); box("ply", at + Vector3(0, h * 0.5 + 0.3, 0), Vector3(0.22, h + 0.6, 0.22), Color(0.42, 0.36, 0.30), {yaw = yaw, kind = "wood"}); box("paint", at + b * Vector3(0, h, -0.65), Vector3(0.07, 0.07, 1.4), SOOT, {yaw = yaw, solid = false, skirt = false, low = false})
	var p := at + b * Vector3(0, h - 0.12, -1.25); lathe("paint", Transform3D(Basis(), p + Vector3(0, -0.02, 0)), [[0.34, 0.0, 0.6], [0.30, 0.06, 1.0], [0.10, 0.20, 1.0], [0.07, 0.30, 1.0]], 16, Color(0.30, 0.36, 0.34), false); how.down = how.get("down", h - 0.4); lamp(p + Vector3(0, -0.03, 0), how)
func flood(at: Vector3, to: Vector3, much := 5.0) -> void:       # cold, on a tower, goes on with the siren
	var s := SpotLight3D.new(); s.position = at; s.spot_range = 34.0; s.spot_angle = 34.0; s.spot_attenuation = 0.7; s.light_energy = much; s.light_color = Color(0.86, 0.93, 1.0); add_child(s); s.look_at_from_position(at, to, Vector3.UP); var g := glow(Color(0.86, 0.93, 1.0), 1.2, 2.0); g.position = at; add_child(g); var c := cone(17.0, 8.0, Color(0.72, 0.84, 1.0), 0.13); add_child(c); c.position = at; var d := (to - at).normalized(); c.basis = Basis(Quaternion(Vector3.DOWN, d))
	lamps.append({at = at, parts = [s, g, c], much = much, on = 1.0, group = "flood", flick = 0.0, lit = false}); for n: Node3D in [s, g, c]: n.visible = false
func tower(at: Vector3, to: Vector3) -> void:
	for x: float in [-0.7, 0.7]: for z: float in [-0.7, 0.7]: box("paint", at + Vector3(x, 4.3, z), Vector3(0.12, 8.6, 0.12), SOOT, {low = false})
	for i in 6: for q: Array in [[Vector3(0, 0, 0.7), Vector3(1.5, 0.07, 0.07)], [Vector3(0, 0, -0.7), Vector3(1.5, 0.07, 0.07)], [Vector3(0.7, 0, 0), Vector3(0.07, 0.07, 1.5)], [Vector3(-0.7, 0, 0), Vector3(0.07, 0.07, 1.5)]]: box("paint", at + q[0] + Vector3(0, 0.6 + i * 1.5, 0), q[1], SOOT, {solid = false, skirt = false, low = false})
	box("paint", at + Vector3(0, 8.7, 0), Vector3(1.8, 0.12, 1.8), SOOT * 1.3, {solid = false, skirt = false, low = false}); box("concrete", at + Vector3(0, 0.12, 0), Vector3(2.0, 0.24, 2.0), STONE); flood(at + Vector3(0, 9.0, 0) + (to - at).slide(Vector3.UP).normalized() * 0.8, to)
func drops() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 900:
		var p := Vector3(luck.randf(), luck.randf(), luck.randf()); var c := Color(1.0 if i < 700 else 0.0, luck.randf(), luck.randf()); for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_color(c); st.set_uv(Vector2(q[0], q[1])); st.add_vertex(p)
	rain.mesh = st.commit(); wet_ = ShaderMaterial.new(); wet_.shader = preload("shaders/rain.gdshader"); rain.material_override = wet_; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rain.custom_aabb = AABB(Vector3(-999, -99, -999), Vector3(1998, 198, 1998)); add_child(rain)
	wet_.set_shader_parameter("dry", PackedVector4Array([Vector4(1.7, 14.8, 9.3, 24.2), Vector4(2.8, -98.2, 13.2, -83.8), Vector4(24.4, -20.4, 33.4, -1.6), Vector4(0, 0, 0, 0)])); wet_.set_shader_parameter("high", PackedFloat32Array([3.4, 3.8, 4.4, 0.0]))
	for s: String in ["boards", "tiles"]: var m := skin_of(s, 0.0, true); m.set_shader_parameter("dry", Vector4(1.8, 14.9, 9.2, 24.0) if s == "tiles" else Vector4(2.9, -98.1, 13.1, -83.9))
	fire.position = Vector3(3.5, 1.15, 38.4); fire.omni_range = 9.0; fire.light_color = Color(1.0, 0.50, 0.16); fire.light_energy = 3.0; add_child(fire); var g := glow(Color(1.0, 0.46, 0.12), 0.9, 0.75); g.position = Vector3(3.5, 1.0, 38.4); add_child(g)

# ---- the ground and the tracks
func ground() -> void:
	var q := Pile.new(); var w := Color(0.55, 0.55, 0.58, 1); var r := 700.0; q.quad(Vector3(-r, -0.03, r), Vector3(r, -0.03, r), Vector3(r, -0.03, -r), Vector3(-r, -0.03, -r), Vector3.UP, Vector2(0, 0), Vector2(r / 2.0, 0), Vector2(r / 2.0, -r / 2.0), Vector2(0, -r / 2.0), w, w)
	var m := MeshInstance3D.new(); m.mesh = bake(q); m.material_override = skin_of("dirt", 1.0, true); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); var s := BoxShape3D.new(); s.size = Vector3(200, 2, 900); solid("dirt", s, Transform3D(Basis(), Vector3(0, -1, 100)))
	# where the fights are: small pieces, each with the lamps around it
	for i in 5: for j in 17: var o := Vector3(-9.0 + i * 11.0, 0.0, 62.0 - j * 14.0); here = o; var t := Color(0.62, 0.60, 0.60, 1); var h := Vector2(5.5, 7.0); pile("dirt").quad(o + Vector3(-h.x, 0, h.y), o + Vector3(h.x, 0, h.y), o + Vector3(h.x, 0, -h.y), o + Vector3(-h.x, 0, -h.y), Vector3.UP, Vector2(o.x - h.x, -o.z - h.y) / 3.4, Vector2(o.x + h.x, -o.z - h.y) / 3.4, Vector2(o.x + h.x, -o.z + h.y) / 3.4, Vector2(o.x - h.x, -o.z + h.y) / 3.4, t, t)
func track(x: float, z0: float, z1: float, fine := true) -> void:
	var z := z0
	while z > z1:
		var n := minf(14.0, z - z1); var mid := z - n * 0.5; here = Vector3(x, 0, mid)
		box("dirt", Vector3(x, 0.035, mid), Vector3(3.1, 0.07, n), Color(0.44, 0.43, 0.46), {solid = false, skirt = false, low = false, world = true}); for s: float in [-0.72, 0.72]: box("paint", Vector3(x + s, 0.20, mid), Vector3(0.075, 0.10, n), Color(0.95, 0.92, 0.90), {solid = false, skirt = false, low = false})
		if fine: for i in int(n / 0.72): box("ply", Vector3(x, 0.09, z - 0.36 - i * 0.72), Vector3(2.5, 0.12, 0.25), Color(0.34, 0.29, 0.25) * luck.randf_range(0.8, 1.15), {solid = false, skirt = false, low = false})
		z -= n
func rails() -> void:
	track(0.0, 72.0, -190.0); track(6.2, 72.0, 27.0); track(6.2, 13.0, -38.0); track(12.6, 13.0, -38.0); track(20.0, 13.0, -28.0); grid = 60.0; track(0.0, 500.0, 72.0, false); track(0.0, -190.0, -420.0, false); grid = 15.0
func still(what: String, tint: Color, name_: String, at: Vector3) -> void: var c := Rolling.new(); add_child(c); c.make(what, tint, name_); c.position = at      # a wagon that goes nowhere tonight
func fence_(a: Vector3, b: Vector3, h := 2.5) -> void:           # wire between posts; nobody gets over
	var d := b - a; var n := maxi(1, int(d.length() / 2.4)); var yaw := -atan2(d.z, d.x)
	for i in n + 1: box("paint", a + d * i / n + Vector3(0, h * 0.5, 0), Vector3(0.08, h, 0.08), SOOT * 1.6, {solid = false, skirt = false, low = false})
	for y: float in [0.15, 0.6, 1.05, 1.5, 1.95, h - 0.05]: box("paint", (a + b) * 0.5 + Vector3(0, y, 0), Vector3(d.length(), 0.022, 0.022), Color(0.6, 0.6, 0.62), {yaw = yaw, solid = false, skirt = false, low = false})
	for i in int(d.length() / 0.30): box("paint", a + d.normalized() * (i * 0.30 + 0.15) + Vector3(0, h * 0.5, 0), Vector3(0.014, h - 0.2, 0.014), Color(0.5, 0.5, 0.52), {solid = false, skirt = false, low = false})
	var s := BoxShape3D.new(); s.size = Vector3(d.length(), 3.6, 0.10); solid("none", s, Transform3D(Basis(Vector3.UP, yaw), (a + b) * 0.5 + Vector3(0, 1.8, 0))); bodies.none.collision_layer = LAYER * 2
func cover(from: Vector2, to: Vector2) -> void: bags(from, to, 6)
func box_(at: Vector3, size := Vector3(1.2, 1.0, 1.1), yaw := 0.0) -> void: crate(at, size, yaw, Color(0.62, 0.58, 0.50))

# ---- one: between the wagons
func lane() -> void:
	for q: Array in [["box", RUST, "HW 118", 66.0], ["tank", STONE, "WATER", 52.8], ["box", TEAL, "HW 204", 32.8]]: still(q[0], q[1], q[2], Vector3(6.2, 0, q[3]))
	for z: float in [66.0, 53.6]: container(Vector3(11.0, 0, z), PI / 2, OCHRE * 0.8, 12.2)
	container(Vector3(12.6, 0, 39.5), PI / 2, TEAL * 1.2, 12.2); container(Vector3(12.6, 2.6, 39.0), PI / 2, RUST, 12.2); container(Vector3(12.4, 0, 27.0), PI / 2, OLIVE, 12.2); container(Vector3(5.0, 0, 74.8), 0.0, SOOT, 12.2)
	barrel(Vector3(3.5, 0, 38.4), Color(0.30, 0.13, 0.07)); box_(Vector3(9.2, 0, 42.6), Vector3(1.2, 1.0, 1.1), 0.3); box_(Vector3(9.4, 1.0, 42.6), Vector3(0.8, 0.7, 0.8), -0.2); barrel(Vector3(8.6, 0, 36.2), OLIVE); tire(Vector3(8.2, 0.0, 44.6)); box("ply", Vector3(9.6, 0.42, 39.8), Vector3(1.8, 0.08, 0.5), Color(0.6, 0.5, 0.4), {solid = false, low = false})
	post_lamp(Vector3(9.9, 0, 35.4), PI / 2 + 0.3, {far = 11.0, much = 3.0}); post_lamp(Vector3(9.6, 0, 58.8), PI / 2, {far = 10.0, much = 2.4, flick = 0.5}); post_lamp(Vector3(9.9, 0, 26.0), PI * 0.75, {far = 9.0, much = 2.0})
	barrel(Vector3(9.4, 0, 29.4), RUST); barrel(Vector3(8.7, 0, 29.8), SOOT); box_(Vector3(2.4, 0, 27.0), Vector3(1.0, 0.8, 0.9), 0.1)
	for x: float in [-9.0]: for i in 7: container(Vector3(x - luck.randf() * 1.5, 0, 66.0 - i * 13.4), PI / 2 + luck.randf_range(-0.05, 0.05), [RUST, TEAL, OLIVE, OCHRE][i % 4], 12.2)
	fence_(Vector3(-3.4, 0, 74), Vector3(-3.4, 0, -40))
# ---- two: the signal house. One door, shut. One window, not.
func house_() -> void:
	under = Transform3D(Basis(), Vector3(1.9, 0, 24.0)); var br := ["brick", Color(0.52, 0.46, 0.44)]; var pl := ["plaster", Color(0.62, 0.60, 0.50)]; var fr := Color(0.24, 0.32, 0.30)
	side(0, 9, 7.2, 9, 0, 3.0, [[4.9, 5.9, 0.0, 2.15]], br, pl, fr, 0.24); side(7.2, 9, 7.2, 0, 0, 3.0, [[3.4, 5.6, 1.05, 2.3]], br, pl, fr, 0.24); side(7.2, 0, 0, 0, 0, 3.0, [[2.0, 3.9, 0.92, 2.32], [5.9, 6.8, 0.0, 2.12]], br, pl, fr, 0.24); side(0, 0, 0, 9, 0, 3.0, [[1.6, 7.4, 1.10, 2.4]], br, pl, fr, 0.24)
	bx("tiles", 3.6, 0.02, 4.5, 7.0, 0.04, 8.8, Color(0.52, 0.50, 0.46), {solid = false}); bx("ply", 3.6, 3.08, 4.5, 7.9, 0.16, 9.7, Color(0.36, 0.32, 0.28), {}); bx("shingle", 3.6, 3.22, 4.5, 8.1, 0.12, 9.9, Color(0.40, 0.40, 0.44), {solid = false}); bx("ply", 0.85, 1.06, -0.02, 0.92, 2.1, 0.06, Color(0.20, 0.34, 0.30), {kind = "wood"}); for u: float in [3.4, 5.2]: bx("paint", u, 1.62, -0.24, 0.05, 1.42, 0.5, fr, {solid = false, yaw = 0.0})
	# a wide view over the yard on the way out, thin bars in it so that nobody goes that way
	for v: float in [2.2, 3.2, 4.2, 5.2, 6.2, 7.0]: bx("paint", 0.0, 1.75, v, 0.06, 1.34, 0.06, fr, {solid = false})
	bx("paint", 7.2, 1.68, 4.5, 0.06, 1.28, 0.06, fr, {solid = false}); var s := BoxShape3D.new(); s.size = Vector3(0.1, 1.4, 6.0); solid("none", s, Transform3D(Basis(), at(0, 4.5, 1.75))); s = BoxShape3D.new(); s.size = Vector3(0.1, 1.4, 2.4); solid("none", s, Transform3D(Basis(), at(7.2, 4.5, 1.7)))
	# what is in it: the desk under the back wall with the radio on it, the levers, a map, a stove
	bx("ply", 2.5, 0.74, 8.35, 2.6, 0.07, 0.9, Color(0.50, 0.38, 0.27), {}); for u: float in [1.3, 3.7]: bx("ply", u, 0.36, 8.35, 0.08, 0.72, 0.8, Color(0.40, 0.30, 0.22), {solid = false}); bx("ply", 2.5, 0.36, 8.7, 2.4, 0.7, 0.05, Color(0.36, 0.27, 0.2), {})
	bx("paint", 2.0, 0.98, 8.55, 0.72, 0.42, 0.38, Color(0.20, 0.22, 0.20), {solid = false}); bx("paint", 2.0, 1.02, 8.35, 0.62, 0.14, 0.02, Color(1.3, 0.9, 0.35), {solid = false}); for i in 3: bx("paint", 1.80 + i * 0.2, 0.86, 8.34, 0.07, 0.07, 0.05, Color(0.7, 0.7, 0.66), {solid = false}); bx("paint", 2.9, 0.80, 8.2, 0.34, 0.02, 0.44, Color(0.9, 0.87, 0.78), {yaw = 0.2, solid = false}); bx("paint", 3.3, 0.83, 8.45, 0.10, 0.10, 0.10, Color(0.75, 0.2, 0.14), {solid = false})
	bx("ply", 2.5, 1.85, 8.86, 2.2, 1.1, 0.03, Color(0.80, 0.76, 0.62), {solid = false}); for i in 5: bx("paint", 1.7 + i * 0.4, 1.6 + 0.13 * i, 8.83, 0.5, 0.02, 0.02, Color(0.6, 0.16, 0.12), {solid = false, roll = 0.2}); sign_("HALCYON YARD", at(2.5, 8.82, 2.28), 0.0, 0.13, Color("2a2622"))
	bx("paint", 0.55, 0.32, 5.2, 0.5, 0.64, 3.0, SOOT, {}); for i in 7: bx("paint", 0.62, 1.0, 4.0 + i * 0.4, 0.05, 0.95, 0.06, [Color(0.75, 0.16, 0.12), Color(0.2, 0.3, 0.55), Color(0.85, 0.7, 0.2)][i % 3], {solid = false, roll = -0.22 if i % 3 else 0.25}); bx("paint", 6.6, 0.45, 7.9, 0.6, 0.9, 0.6, SOOT * 0.8, {}); bx("paint", 6.6, 2.0, 8.0, 0.14, 2.2, 0.14, SOOT * 0.7, {solid = false}); set_("chair", 1.2, 6.9, 0.7); set_("shelf", 6.6, 1.6, -PI / 2)
	lamp(at(3.4, 5.0, 2.62), {tone = Color(1.0, 0.74, 0.40), far = 8.5, much = 3.2, wide = 0.45, group = "house"}); sign_("SIGNAL HOUSE", at(3.6, -0.14, 2.72), 0.0, 0.26, Color("e8dfc6"), Color(0.14, 0.20, 0.18)); under = Transform3D.IDENTITY
	# nothing goes round it
	fence_(Vector3(1.55, 0, 22.0), Vector3(1.9, 0, 22.0)); container(Vector3(12.3, 0, 21.6), 0.0, SOOT, 6.06); fence_(Vector3(9.1, 0, 17.0), Vector3(36, 0, 17.0)); door.position = Vector3(6.82, 0, 15.0); add_child(door)
	var leaf := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.94, 2.1, 0.06); leaf.mesh = b; var k := StandardMaterial3D.new(); k.albedo_color = Color(0.16, 0.26, 0.23); k.roughness = 0.55; leaf.material_override = k; leaf.position = Vector3(0.47, 1.06, 0); door.add_child(leaf); door_body = StaticBody3D.new(); door_body.collision_layer = LAYER; door_body.collision_mask = 0; door_body.set_meta("kind", "wood"); var sh := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = b.size + Vector3(0.1, 0, 0.1); sh.shape = bs; sh.position = leaf.position; door_body.add_child(sh); door.add_child(door_body)
# ---- three: the yard, wide enough to go round everybody
func yard_() -> void:
	still("box", OLIVE, "HW 331", Vector3(6.2, 0, -3.6)); still("tank", STONE, "FUEL", Vector3(6.2, 0, -23.0)); still("flat", SOOT, "HW 077", Vector3(12.6, 0, 3.0)); still("open", RUST, "HW 415", Vector3(12.6, 0, -15.6)); still("box", TEAL, "HW 262", Vector3(20.0, 0, -7.2))
	box_(Vector3(12.6, DECK, 6.4), Vector3(1.6, 1.1, 1.4), 0.1); box_(Vector3(12.4, DECK, -0.6), Vector3(1.8, 1.2, 1.3), -0.1); box_(Vector3(12.8, DECK, -2.0), Vector3(1.0, 0.8, 0.9), 0.3)
	barrier(Vector3(9.4, 0, 9.2), 0.1); barrier(Vector3(3.6, 0, 6.2), -0.15); cover(Vector2(15.6, 9.0), Vector2(18.2, 9.4)); barrier(Vector3(9.4, 0, -9.6), 0.0); barrier(Vector3(3.6, 0, -13.2), 0.12); cover(Vector2(15.4, -5.0), Vector2(17.6, -5.0)); cover(Vector2(8.6, -20.6), Vector2(10.6, -20.2)); barrier(Vector3(16.6, 0, -20.4), 0.08); barrier(Vector3(23.6, 0, -23.0), -0.2); cover(Vector2(13.4, -26.6), Vector2(16.0, -27.0)); cover(Vector2(19.4, -26.8), Vector2(21.8, -26.4))
	box_(Vector3(9.6, 0, 1.4), Vector3(1.3, 1.0, 1.2), 0.2); box_(Vector3(23.6, 0, 5.2), Vector3(1.4, 1.1, 1.2), 0.4); box_(Vector3(23.8, 1.1, 5.2), Vector3(0.8, 0.7, 0.8), 0.1); box_(Vector3(3.4, 0, -27.4), Vector3(1.2, 1.0, 1.1), -0.2); for p: Array in [[22.6, -16.2, 0], [23.2, -16.6, 1], [10.0, -28.8, 0], [3.0, -3.0, 1], [16.6, 2.0, 2]]: barrel(Vector3(p[0], 0, p[1]), [RUST, OLIVE, OCHRE][p[2]])
	put("lorry", Vector3(28.4, 0, 7.6), PI / 2 + 0.12, OLIVE * 1.3, 0.5); put("pickup", Vector3(26.6, 0, -27.8), 0.5, Color(0.40, 0.36, 0.30), 0.5)
	# the platform along the east side, with a roof over it
	box("concrete", Vector3(29.0, DOCK * 0.5, -11.0), Vector3(8.0, DOCK, 18.0), STONE * 0.8); box("paint", Vector3(25.1, DOCK + 0.01, -11.0), Vector3(0.16, 0.03, 18.0), OCHRE * 1.3, {solid = false, low = false}); under = Transform3D(Basis(), Vector3.ZERO); steps(26.4, -0.4, 26.4, 2.05, 0.0, DOCK, 2.2, "concrete", STONE * 0.8); steps(26.4, 22.4, 26.4, 19.95, 0.0, DOCK, 2.2, "concrete", STONE * 0.8)
	for z: float in [-3.0, -11.0, -19.0]: for x: float in [25.6, 32.4]: box("paint", Vector3(x, DOCK + 1.5, z), Vector3(0.18, 3.0, 0.18), Color(0.24, 0.32, 0.30), {low = false})
	box("ribs", Vector3(29.0, DOCK + 3.06, -11.0), Vector3(9.2, 0.08, 19.0), Color(0.34, 0.36, 0.38), {solid = false, turn = true, low = false, skirt = false}); box_(Vector3(28.0, DOCK, -6.0), Vector3(1.3, 1.1, 1.2), 0.2); box_(Vector3(29.6, DOCK, -14.6), Vector3(1.6, 1.2, 1.2), -0.15); box_(Vector3(29.4, DOCK + 1.2, -14.6), Vector3(0.9, 0.7, 0.9), 0.2); box_(Vector3(31.4, DOCK, -9.4), Vector3(1.2, 1.0, 1.2), 0.0)
	lamp(Vector3(29.0, DOCK + 2.85, -7.0), {far = 9.0, much = 2.6, wide = 0.6, down = 2.6}); lamp(Vector3(29.0, DOCK + 2.85, -15.5), {far = 9.0, much = 2.4, wide = 0.6, down = 2.6, flick = 0.3})
	post_lamp(Vector3(9.6, 0, 11.6), 0.2, {far = 11.0}); post_lamp(Vector3(17.0, 0, -11.6), PI, {far = 11.0, much = 2.8}); post_lamp(Vector3(9.6, 0, -31.0), 0.4, {far = 11.0, much = 2.8, flick = 0.4}); post_lamp(Vector3(23.8, 0, 11.8), -0.4, {far = 11.0, much = 2.6})
	tower(Vector3(33.2, 0, 13.4), Vector3(14, 0, -2)); tower(Vector3(31.6, 0, -36.0), Vector3(15, 0, -16)); for z: float in [7.0, -26.0]: container(Vector3(36.4, 0, z), PI / 2, [RUST, TEAL][int(z < 0)], 12.2)
	container(Vector3(36.4, 0, -5.8), PI / 2, OLIVE, 12.2); container(Vector3(36.4, 0, -13.0), PI / 2, SOOT, 6.06); fence_(Vector3(34.9, 0, 17), Vector3(34.9, 0, -39.6))
	# the far wall and the gate in it
	for q: Array in [[1.7, 13.0], [21.0, 36.0]]: box("concrete", Vector3((q[0] + q[1]) * 0.5, 1.7, -39.8), Vector3(q[1] - q[0], 3.4, 0.36), STONE * 0.82); box("paint", Vector3((q[0] + q[1]) * 0.5, 3.5, -39.8), Vector3(q[1] - q[0], 0.05, 0.05), SOOT, {solid = false, low = false, skirt = false})
	for x: float in [13.0, 21.0]: box("concrete", Vector3(x, 1.95, -39.8), Vector3(0.7, 3.9, 0.7), STONE * 0.9); fence_(Vector3(1.55, 0, -39.8), Vector3(1.75, 0, -39.8))
	box("ribs", Vector3(23.8, 1.25, -36.0), Vector3(3.0, 2.5, 2.4), Color(0.30, 0.38, 0.36)); sign_("RELAY 4", Vector3(23.8, 1.9, -34.78), 0.0, 0.40, Color("e8dfc6"))
	add_child(gate); var gw := Rolling.new(); gate.add_child(gw); gw.wet = true
	for x: float in [15.0, 19.0]: gw.box("ribs", Vector3(x, 1.6, -39.8), Vector3(3.6, 3.0, 0.10), Color(0.26, 0.28, 0.30), gw.g({turn = true})); for y: float in [0.2, 1.6, 3.0]: gw.box("paint", Vector3(x, y, -39.72), Vector3(3.6, 0.12, 0.12), SOOT, gw.g())
	gw.hull(Vector3(17, 1.7, -39.8), Vector3(7.4, 3.4, 0.4)); gw.finish(); gate_body = gw.bodies.steel
# ---- four: along the track, as fast as the feet go. Everything in the way can be got over.
func beyond() -> void:
	for i in 9: container(Vector3(15.6 if i > 2 else 24.6 - i * 3.4, 0, -47.0 - i * 13.0), PI / 2 + luck.randf_range(-0.04, 0.04) + (0.25 if i < 3 else 0.0), [RUST, TEAL, OLIVE, OCHRE, SOOT][i % 5], 12.2)
	fence_(Vector3(22.0, 0, -40), Vector3(13.6, 0, -78)); fence_(Vector3(13.6, 0, -78), Vector3(13.6, 0, -170)); fence_(Vector3(-3.4, 0, -40), Vector3(-3.4, 0, -190))
	box("concrete", Vector3(7.6, 0.5, -54.0), Vector3(12.4, 1.0, 0.45), STONE * 0.86); for i in 5: box("ply", Vector3(1.9 + i * 0.9, 0.42, -47.5), Vector3(0.5, 0.05, 0.05), OCHRE, {solid = false, low = false})
	for i in 4: lathe("paint", Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(1.9, 0.27 + (0.46 if i == 3 else 0.0), -66.6 - (i % 3) * 0.54 - (0.27 if i == 3 else 0.0))), [[0.27, 0.0, 0.9], [0.27, 11.4, 1.0], [0.22, 11.4, 0.6], [0.0, 11.3, 0.2]], 16, Color(0.36, 0.33, 0.31), false)
	var s := BoxShape3D.new(); s.size = Vector3(11.4, 0.54, 1.62); solid("steel", s, Transform3D(Basis(), Vector3(7.6, 0.27, -67.14))); s = BoxShape3D.new(); s.size = Vector3(11.4, 0.46, 0.60); solid("steel", s, Transform3D(Basis(), Vector3(7.6, 0.77, -66.87))); shade(Vector2(7.6, -67.1), Vector2(5.6, 0.8), 0.0, 0.5)
	box_(Vector3(3.0, 0, -60.4), Vector3(1.1, 0.9, 1.0), 0.2); barrel(Vector3(10.4, 0, -61.2), RUST); barrel(Vector3(11.0, 0, -61.8), OLIVE); box_(Vector3(10.8, 0, -75.6), Vector3(1.4, 1.1, 1.2), 0.1)
	post_lamp(Vector3(13.0, 0, -50.0), PI / 2, {far = 11.0, much = 2.8}); post_lamp(Vector3(12.8, 0, -73.0), PI / 2, {far = 11.0, much = 2.8, flick = 0.35}); post_lamp(Vector3(12.8, 0, -108.0), PI / 2, {far = 11.0, much = 2.8}); post_lamp(Vector3(12.4, 0, -128.0), PI / 2, {far = 11.0, much = 2.6}); post_lamp(Vector3(12.4, 0, -147.0), PI / 2, {far = 11.0, much = 3.0})
	# the shed across the way: in by one window, out by the other
	under = Transform3D(Basis(), Vector3(3.0, 0, -84.0)); var ot := ["siding", Color(0.40, 0.44, 0.42)]; var in_ := ["ply", Color(0.52, 0.45, 0.36)]; var fr := Color(0.60, 0.56, 0.46)
	side(0, 14, 10, 14, 0, 3.2, [[1.2, 3.4, 0.85, 2.35], [6.0, 8.4, 0.85, 2.35]], ot, in_, fr); side(10, 14, 10, 0, 0, 3.2, [], ot, in_, fr); side(10, 0, 0, 0, 0, 3.2, [[1.4, 3.8, 0.85, 2.35], [6.4, 8.8, 0.85, 2.35]], ot, in_, fr); side(0, 0, 0, 14, 0, 3.2, [[2.0, 5.0, 1.3, 2.4], [8.0, 12.0, 1.3, 2.4]], ot, in_, fr)
	bx("boards", 5, 0.03, 7, 9.8, 0.05, 13.8, Color(0.46, 0.38, 0.30), {solid = false}); bx("ribs", 5, 3.36, 7, 10.8, 0.10, 15.0, Color(0.36, 0.33, 0.31), {turn = true}); for v: float in [3.6, 7.0, 10.4]: bx("ply", 5, 3.18, v, 9.8, 0.16, 0.16, Color(0.4, 0.33, 0.26), {solid = false}); bx("ply", 0.2, 1.6, v, 0.14, 3.2, 0.14, Color(0.4, 0.33, 0.26), {solid = false}); bx("ply", 9.8, 1.6, v, 0.14, 3.2, 0.14, Color(0.4, 0.33, 0.26), {solid = false})
	box_(at(9.0, 3.0), Vector3(1.2, 1.0, 1.2), 0.1); box_(at(9.1, 9.8), Vector3(1.3, 1.1, 1.3), -0.1); box_(at(9.0, 9.8, 1.1), Vector3(0.8, 0.7, 0.8), 0.2); barrel(at(0.8, 6.4), OLIVE); barrel(at(5.0, 12.9), RUST); tire(at(5.1, 0.8)); tire(at(5.1, 0.8, 0.2)); bx("ply", 5.0, 0.5, 7.0, 2.4, 1.0, 0.9, Color(0.5, 0.42, 0.33), {kind = "wood", low = true}); lamp(at(5, 7, 2.95), {tone = Color(1.0, 0.70, 0.36), far = 9.0, much = 2.8, wide = 0.5, flick = 0.25}); under = Transform3D.IDENTITY
	# a plank fence, then up on the long dock beside the rails and off its end
	for i in 14: box("ply", Vector3(2.35 + i * 0.82, 0.52 + luck.randf_range(-0.03, 0.05), -110.0), Vector3(0.76, 1.06, 0.05), Color(0.5, 0.42, 0.34) * luck.randf_range(0.8, 1.15), {low = true}); for y: float in [0.3, 0.85]: box("ply", Vector3(7.7, y, -109.94), Vector3(11.4, 0.10, 0.06), Color(0.42, 0.35, 0.28), {solid = false, low = false})
	box("concrete", Vector3(4.6, DOCK * 0.5, -137.0), Vector3(5.4, DOCK, 34.0), STONE * 0.8); box("paint", Vector3(2.0, DOCK + 0.01, -137.0), Vector3(0.16, 0.03, 34.0), OCHRE * 1.3, {solid = false, low = false}); box_(Vector3(5.6, DOCK, -129.0), Vector3(1.2, 1.0, 1.2), 0.2); box_(Vector3(6.0, DOCK, -141.0), Vector3(1.3, 0.9, 1.1), -0.2); fence_(Vector3(7.4, 0, -122), Vector3(7.4, 0, -156)); box_(Vector3(3.6, 0, -119.0), Vector3(2.6, 0.56, 1.0), 0.0)
	fence_(Vector3(1.55, 0, -160), Vector3(13.6, 0, -160))
# ---- what goes by while they sit on the train
func country() -> void:
	grid = 60.0
	for i in 18: var z := 92.0 + i * 23.0; var x := 7.4 + (i % 3) * 0.2; box("ply", Vector3(x, 4.0, z), Vector3(0.26, 8.0, 0.26), Color(0.36, 0.30, 0.26), {solid = false, skirt = false}); for y: float in [7.4, 6.8]: box("ply", Vector3(x, y, z), Vector3(2.2, 0.14, 0.14), Color(0.36, 0.30, 0.26), {solid = false, skirt = false, low = false}); for q: float in [-0.95, 0.95]: box("paint", Vector3(x + q, 7.44, z + 11.5), Vector3(0.025, 0.025, 23.0), Color(0.15, 0.15, 0.16), {solid = false, skirt = false, low = false})
	for i in 90: var z := luck.randf_range(80, 500); var x := luck.randf_range(4.5, 60) * (1.0 if luck.randf() < 0.55 else -1.0); var h := luck.randf_range(0.3, 1.3) * (1.0 + absf(x) * 0.03); box("dirt", Vector3(x, h * 0.3, z), Vector3(h * 1.6, h, h * 1.3), Color(0.46, 0.40, 0.38) * luck.randf_range(0.7, 1.1), {yaw = luck.randf() * TAU, pitch = luck.randf_range(-0.3, 0.3), roll = 0.2, solid = false, skirt = false})
	# a crossing with its lights going, a board that says where this line used to go, a water tower
	for x: float in [4.4, -4.4]: box("paint", Vector3(x, 1.7, 316), Vector3(0.14, 3.4, 0.14), Color(0.8, 0.8, 0.78), {solid = false, skirt = false}); for r: float in [-0.7, 0.7]: box("paint", Vector3(x, 3.2, 316.1), Vector3(1.5, 0.18, 0.04), Color(0.9, 0.9, 0.88), {roll = r, solid = false, skirt = false, low = false}); for s: float in [-0.35, 0.35]: var g := glow(Color(1.0, 0.10, 0.05), 1.0, 0.7); g.position = Vector3(x + s, 2.4, 316.2); add_child(g); spin.append([g, s > 0])
	box("asphalt", Vector3(0, 0.02, 316), Vector3(90, 0.06, 6.0), Color(0.5, 0.5, 0.52), {solid = false, skirt = false, low = false}); put("wagon", Vector3(8.6, 0, 317.4), PI / 2, Color(0.5, 0.2, 0.16), 0.2); lamp(Vector3(6.0, 1.0, 317.0), {tone = Color(1.0, 0.9, 0.7), far = 8.0, much = 2.2, wide = 0.8})
	for x: float in [7.6, 14.4]: box("ply", Vector3(x, 2.0, 236.0), Vector3(0.26, 4.0, 0.26), Color(0.36, 0.30, 0.26), {solid = false}); box("ply", Vector3(11, 4.6, 236.1), Vector3(9.0, 3.6, 0.12), Color(0.80, 0.74, 0.60), {solid = false, skirt = false, low = false})
	sign_("HALCYON LANE", Vector3(11, 5.4, 236.18), 0.0, 1.05, Color("a5321f")); sign_("A STREET LIKE YOURS", Vector3(11, 4.4, 236.18), 0.0, 0.62, Color("23201c")); sign_("4 MILES", Vector3(11, 3.4, 236.18), 0.0, 0.62, Color("23201c")); lamp(Vector3(11, 7.0, 237.8), {tone = Color(1.0, 0.86, 0.62), far = 9.0, much = 3.4, wide = 0.7, flick = 0.5}); grid = 15.0
func hills() -> void: super()
func far_away() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var noise := FastNoiseLite.new(); noise.seed = 21      # table mountains, darker than the sky
	for lay: Array in [[900.0, 120.0, Color(0.085, 0.115, 0.165), 3.0], [640.0, 62.0, Color(0.050, 0.070, 0.105), 5.0]]:
		var n := 150; var prev := []
		for i in n + 1:
			var a := TAU * i / n; var o := Vector3(cos(a), 0, sin(a)); var f := noise.get_noise_2d(o.x * lay[3] * 60.0, o.z * lay[3] * 60.0); var h: float = lay[1] * (0.16 + 0.84 * smoothstep(0.02, 0.10, f) + 0.12 * f); var now := [o * lay[0] + Vector3(0, -6, 100), o * lay[0] + Vector3(0, h, 100)]; if i > 0: for p: Vector3 in [prev[0], now[1], now[0], prev[0], prev[1], now[1]]: st.set_color(lay[2]); st.add_vertex(p)
			prev = now
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.vertex_color_use_as_albedo = true; k.cull_mode = BaseMaterial3D.CULL_DISABLED; k.disable_fog = true; m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	for i in 14: var g := glow(Color(1.0, 0.70, 0.36) if i % 4 else Color(0.8, 0.9, 1.0), 0.9, luck.randf_range(1.6, 2.6)); g.position = Vector3(-34 + i * 6.2, luck.randf_range(3, 9), -470); add_child(g)      # the street, far off
# ---- the mast. It has stood since the test, and it still tells the street what time it is.
func make_mast() -> void:
	add_child(mast); mast.position = MAST + Vector3(0, 0, -1.25); mast.wet = true; var red := Color(0.62, 0.16, 0.10); var white := Color(0.78, 0.77, 0.74); var H := 27.0
	for i in 9:
		var y0 := i * 3.0; var w0 := lerpf(1.25, 0.28, y0 / H); var w1 := lerpf(1.25, 0.28, (y0 + 3.0) / H); var c := red if i % 2 == 0 else white
		for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: strut(Vector3(x * w0, y0, 1.25 + z * w0), Vector3(x * w1, y0 + 3.0, 1.25 + z * w1), 0.11 if i < 5 else 0.08, c)
		for s: float in [-1.0, 1.0]: strut(Vector3(-w0, y0, 1.25 + s * w0), Vector3(w1, y0 + 3.0, 1.25 + s * w1), 0.05, c); strut(Vector3(w0, y0, 1.25 + s * w0), Vector3(-w1, y0 + 3.0, 1.25 + s * w1), 0.05, c); strut(Vector3(s * w0, y0, 1.25 - w0), Vector3(s * w1, y0 + 3.0, 1.25 + w1), 0.05, c); strut(Vector3(s * w0, y0, 1.25 + w0), Vector3(s * w1, y0 + 3.0, 1.25 - w1), 0.05, c)
	for q: Array in [[18.0, 0.7], [21.5, 0.55], [24.0, 0.45]]: mast.lathe("paint", Transform3D(Basis(Vector3.RIGHT, PI / 2 * 0.95), Vector3(0.5, q[0], 1.6)), [[0.0, 0.0, 0.6], [q[1], 0.18, 1.0], [q[1] * 1.04, 0.24, 1.1], [q[1] * 0.9, 0.20, 0.7], [0.0, 0.05, 0.6]], 18, white, false)
	for x: float in [-1.25, 1.25]: for z: float in [0.0, 2.5]: mast.hull(Vector3(x, 1.5, z), Vector3(0.2, 3.0, 0.2))
	mast.finish(); beacon = glow(Color(1.0, 0.10, 0.05), 1.3, 2.4); beacon.position = Vector3(0, H + 0.4, 1.25); mast.add_child(beacon)
	for p: Vector3 in [Vector3(15.75, 0.12, -32.15), Vector3(18.25, 0.12, -32.15), Vector3(15.75, 0.12, -34.65), Vector3(18.25, 0.12, -34.65)]: box("concrete", p, Vector3(0.8, 0.30, 0.8), STONE)
	finish()
func strut(a: Vector3, b: Vector3, w: float, c: Color) -> void: var d := b - a; mast.box("paint", (a + b) * 0.5, Vector3(w, d.length(), w), c, mast.g({pitch = asin(clampf(d.z / d.length(), -1, 1)), roll = -atan2(d.x, d.y)}))
func fall_mast(dt: float) -> void:                 # slowly, then not slowly at all
	if fell < 0.0: return
	fell += dt; var u := clampf(fell / 3.1, 0.0, 1.0); var a := deg_to_rad(86.0) * pow(u, 2.6); if u >= 1.0: a += deg_to_rad(1.6) * exp(-(fell - 3.1) * 3.0) * -absf(cos((fell - 3.1) * 7.0))
	mast.rotation.x = -a
func set_mast(down: bool) -> void:
	fell = 99.0 if down else -1.0; mast.rotation.x = -deg_to_rad(86.0) if down else 0.0; mast.process_mode = Node.PROCESS_MODE_INHERIT; for b: StaticBody3D in mast.bodies.values(): b.collision_layer = 0 if down else LAYER
	set_gate(down); beacon.visible = not down
func set_gate(open_: bool) -> void: gate.visible = not open_; gate_body.collision_layer = 0 if open_ else LAYER
func set_door(open_: bool) -> void: door.rotation.y = 1.9 if open_ else 0.0; door_body.collision_layer = 0 if open_ else LAYER

# ---- the train they came with
func make_train() -> void:
	add_child(train); var z := 0.0
	for q: Array in [["flat", SOOT, "HW 058"], ["nine", RUST * 1.1, "HW 009"], ["tank", STONE * 0.8, "WATER"], ["box", OLIVE, "HW 160"], ["box", TEAL, "HW 161"], ["engine", Color(0.16, 0.24, 0.30), "47"]]:
		var c := Rolling.new(); train.add_child(c); c.make(q[0], q[1], q[2]); var l: float = Rolling.LONG[q[0]]; z = z - l * 0.5 if cars.size() > 0 else 0.0; c.position.z = z; z -= l * 0.5 + 0.35; cars.append(c)
	var f: Node3D = cars[0]; var load_ := Rolling.new(); f.add_child(load_); load_.wet = true; load_.crate(Vector3(0.1, DECK, 4.6), Vector3(1.9, 1.5, 1.6), 0.0, Color(0.55, 0.5, 0.42)); load_.crate(Vector3(-0.75, DECK, -4.8), Vector3(1.0, 1.0, 1.2), 0.05, Color(0.55, 0.5, 0.42)); load_.finish()
	var e: Node3D = cars[-1]; var s := SpotLight3D.new(); s.position = Vector3(0, 3.95, -5.9); s.spot_range = 46.0; s.spot_angle = 22.0; s.light_energy = 6.0; s.light_color = Color(1.0, 0.93, 0.78); e.add_child(s); var g := glow(Color(1.0, 0.93, 0.78), 1.3, 2.2); g.position = Vector3(0, 3.9, -5.95); e.add_child(g); var c := cone(24.0, 6.0, Color(1.0, 0.9, 0.7), 0.10); c.position = g.position; c.basis = Basis(Vector3.RIGHT, PI / 2 - 0.06); e.add_child(c)
	var red := glow(Color(1.0, 0.08, 0.04), 1.0, 0.6); red.position = Vector3(1.1, 1.5, 6.3); f.add_child(red)
	slab = StaticBody3D.new(); slab.collision_layer = LAYER * 2; slab.collision_mask = 0; slab.set_meta("kind", "none"); var sh := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(2.6, 0.2, 520.0); sh.shape = b; slab.add_child(sh); slab.position = Vector3(0, DECK - 0.1, 300.0); add_child(slab); set_train(60.0)
func set_train(z: float) -> void: tail = z; train.position = Vector3(0, 0, z)
func set_slab(on: bool) -> void: slab.collision_layer = LAYER * 2 if on else 0

# ---- one picture
func strike(big := 1.0) -> void: bolt = big; bolts += 1; var a := luck.randf() * TAU; sky_.set_shader_parameter("bolt_at", Vector3(cos(a), luck.randf_range(0.18, 0.4), sin(a))); sky_.set_shader_parameter("seed", luck.randf() * 40.0); bolt_far = luck.randf_range(0.4, 2.2)
func step(dt: float) -> void:
	clock += dt; bolt_in -= dt; bolt = maxf(0.0, bolt - dt * (2.2 if bolt > 0.4 else 0.9)); if bolt_in <= 0.0: bolt_in = luck.randf_range(5.0, 13.0); strike(luck.randf_range(0.5, 1.0))
	var f := bolt * (0.55 + 0.45 * sin(clock * 61.0)) if bolt > 0.0 else 0.0; sky_.set_shader_parameter("bolt", f); sun.light_energy = 1.15 + f * 3.0; env.ambient_light_energy = 1.55 + f * 1.2
	train.position.z = tail; fall_mast(dt); wet_.set_shader_parameter("ride", 0.0); beacon_t += dt; if fell < 0.0: beacon.visible = fmod(beacon_t, 1.6) < 0.8
	fire.light_energy = 2.8 + 0.7 * sin(clock * 11.0) + 0.5 * sin(clock * 17.3); for q: Array in spin: q[0].visible = (fmod(clock, 1.1) < 0.55) == q[1]
	var cam := get_viewport().get_camera_3d(); var eye := cam.global_position if cam else Vector3.ZERO
	for q: Dictionary in lamps:
		var k: float = q.on; if q.flick > 0.0 and sin(clock * 7.0 + q.at.x) + sin(clock * 13.7 + q.at.z) > 2.0 - q.flick * 1.6: k *= 0.25
		var l: Light3D = q.parts[0]; var near_: bool = q.lit and eye.distance_to(q.at) < 74.0; l.visible = near_ and k > 0.02; l.light_energy = q.much * k; for i in range(1, q.parts.size()): q.parts[i].visible = q.lit and k > 0.3
func power(group: String, on: bool) -> void: for q: Dictionary in lamps: if q.group == group: q.lit = on
