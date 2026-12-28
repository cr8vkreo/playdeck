extends Node3D
# Builds a course and all that stands round it.
const Car := preload("car.gd"); const Shade := preload("shade.gd")
const LOOK := {
	coast = {sun = Vector3(2.5, 1.45, 0.80), amb = Vector3(0.84, 0.76, 0.86), hazecol = Vector3(0.80, 0.50, 0.34), haze = 0.00085, night = 0.0, tone = Vector3(0.128, 0.122, 0.124), kerb = Vector3(0.55, 0.05, 0.03), wet = 0.0, gain = 1.25, shade = 1.0},
	canyon = {sun = Vector3(2.0, 1.70, 1.28), amb = Vector3(0.46, 0.50, 0.62), hazecol = Vector3(0.62, 0.56, 0.54), haze = 0.0007, night = 0.0, tone = Vector3(0.118, 0.106, 0.098), kerb = Vector3(0.55, 0.05, 0.03), wet = 0.0, gain = 1.2, shade = 1.0},
	snow = {sun = Vector3(2.25, 1.66, 1.10), amb = Vector3(0.40, 0.53, 0.78), hazecol = Vector3(0.66, 0.64, 0.74), haze = 0.0010, night = 0.0, tone = Vector3(0.098, 0.100, 0.108), kerb = Vector3(0.55, 0.05, 0.03), wet = 0.0, gain = 1.2, shade = 1.0},
	neon = {sun = Vector3(0.0, 0.0, 0.0), amb = Vector3(0.10, 0.08, 0.15), hazecol = Vector3(0.070, 0.036, 0.075), haze = 0.0021, night = 1.0, tone = Vector3(0.040, 0.041, 0.047), kerb = Vector3(0.05, 0.35, 0.45), wet = 1.0, gain = 2.2, shade = 0.0},
	works = {sun = Vector3(0.0, 0.0, 0.0), amb = Vector3(0.150, 0.098, 0.084), hazecol = Vector3(0.150, 0.062, 0.030), haze = 0.0019, night = 1.0, tone = Vector3(0.056, 0.051, 0.049), kerb = Vector3(0.55, 0.32, 0.03), wet = 1.0, gain = 2.2, shade = 0.0},
	pass_ = {sun = Vector3(0.150, 0.172, 0.260), amb = Vector3(0.012, 0.012, 0.020), hazecol = Vector3(0.10, 0.075, 0.12), haze = 0.0011, night = 1.0, tone = Vector3(0.050, 0.051, 0.055), kerb = Vector3(0.50, 0.05, 0.03), wet = 0.85, gain = 1.6, shade = 2.0, beams = true}}
const THEMES := ["coast", "canyon", "neon", "pass", "snow", "works"]
const STRIP := 24
static func th_(t: String) -> String: return "pass_" if t == "pass" else t          # the word belongs to the language
var road: RefCounted; var shade: RefCounted; var look := {}; var props: Dictionary; var green: Dictionary; var garden: Dictionary; var leaf: ShaderMaterial; var mono: Array = []; var mono_at := 0.0; var line: ShaderMaterial; var road_mat: ShaderMaterial; var clocked: Array = []; var time := 0.0; var env := Environment.new()
func build(r: RefCounted) -> Node3D:
	road = r; shade = Shade.new(); look = LOOK[th_(r.info.theme)]; props = Car.read("../world/props"); green = Car.read("../world/green"); garden = Car.read("../world/garden") if r.info.theme == "pass" else {}; if r.info.theme == "snow": props.merge(Car.read("../world/winter"))
	if r.info.theme == "works": props.merge(Car.read("../world/steel"))
	var s: Array = r.info.sun; var sky := Shade.pic("art/sky_" + r.info.theme, true, 1 if r.flip else 0); shade.share({sky = sky, sun_dir = Vector3(s[0], s[1], s[2]).normalized(), sun = look.sun, amb = look.amb, hazecol = look.hazecol, haze = look.haze, night = look.night, course = r.len, edge = {coast = Vector3(0.075, 0.075, 0.035), canyon = Vector3(0.27, 0.12, 0.065), neon = Vector3(0.02, 0.02, 0.03), snow = Vector3(0.50, 0.55, 0.66), works = Vector3(0.050, 0.040, 0.036), pass_ = Vector3(0.012, 0.018, 0.016)}[th_(r.info.theme)], ground = Shade.pic("art/ground"), floor_ = look.tone * (look.amb * 0.7 + look.sun * 0.35)})
	if r.info.theme in ["neon", "works"]: shade.share({glow = Shade.pic("world/%s_glow" % r.id, true, 3 if r.flip else 0)})
	if r.info.has("chart"): var a: Array = r.info.chart; shade.share({moon = 1.0, mist = Vector4(r.info.hlo + 6.0, 20.0, 0.0085, 1.0), chart = Shade.pic("world/%s_chart" % r.id, false), plot = Vector4(a[0], a[1], a[2], a[3])})
	var sh := Shader.new(); sh.code = "shader_type sky; uniform sampler2D pic : source_color, filter_linear, repeat_enable; void sky() { COLOR = textureLod(pic, vec2(atan(EYEDIR.x, EYEDIR.z) * 0.15915494 + 0.5, acos(clamp(EYEDIR.y, -1.0, 1.0)) * 0.31830989), 0.0).rgb; }"
	var sm := ShaderMaterial.new(); sm.shader = sh; sm.set_shader_parameter("pic", sky); env.background_mode = Environment.BG_SKY; env.sky = Sky.new(); env.sky.sky_material = sm; env.sky.radiance_size = Sky.RADIANCE_SIZE_32; env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.glow_enabled = true; env.glow_hdr_threshold = 1.0; env.glow_intensity = 0.55; env.glow_bloom = 0.0; env.glow_strength = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	fill(); return self
func fill() -> void:
	var r := road; ribbon(); sides(); fields(); things(); if r.info.theme in ["coast", "neon"]: sea()
	if r.info.theme == "neon": town()
	lanes(); aprons(); wires(); if r.info.has("strings"): over_street()
	if r.info.has("parked"): parked()
	if r.info.theme == "pass": petals(); halos(); fireworks(); falls()
	if r.info.theme == "works": forge()
	if r.info.theme == "snow": flakes(); if r.info.has("lift"): lift()
	birds(); boards(); racing_line(); for t: Array in r.info.tunnels: tunnel(int(t[0] / r.ds), int(t[1] / r.ds))
func show_mesh(m: Mesh, mat: Material, order := 0) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if order: i.sorting_offset = order
	add_child(i); return i
static func pack(p: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, more := {}) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = idx; for k: int in more: a[k] = more[k]
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
# the road itself, with its kerbs
func ribbon() -> void:
	road_mat = shade.mat(Shade.ROAD, "", {grain = Shade.pic("art/asphalt"), relief = Shade.pic("art/asphalt_n"), light = Shade.pic("world/%s_light" % road.id, false, 2 if road.flip else 0), len = road.len, half_ = road.half, lw = road.lw, wet = look.wet, tone = look.tone, kerb = look.kerb, snow = 1.0 if road.info.theme == "snow" else 0.0}); if road.info.theme == "neon": road_mat.set_shader_parameter("glow", Shade.pic("world/neon_glow", true, 3 if road.flip else 0))
	var H: float = road.half; var cols := [-H - 1.6, -H - 1.0, -H, -H * 0.5, 0.0, H * 0.5, H, H + 1.0, H + 1.6]; var turn := PackedFloat32Array(); turn.resize(road.n)
	for i in road.n:
		var m := 0.0; for j in range(-5, 6): m = maxf(m, absf(road.k[(i + j + road.n) % road.n]))
		turn[i] = clampf((m - 0.0035) * 900.0, 0.0, 1.0) if road.id != "pass" else 0.0          # a country road has no kerbs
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
	var theme: String = road.info.theme; var ins: float = road.info.inside; var ground: ShaderMaterial = shade.mat(Shade.LAND, ", cull_disabled", {ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), kind = THEMES.find(theme), lake = road.info.get("lake", -99.0)}); var wall: ShaderMaterial = shade.mat(Shade.WALL, ", cull_disabled", {light = Shade.pic("world/%s_light" % road.id, false, 2 if road.flip else 0), len = road.len})
	var rail := [[1.65, 0.42, "b9bec4", 0], [1.58, 0.50, "b9bec4", 0], [1.66, 0.60, "aab0b6", 0], [1.58, 0.72, "b9bec4", 0], [1.65, 0.80, "b9bec4", 0], [1.72, 0.80, "80868c", 0], [1.72, 0.42, "80868c", 0]]
	var stone := [[1.6, -0.1, "c9b79c", 0], [1.62, 0.75, "d3c2a8", 0], [1.56, 0.76, "ddcfb8", 0], [1.56, 0.90, "e3d6c1", 0], [2.10, 0.90, "e3d6c1", 0], [2.10, -0.3, "b9a78c", 0]]
	var block := [[1.45, -0.1, "b7ada4", 0], [1.50, 0.22, "b7ada4", 0], [1.68, 0.50, "c8bfb5", 0], [1.72, 0.62, "c23a24", 0], [1.74, 0.98, "c23a24", 0], [1.98, 0.98, "8f2a1a", 0], [2.24, -0.2, "8a817a", 0]]
	var city := [[1.45, -0.1, "7c808a", 0], [1.50, 0.22, "7c808a", 0], [1.70, 0.52, "8a8f9a", 0], [1.71, 0.60, "38d9ff", 1], [1.72, 0.72, "38d9ff", 1], [1.74, 0.98, "8a8f9a", 0], [1.98, 0.98, "6a6e78", 0], [2.24, -0.2, "50545c", 0]]
	var guard := [[1.72, 0.40, "a9adb0", 0], [1.64, 0.47, "b4b8ba", 0], [1.71, 0.57, "8d9194", 0], [1.71, 0.58, "ffb43a", 0.9], [1.71, 0.63, "ffb43a", 0.9], [1.71, 0.64, "8d9194", 0], [1.64, 0.74, "b4b8ba", 0], [1.72, 0.81, "a9adb0", 0], [1.78, 0.81, "6d7174", 0], [1.78, 0.40, "6d7174", 0]]
	var plate := [[1.65, 0.42, "b9bec4", 0], [1.58, 0.50, "b9bec4", 0], [1.66, 0.60, "aab0b6", 0], [1.58, 0.72, "b9bec4", 0], [1.63, 0.80, "e6ecf5", 0], [1.74, 0.90, "eef2f8", 0], [1.86, 0.80, "d5deeb", 0], [1.80, 0.42, "80868c", 0]]
	var firn := [[1.40, -0.1, "ccd6e6", 0], [1.56, 0.34, "d2dcea", 0], [1.64, 0.78, "dbe4f0", 0], [1.84, 1.10, "e8eef7", 0], [2.30, 1.22, "eef2f8", 0], [2.90, 0.86, "e6ecf5", 0], [3.5, -0.2, "dfe7f2", 0]]
	var bank := [[1.52, -0.1, "6a6c68", 0], [1.56, 0.14, "74766f", 0], [1.70, 0.15, "4c5048", 0], [1.76, 1.05, "8a8c84", 0], [1.84, 1.95, "7d8176", 0], [1.86, 2.02, "969890", 0], [2.25, 2.04, "6f7a5c", 0], [2.4, 0.4, "4c5048", 0]]
	var heavy := [[1.45, -0.1, "6f6a64", 0], [1.50, 0.22, "6f6a64", 0], [1.70, 0.52, "7a746c", 0], [1.71, 0.68, "d08a1c", 0.10], [1.72, 0.80, "d08a1c", 0.10], [1.74, 0.98, "7a746c", 0], [1.98, 0.98, "5a5550", 0], [2.24, -0.2, "4a4642", 0]]
	for side: float in [-1.0, 1.0]:
		var prof: Array = city if theme == "neon" else (block if theme == "canyon" else (rail if side != ins else stone)); if theme == "snow": prof = plate if side != ins else firn
		if theme == "works": prof = heavy
		; var base_: Array = prof
		for a in range(0, road.n, STRIP):
			var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var gp := PackedVector3Array(); var gn := PackedVector3Array(); var gc := PackedColorArray(); var gi := PackedInt32Array(); var last := mini(a + STRIP, road.n); if theme == "pass": prof = bank if cut_side(a, side) else guard
			var m := prof.size()
			var cuts := PackedInt32Array(); var row := 0
			for i in range(a, last + 1):
				var s: float = i * road.ds; var out: Vector3 = road.vec(road.R, s) * side; var H: float = edge_at(s, side); var broad: float = verge_at(s, side); if step_at(i, side): cuts.append(row)
				row += 1
				for j in m:
					var q: Array = prof[j]; var e: Array = prof[mini(j + 1, m - 1)]; var b: Array = prof[maxi(j - 1, 0)]; var dir := Vector2(e[0] - b[0], e[1] - b[1]).normalized(); p.append(road.at(s, side * (H + q[0]), q[1])); nn.append((-out * dir.y + Vector3.UP * dir.x).normalized()); uv.append(Vector2(s, 0.5 + side * 0.44)); u2.append(Vector2(road.kind[i % road.n], 0)); var col := Color(q[2]); col.a = 1.0 - q[3]; c.append(col)
				var tun: bool = road.kind[i % road.n] == 1; var y0: float = road.at(s, side * (H + 1.6)).y
				for j in 4:
					var off: float = lerpf(1.55, broad, [0.0, 0.12, 0.456, 1.0][j]); var w: Vector3 = road.at(s, side * (H + off)); var l: float = road.ground(w.x, w.z)
					if theme == "neon": w.y = y0 + (0.0 if j == 0 else 0.14)
					else: w.y = ([y0 - 0.02, y0 - 0.12, lerpf(y0 - 0.5, l, 0.75), l - 1.2][j] if broad > 13.0 else [y0 - 0.02, y0 - 0.06, y0 - 0.12, y0 - 0.9][j]) if not tun else y0 - 0.1
					gp.append(w); gn.append(Vector3.UP); var li: float = road.light(s, side * (H + 1.5)).r; gc.append(Color(li, 0.95, 0.4))
			var k := p.size() / m
			for i in k - 1: if not cuts.has(i): for j in m - 1: if not barred((a + i) * road.ds, side): var o := i * m + j; idx.append_array([o, o + 1, o + m, o + 1, o + m + 1, o + m])
			for i in k - 1: if not cuts.has(i): for j in 3: var o := i * 4 + j; gi.append_array([o, o + 1, o + 4, o + 1, o + 5, o + 4])
			for i in k: for j in 4:
				var o := i * 4 + j; var x := gp[mini(o + 1, i * 4 + 3)] - gp[maxi(o - 1, i * 4)]; var z := gp[mini(i + 1, k - 1) * 4 + j] - gp[maxi(i - 1, 0) * 4 + j]; var g := x.cross(z).normalized(); gn[o] = g if g.y > 0 else -g
			show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_TEX_UV2: u2, Mesh.ARRAY_COLOR: c}), wall); show_mesh(pack(gp, gn, gi, {Mesh.ARRAY_COLOR: gc}), ground)
	if theme == "pass":
		var ps: Array = []; for side: float in [-1.0, 1.0]: for i in road.n: if not cut_side(i - i % STRIP, side): ps.append(Transform3D(road.frame(i * road.ds), road.at(i * road.ds, side * (edge_at(i * road.ds, side) + 1.86), 0.30)))
		var pm := BoxMesh.new(); pm.size = Vector3(0.10, 1.2, 0.12); crowd(pm, ps, [], shade.mat(Shade.PROP), Color("8b8f92"), [], 130.0)
	if theme == "coast":       # posts of the rail
		var t: Array[Transform3D] = []; for i in road.n: if road.kind[i] == 0 and not barred(i * road.ds, -ins): t.append(Transform3D(road.frame(i * road.ds), road.at(i * road.ds, -ins * (edge_at(i * road.ds, -ins) + 1.76), 0.35)))
		var bm := BoxMesh.new(); bm.size = Vector3(0.1, 0.9, 0.14); crowd(bm, t, [], shade.mat(Shade.PROP, "", {}), Color("9aa0a6"))
# where the edge of the way is on that side, how much ground there is behind it, and where the wall jumps from one line to another
# does the hill stand above the road here, on this side? (then a low wall holds it back)
func cut_side(a: int, side: float) -> bool:
	var up := 0; for i in range(a, a + STRIP, 3): var s: float = i * road.ds; var p: Vector3 = road.at(s, side * (road.half + 9.0)); if road.ground(p.x, p.z) > p.y + 1.2: up += 1
	return up >= 5
func edge_at(s: float, side: float) -> float: var q: Vector2 = road.room(s, 0.0); return q.y if side > 0.0 else -q.x
func verge_at(s: float, side: float) -> float: var l: Dictionary = road.lane_at(s); return 13.5 if l.is_empty() or l.side != side or road.gap(l.sg, s) < 0.0 or road.gap(s, l.sm) < 0.0 else 2.6
func step_at(i: int, side: float) -> bool:
	return absf(edge_at(i * road.ds, side) - edge_at((i + 1) * road.ds, side)) > 3.0
func barred(s: float, side := 0.0) -> bool: return road.info.posts.any(func(e: Dictionary) -> bool: return e.side == side and road.gap(float(e.s), s) > -5.5 and road.gap(float(e.s), s) < 12.0) or road.info.events.any(func(e: Dictionary) -> bool: return e.kind in ["train", "tram"] and road.gap(float(e.s), s) > -5.5 and road.gap(float(e.s), s) < 1.5) or road.info.get("fuel", []).any(func(e: Dictionary) -> bool: return e.side == side and road.gap(float(e.s), s) > -11.5 and road.gap(float(e.s), s) < 26.0)
# the short cuts: loose ground or an alley between two low walls
func lanes() -> void:
	var th: int = THEMES.find(road.info.theme); var ways: ShaderMaterial = shade.mat(Shade.WAY, ", cull_disabled", {grain = Shade.pic("art/asphalt"), ground = Shade.pic("art/ground"), kind = th}); var ground: ShaderMaterial = shade.mat(Shade.LAND, ", cull_disabled", {ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), kind = th, lake = road.info.get("lake", -99.0)}); var wood: ShaderMaterial = shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.2})
	for l: Dictionary in road.lanes:
		var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var h: float = l.half
		for i: int in l.n:          # from its inner edge, or from the edge of the road while the two still touch
			var o: float = l.off[i]; var in_: float = maxf(o - h - 1.6, road.half - 0.02) - o; var out_: float = h + 1.6; var u: Vector3 = l.R[i]; var on := smoothstep(0.0, 7.0, float(i)) * smoothstep(0.0, 7.0, float(l.n - 1 - i))
			for k in 7: var q: float = lerpf(in_, maxf(in_, out_), k / 6.0); var v: Vector3 = l.P[i] + u * q * l.side + Vector3.UP * (0.015 - 0.05 * smoothstep(h, h + 1.6, absf(q))); p.append(v); nn.append(Vector3.UP); uv.append(Vector2(i * road.ds * l.mps[i], q)); c.append(Color(l.light[i], on, 0.0))
		for i: int in l.n - 1: for k in 6: var o := i * 7 + k; idx.append_array([o, o + 7, o + 1, o + 1, o + 7, o + 8])
		ways.set_shader_parameter("half_", h); show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_COLOR: c}), ways)
		for side: float in [-1.0, 1.0]:          # low walls, and the ground behind them until it meets the land
			var wp := PackedVector3Array(); var wn := PackedVector3Array(); var wc := PackedColorArray(); var wi := PackedInt32Array(); var gp := PackedVector3Array(); var gc := PackedColorArray(); var gn := PackedVector3Array(); var gi := PackedInt32Array(); var n := 0
			var prof: Array = [[1.45, -0.2], [1.47, 0.72], [1.85, 0.72], [1.90, -0.4]] if th != 2 else [[1.45, -0.1], [1.50, 0.22], [1.66, 0.95], [1.85, 0.95], [1.95, -0.2]]; var shades: Array = [["b9a78c", "cdbca0", "d8c9ae", "a8967c"], ["8a5a3c", "a06a46", "a8744e", "7a4e34"], ["7c808a", "8a8f9a", "9aa0ac", "6a6e78", "50545c"], ["7c808a", "8a8f9a", "9aa0ac", "6a6e78"], ["ccd6e6", "dbe4f0", "eef2f8", "d2dcea"], ["6f6a64", "7a746c", "5a5550", "4a4642"]][th]; var a: int = l.g; var b: int = l.n - 1 - l.g
			for i in range(a, b + 1):
				var r: Vector3 = l.R[i] * side; var e: Vector3 = l.P[i] + r * h; var gap_ := 13.5
				if side != l.side: var m := (l.P[i] as Vector3); var best := 1e9; for j in range(-14, 15): best = minf(best, Vector2(m.x, m.z).distance_to(Vector2(road.P[(l.i0 + i + j * 2 + road.n) % road.n].x, road.P[(l.i0 + i + j * 2 + road.n) % road.n].z))); gap_ = clampf((best - h - road.half) * 0.5, 1.95, 13.5)
				for j in prof.size(): var q: Array = prof[j]; wp.append(e + r * q[0] + Vector3.UP * q[1]); wn.append((-r if j < 2 else (Vector3.UP if j < 3 else r)).normalized()); wc.append(Color(shades[j]) * Color(0.55 + 0.45 * l.light[i], 0.55 + 0.45 * l.light[i], 0.55 + 0.45 * l.light[i], 1.0))
				for j in 4: var w: Vector3 = e + r * lerpf(1.5, maxf(1.95, gap_), j / 3.0); var y0: float = l.P[i].y; var land: float = road.ground(w.x, w.z); w.y = [y0 - 0.05, y0 - 0.12, lerpf(y0 - 0.3, land, 0.6), land - 0.9 if gap_ > 5.0 else y0 - 0.9][j]; gp.append(w); gn.append(Vector3.UP); gc.append(Color(l.light[i], 0.95, 0.4))
				n += 1
			var m_ := prof.size()
			for i in n - 1:
				for j in m_ - 1: var o := i * m_ + j; wi.append_array([o, o + 1, o + m_, o + 1, o + m_ + 1, o + m_])
				for j in 3: var o := i * 4 + j; gi.append_array([o, o + 1, o + 4, o + 1, o + 5, o + 4])
			show_mesh(pack(wp, wn, wi, {Mesh.ARRAY_COLOR: wc}), wood); show_mesh(pack(gp, gn, gi, {Mesh.ARRAY_COLOR: gc}), ground)
# where the police stand: a paved apron from the edge of the road to their door
func aprons() -> void:
	if road.info.posts.is_empty(): return
	var mat: ShaderMaterial = shade.mat(Shade.WAY, ", cull_disabled", {grain = Shade.pic("art/asphalt"), ground = Shade.pic("art/ground"), kind = 4 if road.info.theme == "snow" else 2, half_ = 60.0})
	for q: Dictionary in road.info.posts + road.info.get("fuel", []):
		var pump := not q.has("kind"); var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var H: float = road.half
		for i in 13:
			var x: float = -9.0 + i * 2.25 if not pump else -15.0 + i * 3.6; var s: float = road.lap(q.s + x)
			for d: float in [H + 1.4, H + 3.0, H + 8.0, H + 16.6 if not pump else H + 22.0]: var w: Vector3 = road.at(s, q.side * minf(d, H + 3.0), 0.012) + road.vec(road.R, s) * q.side * maxf(0.0, d - H - 3.0); p.append(w); nn.append(Vector3.UP); uv.append(Vector2(x, d)); c.append(Color(road.light(s, q.side * (H + 1.0)).r, (1.0 if i > 0 and i < 12 else 0.7), 0.0))
		for i in 12: for k in 3: var o := i * 4 + k; idx.append_array([o, o + 4, o + 1, o + 1, o + 4, o + 5])
		show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_COLOR: c}), mat)
# wires from pole to pole
func rope(p: PackedVector3Array, idx: PackedInt32Array, a: Vector3, b: Vector3, sag: float, r := 0.022) -> void:
	var d := (b - a).normalized(); var u := d.cross(Vector3.UP).normalized() * r
	for k in 8:
		var t := k / 7.0; var q := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t); p.append_array([q - u, q + u, q + Vector3.UP * r * 1.6])
		if k > 0: var o := p.size() - 6; for j in 3: idx.append_array([o + j, o + 3 + j, o + (j + 1) % 3, o + (j + 1) % 3, o + 3 + j, o + 3 + (j + 1) % 3])
func string_mesh(p: PackedVector3Array, idx: PackedInt32Array, c: Color) -> void:
	if p.is_empty(): return
	var n := PackedVector3Array(); n.resize(p.size()); n.fill(Vector3.UP); var col := PackedColorArray(); col.resize(p.size()); col.fill(c); show_mesh(pack(p, n, idx, {Mesh.ARRAY_COLOR: col}), shade.mat(Shade.PROP, ", cull_disabled", {}))
func wires() -> void:
	for run: Array in road.info.wires:
		var p := PackedVector3Array(); var idx := PackedInt32Array()
		for i in run.size() - 1:
			var a := Transform3D(Basis(Vector3.UP, run[i][3]), Vector3(run[i][0], run[i][1], run[i][2])); var b := Transform3D(Basis(Vector3.UP, run[i + 1][3]), Vector3(run[i + 1][0], run[i + 1][1], run[i + 1][2]))
			for q: Vector3 in [Vector3(-1.1, 8.9, 0), Vector3(0, 8.9, 0), Vector3(1.1, 8.9, 0), Vector3(-0.8, 8.1, 0), Vector3(0.8, 8.1, 0)]: rope(p, idx, a * q, b * q, 0.9)
		string_mesh(p, idx, Color(0.10, 0.10, 0.11))
# lanterns over the street, and the train on its beam above the pavement
func over_street() -> void:
	var p := PackedVector3Array(); var idx := PackedInt32Array(); var l := []; var tint := []; var hues := [Color.WHITE, Color(1.0, 0.8, 0.45), Color(1.0, 0.55, 0.75)]
	for q: Array in road.info.strings:
		var a: Vector3 = road.at(q[0], -road.half - 6.3, q[1]); var b: Vector3 = road.at(q[0], road.half + 6.3, q[1]); rope(p, idx, a, b, 1.1, 0.02)
		for k in range(1, 12): var t := k / 12.0; l.append(Transform3D(Basis(), a.lerp(b, t) - Vector3.UP * 4.4 * t * (1.0 - t))); tint.append(hues[(k + int(q[0])) % 3])
	string_mesh(p, idx, Color(0.1, 0.1, 0.11)); crowd(props.lantern, l, tint, shade.mat(Shade.PROP, "", {bright = 3.2}), Color.WHITE, [], 260.0)
	if not road.info.has("mono"): return
	var m: Array = road.info.mono; var s: float = m[0]; var end: float = m[0] + fposmod(m[1] - m[0], road.len); var bp := PackedVector3Array(); var bn := PackedVector3Array(); var bc := PackedColorArray(); var bi := PackedInt32Array(); var d: float = float(m[2]) * (road.half + float(m[3])); var h: float = m[4]; var legs := []; var n := 0
	while s <= end:
		var f: Vector3 = road.vec(road.R, s); var c: Vector3 = road.at(s, d, h)
		for k in 5: var e: Array = [[-0.55, 0.0], [-0.55, -1.2], [0.55, -1.2], [0.55, 0.0], [-0.55, 0.0]][k]; bp.append(c + f * e[0] + Vector3.UP * e[1]); bn.append([-f, -Vector3.UP, f, Vector3.UP, -f][k]); bc.append(Color("6f747e"))
		if n % 7 == 0: legs.append(Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)) * Basis.from_scale(Vector3(0.8, h - 1.1, 1.0)), road.at(s, d, (h - 1.1) * 0.5)))
		n += 1; s += 4.0
	for i in n - 1: for k in 4: var o := i * 5 + k; bi.append_array([o, o + 1, o + 5, o + 1, o + 6, o + 5])
	show_mesh(pack(bp, bn, bi, {Mesh.ARRAY_COLOR: bc}), shade.mat(Shade.PROP, ", cull_disabled", {})); var bx := BoxMesh.new(); bx.size = Vector3.ONE; crowd(bx, legs, [], shade.mat(Shade.PROP, "", {}), Color("6f747e"))
	for i in 4: var c := show_mesh(props.mono, shade.mat(Shade.PROP, "", {bright = 2.4})); mono.append(c)
func overhead(dt: float) -> void:
	var m: Array = road.info.mono; var all: float = fposmod(m[1] - m[0], road.len) - 62.0; mono_at = fposmod(mono_at + dt * 24.0, all * 1.6)
	for i in 4: var at: float = m[0] + mono_at + i * 14.6; var c: MeshInstance3D = mono[i]; c.visible = mono_at < all; if c.visible: c.transform = Transform3D(road.frame(at), road.at(at, float(m[2]) * (road.half + float(m[3])), m[4]))
# gulls over the sea, big slow ones over the desert: they circle by themselves
func birds() -> void:
	if road.info.theme in ["neon", "pass", "snow", "works"]: return
	var p := PackedVector3Array([Vector3(0, 0, 0.32), Vector3(0, 0, -0.30), Vector3(0.5, 0, 0.16), Vector3(0.5, 0, -0.12), Vector3(1.15, 0, -0.14), Vector3(-0.5, 0, 0.16), Vector3(-0.5, 0, -0.12), Vector3(-1.15, 0, -0.14)]); var n := PackedVector3Array(); n.resize(8); n.fill(Vector3.UP); var gulls: bool = road.info.theme == "coast"
	var mesh := pack(p, n, PackedInt32Array([0, 1, 2, 2, 1, 3, 2, 3, 4, 0, 5, 1, 5, 6, 1, 5, 7, 6])); var at := []; var cu := []; var r := RandomNumberGenerator.new(); r.seed = 9
	for i in (90 if gulls else 24): var s: float = r.randf() * road.len; var side: float = (-road.info.inside if gulls else (1.0 if r.randf() < 0.5 else -1.0)); at.append(Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if gulls else 1.7)), road.at(s, side * r.randf_range(20.0, 60.0), r.randf_range(9.0, 24.0) if gulls else r.randf_range(38.0, 60.0)))); cu.append(Color(r.randf() * 6.28, r.randf_range(8.0, 22.0), r.randf_range(0.7, 1.2), 1.0 if gulls else 0.0))
	var m: ShaderMaterial = shade.mat(Shade.BIRD, ", cull_disabled", {}); clocked.append(m); crowd(mesh, at, [], m, Color.WHITE, cu, 420.0)
func fields() -> void:
	var w := int(road.gx[1]); var h := int(road.gz[1]); var mat: ShaderMaterial = shade.mat(Shade.LAND, "", {ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), kind = THEMES.find(road.info.theme), lake = road.info.get("lake", -99.0)}); var c: float = road.cell
	for bz in range(0, h - 1, 24): for bx in range(0, w - 1, 24):
		var p := PackedVector3Array(); var nn := PackedVector3Array(); var col := PackedColorArray(); var idx := PackedInt32Array(); var ex := mini(bx + 24, w - 1); var ez := mini(bz + 24, h - 1); var m := ex - bx + 1; var top := -99.0
		for j in range(bz, ez + 1): for i in range(bx, ex + 1):
			var o := j * w + i; p.append(Vector3(road.gx[0] + i * c, road.land[o], road.gz[0] + j * c)); top = maxf(top, road.land[o]); nn.append(Vector3(road.land[j * w + maxi(i - 1, 0)] - road.land[j * w + mini(i + 1, w - 1)], 2.0 * c, road.land[maxi(j - 1, 0) * w + i] - road.land[mini(j + 1, h - 1) * w + i]).normalized()); col.append(Color8(road.shade[o * 3], road.shade[o * 3 + 1], road.shade[o * 3 + 2]))
		if road.info.theme in ["coast", "neon"] and top < -4.0: continue
		for j in ez - bz: for i in ex - bx:
			if road.hole[(bz + j) * (w - 1) + bx + i] == 0: var o := j * m + i; idx.append_array([o, o + 1, o + m, o + 1, o + m + 1, o + m])
		if idx.size() > 0: show_mesh(pack(p, nn, idx, {Mesh.ARRAY_COLOR: col}), mat)
	if road.info.theme in ["pass", "works"]: var pl := PlaneMesh.new(); pl.size = Vector2(9000, 9000); var f := show_mesh(pl, mat); f.position = Vector3(road.P[0].x, road.info.hlo + 0.5, road.P[0].z)
	if road.info.theme == "snow": var sp := PlaneMesh.new(); sp.size = Vector2(9000, 9000); var se := show_mesh(sp, mat); se.position = Vector3(road.P[0].x, float(road.info.lake) - 0.25, road.P[0].z)
	if road.info.theme == "canyon": var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); var e := show_mesh(pm, shade.mat(Shade.LAND, "", {ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), kind = 1})); e.position = Vector3(road.P[0].x, 6.0, road.P[0].z)
func sea() -> void: var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); var m: ShaderMaterial = shade.mat(Shade.SEA, "", {waves = Shade.pic("art/water")}); clocked.append(m); var e := show_mesh(pm, m); e.position = Vector3(road.P[0].x, -0.4 if road.info.theme == "coast" else -3.0, road.P[0].z)
# many of the same thing, in patches so that what lies behind you is not drawn
# The lighter picture: what stands beside the road shows up later. The road, the hills and the cars stay as they are.
func thin(on: bool) -> void:
	for n: Node in get_children() if on or thinned else []:
		if not n is GeometryInstance3D: continue
		if not n.has_meta("far"): n.set_meta("far", n.visibility_range_end)
		var far: float = n.get_meta("far"); if far > 0.0: n.visibility_range_end = maxf(70.0, far * 0.55) if on else far
	thinned = on
var thinned := false
func crowd(mesh: Mesh, places: Array, tints: Array, mat: Material, tint := Color.WHITE, custom: Array = [], reach := 0.0, spread := 0.0) -> void:
	var bins := {}
	for i in places.size():
		var o: Vector3 = places[i].origin; var k := Vector2i(int(floorf(o.x / 170.0)), int(floorf(o.z / 170.0))); if not bins.has(k): bins[k] = []
		bins[k].append(i)
	for k: Vector2i in bins:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = not custom.is_empty(); mm.mesh = mesh; mm.instance_count = bins[k].size()
		for j in bins[k].size(): var i: int = bins[k][j]; mm.set_instance_transform(j, places[i]); mm.set_instance_color(j, tints[i] if i < tints.size() else tint); if not custom.is_empty(): mm.set_instance_custom_data(j, custom[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.extra_cull_margin = spread; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if reach > 0.0: mi.visibility_range_end = reach
		add_child(mi)
static func mirrored(m: Mesh) -> Mesh:
	var a := m.surface_get_arrays(0); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]; for i in p.size(): p[i].x = -p[i].x; n[i].x = -n[i].x
	for i in range(0, x.size(), 3): var t := x[i]; x[i] = x[i + 1]; x[i + 1] = t
	a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = x; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return o
func things() -> void:
	var by := {}; var tint := {}; var rockcol := {coast = Color("9a8468"), canyon = Color("b0643c"), neon = Color("666a72"), pass_ = Color("5c6266"), snow = Color("747c8a"), works = Color("4a4644")}; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for o: Array in road.objects:
		if o[0] == "build": continue
		if not by.has(o[0]): by[o[0]] = []; tint[o[0]] = []
		by[o[0]].append(Transform3D(Basis(Vector3.UP, o[4]) * Basis.from_scale(Vector3(o[5], o[6], o[7])), Vector3(o[1], o[2], o[3]))); var c := Color.WHITE
		if o[0] in ["rock", "rock2", "arch"]: c = rockcol[th_(road.info.theme)].lerp(Color.WHITE, rng.randf() * 0.12)
		elif o[0] in ["cactus", "villa", "cottage"] or green.has(o[0]) or garden.has(o[0]): c = Color(rng.randf_range(0.8, 1.1), rng.randf_range(0.85, 1.05), rng.randf_range(0.75, 1.0)) if not o[0] in ["cherry", "weeping"] else Color(1.0, rng.randf_range(0.86, 1.04), rng.randf_range(0.92, 1.04))
		tint[o[0]].append(c if o.size() < 9 else Color(o[8]))
	leaf = shade.mat(Shade.LEAF, ", cull_disabled", {leaves = Shade.pic("world/leaves")}); clocked.append(leaf); var leaf2: ShaderMaterial; var solid: ShaderMaterial = shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.2, fire = 1.9 if road.info.theme == "works" else 0.0})
	if garden: leaf2 = shade.mat(Shade.GARDEN, ", cull_disabled", {leaves = Shade.pic("world/garden"), mask = Shade.pic("world/garden_a")}); clocked.append(leaf2)
	var over := func(m: Mesh, k: String) -> Mesh: return m if not road.flip or k in road.WORDS else mirrored(m)
	for k: String in by:
		var far: float = {rack = 300.0, coils = 170.0, pot = 260.0, heap = 340.0, tank = 620.0, spout = 420.0, tuft = 90.0, dry = 90.0, scrub = 200.0, agave = 180.0, bush = 260.0, cactus = 420.0, chevron = 420.0, fence = 260.0, barrel = 160.0, crates = 160.0, folk1 = 150.0, folk2 = 150.0, folk3 = 150.0, vending = 220.0, stall = 240.0, bench = 130.0, stop = 260.0, fir = 460.0, fir2 = 300.0, fir3 = 520.0, drift = 190.0, drift2 = 170.0, toro = 160.0, torii = 420.0, mirror = 200.0, cherry = 420.0, weeping = 420.0, maple = 260.0, plume = 100.0, fern = 90.0, shrub = 240.0, bamboo = 260.0, gallery = 420.0, gallerylit = 420.0, teahouse = 420.0, lights = 300.0, tree = 260.0, hedge = 260.0, bloom = 220.0, van = 260.0, pole = 420.0}.get(k, 0.0); far *= Shade.reach
		if props.has(k): crowd(over.call(props[k], k), by[k], tint[k] if not green.has(k) and not garden.has(k) else [], solid, Color.WHITE, [], far)
		if green.has(k): crowd(over.call(green[k], k), by[k], [], leaf, Color.WHITE, tint[k], far)
		if garden.has(k): crowd(garden[k], by[k], [], leaf2, Color.WHITE, tint[k], far)
	var q: Transform3D = by.gantry[0]; var gm := QuadMesh.new(); gm.size = Vector2(9.4, 2.4); var m := show_mesh(gm, shade.mat(Shade.SIGN, ", cull_disabled", {words = Shade.pic("art/boards"), cells = Vector2(2, 3), neon = 0.0})); m.transform = Transform3D(Basis(Vector3.UP, road.info.get("turn", 0.0) + q.basis.get_euler().y + PI), q.origin + Vector3(0, 8.6, 0) - q.basis.z.normalized() * 0.8)
# cars that somebody left beside the road
func parked() -> void:
	var dark: ShaderMaterial = shade.mat(Shade.SHADOW, ", blend_mix, depth_draw_never", {dark = 0.9})
	for q: Array in road.info.parked:
		var c := Car.new(); add_child(c); c.dress({car = q[4], paint = int(q[5]), livery = 0, mark = 9}, false, shade); c.light("gain", look.gain); c.light("solid", 1.0); c.light("shade", 1.6); c.light("lamps", 0.0); c.position = Vector3(q[0], q[1], q[2]); c.rotation.y = q[3]
		var m := PlaneMesh.new(); m.size = Vector2(2.5, 5.2); var sh := show_mesh(m, dark, 6); sh.position = c.position + Vector3(0, 0.03, 0); sh.rotation.y = q[3]
		for n: Node in c.get_children() + [sh]: if n is GeometryInstance3D: n.visibility_range_end = 170.0
# light in damp air
func halos() -> void:
	var t := []; var col := []; var cu := []; for h: Array in road.info.halos: t.append(Transform3D(Basis(), Vector3(h[0], h[1], h[2]))); cu.append(Color(h[3], h[4], h[5], 0)); col.append(Color(h[6]))
	crowd(QuadMesh.new(), t, col, shade.mat(Shade.HALO, ", blend_add, depth_draw_never, cull_disabled"), Color.WHITE, cu, 0.0, 9.0)
func fireworks() -> void:
	var m: ShaderMaterial = shade.mat(Shade.FIRE, ", blend_add, depth_draw_never, cull_disabled"); clocked.append(m); var rng := RandomNumberGenerator.new(); rng.seed = 8
	for n in road.info.fire.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); mm.instance_count = 330; var f: Array = road.info.fire[n]
		for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), (i % 3) * 0.031 + n * 0.047, rng.randf()))
		mm.custom_aabb = AABB(Vector3(-260, -260, -260), Vector3(520, 520, 520)); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.position = Vector3(f[0], f[1], f[2]); add_child(i)
func falls() -> void:
	var m: ShaderMaterial = shade.mat(Shade.FALL, ", cull_disabled", {waves = Shade.pic("art/water")}); clocked.append(m)
	for f: Array in road.info.falls:
		var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
		for j in 9: var y := j / 8.0; for i in 5: var x := i / 4.0; p.append(Vector3(-2.6 * pow(1.0 - y, 0.5) - 1.1 + 3.4 * y, f[5] * y, (x - 0.5) * f[4] * (1.45 - 0.45 * y))); nn.append(Vector3(-1, 0.3, 0).normalized()); uv.append(Vector2(x, 1.0 - y))
		for j in 8: for i in 4: var o := j * 5 + i; idx.append_array([o, o + 1, o + 5, o + 1, o + 6, o + 5])
		var e := show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv}), m); e.position = Vector3(f[0], f[1], f[2]); e.rotation.y = f[3]; e.visibility_range_end = 420.0
# blossom in the air: always the same few hundred, wrapped round whoever looks
func petals() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(0.075, 0.055); mm.mesh = q; mm.instance_count = 360; var rng := RandomNumberGenerator.new(); rng.seed = 4
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	mm.custom_aabb = AABB(Vector3(-9000, -9000, -9000), Vector3(18000, 18000, 18000)); var m: ShaderMaterial = shade.mat(Shade.PETAL, ", cull_disabled"); clocked.append(m); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
# snow in the air, wrapped round whoever looks, and the cable car over the road: a rope on each side of its masts, cabins going up and coming down
func flakes() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(0.050, 0.050); mm.mesh = q; mm.instance_count = 420; var rng := RandomNumberGenerator.new(); rng.seed = 6
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	mm.custom_aabb = AABB(Vector3(-9000, -9000, -9000), Vector3(18000, 18000, 18000)); var m: ShaderMaterial = shade.mat(Shade.FLAKE, ", cull_disabled"); clocked.append(m); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
var cabins: Array = []; var line_: Array = [PackedVector3Array(), PackedVector3Array()]; var ride := 0.0
func lift() -> void:
	var b := Basis(Vector3.UP, float(road.info.lift_yaw)); var p := PackedVector3Array(); var idx := PackedInt32Array()
	for k in 2:
		var pts: Array = road.info.lift.map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2]) + b.x * (3.0 if k == 0 else -3.0))
		for i in pts.size() - 1: rope(p, idx, pts[i], pts[i + 1], 3.2, 0.035); for j in 12: var t := j / 12.0; line_[k].append(pts[i].lerp(pts[i + 1], t) - Vector3.UP * 12.8 * t * (1.0 - t))
		line_[k].append(pts[-1])
	string_mesh(p, idx, Color(0.08, 0.09, 0.10)); var m: ShaderMaterial = shade.mat(Shade.PROP, "", {bright = 1.4}); for i in 10: cabins.append(show_mesh(props.gondola, m))
func cable(dt: float) -> void:
	ride = fmod(ride + dt * 0.0105, 1.0); var b := Basis(Vector3.UP, float(road.info.lift_yaw))
	for i in cabins.size():
		var k := i % 2; var u := fmod(ride + (i / 2) * 0.2, 1.0); if k == 1: u = 1.0 - u
		var l: PackedVector3Array = line_[k]; var f := u * (l.size() - 1); var j := mini(int(f), l.size() - 2); cabins[i].transform = Transform3D(b * Basis(Vector3.RIGHT, sin(time * 0.9 + i) * 0.035), l[j].lerp(l[j + 1], f - j))
# where a slide should brush the inside of a bend
var clips: MultiMesh; var clip_t := {}
# ---- the steelworks: runners full of liquid steel, what falls into them, flames, steam, and the ladles that travel over the road
var ladles: Array = []
func forge() -> void:
	shade.share({mist = Vector4(0.0, 20.0, 0.0, 0.0)}); halos(); var ground: Texture2D = Shade.pic("art/ground"); var steel: ShaderMaterial = shade.mat(Shade.STEEL, ", cull_disabled", {ground = ground, skin = 0.40}); var fall: ShaderMaterial = shade.mat(Shade.STEEL, ", cull_disabled", {ground = ground, skin = 0.12, pace = 9.0}); clocked.append_array([steel, fall]); var stone: ShaderMaterial = shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.2, fire = 3.0}); var sparks := []; var cu := []; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for q: Array in road.info.runners:
		var sd: float = q[2]; var off: float = road.half + float(q[3]); var hw: float = q[4]; var p := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var wp := PackedVector3Array(); var wn := PackedVector3Array(); var wc := PackedColorArray(); var wi := PackedInt32Array(); var k := 0
		var prof := [[-hw - 0.45, -0.4], [-hw - 0.40, 1.75], [-hw, 1.75], [-hw + 0.12, 1.2], [hw - 0.12, 1.2], [hw, 1.75], [hw + 0.40, 1.75], [hw + 0.45, -0.4]]; var s: float = q[0]
		while s <= float(q[1]) + 0.5:
			var o: Vector3 = road.at(s, sd * off); var r: Vector3 = road.vec(road.R, s); r.y = 0.0; r = r.normalized()
			for e: float in [-1.0, 1.0]: p.append(o + r * e * (hw - 0.04) + Vector3.UP * 1.46); n.append(Vector3.UP); uv.append(Vector2(s, e * hw))
			for j in 8: var a: Array = prof[j]; wp.append(o + r * a[0] + Vector3.UP * a[1]); wn.append((r * [-1.0, -0.6, 0.6, 1.0, -1.0, -0.6, 0.6, 1.0][j] + Vector3.UP * [0.0, 0.8, 0.8, 0.2, 0.2, 0.8, 0.8, 0.0][j]).normalized()); wc.append(Color("5a4a42"))
			if k > 0:
				var b := (k - 1) * 2; idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2]); for j in 7: var c := (k - 1) * 8 + j; wi.append_array([c, c + 1, c + 8, c + 1, c + 9, c + 8])
			k += 1; s += 4.0
		var last := (k - 1) * 8; for j in [0, last]: wi.append_array([j, j + 1, j + 7, j + 1, j + 6, j + 7, j + 2, j + 3, j + 5, j + 3, j + 4, j + 5])
		show_mesh(pack(p, n, idx, {Mesh.ARRAY_TEX_UV: uv}), steel); show_mesh(pack(wp, wn, wi, {Mesh.ARRAY_COLOR: wc}), stone)
		var f: Vector3 = road.at(q[1], sd * off); var x: Vector3 = road.vec(road.R, q[1]); var z: Vector3 = road.vec(road.T, q[1]); var fp := PackedVector3Array(); var fn := PackedVector3Array(); var fu := PackedVector2Array(); var fi := PackedInt32Array()          # the steel falling out of the spout, round and thinner towards its foot
		for i in 7: for j in 9: var a := j * TAU / 8.0; var t := i / 6.0; var w := lerpf(0.55, 0.30, sqrt(t)); fp.append(f + x * cos(a) * w * 1.2 + z * (sin(a) * w * 0.6 - 0.75 - 0.5 * sqrt(t)) + Vector3.UP * lerpf(7.45, 1.4, t)); fn.append(Vector3.UP); fu.append(Vector2(-t * 3.0, a * 0.3))
		for i in 6: for j in 8: var o := i * 9 + j; fi.append_array([o, o + 1, o + 9, o + 1, o + 10, o + 9])
		show_mesh(pack(fp, fn, fi, {Mesh.ARRAY_TEX_UV: fu}), fall); for i in 46: sparks.append(Transform3D(Basis(), f - z * 1.25 + Vector3.UP * 1.6)); cu.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var sm: ShaderMaterial = shade.mat(Shade.SPARKLE, ", blend_add, depth_draw_never, cull_disabled"); clocked.append(sm); crowd(QuadMesh.new(), sparks, [], sm, Color.WHITE, cu, 190.0, 6.0)
	var pl := []; var pc := []; for q: Array in road.info.flames: pl.append(Transform3D(Basis(), Vector3(q[0], q[1], q[2]))); pc.append(Color(0.0, q[3], q[4], rng.randf()))
	for q: Array in road.info.steam: pl.append(Transform3D(Basis(), Vector3(q[0], q[1], q[2]))); pc.append(Color(1.0, q[3], q[4], rng.randf()))
	var pm: ShaderMaterial = shade.mat(Shade.PLUME, ", blend_add, depth_draw_never, cull_disabled", {ground = ground}); clocked.append(pm); crowd(QuadMesh.new(), pl, [], pm, Color.WHITE, pc, 0.0, 70.0)
	var lm: ShaderMaterial = shade.mat(Shade.PROP, "", {bright = 3.4, lift = 0.3}); for q: Array in road.info.cranes: ladles.append([show_mesh(props.ladle, lm), Vector3(q[0], q[1], q[2]), Basis(Vector3.UP, q[3])])
func haul() -> void:          # there and back along the rail, a rest at each end; the pot swings a little after it
	for i in ladles.size():
		var l: Array = ladles[i]; var u := fposmod(time * 0.045 + i * 0.37, 1.0) * 2.0; var way := smoothstep(0.12, 0.88, u) if u < 1.0 else 1.0 - smoothstep(0.12, 0.88, u - 1.0); l[0].transform = Transform3D(l[2] * Basis(Vector3(0, 0, 1), sin(time * 1.1 + i) * 0.012), l[1] + l[2].x * lerpf(-13.5, 13.5, way))
const CLIP := Color(1.0, 0.30, 0.52); const CLIPPED := Color(0.55, 1.0, 0.62)
func mark_clips(bends: Array) -> void:
	if clips: return
	clips = MultiMesh.new(); clips.transform_format = MultiMesh.TRANSFORM_3D; clips.use_colors = true; clips.mesh = props.marker; clips.instance_count = bends.size() * 3
	for b: Dictionary in bends:
		for k in 3: var s: float = road.lap(b.clip + (k - 1) * 4.0); clips.set_instance_transform((b.n - 1) * 3 + k, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if k == 1 else 0.72)), road.at(s, signf(b.clip_d) * (road.half + 0.75)))); clips.set_instance_color((b.n - 1) * 3 + k, CLIP)
	var i := MultiMeshInstance3D.new(); i.multimesh = clips; i.material_override = shade.mat(Shade.PROP, "", {bright = 2.6}); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
func tint_clip(n: int, c: Color) -> void:
	for k in 3: clips.set_instance_color((n - 1) * 3 + k, c)
func clipped(n: int) -> void:
	clip_t[n] = 2.0; tint_clip(n, CLIPPED)
# the lamps of the two cars reach the trees and the hill too
func beams(race: Node3D) -> void:
	for e: Array in [["", race.me], ["2", race.guest]]:
		var c: RefCounted = e[1]; var v := Vector4.ZERO; var way := Vector3.BACK
		if c and c.wrecked <= 0.0: var n: Node3D = race.looks[c].car; way = n.global_basis.z.normalized(); var p := n.global_position; v = Vector4(p.x, p.y + 0.6, p.z, 2.6)
		shade.put("lampcar" + e[0], v); shade.put("lampdir" + e[0], way)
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
	var wall: ShaderMaterial = shade.mat(Shade.WALL, ", cull_disabled", {light = Shade.pic("world/%s_light" % road.id, false, 2 if road.flip else 0), len = road.len}); var p := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var m := prof.size()
	for i in range(a - 1, b + 2):
		var s: float = i * road.ds; var r: Vector3 = road.vec(road.R, s)
		for j in m: var q: Array = prof[j]; p.append(road.at(s, q[0], q[1] - 0.1)); nn.append((-r * signf(q[0]) * (1.0 if q[1] < 4.0 else 0.4) - Vector3.UP * (0.0 if q[1] < 4.0 else 1.0)).normalized()); uv.append(Vector2(s, 0.5)); u2.append(Vector2(1, 0)); var col := Color(q[2]); col.a = 1.0 - q[3]; c.append(col)
	for i in p.size() / m - 1: for j in m - 1: var o := i * m + j; idx.append_array([o, o + 1, o + m, o + 1, o + m + 1, o + m])
	show_mesh(pack(p, nn, idx, {Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_TEX_UV2: u2, Mesh.ARRAY_COLOR: c}), wall)
	var face: Array = [Color("efe6d4"), Color("efe6d4"), Color("b9a78e"), Color("a8967c")] if road.info.theme != "snow" else [Color("c9ced6"), Color("c9ced6"), Color("dfe6f0"), Color("e8eef7")]
	for e: Array in [[a - 1, -1.0], [b + 1, 1.0]]:
		var s: float = e[0] * road.ds; var fp := PackedVector3Array(); var fn := PackedVector3Array(); var fc := PackedColorArray(); var fi := PackedInt32Array(); var u := PackedVector2Array(); var uz := PackedVector2Array(); var dir: Vector3 = road.vec(road.T, s) * e[1]
		for j in m:
			var q: Array = prof[j]; var t := Vector2(q[0], q[1]); var far := Vector2(q[0] * 3.6, 24.0 if q[1] > 0.0 else -6.0); if q[1] in [3.4, 5.0]: far = Vector2(signf(q[0]) * H * 3.6, lerpf(-6.0, 24.0, 0.4 if q[1] < 4 else 0.8))
			if road.info.theme == "snow": var u_: float = q[0] / H; far = Vector2(u_ * H * 2.7, (16.5 + 2.0 * sin(j * 2.3)) * (1.0 - 0.62 * absf(u_ * u_ * u_)) if q[1] > 0.0 else -6.0)          # a broken face of rock, the snow of the hill lies above it
			for w: Vector2 in [t, t.lerp(far, 0.05), t.lerp(far, 0.05), far]: fp.append(road.at(s, w.x, w.y) + dir * (0.5 if w != far else 0.2)); fn.append(dir); u.append(Vector2(s, 0.5)); uz.append(Vector2.ZERO)
			fc.append_array(face)
		if road.info.theme == "snow":
			var ri := PackedInt32Array(); var rc := PackedColorArray(); for q in fp.size(): rc.append(Color(0.9, 1.0, 0.1))
			for j in m - 1: var o := j * 4 + 2; ri.append_array([o, o + 1, o + 4, o + 1, o + 5, o + 4])
			show_mesh(pack(fp, fn, ri, {Mesh.ARRAY_COLOR: rc}), shade.mat(Shade.LAND, ", cull_disabled", {ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), kind = 4}))
		for j in m - 1: for k: int in ([0] if road.info.theme == "snow" else [0, 2]): var o := j * 4 + k; fi.append_array([o, o + 1, o + 4, o + 1, o + 5, o + 4])
		show_mesh(pack(fp, fn, fi, {Mesh.ARRAY_TEX_UV: u, Mesh.ARRAY_TEX_UV2: uz, Mesh.ARRAY_COLOR: fc}), wall)
func tick(dt: float) -> void:
	for n: int in clip_t.keys():
		clip_t[n] -= dt; if clip_t[n] <= 0.0: clip_t.erase(n); tint_clip(n, CLIP)
	time += dt; if not mono.is_empty(): overhead(dt)
	if not cabins.is_empty(): cable(dt)
	if not ladles.is_empty(): haul()
	for m: ShaderMaterial in clocked: m.set_shader_parameter("clock", time)
