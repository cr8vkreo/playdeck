extends "town.gd"
# Halcyon Pier, the last night of the season. The storm took the gangway, the power is out, and something is coming up the
# legs. The shore lies at +z, the open sea at -z. An arcade, a square with a carousel, a ballroom on the west side and the
# dodgems on the east, and at the far end the engine house with the lighthouse on top of it.
const Works := preload("works.gd")
const Raid := preload("raid.gd")
const Gun_ := preload("gun.gd")
const WIDE := 17.0; const SOUTH := 29.0; const NORTH := -78.0; const ROUND := Vector3(0, 0, -10.5)
const ROSE := Color(0.62, 0.30, 0.30); const NAVY := Color(0.13, 0.20, 0.34); const SOOT := Color(0.16, 0.17, 0.19); const BONE := Color(0.86, 0.82, 0.70); const BRASS := Color(0.60, 0.44, 0.18); const PAINTS := [Color(0.72, 0.14, 0.12), Color(0.86, 0.80, 0.64), Color(0.10, 0.34, 0.38), Color(0.80, 0.56, 0.16)]
const WARM := Color(1.0, 0.70, 0.36); const PINK := Color(1.0, 0.28, 0.46); const JADE := Color(0.20, 1.0, 0.74); const GOLD := Color(1.0, 0.76, 0.28); const ICE := Color(0.55, 0.80, 1.0)
# zone: x0, z0 (north), x1, z1 (south)
const ZONES := {arcade = [-10.0, 6.0, 10.0, 24.0], square = [-17.0, -26.0, 17.0, 6.0], ballroom = [-14.0, -52.0, -1.0, -26.0], dodgems = [3.0, -52.0, 14.0, -26.0], head = [-17.0, -78.0, 17.0, -52.0]}
const NAMES_ := {arcade = "THE ARCADE", square = "THE SQUARE", ballroom = "THE BALLROOM", dodgems = "THE DODGEMS", head = "THE PIER HEAD"}
const DOORS := [[Vector3(0, 0, 6), 750, "arcade", "square"], [Vector3(-7.5, 0, -26), 1000, "square", "ballroom"], [Vector3(8.5, 0, -26), 1000, "square", "dodgems"], [Vector3(-7.5, 0, -52), 1250, "ballroom", "head"], [Vector3(8.5, 0, -52), 1250, "dodgems", "head"]]
const DOOR := 1.45               # half as wide as a door is
const CLAWS := [Vector3(14.6, 0, -16.5), Vector3(-12.6, 0, -48.6), Vector3(12.6, 0, -39.0), Vector3(9.8, 0, -73.6)]
const CLAW_TURN := [-PI / 2, PI / 2, -PI / 2, -PI / 2]
var gates: Array = []; var windows: Array = []; var climbs: Array = []; var stands: Array = []      # stands: what can be used. {kind, id, at, aim, zone}
var lamps: Array = []; var strings: Array = []; var neons: Array = []; var round_ := Node3D.new(); var horses: Array = []; var beam := Node3D.new(); var sweep := SpotLight3D.new(); var wheel_: Node3D; var claw_: Node3D; var grab_: Node3D; var claw_beam: MeshInstance3D; var claw_at := 0; var puck: MeshInstance3D; var lever: Node3D; var sea := MeshInstance3D.new(); var sea_: ShaderMaterial; var sky_: ShaderMaterial; var floor_glow: MeshInstance3D; var ferry := Node3D.new()
var clock := 0.0; var on := false; var on_t := 0.0; var tide := 0.0; var tide_to := 0.0; var turning := 0.0; var flash := 0.0; var sparks := 0.0; var sharp := 0.0      # sharp: how long the dodgems' floor stays alive
var props: Dictionary = {}; var tools_ := {}
func home() -> Vector3: return Vector3(0, 0, 19.0)
func spare() -> Array: return []
func floor_kind(_p: Vector3) -> String: return "stone"
static func zone_of(p: Vector3) -> String:
	for z: String in ZONES: var q: Array = ZONES[z]; if p.x > q[0] and p.x < q[2] and p.z > q[1] and p.z <= q[3]: return z
	return ""
func build() -> void:
	luck.seed = 1962; wet = true; calm = true; grid = 13.0; ways_ = "res://pier/ways.json"; props_ = "res://pier/props.txt"; props = Gun_.read(props_).parts
	light(); water(); deck(); arcade(); square(); ballroom(); dodgems(); head(); make_gates(); carousel(); lighthouse(); boat(); strings_(); stand(); finish(); find_ways(); power(false)

# ---- night, moon, water
func light() -> void:
	var we := WorldEnvironment.new(); we.environment = env; add_child(we); var sky := Sky.new(); sky_ = ShaderMaterial.new(); sky_.shader = preload("shaders/pier_sky.gdshader"); sky_.set_shader_parameter("grain", Kit.picture("grain")); var moon := Vector3(0.36, 0.46, -0.81).normalized(); sky_.set_shader_parameter("moon_at", moon)
	sky.sky_material = sky_; sky.radiance_size = Sky.RADIANCE_SIZE_64; sky.process_mode = Sky.PROCESS_MODE_QUALITY; env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("7295b8"); env.ambient_light_energy = 2.3; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.62; env.adjustment_enabled = true; env.adjustment_contrast = 1.08; env.adjustment_saturation = 1.22
	env.fog_enabled = true; env.fog_light_color = Color("1d303c"); env.fog_density = 0.013; env.fog_sky_affect = 0.0; env.fog_light_energy = 1.0
	sun.look_at_from_position(moon, Vector3.ZERO); sun.light_color = Color("a9c6ea"); sun.light_energy = 1.35; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 40.0; sun.directional_shadow_split_1 = 0.22; sun.shadow_bias = 0.05; sun.shadow_normal_bias = 1.4; sun.shadow_blur = 1.2; add_child(sun)
func water() -> void:
	var p := PlaneMesh.new(); p.size = Vector2(620, 620); p.subdivide_width = 110; p.subdivide_depth = 110; sea.mesh = p; sea_ = ShaderMaterial.new(); sea_.shader = preload("shaders/sea.gdshader"); sea_.set_shader_parameter("grain", Kit.picture("grain")); sea_.set_shader_parameter("moon_at", sky_.get_shader_parameter("moon_at")); sea.material_override = sea_; sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sea.position = Vector3(0, -4.4, -24); add_child(sea)
# ---- small tools
func pile(skin: String) -> Pile:       # what stands under a roof is dry
	var z := zone_of(here); var dry := here.y < 5.7 and (z in ["arcade", "ballroom", "dodgems"] or (absf(here.x) < 4.9 and here.z < -66.1 and here.z > -76.4))
	var key := "%s@%d_%d%s" % [skin, floori(here.x / grid), floori(here.z / grid), "~" if dry else ""]; if not piles.has(key): piles[key] = Pile.new()
	return piles[key]
func w(from: String, s0: float, s1: float, y0: float, y1: float, q: Array) -> Array:      # a hole in a wall of the hall q = [x0, z0, x1, z1], from its place in the world
	var a := (s0 - q[0] if from == "N" else q[2] - s1 if from == "S" else s0 - q[1] if from == "E" else q[3] - s1) as float; return [a, a + s1 - s0, y0, y1]
func hall(q: Array, h: float, holes: Dictionary, outer: Array, inner: Array, frame: Color) -> void:
	var l := {}; for k: String in "NESW": l[k] = holes.get(k, []).map(func (r: Array) -> Array: return w(k, r[0], r[1], r[2], r[3], q)); l[k].sort_custom(func (a: Array, b: Array) -> bool: return a[0] < b[0])
	side(q[0], -q[1], q[2], -q[1], 0, h, l.N, outer, inner, frame, 0.24); side(q[2], -q[1], q[2], -q[3], 0, h, l.E, outer, inner, frame, 0.24); side(q[2], -q[3], q[0], -q[3], 0, h, l.S, outer, inner, frame, 0.24); side(q[0], -q[3], q[0], -q[1], 0, h, l.W, outer, inner, frame, 0.24)
func plain(how := {}) -> Dictionary: how.solid = false; how.skirt = false; how.low = how.get("low", false); return how
func bar(mid: Vector3, size: Vector3, yaw := 0.0) -> void:      # people stop here, bullets do not
	if not bodies.has("bar"): var b := StaticBody3D.new(); b.collision_layer = 32 | 64; b.collision_mask = 0; b.set_meta("kind", "none"); b.set_meta("bar", true); add_child(b); bodies.bar = b
	var s := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = size; s.shape = x; s.transform = Transform3D(Basis(Vector3.UP, yaw), mid); bodies.bar.add_child(s)
func lamp(at: Vector3, how := {}) -> Dictionary:       # {tone, far, much, down, wide, glass, group, flick, wake}
	var tone: Color = how.get("tone", WARM); var l := OmniLight3D.new(); l.position = at + Vector3(0, how.get("drop", -0.25), 0); l.omni_range = how.get("far", 10.0) * 1.25; l.light_energy = 0.0; l.light_color = tone; l.omni_attenuation = 1.15; add_child(l); var parts: Array = [l]
	if how.get("glass", 1.0) > 0.0: var g: MeshInstance3D = Raid.glow(tone, how.get("glass", 1.0), how.get("wide", 0.9)); g.position = at; add_child(g); parts.append(g)
	if how.has("down"): var c: MeshInstance3D = Raid.cone(how.down, how.down * 0.55, tone, 0.20); c.position = at; add_child(c); parts.append(c)
	var q := {at = at, parts = parts, much = how.get("much", 3.2) * 3.0, group = how.get("group", "main"), flick = how.get("flick", 0.0), k = 0.0}; lamps.append(q); return q
func bulbs(points: Array, tones: Array, parent: Node3D = self, how := {}) -> void:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); m.mesh = q; m.instance_count = points.size()
	for i in points.size(): m.set_instance_transform(i, Transform3D(Basis(), points[i])); m.set_instance_color(i, tones[i % tones.size()]); m.set_instance_custom_data(i, Color(luck.randf(), float(i % int(how.get("beat", 3))) / float(how.get("beat", 3)), 0, 0))
	var n := MultiMeshInstance3D.new(); n.multimesh = m; var k := ShaderMaterial.new(); k.shader = preload("shaders/bulb.gdshader"); k.set_shader_parameter("wide", how.get("wide", 0.15)); k.set_shader_parameter("run", how.get("run", 0.0)); n.material_override = k; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 1.0; parent.add_child(n); var mid := Vector3.ZERO
	for p: Vector3 in points: mid += p / points.size()
	strings.append({mat = k, at = parent.position + mid if parent != self else mid, k = 0.0, always = how.get("always", false)})
func line_of(a: Vector3, b: Vector3, step_: float, sag := 0.0) -> Array: var n := maxi(1, roundi(a.distance_to(b) / step_)); return range(n + 1).map(func (i: int) -> Vector3: var t := float(i) / n; return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
func wire(a: Vector3, b: Vector3, sag: float, tones := [WARM], step_ := 0.62) -> void:        # a cable with lamps on it, from post to post
	var l := line_of(a, b, step_, sag); bulbs(l.map(func (p: Vector3) -> Vector3: return p - Vector3(0, 0.05, 0)), tones, self, {beat = 4})
	for i in range(0, l.size() - 1): var d: Vector3 = l[i + 1] - l[i]; box("paint", (l[i] + l[i + 1]) * 0.5, Vector3(0.012, 0.012, d.length()), SOOT, plain({yaw = atan2(-d.x, -d.z), pitch = asin(d.normalized().y)}))
func neon(text: String, at: Vector3, yaw: float, size: float, tone: Color, how := {}) -> void:
	var l := Label3D.new(); l.text = text; l.font = Kit.big(); l.font_size = 128; l.pixel_size = size / 128.0; l.outline_size = 22; l.shaded = false; l.double_sided = false; l.position = at; l.rotation.y = yaw; l.alpha_cut = Label3D.ALPHA_CUT_DISABLED; l.outline_modulate = tone * 0.2; add_child(l); var parts: Array = [l]
	if how.get("halo", true): var long := text.length() * size * 0.50; var n := maxi(1, roundi(long / (size * 2.2))); for i in n: var g: MeshInstance3D = Raid.glow(tone, 0.16, size * 1.9); g.position = at + Basis(Vector3.UP, yaw) * Vector3((float(i) + 0.5) / n * long - long * 0.5, 0, 0.1); add_child(g); parts.append(g)
	neons.append({label = l, parts = parts, tone = tone, at = at, k = -1.0, sick = how.get("sick", 0.0), always = how.get("always", false)})
func use(kind: String, id: String, where: Vector3, aim: Vector3, more := {}) -> void: var q := {kind = kind, id = id, at = where, aim = aim, zone = zone_of(where)}; q.merge(more, true); stands.append(q)
func post_of(what: String, at: Vector3, yaw := 0.0, tint := Color.WHITE, rust := 0.12) -> void: put(what, at, yaw, tint, rust)
func thing(what: String, tint := Color.WHITE, rust := 0.10) -> MeshInstance3D:      # one that moves
	var m := MeshInstance3D.new(); m.mesh = props[what].mesh; m.material_override = paint_of(tint, rust); return m
func paint_of(tint: Color, rust := 0.10) -> ShaderMaterial:
	var key := str(tint) + str(rust); if not tools_.has(key): var k := ShaderMaterial.new(); k.shader = preload("shaders/prop.gdshader"); k.set_shader_parameter("grain", Kit.picture("grain")); k.set_shader_parameter("rust", rust); k.set_shader_parameter("tint", tint); tools_[key] = k
	return tools_[key]
func own() -> Node3D: var n := Works.new(); n.wet = true; n.calm = true; n.luck.seed = 4; add_child(n); return n      # a piece that moves, with surfaces of the town
func striped(q: Node3D, r0: float, y0: float, r1: float, y1: float, n: int, tones: Array, at := Vector3.ZERO, scallop := 0.0) -> void:      # a round roof of coloured wedges
	q.here = at; var p: Works.Pile = q.pile("paint")
	for i in n:
		var a := TAU * i / n; var b := TAU * (i + 1) / n; var u := Vector3(cos(a), 0, sin(a)); var v := Vector3(cos(b), 0, sin(b)); var lo0 := at + u * r0 + Vector3(0, y0, 0); var lo1 := at + v * r0 + Vector3(0, y0, 0); var hi0 := at + u * r1 + Vector3(0, y1, 0); var hi1 := at + v * r1 + Vector3(0, y1, 0); var nn := (lo0 - lo1).cross(hi0 - lo1).normalized(); if nn.y < 0.0: nn = -nn
		var t := Color(tones[i % tones.size()], 1.0); p.quad(lo1, lo0, hi0, hi1, nn, Vector2(0.1, 0.9), Vector2(0.4, 0.9), Vector2(0.4, 0.2), Vector2(0.1, 0.2), t, t); p.quad(lo0, lo1, hi1, hi0, -nn, Vector2(0.1, 0.9), Vector2(0.4, 0.9), Vector2(0.4, 0.2), Vector2(0.1, 0.2), t * 0.5, t * 0.5)
		if scallop > 0.0: var m := (u + v).normalized(); var d := at + (lo0 + lo1 - at * 2.0) * 0.5 - Vector3(0, scallop, 0); p.quad(d, d, lo0, lo1, m, Vector2(0.1, 0.9), Vector2(0.1, 0.9), Vector2(0.4, 0.2), Vector2(0.1, 0.2), t * 0.9, t); p.quad(d, d, lo1, lo0, -m, Vector2(0.1, 0.9), Vector2(0.1, 0.9), Vector2(0.4, 0.2), Vector2(0.1, 0.2), t * 0.5, t * 0.5)
func dome(at: Vector3, r: float, tint: Color) -> void:
	lathe("paint", Transform3D(Basis(), at), [[r * 1.02, 0.0, 0.7], [r * 1.02, 0.10, 0.9], [r * 0.92, 0.16, 0.8], [r * 1.12, r * 0.45, 1.0], [r * 1.05, r * 0.85, 1.0], [r * 0.70, r * 1.25, 1.0], [r * 0.28, r * 1.60, 0.9], [r * 0.10, r * 1.95, 0.9], [0.05, r * 2.1, 1.0], [0.02, r * 2.9, 1.0]], 22, tint, false)

# ---- the deck, its railings, and its legs in the water
func deck() -> void:
	var s := BoxShape3D.new(); s.size = Vector3(WIDE * 2.0 + 0.6, 1.0, SOUTH - NORTH + 0.6); solid("wood", s, Transform3D(Basis(), Vector3(0, -0.5, (SOUTH + NORTH) * 0.5))); var t := Color(0.74, 0.74, 0.76, 1); var cx := 8.5; var n := ceili((SOUTH - NORTH) / 8.9); var cz := (SOUTH - NORTH) / n
	for i in 4: for j in n:
		var a := Vector3(-WIDE + i * cx, 0, SOUTH - j * cz); here = a + Vector3(cx * 0.5, 0, -cz * 0.5); var b := a + Vector3(cx, 0, 0); var c := b + Vector3(0, 0, -cz); var d := a + Vector3(0, 0, -cz); var u := func (p: Vector3) -> Vector2: return Vector2(p.x, p.z) / 2.6
		pile("deck").quad(a, b, c, d, Vector3.UP, u.call(a), u.call(b), u.call(c), u.call(d), t, t)
	for z: float in [SOUTH, NORTH]: box("ply", Vector3(0, -0.24, z), Vector3(WIDE * 2.0 + 0.3, 0.42, 0.3), Color(0.34, 0.30, 0.26), plain())
	for x: float in [-WIDE, WIDE]: for j in n: box("ply", Vector3(x, -0.24, SOUTH - (j + 0.5) * cz), Vector3(0.3, 0.42, cz), Color(0.34, 0.30, 0.26), plain())
	for j in n + 1:
		var z := SOUTH - j * cz; for x: float in [-WIDE + 0.4, WIDE - 0.4]: lathe("paint", Transform3D(Basis(), Vector3(x, -11, z)), [[0.24, 0, 0.3], [0.24, 7.6, 0.5], [0.22, 7.8, 0.9], [0.22, 10.6, 1.0]], 10, Color(0.24, 0.20, 0.18), false)
		if j < n: for x: float in [-WIDE + 0.4, WIDE - 0.4]: for q: float in [-1.0, 1.0]: box("paint", Vector3(x, -3.0, z - cz * 0.5), Vector3(0.07, 0.07, cz * 1.16), Color(0.22, 0.18, 0.16), plain({pitch = q * 0.52}))
	rails(Vector3(-WIDE, 0, SOUTH), Vector3(-WIDE, 0, NORTH), Vector3(-1, 0, 0)); rails(Vector3(WIDE, 0, SOUTH), Vector3(WIDE, 0, NORTH), Vector3(1, 0, 0)); rails(Vector3(-WIDE, 0, NORTH), Vector3(WIDE, 0, NORTH), Vector3(0, 0, -1)); rails(Vector3(-WIDE, 0, SOUTH), Vector3(-3.4, 0, SOUTH), Vector3(0, 0, 1)); rails(Vector3(3.4, 0, SOUTH), Vector3(WIDE, 0, SOUTH), Vector3(0, 0, 1))
	# where the gangway was
	for i in 7: box("ply", Vector3(-2.6 + i * 0.86 + luck.randf_range(-0.2, 0.2), -0.10 - luck.randf() * 0.5, SOUTH + 0.7 + luck.randf() * 0.5), Vector3(0.20, 0.06, 1.8 + luck.randf()), Color(0.42, 0.37, 0.32), plain({pitch = luck.randf_range(0.2, 0.8), yaw = luck.randf_range(-0.3, 0.3)}))
	for i in 5: var z := SOUTH + 9.0 + i * 8.0; for x: float in [-4.0, 4.0]: lathe("paint", Transform3D(Basis.from_euler(Vector3(luck.randf_range(-0.15, 0.15), 0, luck.randf_range(-0.15, 0.15))), Vector3(x, -11, z)), [[0.26, 0, 0.3], [0.24, 7.6, 0.5], [0.22, 8.0 + luck.randf() * 3.0, 0.9], [0.0, 11.0, 0.6]], 9, Color(0.22, 0.19, 0.17), false)
	# across the way beside each hall: nobody in, whatever comes up there has only the windows
	for x: float in [-1.0, 1.0]: fence_(Vector3(10 * x, 0, 6), Vector3(17 * x, 0, 6)); fence_(Vector3(14 * x, 0, -26), Vector3(17 * x, 0, -26)); fence_(Vector3(14 * x, 0, -52), Vector3(17 * x, 0, -52))
func rails(a: Vector3, b: Vector3, out: Vector3) -> void:
	var d := b - a; var f := d.normalized(); var long := d.length(); var yaw := atan2(-f.x, -f.z); var n := roundi(long / 2.2); var tint := Color(0.66, 0.68, 0.66)
	for i in n + 1: box("paint", a + f * (long * i / n) + Vector3(0, 0.55, 0), Vector3(0.09, 1.10, 0.09), tint, plain())
	for i in n: var m := a + f * (long * (i + 0.5) / n); for y: float in [1.08, 0.60, 0.16]: box("paint", m + Vector3(0, y, 0), Vector3(0.05 if y < 1.0 else 0.08, 0.05, long / n), tint, plain({yaw = yaw}))
	for i in n: var m := a + f * (long * (i + 0.5) / n); for q: float in [-1.0, 1.0]: box("paint", m + Vector3(0, 0.38, 0), Vector3(0.022, 0.022, long / n * 1.02), tint * 0.8, plain({yaw = yaw, pitch = q * 0.20}))
	bar((a + b) * 0.5 + Vector3(0, 1.9, 0) - out * 0.02, Vector3(0.12, 3.8, long), yaw)
func fence_(a: Vector3, b: Vector3, h := 3.0) -> void:        # iron, too high and too close
	var d := b - a; var yaw := -atan2(d.z, d.x); for i in int(d.length() / 0.20) + 1: box("paint", a + d.normalized() * minf(i * 0.20, d.length()) + Vector3(0, h * 0.5, 0), Vector3(0.03, h + 0.15 * float(i % 2), 0.03), SOOT, plain())
	for y: float in [0.25, h - 0.35]: box("paint", (a + b) * 0.5 + Vector3(0, y, 0), Vector3(absf(d.length()), 0.05, 0.05), SOOT * 1.2, plain({yaw = yaw}))
	bar((a + b) * 0.5 + Vector3(0, 1.9, 0), Vector3(d.length(), 3.8, 0.14), yaw)
const BOARDS := 6; const SILL := 0.78; const TOP := 2.25; const HALF := 0.72
func window_(zone: String, x: float, z: float, n: Vector3, from: Vector3) -> void:      # x z: the middle of the hole; n: outward; from: where they come over the railing
	var at := Vector3(x, 0, z); var yaw := atan2(n.x, n.z); var q := {at = at, n = n, zone = zone, from = from, boards = [], left = BOARDS, busy = null, yaw = yaw}
	for i in BOARDS:
		var m := MeshInstance3D.new(); var p := Works.new(); p.wet = true; p.luck.seed = i * 7 + int(x * 3.0 + z); p.box("ply", Vector3.ZERO, Vector3(HALF * 2.0 + 0.34 + p.luck.randf() * 0.16, 0.17, 0.034), Color(0.64, 0.55, 0.44) * p.luck.randf_range(0.8, 1.1), plain()); m.mesh = Works.bake(p.piles.values()[0]); m.material_override = skin_of("ply"); p.free(); add_child(m)
		var home_ := Transform3D(Basis.from_euler(Vector3(0, yaw, [0.05, -0.10, 0.16, -0.06, 0.09, -0.13][i])), at - n * (0.15 + 0.012 * (i % 3)) + Vector3(0, SILL + 0.12 + i * 0.245, 0)); m.transform = home_; q.boards.append({node = m, home = home_, on = true, t = 9.0, v = Vector3.ZERO, w = Vector3.ZERO})
	bar(at + Vector3(0, 1.9, 0), Vector3(HALF * 2.0 + 0.5, 3.8, 0.20), yaw); windows.append(q)
func climb_(zone: String, at: Vector3, n: Vector3) -> void: climbs.append({at = at, n = n, zone = zone})

# ---- one: the arcade, where the evening began
func arcade() -> void:
	var q: Array = ZONES.arcade; var h := 4.2; var ot := ["siding", Color(0.80, 0.76, 0.62)]; var in_ := ["plaster", Color(0.58, 0.38, 0.30), 0.7]; var ws := HALF
	hall(q, h, {N = [[-DOOR, DOOR, 0.0, 2.75]], S = [[-5.0 - ws, -5.0 + ws, SILL, TOP], [5.0 - ws, 5.0 + ws, SILL, TOP]], W = [[15.0 - ws, 15.0 + ws, SILL, TOP]], E = [[10.5 - ws, 10.5 + ws, SILL, TOP], [19.5 - ws, 19.5 + ws, SILL, TOP]]}, ot, in_, Color(0.12, 0.34, 0.36))
	window_("arcade", -5, 24, Vector3(0, 0, 1), Vector3(-6.5, 0, SOUTH)); window_("arcade", 5, 24, Vector3(0, 0, 1), Vector3(6.0, 0, SOUTH)); window_("arcade", -10, 15, Vector3(-1, 0, 0), Vector3(-WIDE, 0, 14.0)); window_("arcade", 10, 10.5, Vector3(1, 0, 0), Vector3(WIDE, 0, 11.0)); window_("arcade", 10, 19.5, Vector3(1, 0, 0), Vector3(WIDE, 0, 18.5))
	for i in 2: for j in 2: box("tiles", Vector3(-5 + i * 10, 0.012, 10.5 + j * 9), Vector3(10, 0.03, 9), Color(0.62, 0.56, 0.50), {solid = false, skirt = false, low = false, world = true})
	for i in 2: for j in 2: box("ply", Vector3(-5 + i * 10, h + 0.08, 10.5 + j * 9), Vector3(10.1, 0.16, 9.1), Color(0.34, 0.24, 0.19), {low = false})
	for z: float in [9.0, 12.0, 15.0, 18.0, 21.0]: box("ply", Vector3(0, h - 0.12, z), Vector3(19.8, 0.24, 0.16), Color(0.12, 0.30, 0.32), plain())
	for x: float in [-9.86, 9.86]: for j in 3: box("ply", Vector3(x, 0.42, 9.0 + j * 6), Vector3(0.05, 0.84, 6.0), Color(0.12, 0.30, 0.32) * 0.9, plain())
	# rows of penny machines, back to back, one of them on its side
	var c := 0
	for x: float in [-5.2, 5.2]: for j in 5:
		for s: float in [-1.0, 1.0]: if not (x > 0 and j == 2): post_of("cabinet", Vector3(x + s * 0.27, 0, 11.0 + j * 1.55), PI / 2 * s, PAINTS[(c * 7 + j) % 4]); c += 1
	for z: float in [21.4, 22.4]: post_of("cabinet", Vector3(-9.5, 0, z - 0.6), PI / 2, PAINTS[int(z) % 4])
	put("cabinet", Vector3(3.4, 0.34, 14.4), 0.0, PAINTS[2], 0.3); things.cabinet[-1][0] = Transform3D(Basis.from_euler(Vector3(PI / 2, 0.8, 0)), Vector3(3.6, 0.30, 15.0))
	# the counter where the tickets went over, with nobody behind it
	box("ply", Vector3(-6.4, 0.55, 8.6), Vector3(3.6, 1.10, 0.7), Color(0.52, 0.12, 0.10)); box("boards", Vector3(-6.4, 1.13, 8.6), Vector3(3.8, 0.06, 0.86), Color(0.7, 0.55, 0.42), plain()); for i in 3: box("ply", Vector3(-6.4, 1.0 + i * 0.62, 6.32), Vector3(4.2, 0.05, 0.36), Color(0.46, 0.32, 0.22), plain())
	for i in 18: var x := -8.2 + (i % 9) * 0.44; box("paint", Vector3(x, 1.72 + 0.62 * int(i / 9.0) - 0.56, 6.32), Vector3(0.16, 0.18 + luck.randf() * 0.14, 0.16), PAINTS[luck.randi() % 4], plain({yaw = luck.randf()}))
	sign_("PRIZES", Vector3(-6.4, 3.15, 6.16), 0.0, 0.46, Color("f0d890"), Color(0.36, 0.08, 0.07)); sign_("NO REFUNDS", Vector3(-6.4, 0.62, 8.97), 0.0, 0.20, Color("f0e2b8"))
	post_of("teller", Vector3(9.2, 0, 14.9), -PI / 2, Color(0.72, 0.60, 0.20)); use("card", "candle", Vector3(8.3, 0, 14.9), Vector3(9.0, 1.45, 14.9)); card_sign("THE CANDLE", Vector3(8.62, 2.50, 14.9), -PI / 2)
	gun_on("shotgun", 500, Vector3(0, 1.62, 23.84), PI, Vector3(0, 0, 22.9)); gun_on("pistol", 250, Vector3(7.6, 1.62, 6.16), 0.0, Vector3(7.6, 0, 7.1))
	# the door they came in by
	post_of("bench", Vector3(2.6, 0, 22.9), PI - 0.1, Color(0.26, 0.42, 0.40)); for x: float in [-0.62, 0.62]: box("ply", Vector3(x, 1.25, 23.90), Vector3(1.2, 2.5, 0.05), Color(0.12, 0.24, 0.25), plain())
	lamp(Vector3(-4.6, 3.55, 19.0), {tone = Color(1.0, 0.60, 0.26), far = 9.0, much = 2.0, wide = 0.5, group = "oil", flick = 0.35}); lamp(Vector3(5.2, 3.55, 9.6), {tone = Color(1.0, 0.60, 0.26), far = 9.0, much = 1.7, wide = 0.5, group = "oil", flick = 0.2}); lamp(Vector3(0, 3.6, 12.5), {tone = PINK, far = 10.0, much = 2.2, wide = 0.7}); lamp(Vector3(0, 3.6, 19.5), {tone = JADE, far = 9.0, much = 1.5, wide = 0.6})
	for x: float in [-5.2, 5.2]: bulbs(line_of(Vector3(x, 1.74, 10.4), Vector3(x, 1.74, 17.8), 0.30), [GOLD, PINK, JADE], self, {run = 1.6, wide = 0.10})
	neon("PENNY ARCADE", Vector3(0, 3.45, 6.17), 0.0, 0.62, PINK)
	# from the square: a painted front with a round head
	box("siding", Vector3(0, h + 0.75, 5.95), Vector3(20.2, 1.5, 0.22), Color(0.80, 0.76, 0.62), plain()); for i in 13: var a := PI * i / 12.0; box("paint", Vector3(cos(a) * 3.6, h + 1.35 + sin(a) * 2.1, 5.9), Vector3(1.05, 0.22, 0.34), Color(0.72, 0.14, 0.12), plain({roll = a + PI / 2}))
	for i in 8: var y := h + 1.5 + i * 0.24; var half := 3.6 * sqrt(maxf(0.0, 1.0 - pow((y - h - 1.35) / 2.1, 2.0))); box("paint", Vector3(0, y, 5.95), Vector3(half * 2.0, 0.25, 0.14), Color(0.10, 0.30, 0.33), plain())
	neon("ARCADE", Vector3(0, h + 2.05, 5.76), PI, 1.35, GOLD); var arc := []; for i in 27: var a := PI * i / 26.0; arc.append(Vector3(cos(a) * 3.62, h + 1.35 + sin(a) * 2.12, 5.68))
	bulbs(arc, [GOLD, PINK], self, {run = 1.2}); bulbs(line_of(Vector3(-9.8, h + 1.48, 5.76), Vector3(-3.8, h + 1.48, 5.76), 0.4) + line_of(Vector3(3.8, h + 1.48, 5.76), Vector3(9.8, h + 1.48, 5.76), 0.4), [WARM], self, {}); for x: float in [-9.3, 9.3]: box("siding", Vector3(x, h + 1.0, 6.7), Vector3(1.9, 2.0, 1.8), Color(0.80, 0.76, 0.62), plain()); dome(Vector3(x, h + 2.0, 6.7), 0.95, Color(0.16, 0.42, 0.42))
func card_sign(text: String, at: Vector3, yaw: float) -> void: var b := Basis(Vector3.UP, yaw); neon(text, at + b * Vector3(0, 0.24, 0.02), yaw, 0.26, JADE)
func gun_on(id_: String, cost: int, at: Vector3, yaw: float, stand_: Vector3) -> void:      # chalked on a board, the real thing hung over it
	var b := Basis(Vector3.UP, yaw); box("ply", at, Vector3(1.5, 0.72, 0.04), Color(0.13, 0.16, 0.15), plain({yaw = yaw})); for y: float in [-0.37, 0.37]: box("ply", at + Vector3(0, y, 0) + b * Vector3(0, 0, 0.01), Vector3(1.58, 0.05, 0.06), Color(0.50, 0.36, 0.22), plain({yaw = yaw, turn = true}))
	var pane := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.44, 0.68); pane.mesh = qm; var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.albedo_color = Color(0.54, 0.38, 0.17); pane.material_override = pm; pane.transform = Transform3D(b, at + b * Vector3(0, 0, 0.026)); add_child(pane)      # a lit pane behind it, so that it can be seen from across the room
	var g := Gun_.new(); add_child(g); g.build(id_); g.transform = Transform3D(b * Basis(Vector3.UP, PI / 2), at + b * Vector3(-0.02, 0.06, 0.10)); g.scale = Vector3.ONE; for n: Node in g.find_children("*", "GeometryInstance3D", true, false): n.layers = 1
	use("gun", id_, stand_, at, {cost = cost}); var l := Label3D.new(); l.text = str(cost); l.font = Kit.bold(); l.font_size = 64; l.pixel_size = 0.0026; l.modulate = Color(0.12, 0.05, 0.03); l.outline_size = 0; l.position = at + b * Vector3(0.58, -0.25, 0.035); l.rotation.y = yaw; add_child(l)

# ---- two: the square
func square() -> void:
	for p: Array in [[-10.5, 0.5], [10.5, 0.5], [-10.5, -20.5], [10.5, -20.5]]: post_of("lamppost", Vector3(p[0], 0, p[1]), 0.0 if absf(p[1]) < 5 else 0.0, Color(0.12, 0.28, 0.28)); lamp(Vector3(p[0], 3.42, p[1]), {tone = WARM, far = 11.0, much = 2.4, wide = 0.8, drop = 0.3})
	lamp(Vector3(-3.2, 2.9, 4.6), {tone = Color(1.0, 0.58, 0.24), far = 9.0, much = 1.8, wide = 0.45, group = "oil", flick = 0.25}); lamp(Vector3(-4.6, 2.8, -24.9), {tone = Color(1.0, 0.58, 0.24), far = 8.0, much = 1.6, wide = 0.45, group = "oil", flick = 0.4}); lamp(Vector3(11.2, 2.8, -24.9), {tone = Color(1.0, 0.58, 0.24), far = 8.0, much = 1.6, wide = 0.45, group = "oil", flick = 0.1})
	for p: Array in [[-3.2, 4.6, 5.85], [-4.6, -24.9, -25.85], [11.2, -24.9, -25.85]]: box("paint", Vector3(p[0], 3.0, (p[1] + p[2]) * 0.5), Vector3(0.04, 0.04, absf(p[1] - p[2])), SOOT, plain()); lathe("paint", Transform3D(Basis(), Vector3(p[0], 2.62, p[1])), [[0.10, 0, 0.7], [0.12, 0.04, 1], [0.03, 0.30, 1], [0.13, 0.32, 1], [0.02, 0.42, 1]], 10, SOOT, false)
	for p: Array in [[-15.6, -4.0, PI / 2], [-15.6, -14.0, PI / 2], [15.6, -9.0, -PI / 2], [-6.4, 3.9, PI], [6.4, 3.9, PI]]: post_of("bench", Vector3(p[0], 0, p[1]), p[2] + luck.randf_range(-0.08, 0.08), Color(0.22, 0.42, 0.40), 0.4)
	for p: Array in [[-14.6, -20.8, 0.9], [-13.4, -21.8, 0.4], [-15.4, -8.6, 1.9], [13.6, 1.8, -0.7], [14.7, 0.4, -1.4], [-12.6, 2.4, 2.4]]: post_of("deckchair", Vector3(p[0], 0, p[1]), p[2], PAINTS[luck.randi() % 3])
	post_of("cart", Vector3(-8.2, 0, -21.8), 0.35, Color(0.74, 0.16, 0.13)); box("ply", Vector3(-8.2, 2.42, -21.8), Vector3(0.1, 0.02, 0.1), SOOT, plain())
	post_of("teller", Vector3(-15.9, 0, 1.4), PI / 2, Color(0.16, 0.36, 0.52)); use("card", "hare", Vector3(-15.0, 0, 1.4), Vector3(-15.7, 1.45, 1.4)); card_sign("THE HARE", Vector3(-15.32, 2.50, 1.4), PI / 2)
	post_of("striker", Vector3(15.2, 0, -3.6), -PI / 2, Color(0.70, 0.13, 0.11)); use("striker", "striker", Vector3(13.9, 0, -3.6), Vector3(15.1, 1.1, -3.6)); neon("HIGH STRIKER", Vector3(14.86, 4.75, -3.6), -PI / 2, 0.40, GOLD); puck = MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.10, 0.09, 0.16); puck.mesh = pm; puck.material_override = paint_of(Color(1.0, 0.3, 0.1)); var pk := StandardMaterial3D.new(); pk.albedo_color = Color(1.0, 0.35, 0.12); pk.emission_enabled = true; pk.emission = Color(1.0, 0.3, 0.08); puck.material_override = pk; puck.position = Vector3(14.90, 0.95, -3.6); add_child(puck)
	bulbs(line_of(Vector3(14.88, 0.95, -3.28), Vector3(14.88, 5.0, -3.28), 0.27) + line_of(Vector3(14.88, 0.95, -3.92), Vector3(14.88, 5.0, -3.92), 0.27), [GOLD, PINK], self, {run = 2.4, wide = 0.11}); lamp(Vector3(14.2, 3.2, -3.6), {tone = GOLD, far = 7.0, much = 1.7, glass = 0.0})
	# between the two halls: a painted sea with a lady in it, and the price of a small gun
	facade(-14.0, -1.0, -26.0, 5.6, ROSE, "BALLROOM", PINK, 1.5); facade(3.0, 14.0, -26.0, 5.0, NAVY, "DODGEMS", ICE, 1.3)
	box("siding", Vector3(1.0, 2.1, -26.0), Vector3(4.0, 4.2, 0.24), Color(0.16, 0.38, 0.38)); for i in 5: box("paint", Vector3(1.0, 0.62 + i * 0.22, -25.86), Vector3(3.7, 0.10, 0.02), Color(0.30, 0.55, 0.54) * (0.6 + 0.1 * i), plain({roll = 0.02 * (i % 2)}))
	sign_("THE DEEP", Vector3(1.0, 3.45, -25.86), 0.0, 0.62, Color("f0e2b8")); sign_("CLOSED FOR THE SEASON", Vector3(1.0, 2.95, -25.86), 0.0, 0.22, Color("d8c89a")); gun_on("smg", 1000, Vector3(1.0, 1.75, -25.83), 0.0, Vector3(1.0, 0, -24.9))
	for q: Array in [[-1.0, -2.4], [-1.0, -10.4], [-1.0, -18.4], [1.0, -6.8], [1.0, -11.4], [1.0, -22.4]]: climb_("square", Vector3(WIDE * q[0], 0, q[1]), Vector3(q[0], 0, 0))
	for p: Array in [[-16.2, -24.6], [16.2, -24.6], [16.2, 4.8]]: post_of("bollard", Vector3(p[0], 0, p[1]), 0.0, SOOT * 1.5, 0.5)
	crate(Vector3(15.6, 0, -13.2), Vector3(1.0, 0.8, 0.9), 0.3, Color(0.6, 0.54, 0.46)); crate(Vector3(-15.8, 0, -23.2), Vector3(1.2, 0.9, 1.0), 0.1, Color(0.6, 0.54, 0.46))
func facade(x0: float, x1: float, z: float, h: float, tint: Color, name_: String, tone: Color, size: float) -> void:      # the face of a hall towards the square: columns, a cornice, towers
	var m := (x0 + x1) * 0.5; box("siding", Vector3(m, h + 0.4, z), Vector3(x1 - x0 + 0.2, 1.8, 0.26), tint * 1.15, plain()); for y: float in [h - 0.42, h + 1.28]: box("paint", Vector3(m, y, z + 0.16), Vector3(x1 - x0 + 0.5, 0.14, 0.34), BONE, plain())
	for x: float in [x0 + 0.5, m - 2.1, m + 2.1, x1 - 0.5]: lathe("plaster", Transform3D(Basis(), Vector3(x, 0, z + 0.42)), [[0.30, 0.0, 0.6], [0.30, 0.22, 0.9], [0.22, 0.30, 0.8], [0.20, h - 0.9, 1.0], [0.32, h - 0.62, 1.0], [0.32, h - 0.5, 0.9]], 14, BONE, true); var s := CylinderShape3D.new(); s.radius = 0.26; s.height = h; solid("stone", s, Transform3D(Basis(), Vector3(x, h * 0.5, z + 0.42)))
	for x: float in [x0 + 1.0, x1 - 1.0]: box("siding", Vector3(x, h + 1.9, z - 0.8), Vector3(1.9, 1.4, 1.8), tint, plain()); dome(Vector3(x, h + 2.6, z - 0.8), 0.95, tint * 0.8 + Color(0.05, 0.10, 0.10))
	neon(name_, Vector3(m, h + 0.44, z + 0.20), 0.0, size, tone); bulbs(line_of(Vector3(x0, h + 1.45, z + 0.32), Vector3(x1, h + 1.45, z + 0.32), 0.42) + line_of(Vector3(x0, h - 0.55, z + 0.32), Vector3(x1, h - 0.55, z + 0.32), 0.42), [WARM, tone], self, {run = 0.9, beat = 2})
	lamp(Vector3(m, h - 0.3, z + 1.3), {tone = tone, far = 8.0, much = 1.9, glass = 0.0})

# ---- three: the ballroom
func ballroom() -> void:
	var q: Array = ZONES.ballroom; var h := 5.6; var ws := HALF; var ot := ["siding", ROSE]; var in_ := ["plaster", Color(0.50, 0.21, 0.26), 0.7]; var dn := [-7.5 - DOOR, -7.5 + DOOR, 0.0, 2.75]
	hall(q, h, {N = [dn], S = [dn], W = [[-33.0 - ws, -33.0 + ws, SILL, TOP], [-46.5 - ws, -46.5 + ws, SILL, TOP]], E = [[-39.0 - ws, -39.0 + ws, SILL, TOP]]}, ot, in_, Color(0.66, 0.50, 0.24))
	window_("ballroom", -14, -33, Vector3(-1, 0, 0), Vector3(-WIDE, 0, -32)); window_("ballroom", -14, -46.5, Vector3(-1, 0, 0), Vector3(-WIDE, 0, -47.5)); window_("ballroom", -1, -39, Vector3(1, 0, 0), Vector3(2.4, 0, -41.0)); windows[-1].hatch = true
	for i in 2: for j in 2: box("boards", Vector3(-10.75 + i * 6.5, 0.012, -32.5 - j * 13), Vector3(6.5, 0.03, 13), Color(0.80, 0.66, 0.54), {solid = false, skirt = false, low = false, world = true}); box("plaster", Vector3(-10.75 + i * 6.5, h + 0.08, -32.5 - j * 13), Vector3(6.6, 0.16, 13.1), Color(0.40, 0.24, 0.32), {low = false})
	for j in 5: var z := -28.6 - j * 5.2; for x: float in [-13.7, -1.3]: box("plaster", Vector3(x, h * 0.5, z), Vector3(0.36, h, 0.5), Color(0.62, 0.48, 0.30), {low = true}); box("paint", Vector3(-7.5, h - 0.10, z), Vector3(12.8, 0.20, 0.24), Color(0.50, 0.36, 0.18), plain())
	for x: float in [-13.84, -1.16]: for j in 4: box("ply", Vector3(x, 0.45, -29.2 - j * 6.4), Vector3(0.06, 0.9, 6.3), Color(0.24, 0.10, 0.09), plain())
	# the band's end: a stage with the organ still on it, curtains, a music stand on its face
	box("boards", Vector3(-11.6, 0.30, -39.6), Vector3(4.2, 0.60, 7.4), Color(0.62, 0.44, 0.34)); for i in 14: box("paint", Vector3(-9.48, 0.30, -36.1 - i * 0.54), Vector3(0.03, 0.56, 0.40), PAINTS[i % 2] * 0.8, plain())
	under = Transform3D.IDENTITY; steps(-11.4, 34.0, -11.4, 35.95, 0.0, 0.60, 1.6, "boards", Color(0.56, 0.40, 0.30)); steps(-11.4, 45.2, -11.4, 43.25, 0.0, 0.60, 1.6, "boards", Color(0.56, 0.40, 0.30))
	put("organ", Vector3(-13.1, 0.60, -39.6), PI / 2, Color(0.80, 0.74, 0.60), 0.15); for i in 9: for s: float in [-1.0, 1.0]: lathe("bag", Transform3D(Basis(), Vector3(-13.35 + 0.16 * (i % 2), 0.6, -39.6 + s * (1.5 + i * 0.25))), [[0.16, 0, 0.7], [0.13, 1.6, 0.9], [0.15, 4.4, 1.0]], 8, Color(0.62, 0.10, 0.12), false)
	# what the guests left
	for p: Array in [[-3.0, -29.4, 0], [-3.2, -44.8, 0], [-12.0, -29.6, 0], [-3.6, -49.4, 1], [-3.0, -34.0, 1]]:
		var at := Vector3(p[0], 0, p[1])
		if p[2] == 0: lathe("bag", Transform3D(Basis(), at), [[0.52, 0.0, 0.5], [0.54, 0.02, 0.8], [0.50, 0.55, 1.0], [0.48, 0.76, 1.1], [0.0, 0.765, 1.1]], 18, Color(0.74, 0.72, 0.68), true); var s := CylinderShape3D.new(); s.radius = 0.5; s.height = 0.78; solid("wood", s, Transform3D(Basis(), at + Vector3(0, 0.39, 0))); lathe("paint", Transform3D(Basis(), at + Vector3(0.1, 0.765, 0.05)), [[0.05, 0, 1], [0.012, 0.02, 1], [0.012, 0.10, 1], [0.04, 0.18, 1]], 8, Color(0.8, 0.85, 0.85), false)
		for i in 3: var a: float = i * 2.1 + p[0]; chair_(at + Vector3(cos(a) * 0.95, 0, sin(a) * 0.95), -a - PI / 2 + luck.randf_range(-0.4, 0.4), luck.randf() < 0.45)
	# they came up through the floor here first
	var hole := Vector3(-6.2, 0, -39.4); lathe("paint", Transform3D(Basis(), hole + Vector3(0, 0.032, 0)), [[0.95, 0.0, 0.02], [0.4, 0.001, 0.02], [0.0, 0.001, 0.02]], 9, Color(0.01, 0.015, 0.02), false); for i in 13: var a := TAU * i / 13.0; box("boards", hole + Vector3(cos(a) * 1.02, 0.10 + luck.randf() * 0.10, sin(a) * 1.02), Vector3(0.5 + luck.randf() * 0.3, 0.035, 0.14), Color(0.42, 0.28, 0.20), plain({yaw = -a, roll = 0.35 + luck.randf() * 0.5}))
	climbs.append({at = hole, n = Vector3.ZERO, zone = "ballroom", hole = true})
	post_of("teller", Vector3(-1.95, 0, -48.0), -PI / 2, Color(0.30, 0.46, 0.18)); use("card", "oak", Vector3(-2.9, 0, -48.0), Vector3(-2.2, 1.45, -48.0)); card_sign("THE OAK", Vector3(-2.52, 2.50, -48.0), -PI / 2); gun_on("rifle", 1200, Vector3(-11.8, 1.7, -26.16), PI, Vector3(-11.8, 0, -27.1))
	# a ball of mirrors over the middle of the floor
	box("paint", Vector3(-6.6, h - 0.6, -39.4), Vector3(0.03, 1.2, 0.03), SOOT, plain()); lamp(Vector3(-6.6, 4.15, -39.4), {tone = PINK, far = 11.0, much = 2.6, wide = 0.9}); lamp(Vector3(-7.5, 4.6, -31.0), {tone = GOLD, far = 9.0, much = 2.0, wide = 0.6}); lamp(Vector3(-7.5, 4.6, -47.6), {tone = GOLD, far = 9.0, much = 2.0, wide = 0.6}); lamp(Vector3(-12.4, 3.4, -39.6), {tone = JADE, far = 6.0, much = 1.6, glass = 0.0}); lamp(Vector3(-3.4, 3.2, -30.6), {tone = Color(1.0, 0.58, 0.24), far = 9.0, much = 1.6, wide = 0.45, group = "oil", flick = 0.4})
	lathe("tiles", Transform3D(Basis(), Vector3(-6.6, 4.02, -39.4)), [[0.0, 0.0, 1.2], [0.20, 0.05, 1.3], [0.33, 0.17, 1.5], [0.38, 0.38, 1.6], [0.33, 0.59, 1.5], [0.20, 0.71, 1.4], [0.0, 0.76, 1.2]], 18, Color(1.3, 1.35, 1.4), false); var l := []; for i in 34: var a := TAU * i / 34.0; l.append(Vector3(-7.5 + cos(a) * 5.7, 4.7, -39.2 + sin(a) * 11.6))
	bulbs(l, [GOLD, PINK], self, {run = 0.7}); neon("LAST DANCE", Vector3(-13.10, 4.55, -39.6), PI / 2, 0.62, PINK, {sick = 0.25})
func chair_(at: Vector3, yaw: float, fallen: bool) -> void:
	var b := Basis(Vector3.UP, yaw) if not fallen else Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2) ; var o := at + (Vector3(0, 0.22, 0) if fallen else Vector3.ZERO); var t := Color(0.62, 0.48, 0.24); var e := b.get_euler()
	for q: Array in [[Vector3(0, 0.45, 0), Vector3(0.40, 0.05, 0.40)], [Vector3(0, 0.92, -0.18), Vector3(0.36, 0.06, 0.03)], [Vector3(0, 0.72, -0.18), Vector3(0.36, 0.04, 0.03)], [Vector3(-0.17, 0.48, -0.18), Vector3(0.035, 0.96, 0.035)], [Vector3(0.17, 0.48, -0.18), Vector3(0.035, 0.96, 0.035)], [Vector3(-0.17, 0.22, 0.17), Vector3(0.035, 0.44, 0.035)], [Vector3(0.17, 0.22, 0.17), Vector3(0.035, 0.44, 0.035)]]: box("ply", o + b * q[0], q[1], t, plain({yaw = e.y, pitch = e.x, roll = e.z}))

# ---- four: the dodgems
func dodgems() -> void:
	var q: Array = ZONES.dodgems; var h := 5.0; var ws := HALF; var ot := ["siding", NAVY]; var in_ := ["plaster", Color(0.15, 0.27, 0.42), 0.7]; var dn := [8.5 - DOOR, 8.5 + DOOR, 0.0, 2.75]
	hall(q, h, {N = [dn], S = [dn], E = [[-32.0 - ws, -32.0 + ws, SILL, TOP], [-46.0 - ws, -46.0 + ws, SILL, TOP]], W = [[-36.5 - ws, -36.5 + ws, SILL, TOP]]}, ot, in_, Color(0.80, 0.56, 0.16))
	window_("dodgems", 14, -32, Vector3(1, 0, 0), Vector3(WIDE, 0, -31)); window_("dodgems", 14, -46, Vector3(1, 0, 0), Vector3(WIDE, 0, -47)); window_("dodgems", 3, -36.5, Vector3(-1, 0, 0), Vector3(-0.4, 0, -34.5)); windows[-1].hatch = true
	for j in 2: for i in 2: box("ply", Vector3(5.75 + i * 5.5, h + 0.08, -32.5 - j * 13), Vector3(5.6, 0.16, 13.1), Color(0.16, 0.20, 0.30), {low = false}); box("ribs", Vector3(5.75 + i * 5.5, 0.012, -32.5 - j * 13), Vector3(5.5, 0.03, 13), Color(0.36, 0.38, 0.42), {solid = false, skirt = false, low = false, turn = true})
	for i in 13: box("paint", Vector3(8.5, h - 0.62, -27.0 - i * 2.0), Vector3(10.7, 0.03, 0.03), Color(0.6, 0.6, 0.62), plain())
	for i in 6: box("paint", Vector3(3.6 + i * 1.95, h - 0.62, -39), Vector3(0.03, 0.03, 25.6), Color(0.6, 0.6, 0.62), plain())
	for x: float in [3.16, 13.84]: for j in 5: box("paint", Vector3(x, 1.0, -28.6 - j * 5.2), Vector3(0.05, 0.34, 5.1), PAINTS[(j * 2) % 4], plain()); for k in 5: box("paint", Vector3(x, 3.4, -27.8 - j * 5.2 - k), Vector3(0.04, 0.9, 0.5), PAINTS[3] if (j + k) % 2 == 0 else BONE, plain({pitch = 0.5}))
	for p: Array in [[5.6, -31.2, 0.6, 0], [11.4, -35.6, 2.4, 1], [6.4, -41.0, -0.5, 2], [11.2, -42.8, 1.3, 3], [6.0, -47.6, 2.9, 0], [12.2, -29.0, -2.2, 2]]: post_of("dodgem", Vector3(p[0], 0.02, p[1]), p[2], [Color(0.66, 0.08, 0.06), Color(0.85, 0.52, 0.08), Color(0.06, 0.36, 0.42), Color(0.40, 0.12, 0.42)][p[3]], 0.2)
	post_of("teller", Vector3(12.95, 0, -49.6), -PI / 2, Color(0.50, 0.16, 0.42)); use("card", "twin", Vector3(12.0, 0, -49.6), Vector3(12.7, 1.45, -49.6)); card_sign("THE TWIN", Vector3(12.38, 2.50, -49.6), -PI / 2); gun_on("sniper", 750, Vector3(3.16, 1.7, -43.4), PI / 2, Vector3(4.1, 0, -43.4))
	box("paint", Vector3(5.4, 1.35, -26.24), Vector3(0.62, 0.86, 0.18), Color(0.62, 0.48, 0.10), plain()); box("paint", Vector3(5.4, 1.35, -26.36), Vector3(0.34, 0.5, 0.06), SOOT, plain()); box("paint", Vector3(5.4, 1.50, -26.44), Vector3(0.05, 0.05, 0.20), Color(0.7, 0.1, 0.08), plain()); use("trap", "floor", Vector3(5.4, 0, -27.2), Vector3(5.4, 1.35, -26.3)); sign_("LIVE FLOOR", Vector3(5.4, 1.98, -26.15), PI, 0.20, Color("ffd060"), Color(0.10, 0.10, 0.10))
	lamp(Vector3(6.2, 4.2, -31.6), {tone = ICE, far = 9.0, much = 2.1, wide = 0.6}); lamp(Vector3(11.0, 4.2, -38.6), {tone = PINK, far = 9.0, much = 2.1, wide = 0.6}); lamp(Vector3(6.4, 4.2, -46.2), {tone = ICE, far = 9.0, much = 2.1, wide = 0.6}); lamp(Vector3(12.6, 2.9, -27.4), {tone = Color(1.0, 0.58, 0.24), far = 9.0, much = 1.6, wide = 0.45, group = "oil", flick = 0.3}); neon("NO HEAD ON BUMPING", Vector3(13.72, 2.75, -39.0), -PI / 2, 0.42, ICE, {sick = 0.3})
	for x: float in [3.3, 13.7]: bulbs(line_of(Vector3(x, h - 0.45, -26.6), Vector3(x, h - 0.45, -51.4), 0.5), [ICE, PINK, GOLD], self, {run = 2.0})
	floor_glow = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(10.8, 25.8); floor_glow.mesh = pm; var k := ShaderMaterial.new(); k.shader = preload("shaders/live.gdshader"); k.set_shader_parameter("grain", Kit.picture("grain")); floor_glow.material_override = k; floor_glow.position = Vector3(8.5, 0.045, -39); floor_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; floor_glow.visible = false; add_child(floor_glow)

# ---- five: the head of the pier
func head() -> void:
	var h := 4.4; var q := [-5.0, -76.5, 5.0, -66.0]; hall(q, h, {S = [[-1.7, 1.7, 0.0, 2.75]], E = [[-73.5, -69.5, 1.5, 2.7]], W = [[-73.5, -69.5, 1.5, 2.7]]}, ["brick", Color(0.62, 0.50, 0.46)], ["brick", Color(0.66, 0.60, 0.56)], Color(0.20, 0.24, 0.25))
	for x: float in [-5.0, 5.0]: for i in 5: box("paint", Vector3(x, 2.1, -73.0 + i * 0.75), Vector3(0.05, 1.2, 0.05), SOOT, plain())
	for x_: float in [-5.0, 5.0]: bar(Vector3(x_, 2.0, -71.5), Vector3(0.2, 1.4, 4.0))
	box("tiles", Vector3(0, 0.012, -71.2), Vector3(9.8, 0.03, 10.3), Color(0.42, 0.42, 0.40), {solid = false, skirt = false, low = false}); box("ply", Vector3(0, h + 0.09, -71.25), Vector3(10.4, 0.18, 10.9), Color(0.20, 0.20, 0.21), {low = false}); neon("ENGINE HOUSE", Vector3(0, 3.35, -65.84), 0.0, 0.56, JADE)
	post_of("engine", Vector3(-1.4, 0, -72.4), 0.0, Color(0.20, 0.40, 0.30), 0.4); wheel_ = thing("flywheel", Color.WHITE, 0.3); wheel_.position = Vector3(-0.72, 0.80, -71.8); add_child(wheel_)
	# the switch
	box("paint", Vector3(3.4, 1.35, -76.28), Vector3(1.5, 1.6, 0.16), Color(0.22, 0.26, 0.26), plain()); for i in 3: lathe("paint", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(2.95 + i * 0.45, 1.86, -76.2)), [[0.15, 0, 0.8], [0.15, 0.05, 1], [0.12, 0.06, 0.4], [0.0, 0.06, 1.2]], 14, BONE, false)
	box("paint", Vector3(3.4, 1.10, -76.18), Vector3(0.50, 0.62, 0.06), SOOT, plain()); lever = own(); lever.box("paint", Vector3(0, 0.16, 0.0), Vector3(0.05, 0.34, 0.05), BRASS, plain()); lever.box("paint", Vector3(0, 0.34, 0.0), Vector3(0.26, 0.06, 0.06), Color(0.72, 0.10, 0.07), plain()); lever.finish(); lever.position = Vector3(3.4, 1.10, -76.10); lever.rotation.x = 2.5; sign_("PIER LIGHTS", Vector3(3.4, 2.36, -76.18), 0.0, 0.22, Color("f0e2b8"), Color(0.30, 0.06, 0.05)); use("switch", "power", Vector3(3.4, 0, -75.3), Vector3(3.4, 1.25, -76.1))
	lamp(Vector3(3.4, 3.0, -75.0), {tone = Color(1.0, 0.24, 0.14), far = 6.0, much = 2.0, wide = 0.4, group = "red"}); lamp(Vector3(0, 3.7, -70.0), {tone = WARM, far = 9.0, much = 2.2, wide = 0.6}); barrel(Vector3(4.3, 0, -67.2), Color(0.30, 0.13, 0.07)); barrel(Vector3(3.6, 0, -67.0), SOOT * 1.6); crate(Vector3(-4.1, 0, -67.4), Vector3(1.0, 0.9, 1.0), 0.2, Color(0.6, 0.54, 0.46)); box("ply", Vector3(-4.4, 0.45, -75.4), Vector3(1.0, 0.9, 1.6), Color(0.42, 0.34, 0.26))
	post_of("teller", Vector3(-15.9, 0, -60.0), PI / 2, Color(0.12, 0.40, 0.46)); use("card", "swallow", Vector3(-15.0, 0, -60.0), Vector3(-15.7, 1.45, -60.0)); card_sign("THE SWALLOW", Vector3(-15.32, 2.50, -60.0), PI / 2)
	for p: Array in [[-10.5, -57.0], [10.5, -57.0], [-10.5, -73.0], [12.5, -66.0]]: post_of("lamppost", Vector3(p[0], 0, p[1]), 0.0, Color(0.12, 0.28, 0.28)); lamp(Vector3(p[0], 3.42, p[1]), {tone = WARM, far = 11.0, much = 2.3, wide = 0.8, drop = 0.3})
	for p: Array in [[-7.5, -53.6], [8.5, -53.6]]: lamp(Vector3(p[0] + 2.4, 2.9, p[1]), {tone = Color(1.0, 0.58, 0.24), far = 8.0, much = 1.5, wide = 0.45, group = "oil", flick = 0.3})
	for p: Array in [[-15.6, -66.0, PI / 2], [15.6, -60.0, -PI / 2], [-8.0, -76.8, 0.0]]: post_of("bench", Vector3(p[0], 0, p[1]), p[2], Color(0.22, 0.42, 0.40), 0.4)
	for p: Array in [[-13.6, -70.6, 0.4], [-12.4, -76.0, 2.0], [14.6, -69.4, -1.2]]: post_of("deckchair", Vector3(p[0], 0, p[1]), p[2], PAINTS[luck.randi() % 3])
	for p: Array in [[-3.4, -61.0, 0.2], [3.6, -60.0, -0.3]]: crate(Vector3(p[0], 0, p[1]), Vector3(1.2, 0.95, 1.1), p[2], Color(0.6, 0.54, 0.46))
	crate(Vector3(4.6, 0, -61.0), Vector3(0.9, 0.7, 0.9), 0.5, Color(0.6, 0.54, 0.46)); bags(Vector2(-1.2, -56.6), Vector2(1.4, -56.9), 6)
	for x: float in [-1.0, 1.0]: for z: float in [-57.0, -64.0, -72.0]: climb_("head", Vector3(WIDE * x, 0, z), Vector3(x, 0, 0))
	climb_("head", Vector3(-11.6, 0, NORTH), Vector3(0, 0, -1)); climb_("head", Vector3(9.0, 0, NORTH), Vector3(0, 0, -1)); box("siding", Vector3(1.0, 2.1, -52.0), Vector3(4.0, 4.2, 0.24), Color(0.16, 0.38, 0.38)); facade_back()
	post_of("bollard", Vector3(12.0, 0, -76.9), 0.0, SOOT * 1.5, 0.5); post_of("bollard", Vector3(14.4, 0, -76.9), 0.0, SOOT * 1.5, 0.5); use("bell", "ferry", Vector3(13.2, 0, -76.0), Vector3(13.2, 1.5, -77.4)); box("ply", Vector3(13.2, 1.0, -77.3), Vector3(0.14, 2.0, 0.14), Color(0.40, 0.33, 0.27), plain()); lathe("paint", Transform3D(Basis(), Vector3(13.2, 1.62, -77.12)), [[0.17, 0, 0.9], [0.13, 0.05, 1.1], [0.10, 0.18, 1.2], [0.05, 0.25, 1.1], [0.0, 0.27, 1.0]], 14, BRASS * 1.5, false); sign_("FERRY  ·  RING TWICE", Vector3(13.2, 2.12, -77.2), 0.0, 0.17, Color("f0e2b8"), Color(0.10, 0.22, 0.24))
func facade_back() -> void:
	for q: Array in [[-14.0, -1.0, 5.6, ROSE], [3.0, 14.0, 5.0, NAVY]]: var m: float = (q[0] + q[1]) * 0.5; box("siding", Vector3(m, q[2] + 0.4, -52.0), Vector3(q[1] - q[0] + 0.2, 1.3, 0.26), q[3], plain()); box("paint", Vector3(m, q[2] + 1.08, -52.16), Vector3(q[1] - q[0] + 0.5, 0.14, 0.34), BONE, plain()); bulbs(line_of(Vector3(q[0], q[2] + 1.0, -52.36), Vector3(q[1], q[2] + 1.0, -52.36), 0.5), [WARM, GOLD])

# ---- what moves
func make_gates() -> void:
	for q: Array in DOORS:
		var n := own(); var at: Vector3 = q[0]; n.position = at + Vector3(0, 2.75, 0); var tint: Color = [PAINTS[2], ROSE * 1.2, NAVY * 1.6, ROSE * 0.9, NAVY * 1.3][gates.size()]; n.box("ribs", Vector3(0, -1.375, 0), Vector3(DOOR * 2.0, 2.75, 0.10), tint, plain({turn = true})); for y: float in [-2.66, -1.4]: n.box("paint", Vector3(0, y, 0), Vector3(DOOR * 2.0, 0.12, 0.16), SOOT * 1.4, plain())
		n.finish(); var body := StaticBody3D.new(); body.collision_layer = LAYER; body.collision_mask = 0; body.set_meta("kind", "steel"); var s := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(DOOR * 2.0, 2.75, 0.16); s.shape = b; s.position = at + Vector3(0, 1.375, 0); body.add_child(s); add_child(body); box("paint", at + Vector3(0, 2.92, 0), Vector3(DOOR * 2.0 + 0.3, 0.32, 0.5), SOOT * 1.5, plain())
		for d: float in [-1.0, 1.0]: var l := Label3D.new(); l.text = str(q[1]); l.font = Kit.big(); l.font_size = 128; l.pixel_size = 0.0040; l.modulate = Color(0.95, 0.88, 0.66); l.outline_size = 0; l.shaded = true; l.position = Vector3(0, -1.0, 0.062 * d); l.rotation.y = 0.0 if d > 0 else PI; n.add_child(l)
		gates.append({at = at, cost = q[1], a = q[2], b = q[3], node = n, body = body, shape = s, open = false, t = 0.0}); use("gate", str(gates.size() - 1), at, at + Vector3(0, 1.3, 0), {cost = q[1]})
	claw_ = own(); var m := thing("claw", Color(0.62, 0.10, 0.36)); claw_.add_child(m); grab_ = thing("grab"); grab_.position = Vector3(0, 1.84, 0); claw_.add_child(grab_); var body := StaticBody3D.new(); body.collision_layer = LAYER; body.collision_mask = 0; body.set_meta("kind", "steel"); var s := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.3, 2.2, 1.16); s.shape = b; s.position.y = 1.1; body.add_child(s); claw_.add_child(body)
	claw_beam = Raid.cone(26.0, 0.9, Color(1.0, 0.45, 0.75), 0.30); claw_beam.rotation.x = PI; claw_beam.position.y = 1.0; claw_.add_child(claw_beam); for i in CLAWS.size(): use("claw", str(i), CLAWS[i] + Basis(Vector3.UP, CLAW_TURN[i]) * Vector3(0, 0, 1.05), CLAWS[i] + Vector3(0, 1.4, 0)); box("ply", CLAWS[i] + Vector3(0, 0.03, 0), Vector3(1.5, 0.05, 1.4), Color(0.36, 0.30, 0.26), plain({yaw = CLAW_TURN[i]}))
	claw_l = Label3D.new(); claw_l.text = "THE CLAW"; claw_l.font = Kit.big(); claw_l.font_size = 96; claw_l.pixel_size = 0.0022; claw_l.modulate = Color("5a0c2c"); claw_l.outline_size = 0; claw_l.position = Vector3(0, 2.17, 0.532); claw_.add_child(claw_l); put_claw(0)
var claw_l: Label3D
func put_claw(i: int) -> void: claw_at = i; claw_.position = CLAWS[i]; claw_.rotation.y = CLAW_TURN[i]
func carousel() -> void:
	round_.position = ROUND; add_child(round_); var n := Works.new(); n.wet = true; round_.add_child(n); n.lathe("boards", Transform3D(), [[4.9, 0.0, 0.5], [4.9, 0.22, 0.9], [4.86, 0.26, 1.0], [2.0, 0.26, 1.0], [1.0, 0.26, 0.6]], 36, Color(0.86, 0.62, 0.44), false); n.lathe("paint", Transform3D(), [[4.95, 0.02, 0.7], [4.95, 0.20, 1.0]], 36, PAINTS[0], false)
	n.lathe("paint", Transform3D(), [[1.05, 0.2, 0.7], [1.05, 0.5, 1.0], [0.9, 0.6, 1.0], [0.9, 3.0, 1.0], [1.5, 3.5, 1.0], [1.5, 3.8, 1.0]], 12, BONE, false); for i in 12: var a := TAU * (i + 0.5) / 12.0; n.box("tiles" if i % 2 == 0 else "paint", Vector3(cos(a) * 0.90, 1.8, sin(a) * 0.90), Vector3(0.40, 2.1, 0.05), Color(1.2, 1.25, 1.3) if i % 2 == 0 else PAINTS[(i / 2) % 4], plain({yaw = -a + PI / 2}))
	striped(n, 5.35, 3.72, 0.9, 5.35, 24, [PAINTS[0], PAINTS[1]], Vector3.ZERO, 0.42); striped(n, 0.9, 5.35, 0.05, 6.35, 12, [PAINTS[2], PAINTS[3]]); n.lathe("paint", Transform3D(Basis(), Vector3(0, 6.3, 0)), [[0.05, 0, 1], [0.16, 0.12, 1], [0.05, 0.26, 1], [0.02, 0.9, 1]], 10, BRASS * 1.4, false); for i in 24: var a := TAU * i / 24.0; n.box("paint", Vector3(cos(a) * 5.33, 3.80, sin(a) * 5.33), Vector3(1.40, 0.26, 0.05), PAINTS[3] if i % 2 else BONE, plain({yaw = -a + PI / 2}))
	n.finish()
	for i in 10:
		var a := TAU * i / 10.0; var r := 4.05 if i % 2 == 0 else 2.75; var h := thing("horse", [Color(0.92, 0.90, 0.84), Color(0.12, 0.11, 0.12), Color(0.62, 0.34, 0.16), Color(0.78, 0.70, 0.58), Color(0.44, 0.10, 0.10)][i % 5], 0.14); h.position = Vector3(cos(a) * r, 0.3, sin(a) * r); h.rotation.y = -a; round_.add_child(h); horses.append([h, i * 2.4]); if i % 2: h.scale = Vector3(0.92, 0.92, 0.92)
	var l := []; for i in 40: var a := TAU * i / 40.0; l.append(Vector3(cos(a) * 5.40, 3.80, sin(a) * 5.40))
	bulbs(l, [GOLD, WARM], round_, {run = 1.8}); l = []; for i in 8: for j in 5: var a := TAU * i / 8.0; var t := (j + 1) / 6.0; l.append(Vector3(cos(a) * lerpf(5.3, 1.0, t), lerpf(3.82, 5.38, t), sin(a) * lerpf(5.3, 1.0, t)))
	bulbs(l, [PINK, GOLD, JADE], round_, {run = 1.4}); for i in 3: var a := TAU * i / 3.0 + 0.5; lamp(ROUND + Vector3(cos(a) * 3.0, 3.3, sin(a) * 3.0), {tone = [GOLD, PINK, GOLD][i], far = 9.0, much = 2.3, glass = 0.0})
	var s := CylinderShape3D.new(); s.radius = 1.15; s.height = 5.4; solid("wood", s, Transform3D(Basis(), ROUND + Vector3(0, 2.7, 0))); for i in 12: var a := TAU * i / 12.0; bar(ROUND + Vector3(cos(a) * 4.75, 1.9, sin(a) * 4.75), Vector3(2.7, 3.8, 0.5), -a + PI / 2)
	bar(ROUND + Vector3(0, 1.9, 0), Vector3(6.4, 3.8, 6.4))
func lighthouse() -> void:
	var o := Vector3(0, 4.5, -73.6); for i in 5: var y := i * 2.2; lathe("plaster", Transform3D(Basis(), o + Vector3(0, y, 0)), [[lerpf(1.75, 1.15, y / 11.0), 0.0, 1.0], [lerpf(1.75, 1.15, (y + 2.2) / 11.0), 2.2, 1.0]], 22, Color(0.92, 0.90, 0.84) if i % 2 == 0 else Color(0.62, 0.12, 0.10), false)
	lathe("paint", Transform3D(Basis(), o + Vector3(0, 11.0, 0)), [[1.15, 0, 0.8], [1.75, 0.25, 0.9], [1.75, 0.35, 1.0], [0.9, 0.36, 0.8]], 22, SOOT * 1.6, false); for i in 14: var a := TAU * i / 14.0; box("paint", o + Vector3(cos(a) * 1.70, 11.8, sin(a) * 1.70), Vector3(0.04, 0.95, 0.04), SOOT * 1.6, plain()); if i % 2 == 0: box("paint", o + Vector3(cos(a) * 0.92, 12.15, sin(a) * 0.92), Vector3(0.06, 1.7, 0.06), SOOT * 1.6, plain())
	lathe("paint", Transform3D(Basis(), o + Vector3(0, 13.0, 0)), [[1.15, 0, 0.8], [1.15, 0.12, 1.0], [0.7, 0.62, 1.0], [0.18, 0.92, 1.0], [0.06, 1.0, 1.0], [0.03, 1.9, 1.0]], 22, Color(0.52, 0.10, 0.09), false); var s := CylinderShape3D.new(); s.radius = 1.5; s.height = 14.0; solid("stone", s, Transform3D(Basis(), o + Vector3(0, 7.0, 0)))
	beam.position = o + Vector3(0, 12.15, 0); add_child(beam); for s_: float in [-1.0, 1.0]: var c: MeshInstance3D = Raid.cone(62.0, 6.5, Color(1.0, 0.93, 0.72), 0.34); c.rotation = Vector3(PI / 2 * s_, 0, 0) + Vector3(0.10 * s_, 0, 0); beam.add_child(c)
	sweep.spot_range = 74.0; sweep.spot_angle = 11.0; sweep.light_color = Color(1.0, 0.92, 0.72); sweep.light_energy = 9.0; sweep.spot_attenuation = 0.5; sweep.rotation.x = -0.30; beam.add_child(sweep); var g: MeshInstance3D = Raid.glow(Color(1.0, 0.92, 0.70), 1.3, 3.0); beam.add_child(g); beam.visible = false
func boat() -> void:                     # the ferry: far off in the fog until somebody rings for it
	var n := Works.new(); n.wet = true; ferry.add_child(n); add_child(ferry); var white := Color(0.80, 0.80, 0.76); var hull := Color(0.10, 0.16, 0.18)
	for i in 9: var z := -9.0 + i * 2.25; var wide := 5.4 * sqrt(maxf(0.08, 1.0 - pow(absf(z) / 10.2, 3.0))); n.box("ribs", Vector3(0, 0.4, z), Vector3(wide, 2.4, 2.3), hull, plain()); n.box("ply", Vector3(0, 1.64, z), Vector3(wide + 0.1, 0.10, 2.3), Color(0.5, 0.42, 0.34), plain())
	n.box("siding", Vector3(0, 2.7, -0.6), Vector3(3.8, 2.1, 9.0), white, plain()); n.box("siding", Vector3(0, 4.6, -3.0), Vector3(3.0, 1.7, 2.6), white, plain()); n.box("paint", Vector3(0, 5.5, -3.0), Vector3(3.4, 0.12, 3.0), hull, plain()); n.lathe("paint", Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), Vector3(0, 3.7, 1.6)), [[0.62, 0, 1], [0.56, 2.6, 1], [0.56, 3.0, 0.3], [0.4, 3.0, 0.2]], 16, PAINTS[0], false); n.finish(); ferry.set_meta("k", 0.0)
	var l := []; for s: float in [-1.0, 1.0]: for i in 7: l.append(Vector3(1.95 * s, 2.9, -4.4 + i * 1.3))
	bulbs(l + [Vector3(0, 5.9, -3.0), Vector3(0, 7.0, 1.4)], [WARM], ferry, {always = true, wide = 0.42}); var g: MeshInstance3D = Raid.glow(Color(1.0, 0.95, 0.8), 1.2, 3.2); g.position = Vector3(0, 5.2, -4.5); ferry.add_child(g); ferry.position = Vector3(20.5, -4.0, -260); ferry.visible = false
func strings_() -> void:                 # from lamp post to lamp post, and in to the top of the carousel
	var p := [Vector3(-10.5, 3.55, 0.5), Vector3(10.5, 3.55, 0.5), Vector3(10.5, 3.55, -20.5), Vector3(-10.5, 3.55, -20.5)]; for i in 4: wire(p[i], p[(i + 1) % 4], 0.7, [WARM, GOLD, WARM, PINK]); wire(p[i], ROUND + Vector3(0, 6.5, 0), 0.8, [WARM, JADE, GOLD, PINK], 0.7)
	for s: float in [-1.0, 1.0]: wire(Vector3(10.5 * s, 3.55, 0.5), Vector3(9.3 * s, 5.4, 5.8), 0.3); wire(Vector3(10.5 * s, 3.55, -20.5), Vector3(10.5 * s, 5.2, -25.6), 0.3)
	wire(Vector3(-10.5, 3.55, -57), Vector3(10.5, 3.55, -57), 1.0, [WARM, GOLD, PINK]); wire(Vector3(-10.5, 3.55, -57), Vector3(-10.5, 3.55, -73), 0.8, [WARM, JADE]); wire(Vector3(10.5, 3.55, -57), Vector3(12.5, 3.55, -66), 0.6, [WARM, PINK]); wire(Vector3(-10.5, 3.55, -57), Vector3(-5, 4.6, -66), 0.4); wire(Vector3(10.5, 3.55, -57), Vector3(5, 4.6, -66), 0.4)

# ---- the ways: from room to room only through doors that are open
func links(z: String) -> Array: return range(gates.size()).filter(func (i: int) -> bool: return gates[i].open and z in [gates[i].a, gates[i].b])
func reached() -> Dictionary:          # the rooms one can walk to from the arcade
	var seen := {arcade = true}; var todo := ["arcade"]
	while todo: var z: String = todo.pop_back(); for i: int in links(z): var o: String = gates[i].b if gates[i].a == z else gates[i].a; if not seen.has(o): seen[o] = true; todo.append(o)
	return seen
func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := zone_of(from); var b := zone_of(to); if a == b or a == "" or b == "": return super(from, to)
	var came := {a: [0.0, -1, ""]}; var at := {a: from}; var todo := [a]      # the shortest chain of doors, counted in metres
	while todo:
		todo.sort_custom(func (x: String, y: String) -> bool: return came[x][0] < came[y][0]); var z: String = todo.pop_front(); if z == b: break
		for i: int in links(z): var o: String = gates[i].b if gates[i].a == z else gates[i].a; var d: float = came[z][0] + (at[z] as Vector3).distance_to(gates[i].at) + (gates[i].at.distance_to(to) * 0.5 if o == b else 0.0); if not came.has(o) or d < came[o][0]: came[o] = [d, i, z]; at[o] = gates[i].at; if not o in todo: todo.append(o)
	if not came.has(b): return PackedVector3Array()
	var doors := []; var z := b; while z != a: doors.push_front(gates[came[z][1]].at); z = came[z][2]
	var out := PackedVector3Array(); var p := from
	for q: Vector3 in doors + [to]:
		var l := super.way(p, q); if l.size() < 2: return out
		out.append_array(l if out.is_empty() else l.slice(1)); p = q
	return out
func open_gate(i: int) -> void: gates[i].open = true; gates[i].t = 0.0; gates[i].shape.disabled = true
func shut_all() -> void:
	for q: Dictionary in gates: q.open = false; q.t = 9.0; q.shape.disabled = false; q.node.scale.y = 1.0; q.node.visible = true
	for q: Dictionary in windows: q.busy = null; for b: Dictionary in q.boards: board_back(b, true)
	for q: Dictionary in windows: q.left = BOARDS
func board_off(q: Dictionary) -> void:     # torn out and thrown behind them
	for i in range(q.boards.size() - 1, -1, -1):
		var b: Dictionary = q.boards[i]; if not b.on: continue
		b.on = false; b.t = 0.0; b.v = -q.n * randf_range(1.2, 2.6) + Vector3(randf_range(-0.8, 0.8), randf_range(1.0, 2.2), randf_range(-0.8, 0.8)); b.w = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6)); q.left -= 1; return
func board_on(q: Dictionary) -> bool:
	for b: Dictionary in q.boards: if not b.on: board_back(b, false); q.left += 1; return true
	return false
func board_back(b: Dictionary, now: bool) -> void: b.on = true; b.t = 9.0 if now else -0.22; b.node.visible = true; b.from = b.home.translated_local(Vector3(0, 0, -0.5)); b.node.transform = b.home if now else b.from

# ---- one picture
func power(yes: bool) -> void: on = yes; on_t = 0.0; beam.visible = false; if not yes: turning = 0.0
func step(dt: float) -> void:
	clock += dt; tide = move_toward(tide, tide_to, dt * 0.22); if on: on_t += dt
	flash = maxf(0.0, flash - dt * 2.4); sky_.set_shader_parameter("tide", tide); sky_.set_shader_parameter("flash", flash * (0.6 + 0.4 * sin(clock * 60.0))); sea_.set_shader_parameter("tide", tide); sea_.set_shader_parameter("power", 1.0 if on else 0.0); sea.position.y = lerpf(-4.4, -0.42, smoothstep(0.0, 1.0, tide))
	env.fog_light_color = Color("1d303c").lerp(Color("123428"), tide); env.fog_density = lerpf(0.013, 0.040, tide); env.ambient_light_color = Color("7295b8").lerp(Color("4f9a78"), tide); sun.light_color = Color("a9c6ea").lerp(Color("8fe8b8"), tide); sun.light_energy = 1.35 + flash * 3.0
	var cam := get_viewport().get_camera_3d(); var eye := cam.global_position if cam else Vector3.ZERO; var dim := 1.0 - 0.72 * tide      # when the water comes the lights go down
	var lit := func (at: Vector3) -> float: return smoothstep(0.0, 0.5, on_t - 1.4 - at.distance_to(Vector3(0, 0, -72)) * 0.045) if on else 0.0
	for q: Dictionary in lamps:
		var k: float = lit.call(q.at) * dim if q.group == "main" else 1.0; if q.group == "red": k = (0.4 + 0.6 * absf(sin(clock * 2.4))) * (0.0 if on else 1.0)
		if q.flick > 0.0 and sin(clock * 7.0 + q.at.x) + sin(clock * 13.7 + q.at.z) > 2.0 - q.flick * 1.6: k *= 0.45
		if q.group == "main" and k > 0.02 and k < 0.95 and tide < 0.05: k *= 0.4 + 0.6 * float(sin(clock * 47.0 + q.at.x) > -0.3)
		if tide > 0.02 and q.group == "main" and sin(clock * 9.0 + q.at.z * 2.0) > 0.86: k *= 0.2
		var l: OmniLight3D = q.parts[0]; l.visible = k > 0.02 and eye.distance_to(q.at) < 46.0; l.light_energy = q.much * k; for i in range(1, q.parts.size()): q.parts[i].visible = k > 0.25
	for q: Dictionary in strings: var k: float = 1.0 if q.always else lit.call(q.at) * dim; q.mat.set_shader_parameter("on", k * 1.5)
	for q: Dictionary in neons:
		var k: float = 1.0 if q.always else lit.call(q.at) * lerpf(1.0, 0.5, tide); if q.sick > 0.0 and sin(clock * 11.0 + q.at.z) + sin(clock * 23.0) > 1.75 - q.sick: k *= 0.15
		if absf(k - q.k) < 0.01: continue
		q.k = k; var t: Color = q.tone; q.label.modulate = Color(0.10, 0.11, 0.125).lerp(t.lerp(Color.WHITE, 0.42), k); q.label.outline_modulate = Color(0.03, 0.035, 0.04).lerp(t * 0.95, k); q.label.outline_modulate.a = 1.0; for i in range(1, q.parts.size()): q.parts[i].visible = k > 0.4
	var spin := smoothstep(2.4, 6.0, on_t) if on else 0.0; turning = spin * (1.0 + 1.6 * tide); round_.rotate_y(dt * 0.42 * turning); for h: Array in horses: h[0].position.y = 0.30 + 0.24 * sin(clock * 1.9 + h[1]) * minf(1.0, turning * 2.0) + (0.10 if h[1] == 0.0 else 0.0)
	wheel_.rotate_x(dt * 7.0 * (smoothstep(0.2, 2.0, on_t) if on else 0.0)); beam.visible = on and on_t > 2.6; beam.rotate_y(dt * 0.62); lever.rotation.x = move_toward(lever.rotation.x, 0.6 if on else 2.5, dt * 9.0)
	for q: Dictionary in gates: if q.open and q.t < 1.0: q.t += dt * 1.1; q.node.scale.y = maxf(0.05, 1.0 - smoothstep(0.0, 1.0, q.t)); q.node.visible = q.t < 1.0
	for q: Dictionary in windows:
		for b: Dictionary in q.boards:
			if b.on: if b.t < 0.0: b.t = minf(0.0, b.t + dt); var u: float = 1.0 + b.t / 0.22; b.node.transform = (b.from as Transform3D).interpolate_with(b.home, u * u)
			if b.on or b.t > 3.0: continue
			b.t += dt; var n: Node3D = b.node; if n.position.y > 0.06 or b.v.y > 0.0: b.v.y -= 9.8 * dt; n.position += b.v * dt; n.rotation += b.w * dt; if n.position.y < 0.05: n.position.y = 0.05; b.v = Vector3.ZERO; b.w = Vector3.ZERO; n.rotation = Vector3(0, n.rotation.y, 0) + Vector3(PI / 2, 0, 0)
			if b.t > 3.0: n.visible = false
	if sharp > 0.0: sharp -= dt; floor_glow.visible = sharp > 0.0 and fmod(clock, 0.13) < 0.10
	else: floor_glow.visible = false
	if ferry.visible: ferry.position.y = sea.position.y + 0.35 + 0.18 * sin(clock * 0.9); ferry.rotation.z = 0.02 * sin(clock * 0.7)
