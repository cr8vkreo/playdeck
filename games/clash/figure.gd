extends RefCounted
# Reads the sculpted fighters (figures.txt, made by tools/clash/build.py) and
# turns each into a mesh that follows bones. Shared by everybody who wears it.
const SIDES := ["r", "l"]
static var head := {}
static var blob: PackedByteArray
static var made := {}

static func open():
	if not head.is_empty(): return
	var lines := FileAccess.get_file_as_string("res://figures.txt").split("\n", false)
	head = JSON.parse_string(lines[0])
	blob = Marshalls.base64_to_raw(lines[1]).decompress(int(head.size), FileAccess.COMPRESSION_DEFLATE)

# {mesh, face, names, rest (inverse of each bone at rest), size (lengths), chains, index}
static func of(id: String) -> Dictionary:
	if made.has(id): return made[id]
	open()
	var q: Dictionary = head.who[id]
	var from := int(q.from)
	var get_ := func (key: String) -> PackedByteArray:
		var r: Array = q.data[key]
		return blob.slice(from + int(r[0]), from + int(r[0]) + int(r[1]))
	var out := {names = [], index = {}, rest = [], at = [], size = q.dim, ankle = float(q.ankle), shoulder = float(q.shoulder), chains = q.chains}
	for b in q.bones:
		out.index[b[0]] = out.names.size()
		out.names.append(b[0])
		var a := Vector3(b[1], b[2], b[3])
		var e := Vector3(b[4], b[5], b[6])
		out.at.append(a)
		out.rest.append(Transform3D(frame((e - a).normalized(), rest_hint(b[0])), a).affine_inverse())
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = get_.call("p").to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = get_.call("n").to_vector3_array()
	var raw: PackedByteArray = get_.call("c")
	var c := PackedColorArray()
	c.resize(raw.size() / 4)
	for i in c.size(): c[i] = Color8(raw[i * 4], raw[i * 4 + 1], raw[i * 4 + 2], raw[i * 4 + 3])
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_BONES] = get_.call("b").to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = get_.call("w").to_float32_array()
	a[Mesh.ARRAY_INDEX] = get_.call("t").to_int32_array()
	out.mesh = lighter(a)
	var s := []
	s.resize(Mesh.ARRAY_MAX)
	s[Mesh.ARRAY_VERTEX] = get_.call("fp").to_vector3_array()
	s[Mesh.ARRAY_NORMAL] = get_.call("fn").to_vector3_array()
	s[Mesh.ARRAY_TEX_UV] = get_.call("fu").to_vector2_array()
	s[Mesh.ARRAY_INDEX] = get_.call("ft").to_int32_array()
	out.face = ArrayMesh.new()
	out.face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
	made[id] = out
	return out

# Fewer triangles when the figure is small on the screen.
static func lighter(a: Array) -> ArrayMesh:
	if DisplayServer.get_name() != "headless":
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(60.0, 60.0, [])
		var got = im.get_mesh()
		if got and got.get_surface_count() == 1: return got
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func rest_hint(name: String) -> Vector3: return Vector3.UP if name.begins_with("toe") or name.begins_with("foot") or name.begins_with("rudder") else Vector3.BACK

# Y runs along the bone, Z towards the hint.
static func frame(y: Vector3, hint: Vector3) -> Basis:
	var z := hint - y * hint.dot(y)
	if z.length_squared() < 0.0001:
		hint = Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT
		z = hint - y * hint.dot(y)
	z = z.normalized()
	return Basis(y.cross(z), y, z)
