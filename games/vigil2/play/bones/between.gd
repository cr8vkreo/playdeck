extends SkeletonModifier3D
# The animation is advanced sixty times a second with the rules. This shows the pose between the last two ticks, so it is smooth at any frame rate.
var from: Array[Quaternion] = []; var to: Array[Quaternion] = []; var from_hips := Vector3.ZERO; var to_hips := Vector3.ZERO; var part := 1.0; var hips := 0
func keep(s: Skeleton3D, fresh: bool) -> void:
	var n := s.get_bone_count(); hips = s.find_bone("Hips")
	if to.size() != n: to.resize(n); fresh = true
	from = to.duplicate(); from_hips = to_hips; to_hips = s.get_bone_pose_position(hips)
	for i in n: to[i] = s.get_bone_pose_rotation(i)
	if fresh: from = to.duplicate(); from_hips = to_hips
func still() -> void: from = to.duplicate(); from_hips = to_hips
func _process_modification_with_delta(_dt: float) -> void:
	if to.is_empty() or part >= 0.999: return
	var s := get_skeleton()
	for i in to.size(): if from[i] != to[i]: s.set_bone_pose_rotation(i, from[i].slerp(to[i], part))
	s.set_bone_pose_position(hips, from_hips.lerp(to_hips, part))
