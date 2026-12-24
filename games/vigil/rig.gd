extends RefCounted
# The moves (motion.txt: Quaternius, Universal Animation Library, CC0) and the
# figures and weapons (folk.txt, arms.txt: made by tools/vigil/smith.py).
const FPS := 30.0
static var head := {}
static var raw: PackedByteArray
static var bones: Array
static var parent: PackedInt32Array
static var rest: Array[Transform3D] = []
static var folk := {}
static var arms := {}
static var FULL := 3 + 22 * 3
static func load_all() -> void:
	if not raw.is_empty(): return
	var f := FileAccess.open("res://motion.txt", FileAccess.READ)
	head = JSON.parse_string(f.get_line())
	raw = Marshalls.base64_to_raw(f.get_line()).decompress(int(head.size), FileAccess.COMPRESSION_DEFLATE)
	bones = head.bones
	for p in head.parent: parent.append(int(p))
	for r: Array in head.rest: rest.append(Transform3D(Basis(Quaternion(r[3], r[4], r[5], r[6]).normalized()), Vector3(r[0], r[1], r[2])))
static func length(clip: String) -> float: return (float(head.clips[clip][1]) - 1.0) / FPS
static func loops(clip: String) -> bool: return int(head.clips[clip][2]) == 1
static func bone(n: String) -> int: return bones.find(n)
# The pose of a clip at a time: the hips' place, then a turn for every bone.
static func sample(clip: String, t: float, q: Array[Quaternion]) -> Vector3:
	var c: Array = head.clips[clip]
	var many := int(c[1])
	var at := t * FPS
	if int(c[2]) == 1: at = fposmod(at, many - 1.0)
	at = clampf(at, 0.0, many - 1.0)
	var i := int(at)
	var g := at - i
	var a := (int(c[0]) + i) * FULL * 2
	var b := (int(c[0]) + mini(i + 1, many - 1)) * FULL * 2
	for k in 22:
		var o := a + 6 + k * 6
		var x := raw.decode_s16(o) / 32767.0
		var y := raw.decode_s16(o + 2) / 32767.0
		var z := raw.decode_s16(o + 4) / 32767.0
		var u := Quaternion(x, y, z, sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z))).normalized()
		o = b + 6 + k * 6
		x = raw.decode_s16(o) / 32767.0
		y = raw.decode_s16(o + 2) / 32767.0
		z = raw.decode_s16(o + 4) / 32767.0
		q[k] = u.slerp(Quaternion(x, y, z, sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z))).normalized(), g)
	return Vector3(raw.decode_s16(a), raw.decode_s16(a + 2), raw.decode_s16(a + 4)).lerp(Vector3(raw.decode_s16(b), raw.decode_s16(b + 2), raw.decode_s16(b + 4)), g) / 8000.0
static func things(file: String) -> Dictionary:
	var out := {}
	var f := FileAccess.open(file, FileAccess.READ)
	var h: Dictionary = JSON.parse_string(f.get_line())
	for k: String in h.things: out[k] = [h.things[k], f.get_line()]
	return out
# The arming sword comes from a model with pictures on it (tools/vigil/sword.py).
static func arming() -> ArrayMesh:
	var f := FileAccess.open("res://arming.txt", FileAccess.READ)
	var h: Array = JSON.parse_string(f.get_line())
	var n := int(h[0])
	var d := Marshalls.base64_to_raw(f.get_line()).decompress(int(h[2]), FileAccess.COMPRESSION_DEFLATE)
	var v := d.slice(0, n * 12).to_float32_array()
	var w := d.slice(n * 12, n * 24).to_float32_array()
	var u := d.slice(n * 24, n * 32).to_float32_array()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		s.set_normal(Vector3(w[i * 3], w[i * 3 + 1], w[i * 3 + 2]))
		s.set_uv(Vector2(u[i * 2], u[i * 2 + 1]))
		s.add_vertex(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
	for i in d.slice(n * 32, n * 32 + int(h[1]) * 12).to_int32_array(): s.add_index(i)
	s.generate_tangents()
	return s.commit()
static func made(name: String, thing: bool) -> ArrayMesh:
	var store := arms if thing else folk
	if store.is_empty():
		store = things("res://arms.txt" if thing else "res://folk.txt")
		if thing: arms = store
		else: folk = store
	if store[name] is ArrayMesh: return store[name]
	if thing and name == "sword":
		store[name] = arming()
		return store[name]
	var h: Array = store[name][0]
	var n := int(h[0])
	var m := int(h[1])
	var d := Marshalls.base64_to_raw(store[name][1]).decompress(int(h[2]), FileAccess.COMPRESSION_DEFLATE)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var o := 0
	var v := d.slice(o, o + n * 12).to_float32_array(); o += n * 12
	var w := d.slice(o, o + n * 12).to_float32_array(); o += n * 12
	var c := d.slice(o, o + n * 4); o += n * 4
	var k := d.slice(o, o + n * 8).to_float32_array(); o += n * 8
	var b := d.slice(o, o + n * 16).to_int32_array(); o += n * 16
	var g := d.slice(o, o + n * 16).to_float32_array(); o += n * 16
	var P := PackedVector3Array(); P.resize(n)
	var N := PackedVector3Array(); N.resize(n)
	var C := PackedColorArray(); C.resize(n)
	var X := PackedFloat32Array(); X.resize(n * 4)
	for i in n:
		P[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])
		N[i] = Vector3(w[i * 3], w[i * 3 + 1], w[i * 3 + 2])
		C[i] = Color8(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		X[i * 4] = P[i].x; X[i * 4 + 1] = P[i].y; X[i * 4 + 2] = P[i].z
		X[i * 4 + 3] = k[i * 2] + clampf(k[i * 2 + 1], 0.0, 1.0) * 0.9
	a[Mesh.ARRAY_VERTEX] = P
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_CUSTOM0] = X
	if not thing:
		a[Mesh.ARRAY_BONES] = b
		a[Mesh.ARRAY_WEIGHTS] = g
	a[Mesh.ARRAY_INDEX] = d.slice(o, o + m * 12).to_int32_array()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	store[name] = out
	return out
