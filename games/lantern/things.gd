extends RefCounted
# Swords, knives and what else lies about in a fight, all our own (tools/library/blades.py), in materials of our own
# (tools/library/materials.py). The grip is at the origin, the blade goes up +y, a single edge looks along -x.
#   var t := Things.new("res://kit"); add_child(t.make("jian"))
#   t.reach("jian") gives where the blade begins and ends, for the hits; t.names() what there is
# Materials are shared: every steel blade in the game is one material, so a hundred cost what one costs.
const Kit := preload("res://kit.gd")
const KINDS := [["steel", 1.0, 1.0], ["iron", 1.0, 1.0], ["steel", 1.0, 1.0], ["wood", 0.0, 1.0], ["leather", 0.0, 1.0], ["cloth", 0.0, 1.0], ["black", 0.0, 1.0]]
const TINT := [Color(1, 1, 1), Color(1, 1, 1), Color(1.12, 0.86, 0.46), Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1), Color(0.35, 0.35, 0.36)]
var folder := ""
var index := {}
var paints := {}
static var store := {}
func _init(where: String) -> void:
	folder = where
	index = _all()[0]
func _all() -> Array:
	if not store.has(folder):
		var f := FileAccess.open(folder + "/blades.txt", FileAccess.READ)
		var i: Dictionary = JSON.parse_string(f.get_line())
		var size := 0
		for k: String in i: size = maxi(size, int(i[k].at) + int(i[k].points) * 35 + int(i[k].faces) * 6)
		store[folder] = [i, Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE), {}]
	return store[folder]
func names() -> Array: return index.keys()
func reach(name: String) -> Vector2: return Vector2(0.10, float(index[name].high))
func mesh(name: String) -> ArrayMesh:
	var s := _all()
	if s[2].has(name): return s[2][name]
	var d: Dictionary = index[name]
	var raw: PackedByteArray = s[1]
	var n := int(d.points)
	var at := int(d.at)
	var p := raw.slice(at, at + n * 12).to_float32_array()
	var q := raw.slice(at + n * 12, at + n * 24).to_float32_array()
	var u := raw.slice(at + n * 24, at + n * 32).to_float32_array()
	var c := raw.slice(at + n * 32, at + n * 35)
	var g := at + n * 35
	var P := PackedVector3Array(); P.resize(n)
	var N := PackedVector3Array(); N.resize(n)
	var U := PackedVector2Array(); U.resize(n)
	var C := PackedColorArray(); C.resize(n)
	for i in n:
		P[i] = Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])
		N[i] = Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
		U[i] = Vector2(u[i * 2], u[i * 2 + 1])
		C[i] = Color8(c[i * 3], c[i * 3 + 1], c[i * 3 + 2])
	var m := ArrayMesh.new()
	for part: Array in d.parts:
		var I := PackedInt32Array(); I.resize(int(part[2]) * 3)
		for t in int(part[2]):
			var b := g + (int(part[1]) + t) * 6
			for k in 3: I[t * 3 + k] = raw.decode_u16(b + (2 - k) * 2)          # Godot looks at faces the other way round
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = P
		a[Mesh.ARRAY_NORMAL] = N
		a[Mesh.ARRAY_TEX_UV] = U
		a[Mesh.ARRAY_COLOR] = C
		a[Mesh.ARRAY_INDEX] = I
		var tool := SurfaceTool.new()
		tool.create_from_arrays(a)
		tool.generate_tangents()
		tool.commit(m)
		m.surface_set_name(m.get_surface_count() - 1, str(part[0]))
	s[2][name] = m
	return m
func paint(kind: int) -> StandardMaterial3D:
	if paints.has(kind): return paints[kind]
	var m := StandardMaterial3D.new()
	var k: Array = KINDS[kind]
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = TINT[kind]
	var pic: String = folder + "/stuff/" + k[0]
	if FileAccess.file_exists(pic + ".jpg"):
		m.albedo_texture = Kit.picture(pic + ".jpg")
		m.normal_enabled = true
		m.normal_texture = Kit.picture(pic + "_n.jpg")
		m.roughness_texture = Kit.picture(pic + "_m.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0 if float(k[1]) > 0.0 else 0.0
		if m.metallic > 0.0:
			m.metallic_texture = Kit.picture(pic + "_m.jpg")
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	else:
		m.metallic = float(k[1])
		m.roughness = 0.85 if kind != 6 else 0.45
	paints[kind] = m
	return m
func make(name: String) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh(name)
	for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, paint(int((o.mesh as ArrayMesh).surface_get_name(i))))
	o.name = name
	return o
