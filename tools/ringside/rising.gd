extends SceneTree
# Bakes how somebody gets up from the canvas: the clip LayToIdle from the
# Universal Animation Library 2 by Quaternius (CC0), as the fifteen points of
# Ringside's body plus the toes, thirty pictures a second, facing +X.
#   FROM=dir with UAL2_Standard.fbx  TO=games/ringside/rising.json
#   godot --headless --path EMPTY -s rising.gd
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var d := FBXDocument.new()
	var st := FBXState.new()
	d.append_from_file(OS.get_environment("FROM") + "/UAL2_Standard.fbx", st)
	var n := d.generate_scene(st)
	root.add_child(n)
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var turn := Transform3D(Basis(Vector3.UP, -PI / 2)) * sk.global_transform
	var at := func (b: String) -> Vector3: return (turn * sk.get_bone_global_pose(sk.find_bone(b))).origin
	for a in ap.get_animation_list():
		if a.get_slice("|", a.get_slice_count("|") - 1) != "LayToIdle": continue
		var long: float = ap.get_animation(a).length
		var out := []
		ap.play(a)
		for k in int(long * 30.0) + 1:
			ap.seek(minf(k / 30.0, long), true)
			var p: Array = [at.call("pelvis"), Vector3.ZERO, Vector3.ZERO]
			for s: String in ["l", "r"]:
				var e: Vector3 = at.call("lowerarm_" + s)
				var h: Vector3 = at.call("hand_" + s)
				p.append_array([at.call("upperarm_" + s), e, h + (h - e).normalized() * 0.06, at.call("thigh_" + s), at.call("calf_" + s), at.call("foot_" + s)])
			p[1] = (p[3] + p[9]) * 0.5 + (p[0] - (p[3] + p[9]) * 0.5).normalized() * 0.04
			var head: Vector3 = at.call("Head")
			p[2] = head + (head - at.call("neck_01")).normalized() * 0.09
			for s: String in ["l", "r"]: p.append(at.call("ball_" + s))
			var row := []
			for v: Vector3 in p: for q in 3: row.append(snappedf(v[q], 0.001))
			out.append(row)
		FileAccess.open(OS.get_environment("TO"), FileAccess.WRITE).store_string(JSON.stringify({fps = 30, poses = out}))
		print("poses ", out.size(), " long ", long)
	quit()
