extends SkeletonModifier3D
# Two of them stand around a TwoBoneIK3D: the first sets its target and remembers how hand or foot was turned, the second gives that back,
# because bending the limb turns its end as well.
var bones_: Array = []; var turned: Array[Basis] = []; var partner: SkeletonModifier3D; var reach: Callable; var ik: SkeletonModifier3D
func watch(ik_: SkeletonModifier3D, list: Array) -> void: ik = ik_; bones_ = list
func _process_modification_with_delta(_dt: float) -> void:
	var s := get_skeleton()
	if partner == null:
		if reach.is_valid(): reach.call()
		turned.clear(); for b: int in bones_: turned.append(s.get_bone_global_pose(b).basis)
	elif partner.ik.influence > 0.0:
		for i in partner.bones_.size(): var g := s.get_bone_global_pose(partner.bones_[i]); g.basis = partner.turned[i]; s.set_bone_global_pose(partner.bones_[i], g)
