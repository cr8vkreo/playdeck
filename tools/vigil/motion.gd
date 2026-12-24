extends SceneTree
# Turns the animation library (Quaternius, Universal Animation Library 1 and 2,
# CC0) into the two files Vigil needs: motion.txt, the clips on 22 bones at 30
# pictures a second, and body.json, the mannequin they were made on, which the
# smith (smith.py) dresses.
#   FROM=dir with the two .fbx  TO=dir  godot --headless --path EMPTY -s motion.gd
const BONES := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const PARENT := [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]
const CLIPS := ["Crouch_Fwd_Loop", "Crouch_Idle_Loop", "Death01", "Fixing_Kneeling", "Hit_Chest", "Hit_Head", "Idle_Loop", "Idle_Torch_Loop", "Interact", "Jog_Fwd_Loop", "Jump_Land", "Jump_Loop", "Jump_Start", "Punch_Cross", "Punch_Jab", "Push_Loop", "Roll", "Spell_Simple_Enter", "Spell_Simple_Exit", "Spell_Simple_Idle_Loop", "Spell_Simple_Shoot", "Sprint_Loop", "Sword_Attack", "Sword_Idle", "Walk_Formal_Loop", "Walk_Loop",
	"Consume", "Hit_Knockback", "Idle_Lantern_Loop", "Idle_No_Loop", "Idle_Shield_Break", "Idle_Shield_Loop", "LayToIdle", "Melee_Hook", "Melee_Hook_Rec", "NinjaJump_Land", "NinjaJump_Start", "OverhandThrow", "Shield_Dash", "Shield_OneShot", "Slide_Start", "Sword_Block", "Sword_Dash", "Sword_Heavy_Combo", "Sword_Regular_A", "Sword_Regular_A_Rec", "Sword_Regular_B", "Sword_Regular_B_Rec", "Sword_Regular_C", "TreeChopping_Loop", "Zombie_Idle_Loop", "Zombie_Scratch", "Zombie_Walk_Fwd_Loop"]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var from := OS.get_environment("FROM")
	var to := OS.get_environment("TO")
	var raw := StreamPeerBuffer.new()
	var wanted := CLIPS if OS.get_environment("CLIPS") == "" else Array(OS.get_environment("CLIPS").split(","))
	var clips := {}
	var frames := 0
	var rest: Array = []
	for f: String in ["UAL1_Standard", "UAL2_Standard"]:
		var d := FBXDocument.new()
		var st := FBXState.new()
		d.append_from_file(from + "/%s.fbx" % f, st)
		var n := d.generate_scene(st)
		root.add_child(n)
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var turn := sk.global_transform.orthonormalized()
		var id: Array = BONES.map(func (b: String) -> int: return sk.find_bone(b))
		if rest.is_empty():
			rest = id.map(func (i: int) -> Transform3D: return (turn * sk.get_bone_global_rest(i)).orthonormalized())
			body(n, sk, ap, id, rest, turn, to)
		for a in ap.get_animation_list():
			var name := a.get_slice("|", a.get_slice_count("|") - 1)
			if OS.get_environment("LIST") != "": print(name, " ", snappedf(ap.get_animation(a).length, 0.01))
			if not name in wanted: continue
			var many := int(round(ap.get_animation(a).length * 30.0)) + 1
			ap.play(a)
			clips[name] = [frames, many, int(name.ends_with("_Loop") or name == "Sword_Idle")]
			for k in many:
				ap.seek(minf(k / 30.0, ap.get_animation(a).length), true)
				var w: Array = id.map(func (i: int) -> Transform3D: return (turn * sk.get_bone_global_pose(i)).orthonormalized())
				for v: float in [w[0].origin.x, w[0].origin.y, w[0].origin.z]: raw.put_16(int(clampf(v * 8000.0, -32767, 32767)))
				for i in BONES.size():
					var q: Quaternion = (w[i].basis if PARENT[i] < 0 else w[PARENT[i]].basis.inverse() * w[i].basis).get_rotation_quaternion()
					if q.w < 0.0: q = -q
					for v: float in [q.x, q.y, q.z]: raw.put_16(int(round(v * 32767.0)))
			frames += many
		n.free()
	var out := FileAccess.open(to + "/motion.txt", FileAccess.WRITE)
	var r: Array = rest.map(func (t: Transform3D) -> Array:
		var q := t.basis.get_rotation_quaternion()
		return [snappedf(t.origin.x, 1e-5), snappedf(t.origin.y, 1e-5), snappedf(t.origin.z, 1e-5), snappedf(q.x, 1e-6), snappedf(q.y, 1e-6), snappedf(q.z, 1e-6), snappedf(q.w, 1e-6)])
	out.store_line(JSON.stringify({bones = BONES, parent = PARENT, rest = r, clips = clips, frames = frames, size = raw.data_array.size()}))
	out.store_line(Marshalls.raw_to_base64(raw.data_array.compress(FileAccess.COMPRESSION_DEFLATE)))
	print("clips ", clips.size(), " frames ", frames, " raw ", raw.data_array.size(), " file ", out.get_position())
	quit()
# The mannequin at rest, with its hands closed round a hilt.
func body(n: Node, sk: Skeleton3D, ap: AnimationPlayer, id: Array, rest: Array, turn: Transform3D, to: String) -> void:
	var m: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var skin := m.skin
	var pose := {}
	for a in ap.get_animation_list():
		if a.ends_with("|Sword_Idle"):
			ap.play(a)
			ap.seek(0.0, true)
	var mine := {}          # any bone -> one of ours
	var bind := []
	for i in skin.get_bind_count():
		var b := skin.get_bind_bone(i) if skin.get_bind_name(i) == &"" else sk.find_bone(skin.get_bind_name(i))
		var up := b
		while up >= 0 and not up in id: up = sk.get_bone_parent(up)
		var o := id.find(up) if up >= 0 else 0
		var fixed := (turn * sk.get_bone_global_rest(b)) * skin.get_bind_pose(i)
		# A finger keeps the bend it has round the hilt.
		if up >= 0 and b != up and BONES[o].begins_with("hand"):
			fixed = rest[o] * (turn * sk.get_bone_global_pose(up)).orthonormalized().affine_inverse() * (turn * sk.get_bone_global_pose(b)) * skin.get_bind_pose(i)
		bind.append([o, fixed])
	var v := []
	var w := []
	var faces := []
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := B.size() / P.size()
		var base := v.size()
		for i in P.size():
			var at := Vector3.ZERO
			var sums := {}
			for j in per:
				var g := W[i * per + j]
				if g <= 0.0: continue
				var q: Array = bind[B[i * per + j]]
				at += (q[1] as Transform3D) * P[i] * g
				sums[q[0]] = sums.get(q[0], 0.0) + g
			v.append([snappedf(at.x, 1e-5), snappedf(at.y, 1e-5), snappedf(at.z, 1e-5)])
			w.append(sums.keys().map(func (k: int) -> Array: return [k, snappedf(sums[k], 1e-4)]))
		for i: int in a[Mesh.ARRAY_INDEX]: faces.append(i + base)
	var f := FileAccess.open(to + "/body.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({bones = BONES, parent = PARENT, rest = rest.map(func (t: Transform3D) -> Array: return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]), v = v, w = w, f = faces}))
	print("body ", v.size(), " points ", faces.size() / 3, " faces")
