extends Node3D
# The little postman as you see him: skeleton, skin, springs in the coat tails, the cap, the satchel. tools/post/mascot.py made him. He looks along +z.
const SHOW := preload("res://shaders/toon.gdshader")
const KINDS := {skin = {rough = 0.62}, cloth = {rough = 0.9, weave = 0.10}, gloss = {rough = 0.42}, metal = {rough = 0.28, metal = 0.8}, hair = {rough = 0.75, hairy = 1.0}, eyes = {rough = 0.12, eyes = true}}
var skel := Skeleton3D.new()
var index := {}
var rest: Array[Vector3] = []
var mats: Array[ShaderMaterial] = []
var eyes: ShaderMaterial
var fist := {l = 0.35, r = 0.35}        # 0 flat, 1 closed
var brow := 0.0                         # up is surprised, down is effort
var tilt := 0.0                         # one up, one down
var lid := 0.0
var look := Vector2.ZERO
var blink := 1.0
var clock := 0.0
var swing := {}                         # bone -> [angle, speed] about x and z
var luck := RandomNumberGenerator.new()
func _ready() -> void:
	add_child(skel)
	var f := FileAccess.open("res://people/tuck.txt", FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_line())
	var size := int(f.get_line())
	var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var bind := Skin.new()
	for k: int in head.bones.size():
		var j: Array = head.joints[k]
		var up := int(head.bones[k][1])
		rest.append(Vector3(j[0], j[1], j[2]))
		skel.add_bone(head.bones[k][0])
		index[head.bones[k][0]] = k
		if up >= 0: skel.set_bone_parent(k, up)
		var t := Transform3D(Basis(), rest[k] - (rest[up] if up >= 0 else Vector3.ZERO))
		skel.set_bone_rest(k, t)
		skel.set_bone_pose_position(k, t.origin)
		bind.add_bind(k, Transform3D(Basis(), -rest[k]))
	for n: String in ["tail_l", "tail_r", "cap", "bag", "tuft"]: swing[n] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for d: Dictionary in head.parts:
		var n := int(d.n)
		var lo := Vector3(d.lo[0], d.lo[1], d.lo[2])
		var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo
		var p := PackedVector3Array(); p.resize(n)
		var nn := PackedVector3Array(); nn.resize(n)
		var c := PackedColorArray(); c.resize(n)
		var bo := PackedInt32Array(); bo.resize(n * 4)
		var w := PackedFloat32Array(); w.resize(n * 4)
		var a := int(d.p[0])
		var q := int(d.nn[0])
		var k := int(d.c[0])
		var g := int(d.b[0])
		var h := int(d.w[0])
		for i in n:
			p[i] = lo + span * Vector3(b.decode_u16(a + i * 6), b.decode_u16(a + i * 6 + 2), b.decode_u16(a + i * 6 + 4)) / 65535.0
			nn[i] = Vector3(b.decode_s8(q + i * 3), b.decode_s8(q + i * 3 + 1), b.decode_s8(q + i * 3 + 2)).normalized()
			c[i] = Color8(b[k + i * 4], b[k + i * 4 + 1], b[k + i * 4 + 2], b[k + i * 4 + 3])
			for j in 4:
				bo[i * 4 + j] = b[g + i * 4 + j]
				w[i * 4 + j] = b.decode_u16(h + (i * 4 + j) * 2) / 65535.0
		var idx := PackedInt32Array(); idx.resize(int(d.f[1]))
		var z := int(d.f[0])
		for i in idx.size(): idx[i] = b.decode_u16(z + i * 2)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = w
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := ShaderMaterial.new()
		mat.shader = SHOW
		var kind: Dictionary = KINDS[d.kind]
		for s: String in kind: mat.set_shader_parameter(s, kind[s])
		var o := MeshInstance3D.new()
		o.mesh = m
		o.material_override = mat
		o.skin = bind
		o.layers = 2
		o.extra_cull_margin = 0.6
		skel.add_child(o)
		o.skeleton = NodePath("..")
		mats.append(mat)
		if d.kind == "eyes": eyes = mat
func light(cube: PackedVector3Array) -> void: for m in mats: m.set_shader_parameter("cube", cube)
func fade(x: float) -> void: for m in mats: m.set_shader_parameter("fade", x)
func bone(n: String) -> Transform3D: return skel.global_transform * skel.get_bone_global_pose(index[n])
# After the body has its pose: fingers, face, and what hangs on him swings after.
func finish(dt: float) -> void:
	clock += dt
	for s: String in ["l", "r"]:
		var g := 1.0 if s == "l" else -1.0
		var a: float = fist[s]
		skel.set_bone_pose_rotation(index["fing_" + s], Quaternion(Vector3.BACK, -g * a * 1.35))
		skel.set_bone_pose_rotation(index["tips_" + s], Quaternion(Vector3.BACK, -g * a * 1.45))
		skel.set_bone_pose_rotation(index["thumb_" + s], Quaternion(Vector3(0, -g, 0.35 * g).normalized(), -a * 0.55) * Quaternion(Vector3.BACK, -g * a * 0.75))
		skel.set_bone_pose_rotation(index["brow_" + s], Quaternion(Vector3.BACK, g * (brow * 0.18 + tilt * 0.12)))
		skel.set_bone_pose_position(index["brow_" + s], rest[index["brow_" + s]] - rest[index["Head"]] + Vector3(0, brow * 0.030 + tilt * g * 0.018, 0))
	blink -= dt
	if blink < -0.13: blink = luck.randf_range(1.6, 4.6)
	var shut := 1.0 if blink < 0.0 else 0.0
	eyes.set_shader_parameter("lid", maxf(lid, shut))
	eyes.set_shader_parameter("look", look.limit_length(0.42))
	eyes.set_shader_parameter("wide_", 1.0 - brow * 0.18)
	for n: String in swing: _hang(n, dt)
# A bone with a spring: it lags behind where its parent goes.
func _hang(n: String, dt: float) -> void:
	var w: Array = swing[n]                       # [turn, speed, last place, last speed]
	var k: int = index[n]
	var up := skel.global_transform * skel.get_bone_global_pose(skel.get_bone_parent(k))
	var here := up * (rest[k] - rest[skel.get_bone_parent(k)])
	if dt <= 0.0 or (w[2] as Vector3) == Vector3.ZERO or here.distance_to(w[2]) > 1.0:
		w[2] = here
		w[3] = Vector3.ZERO
		return
	var v := (here - (w[2] as Vector3)) / dt
	var acc := ((v - (w[3] as Vector3)) / dt).limit_length(60.0)
	w[2] = here
	w[3] = v
	var hangs := n.begins_with("tail") or n == "bag"
	var inv := up.basis.orthonormalized().inverse()
	var push := inv * (acc * -0.7 - v * (6.0 if n.begins_with("tail") else 1.2) + (Vector3.DOWN * (11.0 if n.begins_with("tail") else 0.0)))
	var arm := Vector3.DOWN if hangs else Vector3.UP
	var gain := 0.9 if n.begins_with("tail") else 0.30 if n == "bag" else 0.38
	var stiff := 85.0 if n.begins_with("tail") else 190.0
	var tq := arm.cross(push) * gain
	if n.begins_with("tail"): tq -= arm.cross(Vector3.DOWN * 11.0) * gain * 0.0
	w[1] = ((w[1] as Vector3) + (tq - (w[0] as Vector3) * stiff) * dt) * exp(-9.0 * dt)
	w[0] = ((w[0] as Vector3) + (w[1] as Vector3) * dt).limit_length(1.0 if n.begins_with("tail") else 0.22)
	if n.begins_with("tail"): w[0] = Vector3(clampf(w[0].x, -0.12, 1.1), 0.0, clampf(w[0].z, -0.35, 0.35))          # not into his legs
	var a := (w[0] as Vector3).length()
	skel.set_bone_pose_rotation(k, Quaternion((w[0] as Vector3) / a, a) if a > 0.0001 else Quaternion())
