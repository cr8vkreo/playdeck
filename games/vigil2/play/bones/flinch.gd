extends SkeletonModifier3D
# A short jerk of chest and head along a blow, on top of whatever he is doing.
const SHARE := {UpperChest = 0.6, Head = 0.7}
var axis := Vector3.RIGHT; var most := 0.0; var long := 0.1; var left := 0.0
func jerk(way: Vector3, angle: float, time: float) -> void:          # way: as he stands (his front is +Z)
	axis = Vector3.UP.cross(way); axis = axis.normalized() if axis.length() > 0.05 else Vector3.RIGHT; most = angle; long = time; left = time
func _process_modification_with_delta(dt: float) -> void:
	if left <= 0.0: return
	left -= dt; var s := get_skeleton(); var x := clampf(left / long, 0.0, 1.0); var much := most * sin(PI * sqrt(x))
	for b: String in SHARE:
		var i := s.find_bone(b); var g := s.get_bone_global_pose(i); g.basis = Basis(axis, much * SHARE[b]) * g.basis; s.set_bone_global_pose(i, g)
