extends SkeletonModifier3D
# Turns the trunk so that the arrow points where it will fly: spine, chest and upper chest take a third each. The clips point it straight ahead.
const SHARE := ["Spine", "Chest", "UpperChest"]; const CLIP := Vector3(0.05, -0.05, 1.0)          # where the clips point when drawn
var way := Vector3.FORWARD; var much := 0.0; var real := 0.0; var hold := false; var last := Vector3(0.05, -0.05, 1.0)          # way: in the world; real 0-1: the string is drawn, so the line between the hands counts; hold: loosed, keep the line there was
var bones_: Array = []; var left := 0; var right := 0
func build(s: Skeleton3D) -> void: bones_ = SHARE.map(func(b: String) -> int: return s.find_bone(b)); left = s.find_bone("LeftHand"); right = s.find_bone("RightHand")
func _process_modification_with_delta(_dt: float) -> void:
	if much <= 0.001: return
	var s := get_skeleton(); var want := (s.global_basis.inverse() * way).normalized()
	if not hold:
		var line := grip(s, left) - pull(s, right); last = CLIP.normalized().slerp(line.normalized(), real)
	var side := angle_difference(atan2(last.x, last.z), atan2(want.x, want.z)); var up := asin(clampf(want.y, -1, 1)) - asin(clampf(last.y, -1, 1))
	var turn := Basis(Vector3(want.x, 0, want.z).normalized().cross(Vector3.UP), up) * Basis(Vector3.UP, side); var q := Quaternion.IDENTITY.slerp(turn.get_rotation_quaternion(), much); var part := Basis(Quaternion.IDENTITY.slerp(q, 1.0 / bones_.size()))
	for b: int in bones_: var g := s.get_bone_global_pose(b); g.basis = part * g.basis; s.set_bone_global_pose(b, g)
static func grip(s: Skeleton3D, hand: int) -> Vector3: return s.get_bone_global_pose(hand) * Vector3(0, 0.085, 0.03)
static func pull(s: Skeleton3D, hand: int) -> Vector3: return s.get_bone_global_pose(hand) * Vector3(0, 0.115, 0.02)          # the fingers that hold the string
