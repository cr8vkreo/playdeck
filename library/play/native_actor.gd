extends "actor.gd"
# An actor whose movements are played by Godot itself, on every bone the
# character has. Joins, standing feet, aiming, reaching and blows stay ours.
# A movement the character has no full version of comes from the 22 bones.
var rig: Node3D                     # native.gd
func _pose(t: float, tt: float, out: Array[Quaternion]) -> Vector3:
	var h: Vector3
	if rig.acts.has(clip): h = rig.read(clip, t, flip, out, 0)
	else:
		h = Moves.sample(clip, t, flip, out) * leg
		h.y += raise
		rig.at_ease(0)
	if top != "":
		if rig.acts.has(top): rig.read(top, tt, top_flip, _aux, 1)
		else:
			Moves.sample(top, tt, top_flip, _aux)
			rig.at_ease(1)
		out[SPINE1] = (out[PELVIS].inverse() * _aux[PELVIS] * _aux[SPINE1]).normalized() if top_mask & 2 else out[SPINE1]
		for i in range(2, N): if top_mask & (1 << i): out[i] = _aux[i]
		rig.lay_over(top_mask)
	return h
func _begin(dt: float) -> void:
	super(dt)
	_pose(time, top_time, _raw)       # the join looked at the moment before
	rig.join()
# 1 at a join, 0 when it is over.
func left_of_join() -> float: return 1.0 - smoothstep(0.0, 1.0, _gone / _span) if _gone < _span else 0.0
