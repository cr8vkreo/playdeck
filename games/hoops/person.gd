extends Node3D
# One street player as you see him: skeleton, skin, kit, shoes, hair. people/
# holds what tools/hoops made; nothing here knows the rules of the game.
const SHADERS := {skin = preload("skin.gdshader"), kit = preload("kit.gdshader"), shoes = preload("shoes.gdshader"), hair = preload("hair.gdshader"), eyes = preload("eyes.gdshader"), brows = preload("brows.gdshader")}
static var shared := {}       # the topology everybody has in common
static var pics := {}
static var looks := {}
var id := ""
var info := {}
var skel := Skeleton3D.new()
var names: Array = []
var index := {}
var parent: PackedInt32Array = []
var joints: PackedVector3Array = []      # at rest, in metres
var skin := ShaderMaterial.new()
var kit := ShaderMaterial.new()
var shoes := ShaderMaterial.new()
var hair := ShaderMaterial.new()
var eyes := ShaderMaterial.new()
var brows := ShaderMaterial.new()
var parts := {}

static func open(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line())
	return [head, Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)]
static func picture(path: String) -> Texture2D:
	if not pics.has(path):
		var im := Image.new(); im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)); im.generate_mipmaps(); pics[path] = ImageTexture.create_from_image(im)
	return pics[path]
# The engine's own noise: folds in cloth, pores, and where sweat gathers.
static func noise(what: String) -> NoiseTexture2D:
	if not pics.has(what):
		var t := NoiseTexture2D.new(); var n := FastNoiseLite.new(); t.width = 256; t.height = 256; t.seamless = true; t.generate_mipmaps = true; t.noise = n; n.seed = 7; pics[what] = t
		match what:
			"folds": n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 0.010; n.fractal_type = FastNoiseLite.FRACTAL_RIDGED; n.fractal_octaves = 1; n.domain_warp_enabled = true; n.domain_warp_amplitude = 14.0; n.domain_warp_frequency = 0.012; t.as_normal_map = true; t.bump_strength = 17.0
			"pores": n.noise_type = FastNoiseLite.TYPE_CELLULAR; n.frequency = 0.09; n.fractal_type = FastNoiseLite.FRACTAL_NONE; t.as_normal_map = true; t.bump_strength = 3.0
			"sweat": n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 0.03; n.fractal_octaves = 4
	return pics[what]
static func common() -> Dictionary:
	if shared.is_empty():
		var got := open("res://people/body.txt"); var b: PackedByteArray = got[1]; shared = {bones = got[0].bones, parts = {}}
		for part: String in got[0].parts:
			var d: Dictionary = got[0].parts[part]; var n := int(d.n); var out := {n = n}
			var idx := PackedInt32Array(); idx.resize(int(d.f[1])); var at := int(d.f[0])
			for k in idx.size(): idx[k] = b.decode_u16(at + k * 2)
			var uv := PackedVector2Array(); uv.resize(n); at = int(d.uv[0])
			for k in n: uv[k] = Vector2(b.decode_s16(at + k * 4), b.decode_s16(at + k * 4 + 2)) / 16384.0
			var bones := PackedInt32Array(); bones.resize(n * 4); at = int(d.b[0])
			for k in n * 4: bones[k] = b[at + k]
			var w := PackedFloat32Array(); w.resize(n * 4); at = int(d.w[0])
			for k in n * 4: w[k] = b.decode_u16(at + k * 2) / 65535.0
			var c := PackedColorArray(); c.resize(n); at = int(d.c[0])
			for k in n: c[k] = Color8(b[at + k * 4], b[at + k * 4 + 1], b[at + k * 4 + 2], b[at + k * 4 + 3])
			out.merge({f = idx, uv = uv, b = bones, w = w, c = c}); shared.parts[part] = out
	return shared
# The meshes of one player, made once.
static func made(who: String) -> Dictionary:
	if looks.has(who): return looks[who]
	var com := common(); var got := open("res://people/" + who + ".txt"); var head: Dictionary = got[0]; var b: PackedByteArray = got[1]; var out := {info = head, mesh = {}}
	for part: String in head.parts:
		var s: Dictionary = com.parts["hair_" + head.hair if part == "hair" else part]; var d: Dictionary = head.parts[part]; var n: int = s.n
		var lo := Vector3(d.lo[0], d.lo[1], d.lo[2]); var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo; var p := PackedVector3Array(); p.resize(n); var nn := PackedVector3Array(); nn.resize(n); var a := int(d.p[0]); var q := int(d.n[0])
		for k in n:
			p[k] = lo + span * Vector3(b.decode_u16(a + k * 6), b.decode_u16(a + k * 6 + 2), b.decode_u16(a + k * 6 + 4)) / 65535.0
			nn[k] = Vector3(b.decode_s8(q + k * 3), b.decode_s8(q + k * 3 + 1), b.decode_s8(q + k * 3 + 2)).normalized()
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = p; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = s.uv; arr[Mesh.ARRAY_COLOR] = s.c; arr[Mesh.ARRAY_BONES] = s.b; arr[Mesh.ARRAY_WEIGHTS] = s.w; arr[Mesh.ARRAY_INDEX] = s.f
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); out.mesh[part] = m
	looks[who] = out
	return out

func build(who: String) -> void:
	id = who
	var it := made(who); info = it.info; var com := common()
	for k in com.bones.size():
		names.append(com.bones[k][0]); index[com.bones[k][0]] = k; parent.append(int(com.bones[k][1])); joints.append(Vector3(info.joints[k][0], info.joints[k][1], info.joints[k][2]))
	add_child(skel)
	var bind := Skin.new()
	for k in names.size():
		skel.add_bone(names[k])
		if parent[k] >= 0: skel.set_bone_parent(k, parent[k])
		var at := joints[k] - (joints[parent[k]] if parent[k] >= 0 else Vector3.ZERO)
		skel.set_bone_rest(k, Transform3D(Basis(), at)); skel.set_bone_pose_position(k, at); bind.add_bind(k, Transform3D(Basis(), -joints[k]))
	var look := {body = skin, kit = kit, shoes = shoes, hair = hair, eyes = eyes, brows = brows}
	for part: String in it.mesh:
		var m := MeshInstance3D.new(); m.mesh = it.mesh[part]; m.material_override = look[part]; skel.add_child(m); m.skin = bind; m.skeleton = NodePath(".."); m.extra_cull_margin = 1.0; m.layers = 3; parts[part] = m
		if part in ["eyes", "brows"]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := func(m: ShaderMaterial, file: String): m.shader = SHADERS[file]
	sh.call(skin, "skin"); sh.call(kit, "kit"); sh.call(shoes, "shoes"); sh.call(hair, "hair"); sh.call(eyes, "eyes"); sh.call(brows, "brows")
	skin.set_shader_parameter("photo", picture("res://people/skin_%s.jpg" % info.skin)); skin.set_shader_parameter("tone", float(info.tone)); skin.set_shader_parameter("beard", float(info.beard))
	var dark := Color(0.030, 0.022, 0.018); var fair := Color(0.42, 0.27, 0.13); var tint := dark.lerp(fair, float(info.dye))
	hair.set_shader_parameter("tint", tint); brows.set_shader_parameter("tint", tint * 0.8); skin.set_shader_parameter("hair_tint", tint)
	if info.hair != "none" and info.hair != "fade": hair.set_shader_parameter("strands", picture("res://people/hair_%s.jpg" % info.hair))
	brows.set_shader_parameter("strands", picture("res://people/brows.jpg")); eyes.set_shader_parameter("photo", picture("res://people/eyes.jpg")); eyes.set_shader_parameter("side", 0.5 if info.eyes == "blue" else 0.0)
	skin.set_shader_parameter("pores", noise("pores")); skin.set_shader_parameter("drops_at", noise("sweat")); kit.set_shader_parameter("folds", noise("folds"))
	shoes.set_shader_parameter("marks", picture("res://people/shoes.jpg")); kit.set_shader_parameter("signs", picture("res://people/signs.jpg"))

	for k in 2:
		var q := MeshInstance3D.new(); q.mesh = sole_(); q.material_override = under(); q.top_level = true; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.visible = false; add_child(q); soles.append(q)

# ---- What follows from how he stands: the small dark place under each shoe, and which way his clothes fold.
var soles: Array = []
static var quad_: QuadMesh
static var under_: ShaderMaterial
static func sole_() -> QuadMesh:
	if quad_ == null: quad_ = QuadMesh.new(); quad_.size = Vector2(0.27, 0.46); quad_.orientation = PlaneMesh.FACE_Y
	return quad_
static func under() -> ShaderMaterial:
	if under_ == null: under_ = ShaderMaterial.new(); under_.shader = preload("under.gdshader")
	return under_
func _process(_d: float) -> void:
	if not is_visible_in_tree(): return
	var to := skel.global_transform; var k := 0
	for s: String in ["L", "R"]:
		var heel: Vector3 = to * skel.get_bone_global_pose(index["foot" + s]).origin; var toe: Vector3 = to * skel.get_bone_global_pose(index["toe" + s]).origin; var q: MeshInstance3D = soles[k]; k += 1
		var up: float = minf(heel.y - 0.10, toe.y - 0.05); q.visible = up < 0.30
		if q.visible:
			var way := Vector3(toe.x - heel.x, 0, toe.z - heel.z); q.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * (1.0 + maxf(up, 0.0) * 1.6)), Vector3(lerpf(heel.x, toe.x, 0.62), 0.017, lerpf(heel.z, toe.z, 0.62))); q.set_instance_shader_parameter("much", 0.80 * (1.0 - smoothstep(0.0, 0.30, up)))
	var hips := skel.get_bone_global_pose(index.hips); var turn: Vector3 = (hips.basis.inverse() * skel.get_bone_global_pose(index.chest).basis).get_euler(); var limbs := Vector4.ZERO; k = 0
	for q: Array in [["armL", "foreL"], ["armR", "foreR"], ["thighL", "shinL"], ["thighR", "shinR"]]:
		var d: Vector3 = (hips.basis.inverse() * (skel.get_bone_global_pose(index[q[1]]).origin - skel.get_bone_global_pose(index[q[0]]).origin)).normalized(); limbs[k] = clampf((d.y + 0.75) / 1.3, 0.0, 1.0) if k < 2 else clampf(d.z * 1.15, 0.0, 1.0); k += 1
	kit.set_shader_parameter("limbs", limbs); kit.set_shader_parameter("pose", Vector3(clampf(turn.x * 1.6, 0.0, 1.0), clampf(turn.y, -1.0, 1.0), clampf(turn.z, -1.0, 1.0)))

# Colours: shirt, trim, shorts; number 0..99; which crew's word is on the chest.
func dress(look: Dictionary, number: int, extra: Dictionary = {}) -> void:
	for k: String in ["main", "trim", "shorts", "ink"]: kit.set_shader_parameter(k, look[k])
	kit.set_shader_parameter("number", number); kit.set_shader_parameter("crew", int(look.get("crew", 0)))
	shoes.set_shader_parameter("base", extra.get("shoe", Color(0.92, 0.92, 0.93))); shoes.set_shader_parameter("accent", extra.get("lace", look.main)); shoes.set_shader_parameter("sole", extra.get("sole", Color(0.95, 0.95, 0.95)))
	skin.set_shader_parameter("sleeve", float(extra.get("sleeve", 0))); skin.set_shader_parameter("sleeve_tint", extra.get("sleeve_tint", Color(0.05, 0.05, 0.06))); skin.set_shader_parameter("sock", extra.get("sock", Color(0.93, 0.93, 0.94)))
