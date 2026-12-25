extends Node3D
# Knox: skeleton, skin, hands on the wheel, ears and chain that swing after him. tools/mascot made him. He looks along +z.
const SHOW := preload("knox.gdshader")
const KINDS := {skin = {rough = 0.6}, cloth = {rough = 0.9, weave = 0.08}, gloss = {rough = 0.34}, metal = {rough = 0.25, metal = 1.0}, horn = {rough = 0.3, metal = 0.75}, hair = {rough = 0.7, hairy = 1.0}, quiff = {rough = 0.55, hairy = 0.5}, eyes = {rough = 0.1, eyes = true}}
const LOOSE := {ear_l = [150.0, 9.0, 0.30, 0.5], ear_r = [150.0, 9.0, 0.30, 0.5], charm = [70.0, 4.0, 0.55, 0.7], quiff = [260.0, 13.0, 0.22, 0.24], tail = [200.0, 9.0, 0.4, 0.5]}    # stiffness, damping, how much it feels, how far it goes
static var kept := {}                   # one body for all of him
var skel := Skeleton3D.new()
var index := {}
var rest: PackedVector3Array = []
var up: PackedInt32Array = []
var mats: Array[ShaderMaterial] = []
var eyes: ShaderMaterial
var top := BoneAttachment3D.new()       # where a hat goes
var seated := false
var clock := randf() * 9.0
var blink := 2.0
var lids := Vector2(0.10, 0.22)
var gaze := Vector2.ZERO
var turn := 0.0
var lean := 0.0
var glad := 0.0
var sad := 0.0
var wild := 0.0
var push := 0.0
var swing := {}
static func read(path: String) -> Dictionary:
	if kept.has(path): return kept[path]
	var f := FileAccess.open(path, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_line())
	var size := int(f.get_line())
	var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var out := {bones = head.bones, joints = [], meshes = []}
	for j: Array in head.joints: out.joints.append(Vector3(j[0], j[1], j[2]))
	for d: Dictionary in head.parts:
		var n := int(d.n)
		var lo := Vector3(d.lo[0], d.lo[1], d.lo[2])
		var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo
		var p := PackedVector3Array(); p.resize(n)
		var nn := PackedVector3Array(); nn.resize(n)
		var c := PackedColorArray(); c.resize(n)
		var bo := PackedInt32Array(); bo.resize(n * 4)
		var w := PackedFloat32Array(); w.resize(n * 4)
		var at := [int(d.p[0]), int(d.nn[0]), int(d.c[0]), int(d.b[0]), int(d.w[0]), int(d.f[0])]
		for i in n:
			p[i] = lo + span * Vector3(b.decode_u16(at[0] + i * 6), b.decode_u16(at[0] + i * 6 + 2), b.decode_u16(at[0] + i * 6 + 4)) / 65535.0
			nn[i] = Vector3(b.decode_s8(at[1] + i * 3), b.decode_s8(at[1] + i * 3 + 1), b.decode_s8(at[1] + i * 3 + 2)).normalized()
			c[i] = Color8(b[at[2] + i * 4], b[at[2] + i * 4 + 1], b[at[2] + i * 4 + 2], b[at[2] + i * 4 + 3])
			for j in 4:
				bo[i * 4 + j] = b[at[3] + i * 4 + j]
				w[i * 4 + j] = b.decode_u16(at[4] + (i * 4 + j) * 2) / 65535.0
		var idx := PackedInt32Array(); idx.resize(int(d.f[1]))
		for i in idx.size(): idx[i] = b.decode_u16(at[5] + i * 2)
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
		out.meshes.append([d.kind, m])
	kept[path] = out
	return out
func build(fine: bool, hat: bool) -> void:
	add_child(skel)
	var from: String = (get_script() as Script).resource_path.get_base_dir()
	var d := read(from + ("/knox_near.txt" if fine else "/knox_far.txt"))
	var bind := Skin.new()
	for k: int in d.bones.size():
		rest.append(d.joints[k])
		up.append(int(d.bones[k][1]))
		skel.add_bone(d.bones[k][0])
		index[d.bones[k][0]] = k
		if up[k] >= 0: skel.set_bone_parent(k, up[k])
		var t := Transform3D(Basis(), rest[k] - (rest[up[k]] if up[k] >= 0 else Vector3.ZERO))
		skel.set_bone_rest(k, t)
		skel.set_bone_pose_position(k, t.origin)
		bind.add_bind(k, Transform3D(Basis(), -rest[k]))
	for q: Array in d.meshes:
		if hat and q[0] == "quiff": continue
		var m := ShaderMaterial.new()
		m.shader = SHOW
		for s: String in KINDS[q[0]]: m.set_shader_parameter(s, KINDS[q[0]][s])
		var o := MeshInstance3D.new()
		o.mesh = q[1]
		o.material_override = m
		o.skin = bind
		o.extra_cull_margin = 0.5
		skel.add_child(o)
		o.skeleton = NodePath("..")
		mats.append(m)
		if q[0] == "eyes": eyes = m
	skel.add_child(top)
	top.bone_name = "Head"
	for n: String in LOOSE: swing[n] = [Vector3.ZERO, Vector3.ZERO, Vector3.INF, Vector3.ZERO]
func pose(n: String, x: float, y := 0.0, z := 0.0) -> void: skel.set_bone_pose_rotation(index[n], Quaternion(Vector3.BACK, z) * Quaternion(Vector3.UP, y) * Quaternion(Vector3.RIGHT, x))
func fist(s: String, a: float, thumb: float) -> void:
	var g := 1.0 if s == "l" else -1.0
	for b: Array in [["fing_", 1.4], ["tips_", 1.55], ["index_", 1.4], ["index2_", 1.55]]: pose(b[0] + s, 0.0, 0.0, -g * a * b[1])
	pose("thumb_" + s, 0.0, g * thumb * 0.75, -g * thumb * 0.5)
# Both bones of an arm so that the palm comes to a place; the elbow points to pole. The hand then lies as hold says.
func reach(s: String, to: Vector3, pole: Vector3, hold: Basis) -> void:
	var g := 1.0 if s == "l" else -1.0
	var a: int = index["upperarm_" + s]
	var b: int = index["lowerarm_" + s]
	var h: int = index["hand_" + s]
	var par := skel.get_bone_global_pose(up[a])
	var from := par * (rest[a] - rest[up[a]])
	to -= hold * Vector3(g * 0.075, -0.045, 0.0)                              # the palm, not the wrist, lies on it
	var l1 := rest[a].distance_to(rest[b])
	var l2 := rest[b].distance_to(rest[h])
	var way := to - from
	var far := way.length()
	var grow := clampf(far / (l1 + l2) * 1.02, 1.0, 1.25)                    # he may stretch a little: he is a cartoon
	l1 *= grow
	l2 *= grow
	far = clampf(far, 0.05, l1 + l2 - 0.001)
	way = way.normalized()
	var side := (pole - way * pole.dot(way)).normalized()
	var ca := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0)
	var elbow := from + (way * ca + side * sqrt(1.0 - ca * ca)) * l1
	var end := from + way * far
	var q1 := _aim((elbow - from).normalized() * g, side)
	var q2 := _aim((end - elbow).normalized() * g, side)
	skel.set_bone_pose_rotation(a, (par.basis.inverse() * q1).get_rotation_quaternion())
	skel.set_bone_pose_position(b, (rest[b] - rest[a]) * grow)
	skel.set_bone_pose_rotation(b, (q1.inverse() * q2).get_rotation_quaternion())
	skel.set_bone_pose_position(h, (rest[h] - rest[b]) * grow)
	skel.set_bone_pose_rotation(h, (q2.inverse() * hold).get_rotation_quaternion())
# How a hand lies: where the fingers point, where the thumb points.
static func lie(g: float, fingers: Vector3, thumb: Vector3) -> Basis:
	var x := fingers.normalized() * g
	var z := (thumb - x * thumb.dot(x)).normalized()
	return Basis(x, z.cross(x), z)
static func _aim(x: Vector3, back: Vector3) -> Basis:                        # x along the arm; the back of the elbow looks to pole
	var z := -(back - x * back.dot(x)).normalized()
	return Basis(x, z.cross(x), z)
# c: a racer or nothing. joy: 1 won, -1 sorry.
func ride(c: Variant, dt: float, joy: float) -> void:
	clock += dt
	var ease_ := func (r: float) -> float: return 1.0 - exp(-r * dt)
	var steer: float = c.steer if c else 0.0
	var slide: float = c.drift if c else 0
	turn = lerpf(turn, steer, ease_.call(12.0))
	lean = lerpf(lean, steer * 0.5 + slide * 0.8, ease_.call(8.0))
	glad = lerpf(glad, 1.0 if joy > 0.0 else 0.0, ease_.call(7.0))
	sad = lerpf(sad, 1.0 if joy < 0.0 else 0.0, ease_.call(5.0))
	wild = lerpf(wild, 1.0 if c and (c.spin > 0.0 or c.trick) else 0.0, ease_.call(14.0))
	push = lerpf(push, 1.0 if c and c.boost > 0.0 else 0.0, ease_.call(9.0))
	if seated: _sit(c)
	else: _stand()
	_face(dt, c)
	for n: String in LOOSE: _hang(n, dt)
func _sit(c: Variant) -> void:
	var hop := absf(sin(clock * 7.0)) * glad
	skel.set_bone_pose_position(0, Vector3(0, 0.13 + hop * 0.10, -0.07))
	pose("pelvis", -0.06, 0.0, lean * 0.05)
	pose("spine_01", 0.05 + 0.02 * sin(clock * 2.3) - push * 0.10, -lean * 0.06, lean * 0.08)
	pose("spine_02", 0.06 - push * 0.10 + sad * 0.12, -lean * 0.08, lean * 0.09)
	pose("spine_03", 0.04 - push * 0.08 + sad * 0.10, -lean * 0.08, lean * 0.08)
	pose("neck_01", -0.06 + push * 0.10 + sad * 0.18, -turn * 0.16 - slide_() * 0.10, -lean * 0.10)
	pose("Head", -0.05 + push * 0.10 + sad * 0.16 - glad * 0.16, -turn * 0.24 - slide_() * 0.16 + sad * 0.22 * sin(clock * 3.2) + wild * 0.5 * sin(clock * 19.0), -lean * 0.12 + glad * 0.12 * sin(clock * 7.0))
	for s: String in ["l", "r"]:
		var g := 1.0 if s == "l" else -1.0
		pose("clavicle_" + s, 0.0, -g * 0.18 * (1.0 - glad), g * (0.10 * glad + 0.05))
		pose("thigh_" + s, -1.50, g * 0.12, 0.0)
		pose("calf_" + s, 0.55)
		pose("foot_" + s, 0.55)
		var wheel := Vector3(g * 0.185 * cos(turn * 0.9), 0.36 + g * turn * 0.13, 0.41)
		var high := Vector3(g * 0.40, 1.00 + 0.10 * sin(clock * 11.0 + g), 0.12)
		var loose := Vector3(g * 0.44, 0.78 + 0.10 * sin(clock * 30.0 + g * 1.6), 0.16)
		var up_ := maxf(glad, wild)
		var to := wheel.lerp(high if glad > wild else loose, up_)
		var hold := Basis(Vector3.BACK, turn * 0.7) * lie(g, Vector3(-g * 0.45, 0.15, 0.88), Vector3(-g * 0.25, 0.95, -0.2))
		hold = hold.slerp(lie(g, Vector3(0, 1, 0.1), Vector3(-g, 0, 0.1)), up_).orthonormalized()
		reach(s, to, Vector3(g * 0.9, -0.55, -0.35).lerp(Vector3(g, 0.0, -0.4), up_), hold)
		fist(s, lerpf(0.86, 1.0 if glad > wild else 0.15, up_), lerpf(0.8, 1.0 if glad > wild else 0.0, up_))
func slide_() -> float: return clampf(lean, -1.0, 1.0)
# On his feet: weight on one leg, a thumb out, breathing. Nothing hangs still.
func _stand() -> void:
	var b := sin(clock * 1.9)
	skel.set_bone_pose_position(0, Vector3(-0.022, rest[0].y - 0.012 - 0.004 * b + absf(sin(clock * 7.0)) * glad * 0.10, 0.0))
	pose("pelvis", 0.0, -0.16, 0.055)
	pose("spine_01", -0.02 + 0.010 * b, 0.04, -0.045)
	pose("spine_02", -0.03 + 0.012 * b, 0.05, -0.045)
	pose("spine_03", 0.0, 0.03, -0.02)
	pose("neck_01", 0.02, 0.04, 0.04)
	pose("Head", 0.02 - 0.012 * b, 0.10 + 0.05 * sin(clock * 0.8), 0.075 + 0.02 * sin(clock * 0.6))
	for q: Array in [["l", 1.0, 0.0, 0.10, 0.30, 0.0], ["r", -1.0, 0.0, -0.115, -0.18, 0.0]]:
		pose("thigh_" + q[0], q[2] - (0.10 if q[1] > 0.0 else 0.0), q[4] * 0.6 + 0.16, q[3] - 0.055)
		pose("calf_" + q[0], 0.16 if q[1] > 0.0 else 0.0)
		pose("foot_" + q[0], -0.06 if q[1] > 0.0 else 0.0, q[4] * 0.4, -q[3])
		pose("clavicle_" + q[0], 0.0, 0.0, 0.04 * q[1] + 0.012 * b * q[1])
	var out := Vector3(0.285, 0.80 + 0.010 * b, 0.31).lerp(Vector3(0.42, 1.36, 0.10), glad)
	reach("l", out, Vector3(0.75, -0.8, -0.3), lie(1.0, Vector3(-0.62, 0.05, 0.78), Vector3(0.05, 1.0, -0.05)).slerp(lie(1.0, Vector3.UP, Vector3.LEFT), glad))
	fist("l", 1.0, lerpf(-1.05, 1.0, glad))
	reach("r", Vector3(-0.232, 0.585 + 0.005 * b, 0.045).lerp(Vector3(-0.42, 1.36, 0.10), glad), Vector3(-1.0, 0.15, -0.55), lie(-1.0, Vector3(0.45, -0.60, 0.66), Vector3(0.35, 0.75, 0.5)).slerp(lie(-1.0, Vector3.UP, Vector3.RIGHT), glad))
	fist("r", 1.0, 1.0)
func _face(dt: float, c: Variant) -> void:
	blink -= dt
	if blink < -0.12: blink = randf_range(1.8, 4.6)
	var shut := 1.0 if blink < 0.0 else 0.0
	lids = lids.lerp(Vector2(0.10, 0.22).lerp(Vector2(0.02, 0.04), maxf(push, wild)).lerp(Vector2(0.36, 0.36), sad), 1.0 - exp(-12.0 * dt))
	gaze = gaze.lerp(Vector2(-turn * 0.20, 0.0) if c else Vector2(0.10 * sin(clock * 0.55), 0.03 * sin(clock * 0.9)), 1.0 - exp(-10.0 * dt))
	eyes.set_shader_parameter("lid", lids.lerp(Vector2.ONE, shut))
	eyes.set_shader_parameter("look", gaze)
	for s: String in ["l", "r"]:
		var g := 1.0 if s == "l" else -1.0
		skel.set_bone_pose_position(index["brow_" + s], rest[index["brow_" + s]] - rest[index["Head"]] + Vector3(0, 0.022 * wild + 0.010 * glad - 0.012 * sad - 0.012 * push, 0))
		pose("brow_" + s, 0.0, 0.0, g * (0.28 * sad - 0.16 * push))
# What hangs on him comes after: a spring for each.
func _hang(n: String, dt: float) -> void:
	var w: Array = swing[n]                       # turn, speed, last place, last speed
	var k: int = index[n]
	var l: Array = LOOSE[n]
	var t := (skel.global_transform if is_inside_tree() else Transform3D()) * skel.get_bone_global_pose(up[k])
	var here := t * (rest[k] - rest[up[k]])
	if dt <= 0.0 or not (w[2] as Vector3).is_finite() or here.distance_to(w[2]) > 3.0:
		w[2] = here
		w[3] = Vector3.ZERO
		return
	var v := (here - (w[2] as Vector3)) / dt
	var a := ((v - (w[3] as Vector3)) / dt).limit_length(45.0)
	w[2] = here
	w[3] = v
	var arm := {ear_l = Vector3.RIGHT, ear_r = Vector3.LEFT, charm = Vector3.DOWN, quiff = Vector3.UP, tail = Vector3.UP}[n] as Vector3
	var f := t.basis.orthonormalized().inverse() * (a * -1.0 - v.limit_length(12.0) * (0.5 if n.begins_with("ear") else 0.2))
	var step := minf(dt, 0.034)
	w[1] = ((w[1] as Vector3) + (arm.cross(f) * float(l[2]) * 3.0 - (w[0] as Vector3) * float(l[0])) * step) * exp(-float(l[1]) * step)
	w[0] = ((w[0] as Vector3) + (w[1] as Vector3) * step).limit_length(l[3])
	if n == "charm": w[0].x = minf(w[0].x, 0.03)                                # never into his chest
	var turn_: Vector3 = w[0] + (Vector3(0, 0, (-0.5 if n == "ear_l" else 0.5) * sad) if n.begins_with("ear") else Vector3.ZERO)
	var q := turn_.length()
	skel.set_bone_pose_rotation(k, Quaternion(turn_ / q, q) if q > 0.0001 else Quaternion())
