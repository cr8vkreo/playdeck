extends RefCounted
# One take: where somebody was at every tick, how every bone was turned, and what they did.
const RATE := 60
const BEAT := 40                # ticks: ninety beats a minute
const BAR := 160
const LONG := 2560              # sixteen bars
var n := 0
var place := PackedVector3Array()
var yaw := PackedFloat32Array()
var flags := PackedByteArray()  # 1 left foot down, 2 right foot down, 4 low, 8 doing something, 16 dancing
var bones := PackedFloat32Array()        # every second tick: hips, then the turns of the bones, then two fists
var wide := 0
var acts := {}                  # tick -> [[what, which], ...]
var cut := -1                   # caught here
var why := ""
func put(p: Vector3, y: float, f: int) -> void:
	place.append(p)
	yaw.append(y)
	flags.append(f)
	n += 1
func act(t: int, what: String, which := 0) -> void:
	if not acts.has(t): acts[t] = []
	acts[t].append([what, which])
func at(t: int) -> Vector3: return place[clampi(t, 0, n - 1)] if n > 0 else Vector3.ZERO
func way(t: int) -> float: return yaw[clampi(t, 0, n - 1)] if n > 0 else 0.0
func flag(t: int) -> int: return flags[t] if t < n else 0
# The bones of somebody, kept and given back. Between two kept ones it goes half way.
func keep(s: Skeleton3D, which: PackedInt32Array, fists: Dictionary) -> void:
	if wide == 0: wide = 3 + which.size() * 4 + 2
	var h := s.get_bone_pose_position(which[0])
	var o := bones.size()
	bones.resize(o + wide)
	bones[o] = h.x
	bones[o + 1] = h.y
	bones[o + 2] = h.z
	o += 3
	for i in which:
		var q := s.get_bone_pose_rotation(i) if i >= 0 else Quaternion()
		bones[o] = q.x
		bones[o + 1] = q.y
		bones[o + 2] = q.z
		bones[o + 3] = q.w
		o += 4
	bones[o] = fists.l
	bones[o + 1] = fists.r
func show(s: Skeleton3D, which: PackedInt32Array, fists: Dictionary, t: float) -> void:
	if wide == 0: return
	var many := int(bones.size() / float(wide))
	var f := clampf(t * 0.5, 0.0, many - 1.0)
	var a := int(f)
	var g := f - a
	var b := mini(a + 1, many - 1)
	a *= wide
	b *= wide
	s.set_bone_pose_position(which[0], Vector3(bones[a], bones[a + 1], bones[a + 2]).lerp(Vector3(bones[b], bones[b + 1], bones[b + 2]), g))
	a += 3
	b += 3
	for i in which:
		if i >= 0: s.set_bone_pose_rotation(i, Quaternion(bones[a], bones[a + 1], bones[a + 2], bones[a + 3]).slerp(Quaternion(bones[b], bones[b + 1], bones[b + 2], bones[b + 3]), g).normalized())
		a += 4
		b += 4
	fists.l = bones[a]
	fists.r = bones[a + 1]
