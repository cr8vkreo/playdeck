extends Node3D
# Builds a course and all that stands round it.
const Car := preload("car.gd"); const Shade := preload("shade.gd")
const LOOK := {
	coast = {sun = Vector3(2.5, 1.45, 0.80), amb = Vector3(0.62, 0.56, 0.66), hazecol = Vector3(0.80, 0.50, 0.34), haze = 0.00085, night = 0.0, tone = Vector3(0.128, 0.122, 0.124), kerb = Vector3(0.55, 0.05, 0.03), wet = 0.0, gain = 1.25, shade = 1.0},
	canyon = {sun = Vector3(2.0, 1.70, 1.28), amb = Vector3(0.46, 0.50, 0.62), hazecol = Vector3(0.62, 0.56, 0.54), haze = 0.0007, night = 0.0, tone = Vector3(0.118, 0.106, 0.098), kerb = Vector3(0.55, 0.05, 0.03), wet = 0.0, gain = 1.2, shade = 1.0},
	neon = {sun = Vector3(0.0, 0.0, 0.0), amb = Vector3(0.10, 0.08, 0.15), hazecol = Vector3(0.070, 0.036, 0.075), haze = 0.0021, night = 1.0, tone = Vector3(0.040, 0.041, 0.047), kerb = Vector3(0.05, 0.35, 0.45), wet = 1.0, gain = 2.2, shade = 0.0}}
const STRIP := 24
var road: RefCounted; var shade: RefCounted; var look := {}; var props: Dictionary; var line: ShaderMaterial; var road_mat: ShaderMaterial; var clocked: Array = []; var time := 0.0; var env := Environment.new()
func build(r: RefCounted) -> Node3D:
	road = r; shade = Shade.new(); look = LOOK[r.info.theme]; props = Car.read("../world/props"); var s: Array = r.info.sun; var sky := Shade.pic("art/sky_" + r.info.theme); shade.share({sky = sky, sun_dir = Vector3(s[0], s[1], s[2]).normalized(), sun = look.sun, amb = look.amb, hazecol = look.hazecol, haze = look.haze, night = look.night})
	var sh := Shader.new(); sh.code = "shader_type sky; uniform sampler2D pic : source_color, filter_linear, repeat_enable; void sky() { COLOR = textureLod(pic, vec2(atan(EYEDIR.x, EYEDIR.z) * 0.15915494 + 0.5, acos(clamp(EYEDIR.y, -1.0, 1.0)) * 0.31830989), 0.0).rgb; }"
	var sm := ShaderMaterial.new(); sm.shader = sh; sm.set_shader_parameter("pic", sky); env.background_mode = Environment.BG_SKY; env.sky = Sky.new(); env.sky.sky_material = sm; env.sky.radiance_size = Sky.RADIANCE_SIZE_32; env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.glow_enabled = true; env.glow_hdr_threshold = 1.0; env.glow_intensity = 0.55; env.glow_bloom = 0.0; env.glow_strength = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	ribbon(); sides(); fields(); things(); if r.info.theme != "canyon": sea()
	if r.info.theme == "neon": town()
	boards(); racing_line(); for t: Array in r.info.tunnels: tunnel(int(t[0] / r.ds), int(t[1] / r.ds))
	return self
func show_mesh(m: Mesh, mat: Material, order := 0) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if order: i.sorting_offset = order
	add_child(i); return i
static func pack(p: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, more := {}) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = idx; for k: int in more: a[k] = more[k]
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
# the road itself, with its kerbs
func ribbon() -> void:
	road_mat = shade.mat(Shade.ROAD, "", {grain = Shade.pic("art/asphalt"), relief = Shade.pic("art/asphalt_n"), light = Shade.pic("world/%s_light" % road.id, false), len = road.len, half_ = road.half, lw = road.lw, wet = look.wet, tone = look.tone, kerb = look.kerb}); if road.info.theme == "neon": road_mat.set_shader_parameter("glow", Shade.pic("world/neon_glow"))
	var H: float = road.half; var cols := [-H - 1.6, -H - 1.0, -H, -H * 0.5, 0.0, H * 0.5, H, H + 1.0, H + 1.6]; var turn := PackedFloat32Array(); turn.resize(road.n)
	for i in road.n:
		var m := 0.0; for j in range(-5, 6): m = maxf(m, absf(road.k[(i + j + road.n) % road.n]))
		turn[i] = clampf((m - 0.0035) * 900.0, 0.0, 1.0)
	for a in range(0, road.n, STRIP):
		var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var tg := PackedFloat32Array(); var idx := PackedInt32Array(); var last := mini(a + STRIP, road.n)
		for i in range(a, last + 1):
			for half_step in (2 if i < last else 1):
				var s: float = (i + half_step * 0.5) * road.ds; var b: Basis = road.frame(s); var ln: float = road.num(road.best, s); var q: float = turn[i % road.n]; var tun: float = 1.0 if road.kind[i % road.n] == 1 else 0.0
				for d: float in cols: p.append(road.at(s, d, 0.035 * q if absf(d) > H else 0.0)); nn.append(b.y); uv.append(Vector2(s, d)); u2.append(Vector2(d - ln, 1.0)); c.append(Color(q, tun, 0)); tg.append_array([-b.x.x, -b.x.y, -b.x.z, 1.0])
		for i in p.size() / 9 - 1: for j in 8: var o := i * 9 + j; idx.append_array([o, o + 9, o + 1, o + 1, o + 9, o + 10])
		show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_TEX_UV2: u2, Mesh.ARRAY_COLOR: c, Mesh.ARRAY_TANGENT: tg}), road_mat)
# what runs along both sides: verge or pavement, and the wall that keeps you in
func sides() -> void:
	var theme: String = road.info.theme; var ins: float = road.info.inside; var ground: ShaderMaterial = shade.mat(Shade.LAND, ", cull_disabled", {ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), kind = ["coast", "canyon", "neon"].find(theme)}); var wall: ShaderMaterial = shade.mat(Shade.WALL, ", cull_disabled", {light = Shade.pic("world/%s_light" % road.id, false), len = road.len}); var H: float = road.half
	var rail := [[1.65, 0.42, "b9bec4", 0], [1.58, 0.50, "b9bec4", 0], [1.66, 0.60, "aab0b6", 0], [1.58, 0.72, "b9bec4", 0], [1.65, 0.80, "b9bec4", 0], [1.72, 0.80, "80868c", 0], [1.72, 0.42, "80868c", 0]]
	var stone := [[1.6, -0.1, "c9b79c", 0], [1.62, 0.75, "d3c2a8", 0], [1.56, 0.76, "ddcfb8", 0], [1.56, 0.90, "e3d6c1", 0], [2.10, 0.90, "e3d6c1", 0], [2.10, -0.3, "b9a78c", 0]]
	var block := [[1.45, -0.1, "b7ada4", 0], [1.50, 0.22, "b7ada4", 0], [1.68, 0.50, "c8bfb5", 0], [1.72, 0.62, "c23a24", 0], [1.74, 0.98, "c23a24", 0], [1.98, 0.98, "8f2a1a", 0], [2.24, -0.2, "8a817a", 0]]
	var city := [[1.45, -0.1, "7c808a", 0], [1.50, 0.22, "7c808a", 0], [1.70, 0.52, "8a8f9a", 0], [1.71, 0.60, "38d9ff", 1], [1.72, 0.72, "38d9ff", 1], [1.74, 0.98, "8a8f9a", 0], [1.98, 0.98, "6a6e78", 0], [2.24, -0.2, "50545c", 0]]
	for side: float in [-1.0, 1.0]:
		var prof: Array = city if theme == "neon" else (block if theme == "canyon" else (rail if side != ins else stone))
		for a in range(0, road.n, STRIP):
			var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var gp := PackedVector3Array(); var gn := PackedVector3Array(); var gc := PackedColorArray(); var gi := PackedInt32Array(); var last := mini(a + STRIP, road.n); var m := prof.size()
			for i in range(a, last + 1):
				var s: float = i * road.ds; var out: Vector3 = road.vec(road.R, s) * side
				for j in m:
					var q: Array = prof[j]; var e: Array = prof[mini(j + 1, m - 1)]; var b: Array = prof[maxi(j - 1, 0)]; var dir := Vector2(e[0] - b[0], e[1] - b[1]).normalized(); p.append(road.at(s, side * (H + q[0]), q[1])); nn.append((-out * dir.y + Vector3.UP * dir.x).normalized()); uv.append(Vector2(s, 0.5 + side * 0.44)); u2.append(Vector2(road.kind[i % road.n], 0)); var col := Color(q[2]); col.a = 1.0 - q[3]; c.append(col)
				var tun: bool = road.kind[i % road.n] == 1; var y0: float = road.at(s, side * (H + 1.6)).y
				for j in 4:
					var off: float = [1.55, 3.0, 7.0, 13.5][j]; var w: Vector3 = road.at(s, side * (H + off)); var l: float = road.ground(w.x, w.z)
					if theme == "neon": w.y = y0 + (0.0 if j == 0 else 0.14)
					else: w.y = [y0 - 0.02, y0 - 0.12, lerpf(y0 - 0.5, l, 0.75), l - 1.2][j] if not tun else y0 - 0.1
					gp.append(w); gn.append(Vector3.UP); var li: float = road.light(s, side * (H + 1.5)).r; gc.append(Color(li, 0.95, 0.4))
			var k := p.size() / m
			for i in k - 1: for j in m - 1: var o := i * m + j; idx.append_array([o, o + 1, o + m, o + 1, o + m + 1, o + m])
			for i in k - 1: for j in 3: var o := i * 4 + j; gi.append_array([o, o + 1, o + 4, o + 1, o + 5, o + 4])
			for i in k: for j in 4:
				var o := i * 4 + j; var x := gp[mini(o + 1, i * 4 + 3)] - gp[maxi(o - 1, i * 4)]; var z := gp[mini(i + 1, k - 1) * 4 + j] - gp[maxi(i - 1, 0) * 4 + j]; var g := x.cross(z).normalized(); gn[o] = g if g.y > 0 else -g
			show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_TEX_UV2: u2, Mesh.ARRAY_COLOR: c}), wall); show_mesh(pack(gp, gn, gi, {Mesh.ARRAY_COLOR: gc}), ground)
	if theme == "coast":       # posts of the rail
		var t: Array[Transform3D] = []; for i in road.n: if road.kind[i] == 0: t.append(Transform3D(road.frame(i * road.ds), road.at(i * road.ds, -ins * (H + 1.76), 0.35)))
		var bm := BoxMesh.new(); bm.size = Vector3(0.1, 0.9, 0.14); crowd(bm, t, [], shade.mat(Shade.PROP, "", {}), Color("9aa0a6"))
func fields() -> void:
	var w := int(road.gx[1]); var h := int(road.gz[1]); var mat: ShaderMaterial = shade.mat(Shade.LAND, "", {ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), kind = ["coast", "canyon", "neon"].find(road.info.theme)}); var c: float = road.cell
	for bz in range(0, h - 1, 24): for bx in range(0, w - 1, 24):
		var p := PackedVector3Array(); var nn := PackedVector3Array(); var col := PackedColorArray(); var idx := PackedInt32Array(); var ex := mini(bx + 24, w - 1); var ez := mini(bz + 24, h - 1); var m := ex - bx + 1; var top := -99.0
		for j in range(bz, ez + 1): for i in range(bx, ex + 1):
			var o := j * w + i; p.append(Vector3(road.gx[0] + i * c, road.land[o], road.gz[0] + j * c)); top = maxf(top, road.land[o]); nn.append(Vector3(road.land[j * w + maxi(i - 1, 0)] - road.land[j * w + mini(i + 1, w - 1)], 2.0 * c, road.land[maxi(j - 1, 0) * w + i] - road.land[mini(j + 1, h - 1) * w + i]).normalized()); col.append(Color8(road.shade[o * 3], road.shade[o * 3 + 1], road.shade[o * 3 + 2]))
		if road.info.theme != "canyon" and top < -4.0: continue
		for j in ez - bz: for i in ex - bx:
			if road.hole[(bz + j) * (w - 1) + bx + i] == 0: var o := j * m + i; idx.append_array([o, o + 1, o + m, o + 1, o + m + 1, o + m])
		if idx.size() > 0: show_mesh(pack(p, nn, idx, {Mesh.ARRAY_COLOR: col}), mat)
	if road.info.theme == "canyon": var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); var e := show_mesh(pm, shade.mat(Shade.PROP)); e.position = Vector3(road.P[0].x, 6.0, road.P[0].z)
func sea() -> void: var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); var m: ShaderMaterial = shade.mat(Shade.SEA, "", {waves = Shade.pic("art/water")}); clocked.append(m); var e := show_mesh(pm, m); e.position = Vector3(road.P[0].x, -0.4 if road.info.theme == "coast" else -3.0, road.P[0].z)
# many of the same thing, in patches so that what lies behind you is not drawn
func crowd(mesh: Mesh, places: Array, tints: Array, mat: Material, tint := Color.WHITE, custom: Array = [], reach := 0.0) -> void:
	var bins := {}
	for i in places.size():
		var o: Vector3 = places[i].origin; var k := Vector2i(int(floorf(o.x / 170.0)), int(floorf(o.z / 170.0))); if not bins.has(k): bins[k] = []
		bins[k].append(i)
	for k: Vector2i in bins:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = not custom.is_empty(); mm.mesh = mesh; mm.instance_count = bins[k].size()
		for j in bins[k].size(): var i: int = bins[k][j]; mm.set_instance_transform(j, places[i]); mm.set_instance_color(j, tints[i] if i < tints.size() else tint); if not custom.is_empty(): mm.set_instance_custom_data(j, custom[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if reach > 0.0: mi.visibility_range_end = reach
		add_child(mi)
func things() -> void:
	var by := {}; var tint := {}; var rockcol := {coast = Color("9a8468"), canyon = Color("b0643c"), neon = Color("666a72")}; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for o: Array in road.objects:
		if o[0] == "build": continue
		if not by.has(o[0]): by[o[0]] = []; tint[o[0]] = []
		by[o[0]].append(Transform3D(Basis(Vector3.UP, o[4]) * Basis.from_scale(Vector3(o[5], o[6], o[7])), Vector3(o[1], o[2], o[3]))); var c := Color.WHITE
		if o[0] in ["rock", "rock2", "arch"]: c = rockcol[road.info.theme].lerp(Color.WHITE, rng.randf() * 0.12)
		elif o[0] in ["pine", "palm", "bush", "cactus"]: c = Color(rng.randf_range(0.8, 1.1), rng.randf_range(0.85, 1.05), rng.randf_range(0.75, 1.0))
		tint[o[0]].append(c)
	for k: String in by: crowd(props[k], by[k], tint[k], shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.75 if k in ["palm", "pine", "bush"] else 0.2}), Color.WHITE, [], {bush = 260.0, cactus = 420.0, chevron = 420.0}.get(k, 0.0))
	var q: Transform3D = by.gantry[0]; var gm := QuadMesh.new(); gm.size = Vector2(9.4, 2.4); var m := show_mesh(gm, shade.mat(Shade.SIGN, ", cull_disabled", {words = Shade.pic("art/boards"), cells = Vector2(2, 3), neon = 0.0})); m.transform = Transform3D(Basis(Vector3.UP, road.info.get("turn", 0.0) + q.basis.get_euler().y + PI), q.origin + Vector3(0, 8.6, 0) - q.basis.z.normalized() * 0.8)
func boards() -> void:
	var t := []; var cu := []; for b: Array in road.info.boards: var bs := Basis(Vector3.UP, b[3]); t.append(Transform3D(bs, Vector3(b[0], b[1] + 7.6, b[2]) + bs.z * 0.22)); cu.append(Color(b[4], 0, 0, 0))
	if t.is_empty(): return
	var q := QuadMesh.new(); q.size = Vector2(12.0, 5.05); crowd(q, t, [], shade.mat(Shade.SIGN, "", {words = Shade.pic("art/boards"), cells = Vector2(2, 3), neon = 0.0}), Color.WHITE, cu)
func town() -> void:
	var t := []; var cu := []; for o: Array in road.objects: if o[0] == "build": t.append(Transform3D(Basis(Vector3.UP, o[4]) * Basis.from_scale(Vector3(o[5], o[6], o[7])), Vector3(o[1], o[2], o[3]))); cu.append(Color(o[8], o[6], o[5], o[7]))
	var b := BoxMesh.new(); b.size = Vector3.ONE; var a := b.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for i in v.size(): v[i].y += 0.5
	a[Mesh.ARRAY_VERTEX] = v; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); crowd(m, t, [], shade.mat(Shade.HOUSE), Color.WHITE, cu)
	for tall in 2:
		var p := []; var col := []; var c2 := []; var rng := RandomNumberGenerator.new(); rng.seed = 3
		for s: Array in road.info.signs: if int(s[8]) == tall: p.append(Transform3D(Basis(Vector3.UP, s[3]) * Basis.from_scale(Vector3(s[4], s[5], 1)), Vector3(s[0], s[1], s[2]))); col.append(Color(s[7])); c2.append(Color(s[6], rng.randf(), 0, 0))
		var mat: ShaderMaterial = shade.mat(Shade.SIGN, ", cull_disabled", {words = Shade.pic("art/signs_tall" if tall else "art/signs_wide"), cells = Vector2(12, 1) if tall else Vector2(4, 3)}); clocked.append(mat); crowd(QuadMesh.new(), p, col, mat, Color.WHITE, c2)
func racing_line() -> void:
	var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var m: int = road.n * 2
	for i in m + 1: var s: float = i * road.ds * 0.5; var d: float = road.num(road.best, s); for e: float in [-1.0, 1.0]: p.append(road.at(s, d + e * 0.62, 0.05)); nn.append(Vector3.UP); uv.append(Vector2(s, e)); c.append(Color(road.num(road.plan, s) / 100.0, 0, 0))
	for i in m: var o := i * 2; idx.append_array([o, o + 2, o + 1, o + 1, o + 2, o + 3])
	line = shade.mat(Shade.LINE, ", blend_mix, depth_draw_never", {len = road.len}); show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_COLOR: c}), line, 5)
# through the hill: a tube with lamps, and a stone face at both ends
func tunnel(a: int, b: int) -> void:
	var H: float = road.half + 2.6; var prof := [[-H, 0.0, "d8d2c6", 0], [-H, 3.4, "d8d2c6", 0], [-H * 0.93, 5.0, "a8a298", 0], [-H * 0.66, 6.7, "8f8a82", 0], [-2.4, 7.3, "8f8a82", 0], [-2.0, 7.32, "fff0d0", 1], [-1.2, 7.35, "fff0d0", 1], [-0.8, 7.36, "8f8a82", 0], [0.8, 7.36, "8f8a82", 0], [1.2, 7.35, "fff0d0", 1], [2.0, 7.32, "fff0d0", 1], [2.4, 7.3, "8f8a82", 0], [H * 0.66, 6.7, "8f8a82", 0], [H * 0.93, 5.0, "a8a298", 0], [H, 3.4, "d8d2c6", 0], [H, 0.0, "d8d2c6", 0]]
	var wall: ShaderMaterial = shade.mat(Shade.WALL, ", cull_disabled", {light = Shade.pic("world/%s_light" % road.id, false), len = road.len}); var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var m := prof.size()
	for i in range(a - 1, b + 2):
		var s: float = i * road.ds; var r: Vector3 = road.vec(road.R, s)
		for j in m: var q: Array = prof[j]; p.append(road.at(s, q[0], q[1] - 0.1)); nn.append((-r * signf(q[0]) * (1.0 if q[1] < 4.0 else 0.4) - Vector3.UP * (0.0 if q[1] < 4.0 else 1.0)).normalized()); uv.append(Vector2(s, 0.5)); u2.append(Vector2(1, 0)); var col := Color(q[2]); col.a = 1.0 - q[3]; c.append(col)
	for i in p.size() / m - 1: for j in m - 1: var o := i * m + j; idx.append_array([o, o + 1, o + m, o + 1, o + m + 1, o + m])
	show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_TEX_UV2: u2, Mesh.ARRAY_COLOR: c}), wall)
	for e: Array in [[a - 1, -1.0], [b + 1, 1.0]]:
		var s: float = e[0] * road.ds; var fp := PackedVector3Array(); var fn := PackedVector3Array(); var fc := PackedColorArray(); var fi := PackedInt32Array(); var u := PackedVector2Array(); var uz := PackedVector2Array(); var dir: Vector3 = road.vec(road.T, s) * e[1]
		for j in m:
			var q: Array = prof[j]; var t := Vector2(q[0], q[1]); var far := Vector2(q[0] * 3.6, 24.0 if q[1] > 0.0 else -6.0); if q[1] in [3.4, 5.0]: far = Vector2(signf(q[0]) * H * 3.6, lerpf(-6.0, 24.0, 0.4 if q[1] < 4 else 0.8))
			for w: Vector2 in [t, t.lerp(far, 0.05), t.lerp(far, 0.05), far]: fp.append(road.at(s, w.x, w.y) + dir * (0.5 if w != far else 0.2)); fn.append(dir); u.append(Vector2(s, 0.5)); uz.append(Vector2.ZERO)
			fc.append_array([Color("efe6d4"), Color("efe6d4"), Color("b9a78e"), Color("a8967c")])
		for j in m - 1: for k: int in [0, 2]: var o := j * 4 + k; fi.append_array([o, o + 1, o + 4, o + 1, o + 5, o + 4])
		show_mesh(pack(fp, fn, fi, {Mesh.ARRAY_TEX_UV: u, Mesh.ARRAY_TEX_UV2: uz, Mesh.ARRAY_COLOR: fc}), wall)
func tick(dt: float) -> void: time += dt; for m: ShaderMaterial in clocked: m.set_shader_parameter("clock", time)
