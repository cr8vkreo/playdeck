extends Node3D
# Knox himself: skeleton, skin and every movement he has. Nothing here comes from a library of somebody else's movements: each pose says where the
# hips, the hands and the feet are, the arms and legs follow from that, and what he holds or stands on stays exactly where it is in the room.
const SHOW := preload("res://shaders/knox.gdshader")
const KINDS := {skin = [0.6, 0, 0, 0], scale = [0.42, 0, 0, 0], cloth = [0.9, 0, 0, 4], gloss = [0.34, 0, 0, 0], metal = [0.25, 1, 0, 0], horn = [0.3, 0.75, 0, 0], hair = [0.7, 0, 1, 0], quiff = [0.55, 0, 0.5, 0], rubber = [0.86, 0, 0, 0], tint = [0.42, 0, 0, 1], paint = [0.24, 0, 0, 1], glow = [0.8, 0, 0, 2], eyes = [0.1, 0, 0, 3]}
const LOOSE := {ear_l = [150.0, 9.0, 0.30, 0.5], ear_r = [150.0, 9.0, 0.30, 0.5], charm = [70.0, 4.0, 0.55, 0.7], quiff = [260.0, 13.0, 0.22, 0.24], tail = [200.0, 9.0, 0.4, 0.5], tail2 = [120.0, 7.0, 0.35, 0.45], tail3 = [80.0, 5.0, 0.35, 0.5]}    # stiffness, damping, how much it feels, how far it goes
const ARM := {ear_l = Vector3.RIGHT, ear_r = Vector3.LEFT, charm = Vector3.DOWN, quiff = Vector3.UP, tail = Vector3.UP, tail2 = Vector3.BACK, tail3 = Vector3.BACK}
static var kept := {}
enum {HIP, TILT, BEND, HEAD, LH, LF, LT, LP, RH, RF, RT, RP, LA, LQ, LK, RA, RQ, RK, GRIP, FACE, MANY}
const HEELS := 0.105                  # from the sole to the ankle
const AXLE := Vector3(0, 0.50, 0.25)                     # what he turns about when he makes a ball of himself
var skel := Skeleton3D.new()
var turner := Node3D.new()
var index := {}
var rest: PackedVector3Array = []
var up: PackedInt32Array = []
var skin: ShaderMaterial
var clock := 0.0
var blink := 2.0
var lids := Vector2(0.10, 0.22)
var gaze := Vector2.ZERO
var look := Vector2.ZERO               # where his head turns by itself: side, up
var swing := {}
var now := PackedVector3Array()        # the pose he is in
var was := PackedVector3Array()        # the one he leaves
var mix := 1.0
var mix_long := 0.1
var act := ""
var act_t := 0.0
var stride := 0.0
var spin := Vector3.ZERO               # about his middle, all of him
var squash := 0.0
var hold: Array = [{}, {}]             # left hand, right hand: {p, f, t} in the room, or nothing
var hold_w := [0.0, 0.0]
var hold_was: Array = [{}, {}]
var plant: Array = [{}, {}]            # left foot, right foot: {p, q (which way the sole looks), z (which way the toes point)}
var plant_w := [0.0, 0.0]
var plant_was: Array = [{}, {}]
var lift := [0.0, 0.0]                 # what the ground does under each foot, against where he stands
var sink := 0.0
var leg_far := [0.0, 0.0]
var arm_far := [0.0, 0.0]
var give := Vector3.ZERO               # where his body goes so that what he holds stays in reach
var need := Vector3.ZERO
var wall := Vector3.ZERO               # what he is up against: a point of it and which way out. No hand goes behind it
var wall_n := Vector3.ZERO
var solid: Array = []                  # what stands about him: a free hand stays out of it
static func read(path: String) -> Dictionary:
	if kept.has(path): return kept[path]
	var f := FileAccess.open(path, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_line())
	var size := int(f.get_line())
	var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var out := {bones = head.bones, joints = [], info = head.info}
	for j: Array in head.joints: out.joints.append(Vector3(j[0], j[1], j[2]))
	var all := 0
	for d: Dictionary in head.parts: all += int(d.n)
	var bony: bool = head.bones.size() > 1
	var p := PackedVector3Array(); p.resize(all)
	var nn := PackedVector3Array(); nn.resize(all)
	var c := PackedColorArray(); c.resize(all)
	var u := PackedVector2Array(); u.resize(all)
	var u2 := PackedVector2Array(); u2.resize(all)
	var bo := PackedInt32Array(); bo.resize(all * 4 if bony else 0)
	var w := PackedFloat32Array(); w.resize(all * 4 if bony else 0)
	var idx := PackedInt32Array()
	var k := 0
	for d: Dictionary in head.parts:
		var lo := Vector3(d.lo[0], d.lo[1], d.lo[2])
		var span := (Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo) / 65535.0
		var at := [int(d.p[0]), int(d.nn[0]), int(d.c[0]), int(d.b[0]), int(d.w[0]), int(d.f[0])]
		var q: Array = KINDS[d.kind]
		var q1 := Vector2(q[0], q[1])
		var q2 := Vector2(q[2], q[3])
		for i in int(d.f[1]): idx.append(k + b.decode_u16(at[5] + i * 2))
		for i in int(d.n):
			p[k] = lo + span * Vector3(b.decode_u16(at[0] + i * 6), b.decode_u16(at[0] + i * 6 + 2), b.decode_u16(at[0] + i * 6 + 4))
			nn[k] = Vector3(b.decode_s8(at[1] + i * 3), b.decode_s8(at[1] + i * 3 + 1), b.decode_s8(at[1] + i * 3 + 2)).normalized()
			c[k] = Color8(b[at[2] + i * 4], b[at[2] + i * 4 + 1], b[at[2] + i * 4 + 2], b[at[2] + i * 4 + 3])
			u[k] = q1
			u2[k] = q2
			if bony:
				for j in 4:
					bo[k * 4 + j] = b[at[3] + i * 4 + j]
					w[k * 4 + j] = b.decode_u16(at[4] + (i * 4 + j) * 2) / 65535.0
			k += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_TEX_UV2] = u2
	if bony:
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = w
	arr[Mesh.ARRAY_INDEX] = idx
	out.mesh = ArrayMesh.new()
	out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	kept[path] = out
	return out
static func coat(tone: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHOW
	m.set_shader_parameter("tone", tone)
	return m
func build() -> void:
	add_child(turner)
	turner.add_child(skel)
	var d := read("res://people/knox.txt")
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
	skin = coat(Color.WHITE)
	for q: Array in [["iris_a", Color(d.info.iris[0])], ["iris_b", Color(d.info.iris[1])], ["cover", Color(d.info.lid)], ["lash", Color(d.info.lash)]]: skin.set_shader_parameter(q[0], q[1])
	var o := MeshInstance3D.new()
	o.mesh = d.mesh
	o.material_override = skin
	o.skin = bind
	o.extra_cull_margin = 0.6
	o.layers = 2
	skel.add_child(o)
	o.skeleton = NodePath("..")
	for n: String in LOOSE: if index.has(n): swing[n] = [Vector3.ZERO, Vector3.ZERO, Vector3.INF, Vector3.ZERO]
	now = blank()
	was = blank()
func pose(n: String, x: float, y := 0.0, z := 0.0) -> void: skel.set_bone_pose_rotation(index[n], Quaternion(Vector3.BACK, z) * Quaternion(Vector3.UP, y) * Quaternion(Vector3.RIGHT, x))
func fist(s: String, a: float, thumb: float) -> void:
	var g := 1.0 if s == "l" else -1.0
	for b: Array in [["fing_", 1.4], ["tips_", 1.55], ["index_", 1.4], ["index2_", 1.55]]: pose(b[0] + s, 0.0, 0.0, -g * a * b[1])
	pose("thumb_" + s, 0.0, g * thumb * 0.75, -g * thumb * 0.5)
# Both bones of an arm so that the palm comes to a place; the elbow points to pole. The hand then lies as hold says.
func arm(s: String, to: Vector3, pole: Vector3, lies: Basis, holds := false) -> void:
	var g := 1.0 if s == "l" else -1.0
	var a: int = index["upperarm_" + s]
	var b: int = index["lowerarm_" + s]
	var h: int = index["hand_" + s]
	var par := skel.get_bone_global_pose(up[a])
	var from := par * (rest[a] - rest[up[a]])
	to -= lies * Vector3(g * 0.075, -0.045, 0.0)                              # the palm, not the wrist, lies on it
	var l1 := rest[a].distance_to(rest[b])
	var l2 := rest[b].distance_to(rest[h])
	var way := to - from
	var far := way.length()
	arm_far[0 if s == "l" else 1] = far / (l1 + l2)
	if holds: need += way / maxf(0.01, far) * maxf(0.0, far - (l1 + l2) * 1.10)
	var grow := clampf(far / (l1 + l2) * 1.02, 1.0, 1.30)                    # he may stretch a little: he is a cartoon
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
	skel.set_bone_pose_rotation(h, (q2.inverse() * lies).get_rotation_quaternion())
# How a hand lies: where the fingers point, where the thumb points.
static func lie(g: float, fingers: Vector3, thumb: Vector3) -> Basis:
	var x := fingers.normalized() * g
	var z := (thumb - x * thumb.dot(x)).normalized()
	return Basis(x, z.cross(x), z)
static func _aim(x: Vector3, back: Vector3) -> Basis:                        # x along the arm; the back of the elbow looks to pole
	var z := -(back - x * back.dot(x)).normalized()
	return Basis(x, z.cross(x), z)
# Hip, knee and ankle, so that the ankle comes to a place and the knee points to pole; the foot then lies as sole says.
func leg(s: String, to: Vector3, pole: Vector3, sole: Basis, holds := false) -> void:
	var a: int = index["thigh_" + s]
	var b: int = index["calf_" + s]
	var h: int = index["foot_" + s]
	var par := skel.get_bone_global_pose(up[a])
	var from := par * (rest[a] - rest[up[a]])
	var l1 := rest[a].distance_to(rest[b])
	var l2 := rest[b].distance_to(rest[h])
	var way := to - from
	var far := way.length()
	leg_far[0 if s == "l" else 1] = far / (l1 + l2)
	if holds: need += way / maxf(0.01, far) * maxf(0.0, far - (l1 + l2) * 1.08)
	var grow := clampf(far / (l1 + l2) * 1.01, 1.0, 1.22)
	l1 *= grow
	l2 *= grow
	far = clampf(far, 0.09, l1 + l2 - 0.001)
	way = way.normalized()
	var side := pole - way * pole.dot(way)
	if side.length() < 0.02: side = Vector3.UP - way * way.y
	side = side.normalized()
	var ca := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0)
	var knee := from + (way * ca + side * sqrt(1.0 - ca * ca)) * l1
	var end := from + way * far
	var q1 := _down((knee - from).normalized(), side)
	var q2 := _down((end - knee).normalized(), side)
	skel.set_bone_pose_rotation(a, (par.basis.inverse() * q1).get_rotation_quaternion())
	skel.set_bone_pose_position(b, (rest[b] - rest[a]) * grow)
	skel.set_bone_pose_rotation(b, (q1.inverse() * q2).get_rotation_quaternion())
	skel.set_bone_pose_position(h, (rest[h] - rest[b]) * grow)
	skel.set_bone_pose_rotation(h, (q2.inverse() * sole).get_rotation_quaternion())
static func _down(d: Vector3, front: Vector3) -> Basis:                    # a leg along d, its knee looking to front
	var y := -d
	var z := (front - y * front.dot(y)).normalized()
	return Basis(y.cross(z), y, z)
# ---- poses. Everything as if he stood upright and looked along +z; what his chest does, his hands go along with.
static func blank() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(MANY)
	for g: float in [1.0, -1.0]:
		hand_(p, g, Vector3(0.30, 0.52, 0.06), Vector3(0.12, -1.0, 0.22), Vector3(-0.25, 0.1, 1.0), Vector3(0.7, 0.0, -1.0))
		foot_(p, g, Vector3(0.14, 0.0, 0.0), Vector3(0.0, 0.18, 0.0), Vector3(0.22, 0.0, 1.0))
	p[GRIP] = Vector3(0.55, 0.55, 0.6)
	p[FACE] = Vector3(0.16, 0.0, 0.0)
	return p
static func hand_(p: PackedVector3Array, g: float, at: Vector3, fingers: Vector3, thumb: Vector3, pole := Vector3(0.6, -0.4, -0.9)) -> PackedVector3Array:
	var m := Vector3(g, 1, 1)
	var i := LH if g > 0.0 else RH
	p[i] = at * m
	p[i + 1] = fingers * m
	p[i + 2] = thumb * m
	p[i + 3] = pole * m
	return p
# at: where the sole is under the ankle. turn: heel up, toes out, on its edge.
static func foot_(p: PackedVector3Array, g: float, at: Vector3, turn: Vector3, knee := Vector3(0.18, 0.1, 1.0)) -> PackedVector3Array:
	var i := LA if g > 0.0 else RA
	p[i] = Vector3(at.x * g, at.y, at.z)
	p[i + 1] = Vector3(turn.x, turn.y * g, turn.z * g)
	p[i + 2] = Vector3(knee.x * g, knee.y, knee.z)
	return p
static func between(a: PackedVector3Array, b: PackedVector3Array, u: float) -> PackedVector3Array:
	if u >= 1.0: return b
	if u <= 0.0: return a
	var o := PackedVector3Array()
	o.resize(MANY)
	for i in MANY: o[i] = a[i].lerp(b[i], u)
	return o
static func ease_(u: float) -> float: return u * u * (3.0 - 2.0 * u)
# keys: [when, pose, when, pose ...]
static func along(keys: Array, t: float) -> PackedVector3Array:
	if t <= float(keys[0]): return keys[1]
	for i in range(2, keys.size(), 2): if t < float(keys[i]): return between(keys[i - 1], keys[i + 1], ease_((t - float(keys[i - 2])) / (float(keys[i]) - float(keys[i - 2]))))
	return keys[-1]
func idle(t: float, beat: float) -> PackedVector3Array:
	var b := sin(clock * 1.9)
	var p := blank()
	var side := 1.0 if fmod(t, 14.0) < 7.0 else -1.0                      # the weight goes from one leg to the other
	var go := smoothstep(0.0, 0.7, fmod(t, 7.0)) if t > 7.0 else 1.0
	var g := side * lerpf(-1.0, 1.0, go)
	var bop := smoothstep(4.0, 5.0, t)                                    # after a while he hears the music
	var nod := pow(absf(sin(beat * PI)), 0.7) * bop
	p[HIP] = Vector3(-0.028 * g, -0.014 - 0.004 * b - 0.022 * nod, 0.0)
	p[TILT] = Vector3(0.0, -0.14 * g, 0.05 * g)
	p[BEND] = Vector3(-0.05 + 0.030 * b + 0.05 * nod, 0.12 * g, -0.11 * g)
	p[HEAD] = Vector3(0.02 - 0.012 * b + 0.16 * nod, 0.10 * g + 0.14 * sin(clock * 0.47) * (1.0 - bop), 0.09 * g)
	foot_(p, 1.0, Vector3(0.17 if g > 0.0 else 0.125, 0.0, 0.05 * g), Vector3(0.0, 0.34, 0.0))
	foot_(p, -1.0, Vector3(0.17 if g < 0.0 else 0.125, 0.0, -0.05 * g), Vector3(0.0, 0.34, 0.0))
	if bop > 0.0:
		var i := LA if g > 0.0 else RA
		p[i + 1].x -= 0.32 * maxf(0.0, sin(beat * TAU)) * bop                # the free foot taps along
	hand_(p, 1.0, Vector3(0.315, 0.545 + 0.006 * b, 0.10), Vector3(0.05, -0.95, 0.45), Vector3(-0.5, 0.25, 1.0), Vector3(0.8, 0.1, -0.8))
	hand_(p, -1.0, Vector3(0.232, 0.585 + 0.005 * b, 0.045), Vector3(-0.45, -0.60, 0.66), Vector3(-0.35, 0.75, 0.5), Vector3(1.0, 0.15, -0.55))
	if bop > 0.0:
		var s := 0.5 + 0.5 * sin(beat * PI)
		var q := p.duplicate()
		hand_(q, 1.0, Vector3(0.30, 0.74 + 0.07 * s, 0.26), Vector3(-0.35, 0.45, 0.85), Vector3(-0.6, 0.7, -0.2), Vector3(0.8, -0.7, -0.3))
		p = between(p, q, bop)
	p[GRIP] = Vector3(0.62, 1.0, 0.7)
	return p
static func step_len(fast: float) -> Array: return [lerpf(0.60, 0.34, clampf(fast / 5.0, 0.0, 1.0)), lerpf(0.115, 0.30, clampf(fast / 5.0, 0.0, 1.0))]      # how much of a round a foot is on the ground, how far it reaches out
func run(fast: float, wild: float) -> PackedVector3Array:
	var k := clampf(fast / 5.0, 0.0, 1.15)
	var q := step_len(fast)
	var d: float = q[0]
	var reach_: float = q[1]
	var p := blank()
	var c := cos(TAU * stride)
	p[HIP] = Vector3(0.012 * sin(TAU * stride), -lerpf(0.022, 0.050, k) - lerpf(0.010, 0.034, k) * cos(4.0 * PI * (stride - d * 0.5)), 0.03 * k)
	p[TILT] = Vector3(0.04 + 0.17 * k + 0.22 * wild, -0.26 * k * c, 0.05 * k * sin(TAU * stride))
	p[BEND] = Vector3(0.02 + 0.10 * k + 0.22 * wild, 0.50 * k * c, -0.05 * k * sin(TAU * stride))
	p[HEAD] = Vector3(-0.05 - 0.22 * k + 0.55 * wild, -0.22 * k * c, 0.03 * k * sin(TAU * stride))
	for g: float in [1.0, -1.0]:
		var ph := fposmod(stride + (0.0 if g > 0.0 else 0.5), 1.0)
		var z := 0.0
		var y := 0.0
		var heel := 0.0
		if ph < d:                                                       # on the ground: goes back exactly as fast as he goes on
			var u := ph / d
			z = reach_ * (1.0 - 2.0 * u)
			heel = -0.30 * smoothstep(0.22, 0.0, u) + (0.35 + 0.35 * k) * smoothstep(0.62, 1.0, u)
		else:
			var u := (ph - d) / (1.0 - d)
			z = lerpf(-reach_, reach_, ease_(u)) - 0.10 * k * sin(PI * minf(1.0, u * 1.6)) * (1.0 - u)
			y = lerpf(0.075, 0.25, k) * sin(PI * pow(u, 0.75))
			heel = lerpf(0.35 + 0.65 * k, -0.30, smoothstep(0.15, 0.85, u))
		foot_(p, g, Vector3(lerpf(0.115, 0.085, k), y, z), Vector3(heel, 0.10, 0.0), Vector3(0.10, 0.1, 1.0))
		var u2 := 0.5 - 0.5 * c * g                                         # the arm goes against the leg
		var back := Vector3(0.335, lerpf(0.53, 0.66, k), lerpf(-0.06, -0.24, k))
		var front := Vector3(lerpf(0.29, 0.20, k), lerpf(0.55, 0.82, k), lerpf(0.13, 0.29, k))
		var f := lerpf(0.30, 1.0, k)
		hand_(p, g, back.lerp(front, u2) + Vector3(0.05 * k * sin(PI * u2), -0.09 * k * sin(PI * u2), 0), Vector3(0.10, -1.0, 0.25).lerp(Vector3(-0.35 * f, lerpf(-0.9, 0.75, f), 0.75), u2 * f + 0.2 * f), Vector3(-0.45, 0.55, 0.8).lerp(Vector3(-0.5, 0.75, -0.2), u2 * f), Vector3(0.75, -0.25, -1.0))
		if wild > 0.0: hand_(p, g, (p[LH if g > 0.0 else RH] * Vector3(g, 1, 1)).lerp(Vector3(0.36, 0.72, -0.30), wild), Vector3(0.25, -0.3, -1.0), Vector3(-0.6, -0.5, 0.0), Vector3(0.8, 0.5, -0.2))
	p[GRIP] = Vector3(0.6 + 0.4 * k, 0.6 + 0.4 * k, 0.9)
	p[FACE] = Vector3(0.12, -0.35 * wild, 0.0)
	return p
func skid() -> PackedVector3Array:
	var p := blank()
	p[HIP] = Vector3(0, -0.11, -0.03)
	p[TILT] = Vector3(-0.32, 0.30, 0.0)
	p[BEND] = Vector3(0.10, 0.25, 0.0)
	p[HEAD] = Vector3(0.15, -0.35, 0.0)
	foot_(p, 1.0, Vector3(0.12, 0.0, 0.27), Vector3(-0.28, 0.15, 0.0))
	foot_(p, -1.0, Vector3(0.18, 0.0, -0.08), Vector3(0.15, 0.55, 0.0))
	hand_(p, 1.0, Vector3(0.50, 0.90, 0.16), Vector3(0.9, 0.3, 0.3), Vector3(-0.2, 0.3, 1.0))
	hand_(p, -1.0, Vector3(0.44, 0.82, -0.08), Vector3(0.9, 0.2, -0.2), Vector3(-0.1, 0.2, 1.0))
	p[GRIP] = Vector3(0.05, 0.05, 0.0)
	p[FACE] = Vector3(0.0, 0.25, 0.6)
	return p
# up: how fast he rises (1 just off, 0 at the top, -1 falling). kind 1 a jump, 2 the second, 3 the third, 4 the long one, 5 off a wall
func jump(kind: int, up_: float) -> PackedVector3Array:
	var a := blank()
	var b := blank()
	var c := blank()
	match kind:
		4:
			a[HIP] = Vector3(0, -0.02, 0)
			a[TILT] = Vector3(0.95, 0, 0)
			a[BEND] = Vector3(-0.10, 0, 0)
			a[HEAD] = Vector3(-0.70, 0, 0)
			for g: float in [1.0, -1.0]:
				hand_(a, g, Vector3(0.40, 0.62, -0.14), Vector3(0.35, -0.8, -0.5), Vector3(-0.6, -0.3, 0.5), Vector3(0.8, 0.3, -0.6))
				foot_(a, g, Vector3(0.10, 0.30 + 0.05 * g, -0.40), Vector3(1.25, 0.05, 0), Vector3(0.1, -0.8, 0.6))
			b = a.duplicate()
			c[TILT] = Vector3(-0.15, 0, 0)
			c[BEND] = Vector3(0.45, 0, 0)
			c[HEAD] = Vector3(-0.1, 0, 0)
			for g: float in [1.0, -1.0]:
				hand_(c, g, Vector3(0.34, 0.93, 0.27), Vector3(0.3, 0.2, 1.0), Vector3(-1.0, 0.4, 0.2))
				foot_(c, g, Vector3(0.13, 0.12, 0.30), Vector3(-0.45, 0.1, 0))
		2, 3:
			a[TILT] = Vector3(-0.10, 0, 0)
			a[BEND] = Vector3(-0.22, 0, 0)
			a[HEAD] = Vector3(-0.30, 0, 0)
			for g: float in [1.0, -1.0]:
				hand_(a, g, Vector3(0.45, 1.00, 0.24), Vector3(0.65, 0.75, 0.3), Vector3(-0.7, 0.5, 0.2), Vector3(0.6, -1.0, -0.4))
				foot_(a, g, Vector3(0.10, -0.02, -0.08), Vector3(0.75, 0.1, 0))
			b[BEND] = Vector3(0.30, 0, 0)
			for g: float in [1.0, -1.0]:
				hand_(b, g, Vector3(0.53, 0.90, 0.08), Vector3(1.0, 0.15, 0.1), Vector3(0.0, 0.2, 1.0))
				foot_(b, g, Vector3(0.18, 0.20, 0.06 + 0.10 * g), Vector3(0.30, 0.3, 0), Vector3(0.6, 0.1, 1.0))
			c = fall_()
		5:
			a[TILT] = Vector3(0.10, 0.3, 0)
			a[BEND] = Vector3(-0.05, 0.4, 0)
			a[HEAD] = Vector3(-0.15, -0.5, 0)
			hand_(a, 1.0, Vector3(0.33, 1.06, 0.29), Vector3(0.2, 0.85, 0.5), Vector3(-1.0, 0.1, 0.0))
			hand_(a, -1.0, Vector3(0.42, 0.72, -0.18), Vector3(0.7, -0.5, -0.4), Vector3(-0.2, 0.3, 1.0))
			foot_(a, 1.0, Vector3(0.10, 0.24, 0.17), Vector3(0.2, 0.1, 0))
			foot_(a, -1.0, Vector3(0.11, -0.01, -0.26), Vector3(0.95, 0.1, 0))
			b = a.duplicate()
			c = fall_()
		_:
			a[TILT] = Vector3(-0.02, 0.28, 0)                                # a fist first, one knee up
			a[BEND] = Vector3(-0.16, 0.30, 0.10)
			a[HEAD] = Vector3(-0.28, -0.45, 0)
			hand_(a, -1.0, Vector3(0.33, 1.10, 0.29), Vector3(0.05, 1.0, 0.2), Vector3(-1.0, 0.0, 0.2), Vector3(1.0, -0.6, -0.2))
			hand_(a, 1.0, Vector3(0.38, 0.60, -0.12), Vector3(0.4, -0.8, -0.2), Vector3(-0.3, 0.3, 1.0))
			foot_(a, -1.0, Vector3(0.12, 0.25, 0.14), Vector3(0.25, 0.1, 0), Vector3(0.25, 0.4, 1.0))
			foot_(a, 1.0, Vector3(0.10, -0.03, -0.10), Vector3(0.95, 0.1, 0))
			a[GRIP] = Vector3(0.7, 1.0, 1.0)
			b[BEND] = Vector3(0.12, 0.10, 0)
			b[HEAD] = Vector3(0.05, -0.1, 0)
			hand_(b, -1.0, Vector3(0.43, 0.94, 0.22), Vector3(0.7, 0.4, 0.5), Vector3(-0.6, 0.3, 0.6))
			hand_(b, 1.0, Vector3(0.42, 0.80, 0.02), Vector3(0.9, -0.1, 0.1), Vector3(-0.1, 0.3, 1.0))
			foot_(b, -1.0, Vector3(0.13, 0.17, 0.12), Vector3(0.1, 0.15, 0))
			foot_(b, 1.0, Vector3(0.13, 0.07, -0.12), Vector3(0.6, 0.15, 0))
			c = fall_()
	return between(b, a, ease_(clampf(up_, 0.0, 1.0))) if up_ > 0.0 else between(b, c, ease_(clampf(-up_, 0.0, 1.0)))
func fall_() -> PackedVector3Array:
	var p := blank()
	var w := sin(clock * 17.0)
	p[TILT] = Vector3(0.10, 0, 0)
	p[BEND] = Vector3(0.14, 0, 0)
	p[HEAD] = Vector3(0.20, 0, 0)
	for g: float in [1.0, -1.0]:
		hand_(p, g, Vector3(0.52, 0.93 + 0.03 * w * g, 0.10), Vector3(0.95, 0.35, 0.1), Vector3(-0.3, 0.3, 1.0), Vector3(0.6, -1.0, -0.3))
		foot_(p, g, Vector3(0.16, 0.05 + 0.06 * g, 0.04 + 0.12 * g), Vector3(0.20, 0.2, 0), Vector3(0.4, 0.1, 1.0))
	p[GRIP] = Vector3(0.1, 0.1, 0.0)
	p[FACE] = Vector3(0.04, 0.3, 0.5)
	return p
func ball() -> PackedVector3Array:
	var p := blank()
	p[HIP] = Vector3(0, -0.21, -0.15)
	p[TILT] = Vector3(0.10, 0, 0)
	p[BEND] = Vector3(0.95, 0, 0)
	p[HEAD] = Vector3(0.62, 0, 0)
	for g: float in [1.0, -1.0]:
		hand_(p, g, Vector3(0.25, 0.60, 0.22), Vector3(-0.7, -0.5, 0.5), Vector3(-0.4, 0.6, 0.6), Vector3(1.0, 0.2, 0.0))
		foot_(p, g, Vector3(0.13, 0.12, 0.13), Vector3(0.05, 0.15, 0), Vector3(0.45, 1.0, 0.6))
	p[GRIP] = Vector3(0.9, 0.9, 1.0)
	p[FACE] = Vector3(0.75, -0.2, 0.0)
	return p
func slam(landed: bool) -> PackedVector3Array:                            # a fist first, and the floor knows it
	var p := blank()
	if landed:
		p[HIP] = Vector3(0, -0.27, -0.06)
		p[TILT] = Vector3(0.45, -0.25, 0)
		p[BEND] = Vector3(0.42, -0.30, 0)
		p[HEAD] = Vector3(-0.35, 0.35, 0)
		foot_(p, 1.0, Vector3(0.17, 0.0, 0.16), Vector3(0.0, 0.2, 0), Vector3(0.45, 0.5, 1.0))
		foot_(p, -1.0, Vector3(0.14, 0.0, -0.24), Vector3(0.75, 0.1, 0), Vector3(0.3, -0.5, 1.0))
		hand_(p, -1.0, Vector3(0.18, 0.44, 0.13), Vector3(0.0, -1.0, 0.0), Vector3(-0.9, 0.0, 0.4), Vector3(1.0, 0.2, 0.0))
		hand_(p, 1.0, Vector3(0.50, 0.90, -0.20), Vector3(0.75, 0.35, -0.6), Vector3(0.0, 0.8, 0.4))
	else:
		p[TILT] = Vector3(0.35, -0.20, 0)
		p[BEND] = Vector3(0.30, -0.25, 0)
		p[HEAD] = Vector3(0.10, 0.3, 0)
		foot_(p, 1.0, Vector3(0.14, 0.26, 0.12), Vector3(0.5, 0.1, 0), Vector3(0.4, 0.5, 1.0))
		foot_(p, -1.0, Vector3(0.12, 0.22, -0.20), Vector3(1.2, 0.1, 0), Vector3(0.3, -0.2, 1.0))
		hand_(p, -1.0, Vector3(0.14, 0.45, 0.14), Vector3(0.0, -1.0, 0.0), Vector3(-0.9, 0.0, 0.4), Vector3(1.0, 0.2, 0.0))
		hand_(p, 1.0, Vector3(0.50, 0.90, -0.14), Vector3(0.9, 0.35, -0.3), Vector3(-0.7, 0.3, 0.4))
	p[GRIP] = Vector3(0.8, 1.0, 1.0)
	p[FACE] = Vector3(0.14, -0.4, 0.0)
	return p
func crouch(deep: float) -> PackedVector3Array:                           # what a landing does to his knees
	var p := blank()
	p[HIP] = Vector3(0, -0.20 * deep, -0.05 * deep)
	p[TILT] = Vector3(0.35 * deep, 0, 0)
	p[BEND] = Vector3(0.35 * deep, 0, 0)
	p[HEAD] = Vector3(-0.30 * deep, 0, 0)
	for g: float in [1.0, -1.0]:
		foot_(p, g, Vector3(0.17, 0.0, 0.04 * g), Vector3(0, 0.3, 0), Vector3(0.5, 0.1, 1.0))
		hand_(p, g, Vector3(0.40, 0.60 + 0.12 * deep, 0.12), Vector3(0.5, -0.5, 0.5), Vector3(-0.5, 0.4, 0.8))
	p[GRIP] = Vector3(0.3, 0.3, 0.2)
	return p
func on_wall() -> PackedVector3Array:                                     # sliding down it, both palms and both soles against it
	var p := blank()
	p[HIP] = Vector3(0, -0.02, -0.06)
	p[TILT] = Vector3(-0.06, 0, 0)
	p[BEND] = Vector3(0.10, 0, 0)
	p[HEAD] = Vector3(0.02, 0.85, 0)
	for g: float in [1.0, -1.0]:
		hand_(p, g, Vector3(0.25, 0.98 + 0.10 * g, 0.29), Vector3(0.15, 1.0, 0.0), Vector3(-1.0, 0.1, 0.0), Vector3(1.0, -0.6, -0.4))
		foot_(p, g, Vector3(0.14, 0.17 + 0.06 * g, 0.12), Vector3(-1.05, 0.15, 0), Vector3(0.7, 0.4, 1.0))
	p[GRIP] = Vector3(0.0, 0.0, 0.0)
	p[FACE] = Vector3(0.06, 0.1, 0.3)
	return p
func hanging(sway: float, side: float) -> PackedVector3Array:             # the hands are held by hold; here is the rest of him
	var p := blank()
	p[HIP] = Vector3(0, 0.02, -0.09)
	p[TILT] = Vector3(-0.05 - sway * 0.5, 0, -side * 0.12)
	p[BEND] = Vector3(-0.08, 0, side * 0.10)
	p[HEAD] = Vector3(-0.30, 0.55 if side >= 0.0 else -0.55, 0)
	for g: float in [1.0, -1.0]:
		hand_(p, g, Vector3(0.18, 1.20, 0.27), Vector3(0, 0.2, 1.0), Vector3(-1, 0, 0), Vector3(0.9, -0.6, -0.3))
		foot_(p, g, Vector3(0.13, 0.05 + 0.05 * g * (0.4 + absf(side)), 0.10 + sway * 0.35), Vector3(-0.55, 0.1, 0), Vector3(0.55, 0.1, 1.0))
	p[GRIP] = Vector3(0.42, 0.42, 0.1)
	return p
func mantle(u: float) -> PackedVector3Array:                              # up over an edge. The hands lie on it all the way, then he stands up from them
	var a := hanging(0.0, 0.0)
	var b := blank()                                                       # pulled up: chest at the edge, elbows out
	b[HIP] = Vector3(0, 0.0, -0.07)
	b[TILT] = Vector3(0.12, 0, 0)
	b[BEND] = Vector3(0.22, 0, 0)
	b[HEAD] = Vector3(-0.38, 0.2, 0)
	for g: float in [1.0, -1.0]:
		hand_(b, g, Vector3(0.24, 0.78, 0.30), Vector3(-0.35, 0, 1.0), Vector3(-1, 0, -0.35), Vector3(1.0, 0.5, -0.4))
		foot_(b, g, Vector3(0.14, 0.06 + 0.16 * maxf(0.0, g), 0.11), Vector3(-0.7, 0.15, 0), Vector3(0.7, 0.4, 1.0))
	b[GRIP] = Vector3(0.12, 0.12, 0.0)
	var c := blank()                                                       # over it: arms straight down, one knee over the edge
	c[HIP] = Vector3(0, 0.05, -0.10)
	c[TILT] = Vector3(0.75, 0, 0.10)
	c[BEND] = Vector3(0.40, 0, 0)
	c[HEAD] = Vector3(-0.55, 0, 0)
	for g: float in [1.0, -1.0]: hand_(c, g, Vector3(0.23, 0.50, 0.30), Vector3(-0.3, 0, 1.0), Vector3(-1, 0, -0.3), Vector3(1.0, 0.4, -0.2))
	foot_(c, 1.0, Vector3(0.15, 0.36, 0.30), Vector3(0.10, 0.2, 0), Vector3(0.8, 0.5, 1.0))
	foot_(c, -1.0, Vector3(0.11, 0.05, 0.0), Vector3(0.6, 0.1, 0), Vector3(0.2, 0.2, 1.0))
	c[GRIP] = Vector3(0.05, 0.05, 0.0)
	var d := crouch(0.75)
	hand_(d, 1.0, Vector3(0.30, 0.62, 0.22), Vector3(0.0, -0.8, 0.6), Vector3(-1, 0, 0.2))
	return along([0.0, a, 0.34, b, 0.62, c, 0.86, d, 1.0, crouch(0.15)], u)
func climbing(side: float) -> PackedVector3Array:                         # on cloth or a pole: hands and feet are held by hold and plant
	var p := blank()
	p[HIP] = Vector3(0, 0.0, -0.10)
	p[TILT] = Vector3(-0.10, 0, side * 0.10)
	p[BEND] = Vector3(0.12, side * 0.22, -side * 0.10)
	p[HEAD] = Vector3(-0.35, -side * 0.55, 0)
	for g: float in [1.0, -1.0]:
		hand_(p, g, Vector3(0.18, 1.10, 0.27), Vector3(0, 1.0, 0.1), Vector3(-1, 0, 0), Vector3(1.0, -0.7, -0.4))
		foot_(p, g, Vector3(0.15, 0.20, 0.12), Vector3(-0.35, 0.5, 0), Vector3(0.9, 0.3, 0.8))
	p[GRIP] = Vector3(0.95, 0.95, 0.9)
	return p
func grind(sway: float, fast: float) -> PackedVector3Array:               # sideways along a cable, low, arms out
	var p := blank()
	var k := clampf(fast / 11.0, 0.0, 1.0)
	p[HIP] = Vector3(sway * 0.5, -0.13 - 0.06 * k, -0.02)
	p[TILT] = Vector3(0.10, 0.85, -sway)
	p[BEND] = Vector3(0.26 + 0.12 * k, 0.15, sway * 1.2)
	p[HEAD] = Vector3(-0.22, -0.85, sway * 0.4)
	foot_(p, 1.0, Vector3(-0.02, 0.0, -0.24), Vector3(0, 1.15, 0), Vector3(0.9, 0.1, 0.35))
	foot_(p, -1.0, Vector3(0.02, 0.0, 0.24), Vector3(0, -1.05, 0), Vector3(-0.75, 0.1, 0.65))
	hand_(p, 1.0, Vector3(0.50, 0.93 + sway * 0.5, 0.02), Vector3(1.0, 0.3, 0.0), Vector3(0, 0.2, 1.0))
	hand_(p, -1.0, Vector3(0.50, 0.80 - sway * 0.5, 0.14), Vector3(1.0, 0.0, 0.2), Vector3(0, 0.2, 1.0))
	p[GRIP] = Vector3(0.1, 0.1, 0.0)
	p[FACE] = Vector3(0.04, -0.1, 0.5)
	return p
func shove() -> PackedVector3Array:
	var p := run(maxf(1.2, 0.0), 0.0)
	p[TILT] = Vector3(0.42, 0, 0)
	p[BEND] = Vector3(0.12, 0, 0)
	p[HEAD] = Vector3(-0.35, 0, 0)
	for g: float in [1.0, -1.0]: hand_(p, g, Vector3(0.17, 0.78, 0.38), Vector3(0.1, 1.0, 0.0), Vector3(-1, 0.1, 0), Vector3(1.0, -0.6, 0))
	p[GRIP] = Vector3.ZERO
	return p
func ouch(t: float) -> PackedVector3Array:                                # knocked back
	var p := blank()
	p[TILT] = Vector3(-0.55, 0, 0)
	p[BEND] = Vector3(0.55, 0, 0)
	p[HEAD] = Vector3(0.10, 0.4 * sin(t * 30.0) * maxf(0.0, 0.4 - t), 0)
	for g: float in [1.0, -1.0]:
		hand_(p, g, Vector3(0.40, 0.92, 0.30), Vector3(0.4, 0.4, 0.9), Vector3(-0.6, 0.6, 0.2))
		foot_(p, g, Vector3(0.16, 0.20 + 0.05 * g, 0.28), Vector3(-0.5, 0.2, 0))
	p[GRIP] = Vector3(0.05, 0.05, 0.0)
	p[FACE] = Vector3(0.65, 0.5, 0.0)
	return p
func out_cold(t: float) -> PackedVector3Array:                            # sits down, sees stars
	var p := blank()
	var w := sin(t * 3.4) * 0.10
	p[HIP] = Vector3(0, -0.375, -0.10)
	p[TILT] = Vector3(-0.22, 0, w * 0.5)
	p[BEND] = Vector3(0.42, w, w)
	p[HEAD] = Vector3(0.18 + 0.12 * cos(t * 3.4), 0, w * 2.0)
	for g: float in [1.0, -1.0]:
		foot_(p, g, Vector3(0.21, 0.02, 0.30), Vector3(-0.95, 0.35, 0), Vector3(0.3, 1.0, 0.2))
		hand_(p, g, Vector3(0.33, 0.55, -0.02), Vector3(0.45, -0.7, 0.3), Vector3(-0.3, 0.2, 1.0), Vector3(0.7, 0.0, -0.8))
	p[GRIP] = Vector3(0.15, 0.15, 0.0)
	p[FACE] = Vector3(0.55, 0.45, 0.0)
	return p
func got_it(t: float) -> PackedVector3Array:                              # a record: up with it
	var a := crouch(0.9)
	var b := blank()
	var n := absf(sin(maxf(0.0, t - 0.45) * 6.0)) * 0.03
	b[HIP] = Vector3(0.01, -0.02 - n, 0)
	b[TILT] = Vector3(-0.04, -0.12, 0.05)
	b[BEND] = Vector3(-0.22, 0.10, -0.08)
	b[HEAD] = Vector3(-0.30, 0.10, 0.08)
	hand_(b, 1.0, Vector3(0.33, 1.12, 0.29), Vector3(0.1, 1.0, 0.2), Vector3(-0.9, 0.1, 0.0), Vector3(1.0, -0.6, -0.2))
	hand_(b, -1.0, Vector3(0.265, 0.60, 0.03), Vector3(-0.5, -0.50, 0.6), Vector3(-0.35, 0.75, 0.5), Vector3(1.0, 0.15, -0.5))
	foot_(b, 1.0, Vector3(0.20, 0, 0.03), Vector3(0, 0.4, 0))
	foot_(b, -1.0, Vector3(0.17, 0, 0.0), Vector3(0, 0.4, 0))
	b[GRIP] = Vector3(0.25, 1.0, 0.2)
	b[FACE] = Vector3(0.10, 0.25, 0.2)
	return along([0.0, a, 0.10, a, 0.32, b], t)
func dance(beat: float) -> PackedVector3Array:                            # the whole song is back: two steps, a turn, arms like waves
	var p := blank()
	var bar := fposmod(beat, 8.0)
	var s := sin(beat * PI)
	var d := pow(absf(sin(beat * PI)), 0.8)
	p[HIP] = Vector3(0.09 * s, -0.09 + 0.07 * d, 0)
	p[TILT] = Vector3(0.05, 0.25 * s, -0.10 * s)
	p[HEAD] = Vector3(-0.05 + 0.14 * d, -0.25 * s, 0.14 * s)
	if bar < 4.0:
		p[BEND] = Vector3(0.05, -0.35 * s, 0.22 * s)
		for g: float in [1.0, -1.0]:
			foot_(p, g, Vector3(0.18 + 0.05 * maxf(0.0, s * g), 0.10 * maxf(0.0, -s * g), 0.03), Vector3(0.25 * maxf(0.0, -s * g), 0.3, 0))
			var h := 0.5 + 0.5 * s * g
			hand_(p, g, Vector3(lerpf(0.34, 0.46, h), lerpf(0.66, 1.02, h), 0.24), Vector3(0.3, lerpf(0.2, 0.9, h), 0.6), Vector3(-0.8, 0.5, 0.1), Vector3(1.0, -0.5, -0.3))
	else:
		p[BEND] = Vector3(-0.05, 0.10 * s, 0.30 * s)
		var w := beat * PI
		for g: float in [1.0, -1.0]:
			foot_(p, g, Vector3(0.20, 0.0, 0.10 * g * s), Vector3(0.0, 0.35 + 0.25 * s * g, 0))
			hand_(p, g, Vector3(0.52, 0.84 + 0.12 * sin(w + 1.4 * g), 0.12), Vector3(1.0, 0.5 * sin(w + 1.4 * g + 0.6), 0.1), Vector3(0.0, 0.2, 1.0), Vector3(0.2, -1.0, -0.3))
	p[GRIP] = Vector3(0.35, 0.35, 0.2)
	p[FACE] = Vector3(0.22, 0.2, 0.0)
	return p
func teeter() -> PackedVector3Array:                                      # too near the edge
	var p := blank()
	var w := clock * 13.0
	p[HIP] = Vector3(0, -0.05, -0.06)
	p[TILT] = Vector3(-0.12 + 0.10 * sin(w * 0.5), 0, 0.05 * sin(w * 0.6))
	p[BEND] = Vector3(0.22, 0, 0)
	p[HEAD] = Vector3(0.35, 0, 0)
	for g: float in [1.0, -1.0]: hand_(p, g, Vector3(0.50, 0.86 + 0.10 * sin(w + g), 0.10 + 0.08 * cos(w + g)), Vector3(1, 0.3 * sin(w), 0), Vector3(0, 0, 1))
	p[GRIP] = Vector3(0.05, 0.05, 0.0)
	p[FACE] = Vector3(0.0, 0.45, 0.8)
	return p
# ---- one step. want: the pose of this moment; name_: what he does; quick: how fast he goes over into it
func show_(name_: String, want: PackedVector3Array, dt: float, quick := 0.10) -> void:
	clock += dt
	act_t += dt
	if name_ != act:
		act = name_
		act_t = 0.0
		was = now
		mix = 0.0
		mix_long = quick
	mix = minf(1.0, mix + dt / maxf(0.001, mix_long)) if dt > 0.0 else 1.0
	now = between(was, want, 1.0 - pow(1.0 - mix, 2.2))
	_put(dt)
func _put(dt: float) -> void:
	var b := Basis.from_euler(spin)
	turner.transform = Transform3D(b, AXLE - b * AXLE)
	skel.scale = Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5)
	var low := minf(0.0, minf(lift[0] * (1.0 - plant_w[0]), lift[1] * (1.0 - plant_w[1])))      # one foot lower than he: the hips give way
	sink = lerpf(sink, low, 1.0 - exp(-16.0 * dt)) if dt > 0.0 else low
	give *= exp(-9.0 * dt)
	var v := now[TILT]
	pose("pelvis", v.x, v.y, v.z)
	v = now[BEND]
	pose("spine_01", v.x * 0.30, v.y * 0.25, v.z * 0.3)
	pose("spine_02", v.x * 0.35, v.y * 0.35, v.z * 0.35)
	pose("spine_03", v.x * 0.35, v.y * 0.40, v.z * 0.35)
	v = now[HEAD] + Vector3(-look.y, look.x, 0)
	pose("neck_01", v.x * 0.4, v.y * 0.35, v.z * 0.4)
	pose("Head", v.x * 0.6, v.y * 0.65, v.z * 0.6)
	for turn_ in 4:
		skel.set_bone_pose_position(0, rest[0] + now[HIP] + Vector3(0, sink, 0) + give)
		need = Vector3.ZERO
		var chest := skel.get_bone_global_pose(index.spine_03) * Transform3D(Basis(), -rest[index.spine_03])
		var into := (skel.global_transform if is_inside_tree() else Transform3D()).affine_inverse()
		for i in 2:
			var s: String = ["l", "r"][i]
			var g := 1.0 - i * 2.0
			var h := LH + i * 4
			var to := chest * now[h]
			var fingers := chest.basis * now[h + 1]
			var thumb := chest.basis * now[h + 2]
			var pole := chest.basis * now[h + 3]
			var lies := lie(g, fingers, thumb)
			if wall_n != Vector3.ZERO:
				var behind := (skel.global_transform * to - wall).dot(wall_n)
				if behind < 0.05: to += into.basis * wall_n * (0.05 - behind)
			if hold[i].is_empty() and hold_w[i] <= 0.0:
				var q := skel.global_transform * to
				var o := _clear(q)
				if o != q: to += into.basis * (o - q)
			if not hold[i].is_empty(): hold_was[i] = hold[i]
			hold_w[i] = move_toward(hold_w[i], 0.0 if hold[i].is_empty() else 1.0, dt / 0.07) if dt > 0.0 or turn_ > 0 else (0.0 if hold[i].is_empty() else 1.0)
			if hold_w[i] > 0.0:
				var w := ease_(hold_w[i])
				var q: Dictionary = hold_was[i]
				to = to.lerp(into * (q.p as Vector3), w)
				lies = lies.slerp(lie(g, into.basis.orthonormalized() * (q.f as Vector3), into.basis.orthonormalized() * (q.t as Vector3)), w).orthonormalized()
			pose("clavicle_" + s, 0.0, -g * clampf((chest.affine_inverse() * to).z * 0.5, -0.2, 0.25), g * clampf(((chest.affine_inverse() * to).y - 0.86) * 0.9, -0.10, 0.42))
			arm(s, to, pole, lies, not hold[i].is_empty() and hold_w[i] > 0.99)
			fist(s, now[GRIP].x if i == 0 else now[GRIP].y, now[GRIP].z)
			var a := LA + i * 3
			var turn := now[a + 1]
			var sole := Basis.from_euler(Vector3(turn.x, turn.y, turn.z))
			var up_: float = lift[i]
			var pad := Vector3(0, HEELS, 0)
			var foot := now[a] + Vector3(0, up_ if up_ > sink else sink + (up_ - sink), 0)
			# on its toes the foot turns about the ball, not about the ankle
			var tip := Vector3(0, -HEELS, 0.105) if turn.x > 0.0 else Vector3(0, -HEELS, -0.05)
			foot += pad + (tip - sole * tip) - (Basis(Vector3.UP, turn.y) * tip - tip) * 0.0
			var knee := now[a + 2]
			if not plant[i].is_empty(): plant_was[i] = plant[i]
			plant_w[i] = move_toward(plant_w[i], 0.0 if plant[i].is_empty() else 1.0, dt / 0.08) if dt > 0.0 or turn_ > 0 else (0.0 if plant[i].is_empty() else 1.0)
			if plant_w[i] > 0.0:
				var w := ease_(plant_w[i])
				var q: Dictionary = plant_was[i]
				var y := (into.basis.orthonormalized() * (q.q as Vector3)).normalized()
				var z := into.basis.orthonormalized() * (q.z as Vector3)
				z = (z - y * z.dot(y)).normalized()
				var there := Basis(y.cross(z), y, z)
				foot = foot.lerp(into * (q.p as Vector3) + there * Vector3(0, HEELS, -0.03), w)
				sole = sole.slerp(there, w).orthonormalized()
			leg(s, foot, knee, sole, not plant[i].is_empty() and plant_w[i] > 0.99)
		if wall_n != Vector3.ZERO:                                                # nor his face
			var close := (head_at() - wall).dot(wall_n)
			if close < 0.26: need += into.basis * wall_n * (0.26 - close)
		if need.length() < 0.004: break
		give = (give + need * 0.8).limit_length(0.5)
		dt = 0.0
	_face(dt)
	for n: String in swing: _hang(n, dt)
func _clear(q: Vector3) -> Vector3:
	for s in solid:
		if s.off or q.y >= s.hi or q.y <= s.lo or absf(q.x - s.x) > s.far or absf(q.z - s.z) > s.far or s.tag in ["curtain", "quilt"]: continue
		if q.y >= s.top_at(q.x, q.z) or q.y <= s.low_at(q.x, q.z): continue
		var e: Vector3 = s.side(q.x, q.z, q.y, q.y)
		var over: float = s.top_at(q.x, q.z) - q.y
		if e.x >= 0.0: continue
		if over < -e.x: q.y += over + 0.03
		elif e.x > -0.40: q += Vector3(e.y, 0, e.z) * (0.03 - e.x)
	return q
func palm(i: int) -> Vector3:                                              # where his palm really is, in the room: for the checks
	var h: int = index["hand_" + ("l" if i == 0 else "r")]
	return skel.global_transform * (skel.get_bone_global_pose(h) * Vector3((1.0 - i * 2.0) * 0.075, -0.045, 0.0))
func sole_at(i: int) -> Vector3:
	var h: int = index["foot_" + ("l" if i == 0 else "r")]
	return skel.global_transform * (skel.get_bone_global_pose(h) * Vector3(0, -HEELS, 0.03))
func head_at() -> Vector3: return skel.global_transform * (skel.get_bone_global_pose(index.Head) * Vector3(0, 0.18, 0.02))
func _face(dt: float) -> void:
	blink -= dt
	if blink < -0.12: blink = randf_range(1.8, 4.6)
	var shut := 1.0 if blink < 0.0 else 0.0
	var f := now[FACE]
	lids = lids.lerp(Vector2(f.x, f.x + 0.10 * (1.0 - f.z)), 1.0 - exp(-14.0 * dt))
	gaze = gaze.lerp(Vector2(-look.x * 0.16 + 0.06 * sin(clock * 0.55), look.y * 0.14), 1.0 - exp(-10.0 * dt))
	skin.set_shader_parameter("lid", lids.lerp(Vector2.ONE, shut))
	skin.set_shader_parameter("look", gaze)
	for s: String in ["l", "r"]:
		var g := 1.0 if s == "l" else -1.0
		skel.set_bone_pose_position(index["brow_" + s], rest[index["brow_" + s]] - rest[index["Head"]] + Vector3(0, 0.022 * f.z + 0.02 * f.y, 0))
		pose("brow_" + s, 0.0, 0.0, g * 0.45 * f.y)
func lit(cube: PackedVector3Array) -> void: skin.set_shader_parameter("cube", cube)
func calm_() -> void:                                                      # put somewhere else: nothing swings after him
	for n: String in swing: swing[n] = [Vector3.ZERO, Vector3.ZERO, Vector3.INF, Vector3.ZERO]
	mix = 1.0
	was = now
	give = Vector3.ZERO
	hold = [{}, {}]
	plant = [{}, {}]
	hold_w = [0.0, 0.0]
	plant_w = [0.0, 0.0]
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
	var arm: Vector3 = ARM[n]
	var f := t.basis.orthonormalized().inverse() * (a * -1.0 - v.limit_length(12.0) * (0.5 if n.begins_with("ear") else 0.2))
	var step := minf(dt, 0.034)
	w[1] = ((w[1] as Vector3) + (arm.cross(f) * float(l[2]) * 3.0 - (w[0] as Vector3) * float(l[0])) * step) * exp(-float(l[1]) * step)
	w[0] = ((w[0] as Vector3) + (w[1] as Vector3) * step).limit_length(l[3])
	if n == "charm": w[0].x = minf(w[0].x, 0.03)                                # never into his chest
	var turn_: Vector3 = w[0]
	var q := turn_.length()
	skel.set_bone_pose_rotation(k, Quaternion(turn_ / q, q) if q > 0.0001 else Quaternion())
