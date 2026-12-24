extends RefCounted
# The moves other people make (town/motion.txt: Quaternius, Universal Animation Library, CC0) and what they wear
# (town/folk.txt: tools/recoil/soldiers.py).
const FPS := 30.0
const FULL := 3 + 22 * 3
const Gun := preload("gun.gd")
static var head := {}
static var raw: PackedByteArray
static var parent: PackedInt32Array
static var rest: Array[Transform3D] = []
static var local: Array[Transform3D] = []
static var folk := {}
static var afar := {}
static var points := {}
static func load_all() -> void:
	if not raw.is_empty(): return
	var f := FileAccess.open("res://town/motion.txt", FileAccess.READ); head = JSON.parse_string(f.get_line()); raw = Marshalls.base64_to_raw(f.get_line()).decompress(int(head.size), FileAccess.COMPRESSION_DEFLATE)
	for p in head.parent: parent.append(int(p))
	for r: Array in head.rest: rest.append(Transform3D(Basis(Quaternion(r[3], r[4], r[5], r[6]).normalized()), Vector3(r[0], r[1], r[2])))
	for i in 22: local.append(rest[i] if parent[i] < 0 else rest[parent[i]].affine_inverse() * rest[i])
	f = FileAccess.open("res://town/folk.txt", FileAccess.READ); var h: Dictionary = JSON.parse_string(f.get_line()); for k: String in h.things: folk[k] = dress(h.things[k], f.get_line())
	var info: Dictionary = JSON.parse_string(FileAccess.open("res://town/afar.txt", FileAccess.READ).get_line()).info
	for k: String in info:
		if info[k] is Dictionary:
			points[k] = {}
			for p: String in info[k]: points[k][p] = Vector3(info[k][p][0], info[k][p][1], info[k][p][2])
	var g := Gun.read("res://town/afar.txt"); for k: String in g.parts: afar[k] = finer(g.parts[k].mesh)
static func length(clip: String) -> float: return (float(head.clips[clip][1]) - 1.0) / FPS
static func sample(clip: String, t: float, q: Array[Quaternion]) -> Vector3:
	var c: Array = head.clips[clip]; var many := int(c[1]); var at := t * FPS; at = fposmod(at, many - 1.0) if int(c[2]) == 1 else clampf(at, 0.0, many - 1.0)
	var i := int(at); var g := at - i; var a := (int(c[0]) + i) * FULL * 2; var b := (int(c[0]) + mini(i + 1, many - 1)) * FULL * 2
	for k in 22:
		var o := a + 6 + k * 6; var x := raw.decode_s16(o) / 32767.0; var y := raw.decode_s16(o + 2) / 32767.0; var z := raw.decode_s16(o + 4) / 32767.0; var u := Quaternion(x, y, z, sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z))).normalized()
		o = b + 6 + k * 6; x = raw.decode_s16(o) / 32767.0; y = raw.decode_s16(o + 2) / 32767.0; z = raw.decode_s16(o + 4) / 32767.0; q[k] = u.slerp(Quaternion(x, y, z, sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z))).normalized(), g)
	return Vector3(raw.decode_s16(a), raw.decode_s16(a + 2), raw.decode_s16(a + 4)).lerp(Vector3(raw.decode_s16(b), raw.decode_s16(b + 2), raw.decode_s16(b + 4)), g) / 8000.0
# Only some of the bones, for what the rest of the body does by itself.
static func some(clip: String, t: float, which: PackedInt32Array, q: Array[Quaternion]) -> Vector3:
	var c: Array = head.clips[clip]; var many := int(c[1]); var at := t * FPS; at = fposmod(at, many - 1.0) if int(c[2]) == 1 else clampf(at, 0.0, many - 1.0)
	var i := int(at); var g := at - i; var a := (int(c[0]) + i) * FULL * 2; var b := (int(c[0]) + mini(i + 1, many - 1)) * FULL * 2; var s := 1.0 / 32767.0
	for k in which:
		var o := a + 6 + k * 6; var p := b + 6 + k * 6; var x := raw.decode_s16(o) * s; var y := raw.decode_s16(o + 2) * s; var z := raw.decode_s16(o + 4) * s; var w := sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z)); var X := raw.decode_s16(p) * s; var Y := raw.decode_s16(p + 2) * s; var Z := raw.decode_s16(p + 4) * s; var W := sqrt(maxf(0.0, 1.0 - X * X - Y * Y - Z * Z))
		var h := g if x * X + y * Y + z * Z + w * W >= 0.0 else -g; q[k] = Quaternion(x + X * h - x * g, y + Y * h - y * g, z + Z * h - z * g, w + W * h - w * g).normalized()      # the same turn can be written with either sign
	return Vector3(raw.decode_s16(a), raw.decode_s16(a + 2), raw.decode_s16(a + 4)).lerp(Vector3(raw.decode_s16(b), raw.decode_s16(b + 2), raw.decode_s16(b + 4)), g) / 8000.0
# The same thing with fewer triangles for when it is far off.
static func finer(m: ArrayMesh, custom := false) -> ArrayMesh:
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], {}, null, "", (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) if custom else 0); im.generate_lods(40.0, 60.0, []); var out := im.get_mesh(); return out if out and out.get_surface_count() else m
static func dress(h: Array, line: String) -> ArrayMesh:
	var n := int(h[0]); var m := int(h[1]); var d := Marshalls.base64_to_raw(line).decompress(int(h[2]), FileAccess.COMPRESSION_DEFLATE); var a := []; a.resize(Mesh.ARRAY_MAX); var o := 0
	var v := d.slice(o, o + n * 12).to_float32_array(); o += n * 12
	var w := d.slice(o, o + n * 12).to_float32_array(); o += n * 12
	var c := d.slice(o, o + n * 4); o += n * 4
	var k := d.slice(o, o + n * 8).to_float32_array(); o += n * 8
	var b := d.slice(o, o + n * 16).to_int32_array(); o += n * 16
	var g := d.slice(o, o + n * 16).to_float32_array(); o += n * 16
	var P := PackedVector3Array(); P.resize(n); var N := PackedVector3Array(); N.resize(n); var C := PackedColorArray(); C.resize(n); var X := PackedFloat32Array(); X.resize(n * 4)
	for i in n:
		P[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]); N[i] = Vector3(w[i * 3], w[i * 3 + 1], w[i * 3 + 2]); C[i] = Color8(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		X[i * 4] = P[i].x; X[i * 4 + 1] = P[i].y; X[i * 4 + 2] = P[i].z; X[i * 4 + 3] = k[i * 2] + clampf(k[i * 2 + 1], 0.0, 1.0) * 0.9
	a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_CUSTOM0] = X; a[Mesh.ARRAY_BONES] = b; a[Mesh.ARRAY_WEIGHTS] = g; a[Mesh.ARRAY_INDEX] = d.slice(o, o + m * 12).to_int32_array()
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return finer(out, true)
