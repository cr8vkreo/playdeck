extends "../play/body.gd"
# Somebody to look at while judging a movement: the figures and weapons made
# for Vigil, read from beside this library.
const FROM := "../games/vigil/"
const HANG := Transform3D(Basis(Vector3(-0.168, -0.967, -0.190), Vector3(-0.007, -0.191, 0.982), Vector3(-0.986, 0.166, 0.025)), Vector3(-0.075, 0.17, 0.0))
# how this rig's knees and elbows are turned against the library's
const ROLL := {upperarm_l = 0.203, upperarm_r = -0.143, thigh_l = 0.214, thigh_r = -0.251}
static var store := {}
static var head := {}
static var shade: Shader
static var grain: ImageTexture
var skin: MeshInstance3D
static func file(n: String) -> String: return ProjectSettings.globalize_path("res://").path_join(FROM + n)
static func paint() -> ShaderMaterial:
	if shade == null:
		shade = Shader.new()
		shade.code = FileAccess.get_file_as_string(file("figure.gdshader"))
		var im := Image.create_empty(128, 128, false, Image.FORMAT_RGB8)
		var p := []
		for i in 3:
			var n := FastNoiseLite.new()
			n.seed = i * 7 + 3
			n.frequency = [0.044, 0.07, 0.12][i]
			p.append(n.get_seamless_image(128, 128))
		for y in 128: for x in 128: im.set_pixel(x, y, Color(p[0].get_pixel(x, y).r, p[1].get_pixel(x, y).r, p[2].get_pixel(x, y).r))
		im.generate_mipmaps()
		grain = ImageTexture.create_from_image(im)
	var m := ShaderMaterial.new()
	m.shader = shade
	m.set_shader_parameter("grain", grain)
	return m
static func mesh(name: String, thing := false) -> ArrayMesh:
	var from := "arms.txt" if thing else "folk.txt"
	if not store.has(from):
		var f := FileAccess.open(file(from), FileAccess.READ)
		var h: Dictionary = JSON.parse_string(f.get_line())
		var all := {}
		for k: String in h.things: all[k] = [h.things[k], f.get_line()]
		store[from] = all
	var all: Dictionary = store[from]
	if all[name] is ArrayMesh: return all[name]
	var h: Array = all[name][0]
	var n := int(h[0])
	var m := int(h[1])
	var d := Marshalls.base64_to_raw(all[name][1]).decompress(int(h[2]), FileAccess.COMPRESSION_DEFLATE)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := d.slice(0, n * 12).to_float32_array()
	var w := d.slice(n * 12, n * 24).to_float32_array()
	var c := d.slice(n * 24, n * 28)
	var k := d.slice(n * 28, n * 36).to_float32_array()
	var P := PackedVector3Array(); P.resize(n)
	var V := PackedVector3Array(); V.resize(n)
	var C := PackedColorArray(); C.resize(n)
	var X := PackedFloat32Array(); X.resize(n * 4)
	for i in n:
		P[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
		V[i] = Vector3(w[i * 3], w[i * 3 + 1], w[i * 3 + 2])
		C[i] = Color8(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		for j in 3: X[i * 4 + j] = P[i][j]
		X[i * 4 + 3] = k[i * 2] + clampf(k[i * 2 + 1], 0.0, 1.0) * 0.9
	a[Mesh.ARRAY_VERTEX] = P
	a[Mesh.ARRAY_NORMAL] = V
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_CUSTOM0] = X
	if not thing:
		a[Mesh.ARRAY_BONES] = d.slice(n * 36, n * 52).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = d.slice(n * 52, n * 68).to_float32_array()
	a[Mesh.ARRAY_INDEX] = d.slice(n * 68, n * 68 + m * 12).to_int32_array()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	all[name] = out
	return out
func dress(who: String) -> void:
	if head.is_empty(): head = JSON.parse_string(FileAccess.open(file("motion.txt"), FileAccess.READ).get_line())
	var s := Skeleton3D.new()
	add_child(s)
	var rest: Array[Transform3D] = []
	for r: Array in head.rest: rest.append(Transform3D(Basis(Quaternion(r[3], r[4], r[5], r[6]).normalized()), Vector3(r[0], r[1], r[2])))
	var sk := Skin.new()
	for i in 22:
		s.add_bone(head.bones[i])
		var p := int(head.parent[i])
		if p >= 0: s.set_bone_parent(i, p)
		var r := rest[i] if p < 0 else rest[p].affine_inverse() * rest[i]
		s.set_bone_rest(i, r)
		s.set_bone_pose_position(i, r.origin)
		sk.add_bind(i, rest[i].affine_inverse())
	skin = MeshInstance3D.new()
	skin.mesh = mesh(who)
	skin.material_override = paint()
	skin.skin = sk
	s.add_child(skin)
	skin.skeleton = NodePath("..")
	skin.extra_cull_margin = 1.0
	setup(s, {}, ROLL)
func arm(side: String, thing: String) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh(thing, true)
	m.material_override = paint()
	if thing in ["shield", "plank"]: strap(side, m, head.bones[8], HANG)
	else: hold(side, m)
