extends Node3D
# All effects. How to use it is written in README.txt. Every one is a few flat meshes whose shaders get their age from here:
# no particles, no engine time, so an effect stands still exactly when the game does.
const PLATE := preload("plate.gdshader")
const BURST := preload("burst.gdshader")
const C := {                 # core, middle, edge
	hit = [Color("fffdf0"), Color("ffd94d"), Color("f2641c")], guard = [Color("f4ffff"), Color("79e0ff"), Color("2a63d8")], fire = [Color("ffe9a8"), Color("ff7a1f"), Color("2bc4b6")],
	bolt = [Color("f4fbff"), Color("b6c0ff"), Color("5c64f0")], blood = [Color("ff5a4a"), Color("d0121f"), Color("6e0614")], dry = [Color("ffffff"), Color("d8dcec"), Color("7c86a8")],
	dust = [Color("b9b3b6"), Color("8f8a96"), Color("5f5b6c")], ash = [Color("6d6675"), Color("4b4552"), Color("2c2833")], stone = [Color("a7a3a2"), Color("7d7a80"), Color("4c4a56")], dark = [Color("20203a"), Color("12122a"), Color("06060f")],
	fire2 = [Color("dffff6"), Color("2fe0c8"), Color("ff7a1f")], bolt2 = [Color("f6ffe8"), Color("a8ff8a"), Color("2f9a3a")]}
enum { STAR, RING, SLASH, BALL, BOLT, FLAME, CRACK, CUT, RUSH, VEIL, ARC, DOTS }
enum { SPARK, SMOKE, SHARD, DROP, EMBER }
const O := Vector3.ZERO
const SKY := Vector3(0, 4, -1.6)
const UP := {aim = 1.57, spread = 2.2, gravity = 15.0, size = 0.065, speed = 7.0, life = 0.6}      # stones and sparks thrown up
const RISE := {aim = 1.57, spread = 1.2, speed = 2.5, gravity = -1.0, size = 0.035, life = 0.6}    # embers that rise
const LOW := {aim = 1.57, spread = 3.0, speed = 4.0, size = 0.16, life = 0.42, area = Vector2(0.2, 0)}  # smoke along the floor
# p: plates [shape, colours, size, place, more]     b: bursts [shape, colours, how many, more]
# more: turn (degrees, 999 = any), from and to (part of the life), floor (lies on the ground), or a number of the shader.
const RECIPES := {
	spark_l = {life = 9, p = [[STAR, "hit", 0.8]], b = [[SPARK, "hit", 9, {}]]},
	spark_m = {life = 13, p = [[RING, "hit", 1.5], [STAR, "hit", 1.2, O, {count = 13.0}]], b = [[SPARK, "hit", 16, {speed = 9.0}]]},
	spark_h = {life = 18, p = [[DOTS, "hit", 2.8], [RING, "hit", 2.6, O, {thick = 1.3}], [CUT, "hit", Vector2(3.6, 0.2), O, {turn = 14.0}], [STAR, "hit", 1.9, O, {count = 15.0}]], b = [[SPARK, "hit", 28, {speed = 13.0, size = 0.055}], [SHARD, "stone", 8, {gravity = 12.0}]]},
	block_l = {life = 9, p = [[RING, "guard", 0.9], [STAR, "guard", 0.5]], b = [[SPARK, "guard", 7, {speed = 4.0, size = 0.03}]]},
	block_h = {life = 14, p = [[RING, "guard", 1.7], [STAR, "guard", 0.8]], b = [[SPARK, "guard", 14, {speed = 7.0}]]},
	launch = {life = 20, p = [[CUT, "hit", Vector2(4.4, 0.4), Vector3(0, 1.4, 0), {turn = 90.0}], [CUT, "hit", Vector2(3.0, 0.2), Vector3(0.3, 1.0, 0), {turn = 86.0}], [CUT, "hit", Vector2(3.0, 0.2), Vector3(-0.3, 1.0, 0), {turn = 94.0}], [RING, "hit", Vector2(2.6, 1.1), Vector3(0, -0.5, 0)], [STAR, "hit", 1.6]], b = [[SPARK, "hit", 26, {speed = 15.0, aim = 1.57, spread = 0.9}]]},
	thunderclap = {life = 18, p = [[DOTS, "bolt", 3.4], [ARC, "bolt", 2.6, O, {count = 17.0}], [STAR, "bolt", 1.9, O, {count = 9.0}]], b = [[SPARK, "bolt", 24, {speed = 13.0}]]},
	bolt = {life = 16, p = [[ARC, "bolt", 2.2, O, {floor = true}], [BOLT, "bolt", Vector2(1.6, 7.0), Vector3(0, 3.5, 0), {count = 8.0}], [STAR, "bolt", 1.5, Vector3(0, 0.15, 0)]], b = [[SPARK, "bolt", 18, UP], [SHARD, "stone", 9, UP]]},
	bolt_pillar = {life = 26, p = [[ARC, "bolt", 4.0, O, {floor = true}], [BOLT, "bolt", Vector2(3.4, 8.0), Vector3(0, 4, 0), {count = 7.0, thick = 1.7}], [BOLT, "bolt", Vector2(2.4, 8.0), Vector3(0.3, 4, 0), {seed = 4.0, thick = 0.7}], [STAR, "bolt", 2.6, Vector3(0, 0.3, 0)]], b = [[SPARK, "bolt", 36, UP], [SHARD, "stone", 16, UP]]},
	bell_glow = {life = 24, p = [[DOTS, "bolt", 2.0], [RING, "bolt", 2.4, O, {thick = 0.6}], [RING, "bolt", 1.7, O, {from = 0.25, thick = 0.6}]]},
	rod_glow = {life = 22, p = [[ARC, "bolt", 0.8], [ARC, "bolt", 1.2, O, {seed = 5.0, count = 9.0}], [STAR, "bolt", 0.7]], b = [[SPARK, "bolt", 12, {speed = 4.0, size = 0.03}]]},
	storm_trail = {life = 14, p = [[BOLT, "bolt", Vector2(0.7, 2.2), Vector3(-0.4, 0, 0), {turn = 90.0, count = 6.0}], [BOLT, "bolt", Vector2(0.5, 1.8), Vector3(-0.5, 0.5, 0), {turn = 84.0, count = 7.0}]], b = [[SPARK, "bolt", 10, {aim = 3.14, spread = 1.2}]]},
	storm_dome = {life = 44, p = [[DOTS, "bolt", 6.0, Vector3(0, 1, 0)], [ARC, "bolt", 5.6, O, {floor = true}], [ARC, "bolt", 5.2, Vector3(0, 1, 0), {count = 19.0, thick = 1.3}], [ARC, "bolt", 4.2, Vector3(0, 1, 0), {count = 13.0}]], b = [[SPARK, "bolt", 40, {speed = 8.0}]]},
	sky_split = {life = 40, p = [[VEIL, "dark", Vector2(60, 30), SKY, {solid = 0.72}], [BOLT, "bolt", Vector2(5, 11), Vector3(0, 5, -1.4), {count = 6.0, thick = 1.5}], [BOLT, "bolt", Vector2(4, 11), Vector3(2.6, 5, -1.45), {thick = 0.6}], [BOLT, "bolt", Vector2(4, 11), Vector3(-2.6, 5, -1.45), {thick = 0.6}]]},
	black_sky = {life = 90, p = [[VEIL, "dark", Vector2(60, 30), SKY, {solid = 0.9}], [BOLT, "bolt", Vector2(4, 11), Vector3(1.5, 5, -1.5), {from = 0.3, to = 0.6}]]},
	lights_out = {life = 90, p = [[VEIL, "dark", Vector2(60, 30), SKY, {solid = 0.94}]], b = [[EMBER, "fire", 26, {speed = 0.5, aim = 1.57, spread = 1.0, size = 0.03, area = Vector2(5, 2)}]]},
	super_flash = {life = 34, p = [[VEIL, "dark", Vector2(60, 30), SKY, {solid = 0.8}], [RUSH, "dry", Vector2(26, 15), Vector3(0, 0, -1.5), {count = 90.0}], [RING, "hit", 5.0], [STAR, "hit", 2.6, O, {count = 9.0, to = 0.6}]]},
	grab = {life = 12, p = [[RUSH, "dry", 2.4, O, {count = 30.0}], [RING, "dry", 1.3]]},
	blade_trail = {life = 9, p = [[SLASH, "fire", 1.9, O, {turn = -70.0, thick = 0.75}]], b = [[EMBER, "fire", 7, {speed = 3.0, size = 0.03}]]},
	cut_lines = {life = 14, p = [[CUT, "fire", Vector2(3, 0.26), O, {turn = 38.0}], [CUT, "fire", Vector2(3, 0.26), O, {turn = -38.0, from = 0.15}]], b = [[SPARK, "fire", 14, {speed = 8.0}]]},
	cut_dark = {life = 13, p = [[CUT, "fire", Vector2(4.6, 0.3), O, {turn = 999.0}], [STAR, "fire", 0.9]], b = [[SPARK, "fire", 14, {speed = 10.0}]]},
	flint_spark = {life = 10, p = [[STAR, "fire", 0.6, O, {count = 7.0}]], b = [[SPARK, "fire", 14, {spread = 2.0, gravity = 8.0, size = 0.03}]]},
	ember_m = {life = 16, p = [[RING, "fire", 1.4], [STAR, "fire", 1.1]], b = [[SPARK, "fire", 12, {speed = 8.0}], [EMBER, "fire", 14, RISE]]},
	ember_h = {life = 22, p = [[DOTS, "fire", 2.8], [RING, "fire", 2.5, O, {thick = 1.2}], [BALL, "fire", 1.6, O, {to = 0.7}], [STAR, "fire", 1.7, O, {count = 13.0, to = 0.7}]], b = [[SPARK, "fire", 22, {speed = 12.0}], [EMBER, "fire", 26, {speed = 4.5, gravity = -4.0, size = 0.045}]]},
	ember_burst = {life = 30, p = [[DOTS, "fire", 4.0], [RING, "fire", 4.2, O, {thick = 1.3}], [BALL, "fire", 2.8, O, {to = 0.7}], [STAR, "fire", 2.6, O, {count = 17.0, to = 0.5}]], b = [[SMOKE, "ash", 14, {speed = 5.0, size = 0.22}], [EMBER, "fire", 44, {speed = 7.0, gravity = -3.0}]]},
	ember_floor = {life = 34, p = [[FLAME, "fire", Vector2(0.5, 0.6), Vector3(-0.6, 0.3, 0)], [FLAME, "fire", Vector2(0.6, 0.9), Vector3(0, 0.42, 0)], [FLAME, "fire", Vector2(0.5, 0.55), Vector3(0.6, 0.27, 0)]], b = [[EMBER, "fire", 18, RISE]]},
	fire_column = {life = 34, p = [[RING, "fire", 2.4, O, {floor = true}], [FLAME, "fire", Vector2(1.5, 3.4), Vector3(0, 1.65, 0), {count = 9.0}]], b = [[EMBER, "fire", 34, {speed = 7.0, aim = 1.57, spread = 0.7, size = 0.045}]]},
	fire_ball = {life = 40, loop = true, p = [[BALL, "fire", 0.9]], b = [[EMBER, "fire", 16, {speed = 2.5, loops = 1.0, size = 0.04, life = 0.4}]]},
	fire_slash = {life = 14, p = [[SLASH, "fire", 2.6, O, {turn = -60.0, thick = 1.2}]], b = [[EMBER, "fire", 16, {speed = 5.0, size = 0.04}]]},
	fire_trail = {life = 24, p = [[FLAME, "fire", Vector2(0.6, 1), Vector3(0, 0.45, 0)]], b = [[EMBER, "fire", 8, RISE]]},
	wick = {life = 60, loop = true, p = [[FLAME, "fire", Vector2(0.17, 0.30), Vector3(0, 0.10, 0), {count = 5.0}]]},
	dart = {life = 60, loop = true, p = [[FLAME, "fire", Vector2(0.4, 1.1), Vector3(-0.42, 0, 0), {turn = 90.0, count = 6.0}], [BALL, "fire", 0.34]], b = [[EMBER, "fire", 12, {speed = 4.0, aim = 3.14, spread = 0.7, loops = 1.0, size = 0.03, life = 0.35}]]},
	bolt_ball = {life = 40, loop = true, p = [[BALL, "bolt", 0.8], [ARC, "bolt", 1.4]], b = [[SPARK, "bolt", 10, {speed = 4.0, loops = 1.0, life = 0.25, size = 0.03}]]},
	spark_wheel = {life = 26, p = [[SLASH, "fire", 1.7], [SLASH, "fire", 1.7, O, {turn = 180.0, from = 0.2}], [SLASH, "fire", 1.5, O, {turn = 90.0, from = 0.45}]], b = [[SPARK, "fire", 34, {speed = 9.0, aim = 2.6, spread = 1.4, gravity = 8.0}]]},
	ash_double = {life = 34, b = [[SMOKE, "ash", 30, {speed = 1.2, aim = 1.57, spread = 3.0, size = 0.22, area = Vector2(0.24, 0.72)}], [EMBER, "fire", 22, {speed = 1.6, aim = 1.57, spread = 1.4, size = 0.03, area = Vector2(0.26, 0.75)}]]},
	dust = {life = 24, b = [[SMOKE, "dust", 11, LOW]]},
	floor_crack = {life = 60, p = [[CRACK, "hit", 3.2, Vector3(0, 0.02, 0), {floor = true}]], b = [[SHARD, "stone", 16, UP], [SMOKE, "dust", 12, LOW]]},
	floor_ring = {life = 30, p = [[CRACK, "bolt", 2.4, Vector3(0, 0.02, 0), {floor = true}], [RING, "bolt", 5.0, Vector3(0, 0.03, 0), {floor = true, thick = 1.2}], [ARC, "bolt", 3.6, Vector3(0, 0.04, 0), {floor = true}]], b = [[SHARD, "stone", 14, UP], [SMOKE, "dust", 12, LOW]]},
	floor_wave = {life = 22, p = [[CRACK, "bolt", 1.8, Vector3(0, 0.02, 0), {floor = true}], [BOLT, "bolt", Vector2(0.8, 1.3), Vector3(0, 0.62, 0), {turn = 180.0, count = 5.0, to = 0.7}]], b = [[SHARD, "stone", 14, UP], [SMOKE, "dust", 9, LOW]]},
	speed_lines = {life = 18, p = [[RUSH, "dry", Vector2(24, 14), Vector3(0, 0, -1.4), {count = 80.0}]]},
	blood_l = {life = 26, b = [[DROP, "blood", 8, {speed = 5.0, aim = 0.5, spread = 1.4, gravity = 14.0, drag = 2.0, size = 0.035}]]},
	blood_m = {life = 34, b = [[DROP, "blood", 18, {speed = 7.0, aim = 0.5, spread = 1.5, gravity = 14.0, drag = 2.0, size = 0.045}]]},
	blood_h = {life = 46, p = [[STAR, "blood", 1.1, O, {count = 9.0, to = 0.35}]], b = [[DROP, "blood", 40, {speed = 10.0, aim = 0.6, spread = 1.7, gravity = 14.0, drag = 2.0, size = 0.06}]]},
	armor = {life = 12, p = [[RING, "bolt", 1.7], [ARC, "bolt", 1.5]]},
	wall_hit = {life = 22, p = [[RING, "dry", 2.6], [STAR, "dry", 1.8]], b = [[SMOKE, "dust", 12, {speed = 5.0, size = 0.17}], [SHARD, "stone", 12, {gravity = 14.0, size = 0.06}]]},
	tech = {life = 14, p = [[DOTS, "guard", 1.8], [RING, "guard", 1.8, O, {thick = 0.6}]]},
	ko = {life = 40, p = [[RUSH, "hit", Vector2(26, 15), Vector3(0, 0, -1.4), {count = 70.0}], [RING, "hit", 7.0, O, {thick = 1.4}], [STAR, "hit", 3.4, O, {count = 17.0}]], b = [[SPARK, "hit", 44, {speed = 18.0, size = 0.07}]]},
}

@export var tag := "spark_m"
@export var coat := 0              # 1 = the second colours of the fighter who made it
@export var blood := true          # false: pale dust in place of blood
var auto := true                   # goes on by itself, 60 frames a second
var speed := 1.0                   # 0 = frozen
var age := 0.0                     # frames
var life := 10.0
var loop := false
var ending := -1.0
var layers: Array = []

static func has(name_: String) -> bool: return RECIPES.has(name_)

static func make(name_: String, number_of_coat := 0, with_blood := true) -> Node3D:
	var f := new()
	f.tag = name_; f.coat = number_of_coat; f.blood = with_blood
	return f

func _ready() -> void:
	if not RECIPES.has(tag): push_warning("no effect " + tag); queue_free(); return
	var r: Dictionary = RECIPES[tag]
	life = r.life; loop = r.get("loop", false)
	var i := 0
	for p: Array in r.get("p", []): plate(p, i); i += 1
	for b: Array in r.get("b", []): burst(b, i); i += 1
	step(0.0)

func hang(shader: Shader, l: Array, mesh: Mesh, order: int, more: Dictionary) -> MeshInstance3D:
	var m := ShaderMaterial.new(); m.shader = shader; m.set_shader_parameter("shape", l[0]); m.render_priority = order
	var k: String = l[1]
	if k == "blood" and not blood: k = "dry"
	if coat == 1 and C.has(k + "2"): k += "2"
	for q in 3: m.set_shader_parameter(["core", "mid", "edge"][q], C[k][q])
	if shader == BURST: m.set_shader_parameter("life", life / 60.0)
	else: m.set_shader_parameter("seed", float(randi() % 50))
	for q: String in more:
		if q not in ["turn", "from", "to", "floor"]: m.set_shader_parameter(q, more[q])
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
	layers.append([m, float(more.get("from", 0.0)), float(more.get("to", 1.0)), i])
	return i

func plate(p: Array, order: int) -> void:
	var more: Dictionary = p[4] if p.size() > 4 else {}
	var q := QuadMesh.new(); q.size = p[2] if p[2] is Vector2 else Vector2.ONE * float(p[2])
	var i := hang(PLATE, p, q, order, more); i.position = p[3] if p.size() > 3 else O
	if more.get("floor", false): i.rotation_degrees.x = -90.0
	else:
		var a := float(more.get("turn", 0.0)); i.rotation_degrees.z = randf_range(-70, 70) if a > 900.0 else a
		if i.position.z > -1.0: i.position.z += 0.45

static var meshes := {}
static func pieces(count: int) -> ArrayMesh:
	if meshes.has(count): return meshes[count]
	var rng := RandomNumberGenerator.new(); rng.seed = 11 + count
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		s.set_color(Color((i + rng.randf()) / count, rng.randf(), rng.randf()))
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: s.set_uv(k); s.add_vertex(Vector3(k.x, k.y, 0) * 0.1)
	meshes[count] = s.commit()
	return meshes[count]

func burst(b: Array, order: int) -> void:
	var i := hang(BURST, b, pieces(b[2]), order, b[3])
	i.custom_aabb = AABB(Vector3(-8, -8, -2), Vector3(16, 16, 4)); i.position.z = 0.5

# Other colours for an effect that is already there (0 or 1).
func paint(number: int) -> void:
	coat = number
	if layers.is_empty(): return
	for l: Array in layers: (l[3] as Node).queue_free()
	layers.clear(); _ready()

func _process(delta: float) -> void:
	if has_meta("upright"): global_basis = Basis()
	if auto: step(delta * 60.0 * speed)

# Goes on by so many frames (1 = one tick of the fight). At the end the effect removes itself.
func step(frames := 1.0) -> void:
	age += frames
	var t := 0.3 if loop else age / life
	if ending >= 0.0: ending += frames; t = maxf(t, 0.7 + ending / 30.0)
	for l: Array in layers:
		var from: float = l[1]; var to: float = l[2]; var u := (t - from) / (to - from); var m: ShaderMaterial = l[0]
		(l[3] as Node3D).visible = u >= 0.0 and u < 1.0
		m.set_shader_parameter("t", clampf(u, 0.0, 1.0)); m.set_shader_parameter("frame", age); m.set_shader_parameter("time", age / 60.0)
	if (not loop and age >= life) or ending > 9.0: queue_free()

func end() -> void: ending = maxf(ending, 0.0)      # lets a looping effect go out

# Which effects belong to an event of the simulation (EVENTS.txt). The first is the main one.
static func names_for(e: Dictionary) -> PackedStringArray:
	var own := str(e.get("fx", "")); var lv := clampi(int(e.get("level", 0)), 0, 4)
	match str(e.get("kind", "")):
		"hit": return PackedStringArray([own if RECIPES.has(own) else ["spark_l", "spark_m", "spark_h", "spark_h", "spark_h"][lv], ["blood_l", "blood_m", "blood_h", "blood_m", "blood_h"][lv]])
		"active": return PackedStringArray([own] if RECIPES.has(own) else [])
		"block": return PackedStringArray(["block_l" if lv < 2 else "block_h"])
		"clash": return PackedStringArray(["spark_h"])
		"armor": return PackedStringArray(["armor"])
		"launch": return PackedStringArray(["launch"])
		"wall": return PackedStringArray(["wall_hit"])
		"ground": return PackedStringArray(["floor_crack"])
		"down", "land", "dash", "jump", "otg": return PackedStringArray(["dust"])
		"tech", "throw_tech": return PackedStringArray(["tech"])
		"throw": return PackedStringArray(["grab"])
		"super": return PackedStringArray(["super_flash"])
		"teleport": return PackedStringArray(["ash_double"])
		"ko": return PackedStringArray(["ko"])
	return PackedStringArray()
