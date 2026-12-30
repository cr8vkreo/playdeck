extends SkeletonModifier3D
# The bell hangs: it follows the shoulder, but its mouth stays down and its crown stays under the chin,
# so the face is free from both sides. When he falls or lies it goes with the body again.
const REST_AXIS := Vector3(-0.527, 0.85, 0.0)   # towards the crown, in the rest pose
const CROWN := 0.40                             # from the joint to the top of the loops
const HANG := 0.6

func _process_modification_with_delta(_delta: float) -> void:
	var k := get_skeleton()
	var bell := k.find_bone("BellHang"); var head := k.find_bone("Head"); var chest := k.find_bone("UpperChest")
	if bell < 0: return
	var upright := clampf(k.get_bone_global_pose(chest).basis.y.normalized().y * 2.0 - 0.6, 0.0, 1.0)
	if upright <= 0.0: return
	var t := k.get_bone_global_pose(bell)
	var turn := t.basis.get_rotation_quaternion() * k.get_bone_global_rest(bell).basis.get_rotation_quaternion().inverse()
	var axis := (turn * REST_AXIS).normalized()
	var out := t.origin - k.get_bone_global_pose(chest).origin; out.y = 0.0
	var want := (Vector3.UP - out.normalized() * 0.30).normalized()
	t.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(axis, want), HANG * upright)) * t.basis
	axis = axis.slerp(want, HANG * upright)
	var high := t.origin.y + axis.y * CROWN - 0.10 - (k.get_bone_global_pose(head).origin.y - 0.02)
	t.origin.y -= clampf(high, 0.0, 0.26) * upright
	k.set_bone_global_pose(bell, t)
