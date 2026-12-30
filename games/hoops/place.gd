extends Node3D
# The court and what stands around it, at two hours of the day.
const C = preload("court.gd")
const Kit = preload("kit.gd")
const SH := {floor = preload("floor.gdshader"), fence = preload("fence.gdshader"), wall = preload("wall.gdshader"), city = preload("city.gdshader"), sky = preload("sky.gdshader"), net = preload("net.gdshader"), glass = preload("glass.gdshader"), leaf = preload("leaf.gdshader"), ball = preload("ball.gdshader")}
const Person = preload("person.gd")
const ORDER := ["golden", "night"]
const ALL := {
	golden = {name = "9TH STREET BLACKTOP", line = "Late sun on black paint. Chain net.", mural = "9TH ST", floor_word = "9TH STREET", top = "3f5f96", low = "f2b27c", sun_c = "ffcf8a", sun_at = Vector3(0.80, 0.34, -0.42), stars = 0.0, light = "ffc98c", power = 2.35, turn = Vector3(-0.56, 2.05, 0), amb = "8fa6d6", amb_e = 0.62, haze = "d9a27c", body = "4a4450", town_sun = "a8683c", lit = 0.07, field = "131a26", lane = "43100f", ground = "5b5b60", pool = 0.0, wet = 0.0, brick = "6d4238", fog = "d9a987", back = "a9c2ff", back_e = 0.75, fill = "c3d2f7", fill_e = 0.46, exposure = 1.14, glass = "b9c6e2", windows = 0.03},
	night = {name = "THE CAGE AT MIDNIGHT", line = "Floodlights, wet black paint, chain net.", mural = "THE CAGE", floor_word = "THE CAGE", top = "050710", low = "2a2436", sun_c = "c8d0e8", sun_at = Vector3(0.5, 0.45, -0.7), stars = 1.0, light = "fff0dc", power = 1.7, turn = Vector3(-1.05, 2.55, 0), amb = "828aa6", amb_e = 0.60, haze = "2b2637", body = "15151f", town_sun = "000000", lit = 0.34, field = "101217", lane = "1d2027", ground = "4a4b52", pool = 1.0, wet = 0.8, brick = "4a2f2b", fog = "1b1a26", back = "a9c4ff", back_e = 0.55, fill = "b9c8f0", fill_e = 0.22, exposure = 1.08, glass = "9aa8cc", windows = 0.30}}
var env := Environment.new()
var sun := DirectionalLight3D.new()
var rim_light := DirectionalLight3D.new(); var fill := DirectionalLight3D.new()      # only for people and the ball (layer 2): an edge of light from behind the hoop, and a little from the front
var floor_ := ShaderMaterial.new()
var net := ShaderMaterial.new()
var ball_skin := ShaderMaterial.new()
var ball := MeshInstance3D.new()
var shade := MeshInstance3D.new()
var dims: Array = []             # everything that goes dark
var lamps: Array = []; var bulbs: StandardMaterial3D; var spots: Array = []
var neon: Array = []             # what shines when the lights are out
var rim := MeshInstance3D.new()
var board := MeshInstance3D.new()
var kick := 0.0
var bend := 0.0                  # the rim gives under a dunk
var clock := 0.0
var dark := 0.0
var now := "golden"
var flash := Color.BLACK
var turn := preload("spin.gd").new()
var trail: Array = []
var ribbon := MeshInstance3D.new()
var ribbon_skin := StandardMaterial3D.new()

static func grain() -> Texture2D:
	var img := Image.create(256, 256, false, Image.FORMAT_L8); var r := RandomNumberGenerator.new(); r.seed = 11; var f := PackedFloat32Array(); f.resize(65536)
	for o in [[8, 0.30], [16, 0.24], [32, 0.18], [64, 0.14], [128, 0.10], [256, 0.12]]:
		var n: int = o[0]; var g := PackedFloat32Array(); g.resize(n * n)
		for i in n * n: g[i] = r.randf()
		for y in 256:
			var v := y * n / 256.0; var yi := int(v); var fy := v - yi; fy = fy * fy * (3.0 - 2.0 * fy); var ya := yi * n; var yb := ((yi + 1) % n) * n
			for x in 256:
				var u := x * n / 256.0; var xi := int(u); var fx := u - xi; fx = fx * fx * (3.0 - 2.0 * fx); var xj := (xi + 1) % n
				f[y * 256 + x] += o[1] * lerpf(lerpf(g[ya + xi], g[ya + xj], fx), lerpf(g[yb + xi], g[yb + xj], fx), fy)
	var b := PackedByteArray(); b.resize(65536)
	for i in 65536: b[i] = clampi(int((f[i] - 0.5) * 420.0 + 128.0), 0, 255)
	img.set_data(256, 256, false, Image.FORMAT_L8, b); img.generate_mipmaps(); return ImageTexture.create_from_image(img)

func flat(c: Color, rough := 0.7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if glow > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
	else: dims.append([m, c])
	return m
func put(mesh: Mesh, skin: Material, at: Vector3, turn := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = skin; i.position = at; i.rotation = turn; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
func box(s: Vector3) -> BoxMesh: var b := BoxMesh.new(); b.size = s; return b
func pipe(r: float, h: float, n := 10) -> CylinderMesh: var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.radial_segments = n; c.rings = 0; return c
func sheet(a: Vector3, right: Vector3, up: Vector3, skin: Material):
	var m := ArrayMesh.new(); var q := []; q.resize(Mesh.ARRAY_MAX); var n := right.cross(up).normalized(); var w := right.length(); var h := up.length()
	q[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, a + right, a + right + up, a + up]); q[Mesh.ARRAY_NORMAL] = PackedVector3Array([n, n, n, n]); q[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]); var t := right.normalized(); q[Mesh.ARRAY_TANGENT] = PackedFloat32Array([t.x, t.y, t.z, 1, t.x, t.y, t.z, 1, t.x, t.y, t.z, 1, t.x, t.y, t.z, 1]); q[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2]); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q); return put(m, skin, Vector3.ZERO, Vector3.ZERO, false)
func mat(kind: String, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = SH[kind]; for k in o: m.set_shader_parameter(k, o[k])
	dims.append([m, null]); return m

func build(which: String):
	now = which; var p: Dictionary = ALL[which]; var gr := grain(); var night: bool = which == "night"; var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sky := Sky.new(); var sm := mat("sky", {top = Color(p.top), low = Color(p.low), sun_c = Color(p.sun_c), sun_at = p.sun_at, stars = p.stars}); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_64; sky.process_mode = Sky.PROCESS_MODE_QUALITY; env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.35 if not night else 0.0; env.ambient_light_color = Color(p.amb); env.ambient_light_energy = p.amb_e; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 3.2; env.tonemap_exposure = p.exposure
	env.fog_enabled = true; env.fog_light_color = Color(p.fog); env.fog_density = 0.0022; env.fog_sky_affect = 0.0; env.adjustment_enabled = true; env.adjustment_contrast = 1.12; env.adjustment_saturation = 1.06
	env.glow_enabled = true; env.glow_intensity = 0.45; env.glow_strength = 0.9; env.glow_bloom = 0.0; env.glow_hdr_threshold = 0.92; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	sun.rotation = p.turn; sun.light_color = Color(p.light); sun.light_energy = p.power; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 24.0; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.8; sun.shadow_blur = 1.8; add_child(sun)
	rim_light.rotation = Vector3(-0.50, PI + 0.75, 0); rim_light.light_color = Color(p.back); rim_light.light_energy = p.back_e
	fill.rotation = Vector3(-0.42, 0.45, 0); fill.light_color = Color(p.fill); fill.light_energy = p.fill_e
	for l in [rim_light, fill]: l.shadow_enabled = false; l.light_cull_mask = 2; l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(l)
	ball.layers = 3
	floor_.shader = SH.floor; for k in ["ground", "field", "lane"]: floor_.set_shader_parameter(k, Color(p[k]))
	floor_.set_shader_parameter("pool", p.pool); floor_.set_shader_parameter("wet", p.wet); floor_.set_shader_parameter("grain", gr); floor_.set_shader_parameter("stones", Person.picture("res://people/ground.jpg")); dims.append([floor_, null]); var pl := PlaneMesh.new(); pl.size = Vector2(19.6, 18.4); put(pl, floor_, Vector3(0, 0, 5.8), Vector3.ZERO, false)
	var street := PlaneMesh.new(); street.size = Vector2(200, 200); put(street, flat(Color(p.ground) * 0.24, 0.95), Vector3(0, -0.06, 40), Vector3.ZERO, false)
	# ---- walls and fence
	var wall := mat("wall", {brick = Color(p.brick), grain = gr, wash = Color("ffb870") if night else Color.BLACK}); var house := mat("wall", {brick = Color(p.brick).lerp(Color(0.34, 0.27, 0.25), 0.35), grain = gr, windows = p.windows, tall = 14.0}); var plain := mat("wall", {brick = Color(p.brick).lerp(Color(0.5, 0.48, 0.5), 0.6), grain = gr, plain = 1.0})
	sheet(Vector3(-10.0, 0, -3.35), Vector3(20, 0, 0), Vector3(0, 4.6, 0), wall); put(box(Vector3(20.3, 0.16, 0.5)), flat(Color("6b655e"), 0.9), Vector3(0, 4.66, -3.5), Vector3.ZERO, false)
	var word: String = p.mural; var tone := [Color("9c9184"), Color("7d2a24"), Color("9c9184"), Color("9a7430")]; var gap := minf(1.95, 14.6 / word.length())
	for k in word.length(): sprayed(word[k], Vector3((k + 0.5 - word.length() * 0.5) * gap, 2.45 + 0.10 * sin(k * 2.0), -3.31), Vector3(0, 0, 0.05 * sin(k * 3.1)), 640, tone[(k / 2) % 4], 0.0050, 0.62 if not night else 0.42)
	# stencilled on the paint, read from behind the ball
	var fw := sprayed(p.floor_word, Vector3(0, 0.012, 9.45), Vector3(-PI / 2, 0, 0), 300, Color("cfcac0"), 0.0050); fw.outline_size = 0; fw.modulate.a = 0.50 if not night else 0.38; dims[-1][1] = fw.modulate
	sprayed("NO BLOOD NO FOUL", Vector3(-7.6, 1.0, -3.30), Vector3(0, 0, 0.04), 130, Color("a09788"), 0.0036, 0.6); sprayed("KING OF THE COURT", Vector3(7.3, 3.7, -3.30), Vector3(0, 0, -0.03), 115, Color("a09788"), 0.0036, 0.6)
	var mesh := mat("fence", {wire = Color("70757c") if not night else Color("7f88a0")}); var steel := flat(Color("6d737c"), 0.45, 0.5); var hi := 4.2
	sheet(Vector3(-9.75, 0, 14.95), Vector3(0, 0, -18.3), Vector3(0, hi, 0), mesh); sheet(Vector3(9.75, 0, -3.35), Vector3(0, 0, 18.3), Vector3(0, hi, 0), mesh); sheet(Vector3(9.75, 0, 14.95), Vector3(-19.5, 0, 0), Vector3(0, hi, 0), mesh)
	for s in [-1.0, 1.0]:
		for k in 7: put(pipe(0.035, hi), steel, Vector3(9.80 * s, hi / 2, -3.3 + k * 3.04), Vector3.ZERO, false)
		for y in [0.06, hi]: put(pipe(0.028, 18.3), steel, Vector3(9.80 * s, y, 5.8), Vector3(PI / 2, 0, 0), false)
	# ---- the hoop
	var iron := flat(Color("3b4048"), 0.5, 0.4); put(pipe(0.085, 3.3, 14), iron, Vector3(0, 1.65, -2.15)); put(box(Vector3(0.13, 0.13, 1.75)), iron, Vector3(0, 3.28, -1.32), Vector3(-0.09, 0, 0)); put(box(Vector3(0.10, 0.10, 1.5)), iron, Vector3(0, 2.90, -1.42), Vector3(-0.42, 0, 0)); var pad := flat(Color(p.lane), 0.8); put(box(Vector3(0.34, 1.9, 0.34)), pad, Vector3(0, 0.98, -2.12))
	put(box(Vector3(1.0, 0.7, 0.05)), iron, Vector3(0, 3.40, -0.46)); board.mesh = box(Vector3(C.BOARD.x * 2, C.BOARD.y * 2, 0.045)); board.material_override = mat("glass", {sky = Color(p.glass), size = Vector2(C.BOARD.x, C.BOARD.y)}); board.position = Vector3(0, C.BOARD_Y, C.BOARD_Z - 0.022); add_child(board)
	var frame := flat(Color(p.lane) * 0.9, 0.6); neon.append(frame); for s in [-1, 1]: put(box(Vector3(0.05, 1.10, 0.06)), frame, Vector3(s * C.BOARD.x, C.BOARD_Y, C.BOARD_Z - 0.02)); put(box(Vector3(1.87, 0.05, 0.06)), frame, Vector3(0, C.BOARD_Y + s * C.BOARD.y, C.BOARD_Z - 0.02))
	var ring := TorusMesh.new(); ring.inner_radius = C.RIM_R - 0.004; ring.outer_radius = C.RIM_R + 0.018; ring.rings = 40; ring.ring_segments = 10; rim.mesh = ring; rim.material_override = flat(Color("ff4a14"), 0.4, 0.2); neon.append(rim.material_override); rim.position = C.RIM; add_child(rim); var arm := MeshInstance3D.new(); arm.mesh = box(Vector3(0.14, 0.05, 0.17)); arm.material_override = rim.material_override; arm.position = Vector3(0, -0.012, -0.30); rim.add_child(arm)
	var nm := ArrayMesh.new(); var ni := MeshInstance3D.new(); chains(nm); net.shader = SH.net; dims.append([net, null]); ni.mesh = nm; ni.material_override = net; rim.add_child(ni)
	# ---- lamps, bench, things left lying about
	for s in [-1.0, 1.0]:
		for z in [-1.0, 11.5]:
			put(pipe(0.07, 8.4), iron, Vector3(11.0 * s, 4.2, z), Vector3.ZERO, false); put(box(Vector3(1.3, 0.75, 0.22)), iron, Vector3(10.75 * s, 8.4, z), Vector3(0.5, -s * 1.1, 0), false)
			for k in 6: var m := flat(Color(1, 0.96, 0.86), 0.5, 0.0, 5.0 if night else 0.9); lamps.append(m); var b := put(box(Vector3(0.34, 0.28, 0.05)), m, Vector3.ZERO, Vector3.ZERO, false); b.transform = Transform3D(Basis.from_euler(Vector3(0.5, -s * 1.1, 0)), Vector3(10.75 * s, 8.4, z)) * Transform3D(Basis.IDENTITY, Vector3(-0.42 + (k % 3) * 0.42, -0.17 + (k / 3) * 0.34, 0.12))
	# at night every lamp has its own colour on whoever runs through its light, the same pools the floor is painted with
	if night:
		for s in [-1.0, 1.0]:
			for z in [0.0, 1.0]: var sl := SpotLight3D.new(); sl.position = Vector3(10.75 * s, 8.4, lerpf(-1.0, 11.5, z)); sl.light_color = Color("ffcf90") if s < 0 else Color("a9c8ff"); sl.light_energy = 5.0; sl.spot_range = 17.0; sl.spot_attenuation = 0.5; sl.spot_angle = 30.0; sl.spot_angle_attenuation = 1.2; sl.shadow_enabled = false; sl.light_cull_mask = 2; add_child(sl); sl.look_at(Vector3(3.9 * s, 0.8, lerpf(1.7, 8.6, z))); spots.append(sl)
	var wood := flat(Color("7a5534"), 0.85)
	for z in [2.0, 6.4]:
		for k in 3: put(box(Vector3(0.14, 0.045, 2.4)), wood, Vector3(-8.95 + k * 0.17, 0.46, z)); put(box(Vector3(0.04, 0.13, 2.4)), wood, Vector3(-9.10, 0.66 + k * 0.16, z)) if k < 2 else null
		for q in [-0.95, 0.95]: put(box(Vector3(0.48, 0.46, 0.07)), iron, Vector3(-8.80, 0.23, z + q))
	put(box(Vector3(0.62, 0.30, 0.22)), flat(Color("22252b"), 0.5), Vector3(-8.8, 0.64, 2.6), Vector3(0, 1.5, 0)); for q in [-0.18, 0.18]: put(pipe(0.10, 0.02, 18), flat(Color("8d939c"), 0.3, 0.5), Vector3(-8.68, 0.64, 2.6 + q), Vector3(0, 0, PI / 2), false)
	put(pipe(0.30, 0.85, 16), flat(Color("4b5a4c"), 0.6, 0.2), Vector3(8.7, 0.42, -2.6)); put(box(Vector3(0.55, 0.32, 0.36)), flat(Color("c9362b"), 0.6), Vector3(8.8, 0.16, 6.0), Vector3(0, 0.3, 0)); put(box(Vector3(0.56, 0.07, 0.37)), flat(Color("efeeea"), 0.6), Vector3(8.8, 0.35, 6.0), Vector3(0, 0.3, 0))
	# ---- the block behind it
	var town := mat("city", {body = Color(p.body), haze = Color(p.haze), lit = p.lit, sun = Color(p.town_sun), sun_at = p.sun_at}); var r := RandomNumberGenerator.new(); r.seed = 23; var bag := SurfaceTool.new(); bag.begin(Mesh.PRIMITIVE_TRIANGLES); bag.set_color(Color.WHITE)
	var block := func (at: Vector3, size: Vector3, own: float): var bx := box(size).get_mesh_arrays(); for q in bx[Mesh.ARRAY_INDEX]: bag.set_color(Color(own, 0, 0)); bag.set_normal(bx[Mesh.ARRAY_NORMAL][q]); bag.add_vertex(bx[Mesh.ARRAY_VERTEX][q] + at)
	for k in 84:
		var t := TAU * k / 84.0 + r.randf() * 0.05; var d := r.randf_range(34, 62) if k % 3 else r.randf_range(80, 135); var hgt := r.randf_range(9, 24) if k % 3 else r.randf_range(28, 74); if cos(t) > 0.3 and k % 3: hgt *= 0.6
		var wide := Vector3(r.randf_range(9, 17), hgt, r.randf_range(9, 17)); var own := r.randf_range(0.0, 0.49) if k % 3 else r.randf_range(0.2, 0.99); var at := Vector3(sin(t) * d, hgt / 2 - 0.2, -cos(t) * d); block.call(at, wide, own)
		# a cornice on the old houses, a smaller top on the towers, and things on the roofs
		var top := Vector3(at.x, hgt - 0.2, at.z)
		if own < 0.5: block.call(top, Vector3(wide.x + 0.9, 0.7, wide.z + 0.9), own); block.call(top + Vector3(wide.x * 0.22, 1.3, 0), Vector3(2.4, 2.4, 2.8), own)
		else: block.call(top + Vector3(0, 3.0, 0), Vector3(wide.x * 0.6, 6.0, wide.z * 0.6), own); block.call(top + Vector3(0, 8.5, 0), Vector3(0.35, 6.0, 0.35), own)
		if k % 6 == 1: for q in 4: block.call(top + Vector3(-2.0 + (q % 2) * 1.5, 1.4, -0.7 + (q / 2) * 1.5), Vector3(0.18, 3.0, 0.18), own) if q else block.call(top + Vector3(-1.25, 4.2, 0.05), Vector3(2.3, 2.7, 2.3), 0.01)
	put(bag.commit(), town, Vector3.ZERO, Vector3.ZERO, false); sheet(Vector3(-30, 0, -9.5), Vector3(19, 0, 0), Vector3(0, 14, 0), house); sheet(Vector3(13, 0, -9.5), Vector3(20, 0, 0), Vector3(0, 9, 0), plain); sheet(Vector3(-19, 0, 30), Vector3(0, 0, -34), Vector3(0, 14, 0), house); sheet(Vector3(19, 0, -8), Vector3(0, 0, 34), Vector3(0, 14, 0), house)
	trees(night); string_of_lights(night)
	# ---- the ball
	var sp := SphereMesh.new(); sp.radius = C.BALL_R; sp.height = C.BALL_R * 2; sp.radial_segments = 40; sp.rings = 20; ball.mesh = sp; ball_skin.shader = SH.ball; ball.material_override = ball_skin; add_child(ball)
	var bl := QuadMesh.new(); bl.size = Vector2(1, 1); shade.mesh = bl; shade.rotation.x = -PI / 2; var sk := StandardMaterial3D.new(); sk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sk.albedo_texture = disc(); sk.albedo_color = Color(0, 0, 0, 0.5); shade.material_override = sk; shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(shade)
	ribbon_skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ribbon_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; ribbon_skin.vertex_color_use_as_albedo = true; ribbon_skin.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; ribbon_skin.cull_mode = BaseMaterial3D.CULL_DISABLED; ribbon.material_override = ribbon_skin; ribbon.mesh = ImmediateMesh.new(); ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ribbon)

# Two street trees behind the fence: most of their work is the broken shade they throw over the edge of the court.
func trees(night: bool):
	var r := RandomNumberGenerator.new(); r.seed = 5; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var wood := SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spot: Vector3 in [Vector3(12.8, 0, -4.6), Vector3(12.4, 0, 6.4), Vector3(-5.2, 0, -6.6), Vector3(4.6, 0, -7.2), Vector3(-12.6, 0, 3.0)]:
		var high := r.randf_range(4.6, 5.6); var limb := func (a: Vector3, b: Vector3, w: float): var c := pipe(w, a.distance_to(b), 6); c.top_radius = w * 0.55; var y := (b - a).normalized(); var x := y.cross(Vector3(0.31, 0.1, 0.94)).normalized(); wood.append_from(c, 0, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))
		var fork := spot + Vector3(0, high * 0.55, 0); limb.call(spot, fork, 0.17)
		for k in 6:
			var heart := spot + Vector3(cos(k * 1.05 + 0.4) * r.randf_range(0.9, 1.7), high + r.randf_range(-0.5, 1.3), sin(k * 1.05 + 0.4) * r.randf_range(0.9, 1.7)); limb.call(fork, heart, 0.07); var big := r.randf_range(0.9, 1.35)
			for q in 26:
				var way := Vector3(r.randfn(), r.randfn() * 0.8, r.randfn()).normalized(); var at := heart + way * big * pow(r.randf(), 0.45); var side := Vector3(r.randfn(), r.randfn(), r.randfn()).cross(way).normalized() * 0.42; var up := side.cross((way + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.5).normalized()).normalized() * 0.42; var n := (way + Vector3(0, 0.35, 0)).normalized(); var c := Color(0.55 + 0.45 * clampf((at.y - high + 1.0) / 2.5, 0, 1) * r.randf_range(0.8, 1.1), 1, 0); var own := Vector2(r.randi() % 50, r.randi() % 50)
				for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_normal(n); st.set_color(c); st.set_uv(v); st.set_uv2(own); st.add_vertex(at + side * (v.x * 2 - 1) + up * (v.y * 2 - 1))
	put(st.commit(), mat("leaf", {leaf = Color("4a5a22") if not night else Color("26331f"), glow = Color("8a6a18") if not night else Color("10160a")}), Vector3.ZERO, Vector3.ZERO, not night); put(wood.commit(), flat(Color("3a2c22"), 0.9), Vector3.ZERO, Vector3.ZERO, not night)
# Bulbs on a wire along the wall and the fences.
func string_of_lights(night: bool):
	var glow := SurfaceTool.new(); glow.begin(Mesh.PRIMITIVE_TRIANGLES); var wire := SurfaceTool.new(); wire.begin(Mesh.PRIMITIVE_TRIANGLES); var bulb := SphereMesh.new(); bulb.radius = 0.055; bulb.height = 0.13; bulb.radial_segments = 6; bulb.rings = 3
	var ends := [Vector3(-9.8, 5.3, 14.8), Vector3(-9.8, 5.3, 8.8), Vector3(-9.8, 5.3, 2.7), Vector3(-9.8, 5.3, -3.4), Vector3(-3.3, 5.3, -3.4), Vector3(3.3, 5.3, -3.4), Vector3(9.8, 5.3, -3.4), Vector3(9.8, 5.3, 2.7), Vector3(9.8, 5.3, 8.8), Vector3(9.8, 5.3, 14.8)]
	for k in ends.size() - 1:
		for q in 9:
			var a: Vector3 = ends[k].lerp(ends[k + 1], q / 9.0) - Vector3(0, 2.4 * (q / 9.0) * (1.0 - q / 9.0), 0); var b: Vector3 = ends[k].lerp(ends[k + 1], (q + 1) / 9.0) - Vector3(0, 2.4 * ((q + 1) / 9.0) * (1.0 - (q + 1) / 9.0), 0); var y := (b - a).normalized(); var x := y.cross(Vector3.UP).normalized(); wire.append_from(pipe(0.008, a.distance_to(b), 3), 0, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)); glow.append_from(bulb, 0, Transform3D(Basis.IDENTITY, a - Vector3(0, 0.07, 0)))
	put(wire.commit(), flat(Color("17171a"), 0.8), Vector3.ZERO, Vector3.ZERO, false); var m := flat(Color("ffc070"), 0.5, 0.0, 3.0 if night else 1.1); bulbs = m; put(glow.commit(), m, Vector3.ZERO, Vector3.ZERO, false)
	for e: Vector3 in ends: put(pipe(0.025, 1.3, 6), flat(Color("2a2c31"), 0.6), Vector3(e.x, 4.75, e.z), Vector3.ZERO, false)

# The net is steel: twelve chains hung crosswise from the ring, every link a real one, turned a quarter against the next.
const DROP := 0.43
static func hang(turn: float, d: float) -> Vector3:
	var r := lerpf(C.RIM_R - 0.004, 0.135, pow(d, 0.80)); return Vector3(cos(turn) * r, -DROP * d, sin(turn) * r)
static func chains(m: ArrayMesh):
	var vs := PackedVector3Array(); var ns := PackedVector3Array(); var uv := PackedVector2Array(); var id := PackedInt32Array(); var n := 12; var rows := 5; var links := 3
	var link := func (a: Vector3, b: Vector3, flat_: bool, d: float):
		var ax := (b - a).normalized(); var out := Vector3(a.x + b.x, 0, a.z + b.z).normalized(); var w := ax.cross(out).normalized() if not flat_ else out; var up := ax.cross(w); var c := (a + b) * 0.5; var hl := a.distance_to(b) * 0.62; var hw := 0.0105; var thick := 0.0030; var at := vs.size(); var big := 7
		for i in big:
			var t := TAU * i / big; var mid := c + ax * cos(t) * hl + w * sin(t) * hw; var o := (ax * cos(t) * 0.6 + w * sin(t)).normalized()
			for j in 3: var q := TAU * j / 3.0; var dir := o * cos(q) + up * sin(q); vs.append(mid + dir * thick); ns.append(dir); uv.append(Vector2(t, d))
		for i in big: for j in 3: var p0 := at + i * 3 + j; var p1 := at + i * 3 + (j + 1) % 3; var q0 := at + ((i + 1) % big) * 3 + j; var q1 := at + ((i + 1) % big) * 3 + (j + 1) % 3; id.append_array([p0, q0, p1, p1, q0, q1])
	for x in n:
		for way: float in [-1.0, 1.0]:
			for y in rows:
				# down in a zigzag, so that neighbours meet at every row
				var t0: float = TAU * (x + 0.5 * way * (y % 2)) / n; var t1: float = TAU * (x + 0.5 * way * ((y + 1) % 2)) / n; var a: Vector3 = hang(t0, y / float(rows)); var b: Vector3 = hang(t1, (y + 1) / float(rows))
				for l in links: link.call(a.lerp(b, l / float(links)), a.lerp(b, (l + 1) / float(links)), l % 2 == 0, (y + (l + 0.5) / links) / rows)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = id; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

static var disc_: Texture2D
static func disc() -> Texture2D:
	if disc_ == null: var g := GradientTexture2D.new(); g.width = 64; g.height = 64; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(0.45, Color(1, 1, 1, 0.62)); g.gradient = gr; disc_ = g
	return disc_
func sprayed(t: String, at: Vector3, turn: Vector3, size: int, c: Color, px: float, thick := 0.92) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = Kit.big(); l.font_size = size; l.pixel_size = px; l.modulate = Color(c, thick); l.outline_size = size / 22; l.outline_modulate = Color(0.06, 0.05, 0.07, thick * 0.55); l.position = at; l.rotation = turn; l.shaded = true; l.double_sided = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; add_child(l); dims.append([l, l.modulate]); return l

func dim(v: float):
	if absf(v - dark) < 0.002: return
	dark = v; var p: Dictionary = ALL[now]
	for q in dims:
		if q[0] is ShaderMaterial: q[0].set_shader_parameter("dark", v)
		elif q[0] is Label3D: q[0].modulate = q[1] * Color(1 - 0.8 * v, 1 - 0.8 * v, 1 - 0.8 * v, 1)
		else: q[0].albedo_color = q[1] * lerpf(1.0, 0.2, v)
	env.ambient_light_energy = p.amb_e * lerpf(1.0, 0.62, v); env.ambient_light_color = Color(p.amb).lerp(Color("5a50c8"), v); sun.light_energy = p.power * lerpf(1.0, 0.62, v); rim_light.light_energy = p.back_e * lerpf(1.0, 0.8, v); fill.light_energy = p.fill_e * lerpf(1.0, 0.3, v); sun.light_color = Color(p.light).lerp(Color("b9c4ff"), v)
	for m in neon: m.emission_enabled = v > 0.01; m.emission = Color("33ffc0") if m != rim.material_override else Color("ff5a20"); m.emission_energy_multiplier = 1.3 * v
	for s in spots: s.light_energy = 5.0 * lerpf(1.0, 0.15, v)
	bulbs.emission_energy_multiplier = (3.0 if now == "night" else 1.1) * (1.0 - 0.9 * v)
	for m in lamps: m.emission_energy_multiplier = (5.0 if now == "night" else 0.9) * (1.0 - v)

func show_ball(p: Vector3, was_held: Dictionary, hands: Array, square: Variant, dt: float, glow: Color, tail: float):
	env.glow_enabled = get_viewport().msaa_3d != Viewport.MSAA_DISABLED      # not in the lighter picture
	clock += dt; ball.position = p; turn.step(was_held, p, hands, dt, square); ball.basis = Basis(turn.q); shade.position = Vector3(p.x, 0.012, p.z); var s := 0.30 + p.y * 0.10; shade.scale = Vector3(s, s, s); shade.material_override.albedo_color.a = clampf(0.62 - p.y * 0.17, 0.10, 0.62)
	ball_skin.set_shader_parameter("glow", Vector3(glow.r, glow.g, glow.b) * glow.a); kick *= exp(-4.2 * dt); bend *= exp(-5.0 * dt); var close := clampf(1.0 - Vector2(p.x, p.z).length() / 0.30, 0, 1) * (1.0 if p.y < 3.2 and p.y > 2.3 else 0.0)
	net.set_shader_parameter("ball", Vector4(p.x, p.y - C.RIM.y, p.z, close)); net.set_shader_parameter("kick", kick); net.set_shader_parameter("time_", clock); flash = flash.lerp(Color.BLACK, 1.0 - exp(-3.0 * dt)); net.set_shader_parameter("flash", flash); rim.rotation.x = bend * 0.20 * cos(clock * 30.0) + bend * 0.10; board.rotation.x = bend * 0.02 * cos(clock * 26.0)
	trail.push_front(p); if trail.size() > 16: trail.pop_back()
	var im: ImmediateMesh = ribbon.mesh; im.clear_surfaces()
	if tail > 0.02 and trail.size() > 3 and get_viewport().get_camera_3d():
		var eye := get_viewport().get_camera_3d().global_position; im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in trail.size():
			var d: Vector3 = trail[mini(k + 1, trail.size() - 1)] - trail[maxi(k - 1, 0)]; var sd := d.cross(eye - trail[k]).normalized() * C.BALL_R * (1.0 - k / float(trail.size())) * 0.95; var c := Color(glow.r, glow.g, glow.b, tail * 0.55 * (1.0 - k / float(trail.size() - 1)))
			im.surface_set_color(c); im.surface_add_vertex(trail[k] + sd); im.surface_set_color(c); im.surface_add_vertex(trail[k] - sd)
		im.surface_end()
