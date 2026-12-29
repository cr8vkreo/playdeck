extends SceneTree
# Checks full skeletons (play/native.gd, make/native.gd). It builds a body with
# Mixamo's 65 bones, in Mixamo's names and centimetres, lets it move, sends it
# through the converter and compares what comes out, bone by bone.
#   godot --headless --path library -s view/native.gd
#   ... -- hero.glb walk=their_walk.fbx reload=their_reload.fbx     the same for a real character
#   ... -- hero.glb captured jab_left=.../jab_left.fbx ...          only motion captures: limbs, feet, sides, front
const Native := preload("../play/native.gd")
const Moves := preload("../play/moves.gd")
const Names := preload("../play/names.gd")
const Hits := preload("../play/hits.gd")
const Make := preload("../make/native.gd")
const DT := 1.0 / 60.0
const LIMBS := [["upperarm", "lowerarm"], ["lowerarm", "hand"], ["thigh", "calf"], ["calf", "foot"]]
var bad := 0
func say(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print(("PASS " if ok else "FAIL ") + what)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	names()
	for f in DirAccess.get_files_at("res://moves"): Moves.open("res://moves/" + f)
	var a := Array(OS.get_cmdline_user_args())
	var hero: String = ProjectSettings.globalize_path("user://check_full.glb")
	var from := {}
	if a.size() > 1 and a[1] == "captured": return real(a)
	if not a.is_empty():
		hero = a[0]
		for s: String in a.slice(1): from[s.get_slice("=", 0)] = s.get_slice("=", 1)
	else:
		var body := ProjectSettings.globalize_path("user://check_body.glb")
		save(mixamo(true), body)
		for k in ["full_walk", "full_reload", "full_turn"]:
			from[k] = ProjectSettings.globalize_path("user://" + k + ".glb")
			save(mixamo(false, k), from[k])
		var out := []
		var e := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "make/native.gd", "--", hero, body] + from.values(), out, true)
		say(e == 0, "the converter takes a Mixamo body and three movements")
		if e != 0:
			print(out[0])
			return quit(1)
	var b := Native.new()
	root.add_child(b)
	var t := Time.get_ticks_msec()
	say(b.open(hero), "opened in %d ms, %d movements, %d bones" % [Time.get_ticks_msec() - t, b.acts.size(), b.bones.get_bone_count()])
	for k: String in from: exact(b, k, from[k])
	plays(b)
	joins(b)
	mirror(b)
	stands(b)
	over(b)
	tree(b)
	blow(b)
	speed(b)
	b.free()
	if a.is_empty(): made_up()
	print("ALL GOOD" if bad == 0 else "FAILURES %d" % bad)
	quit(mini(bad, 1))
func names() -> void:
	var sets := {
		mixamo = ["mixamorig:Hips", "mixamorig:Spine1", "mixamorig_LeftUpLeg", "mixamorig1:LeftLeg", "mixamorig:RightToeBase", "mixamorig:LeftForeArm", "mixamorig:RightHandIndex2", "mixamorig:LeftHandPinky3", "mixamorig:LeftShoulder", "mixamorig:LeftHandThumb1"],
		godot = ["Hips", "Chest", "LeftUpperLeg", "LeftLowerLeg", "RightToes", "LeftLowerArm", "RightIndexIntermediate", "LeftLittleDistal", "LeftShoulder", "LeftThumbMetacarpal"],
		unreal = ["pelvis", "spine_02", "thigh_l", "calf_l", "ball_r", "lowerarm_l", "index_02_r", "pinky_03_l", "clavicle_l", "thumb_01_l"],
		blender = ["hips", "chest", "thigh.L", "shin.L", "toe.R", "forearm.L", "f_index.02.R", "f_pinky.03.L", "shoulder.L", "thumb.01.L"],
		mellon = ["hip", "abdomen", "lThigh", "lShin", "", "lForeArm", "rIndex2", "", "lCollar", "lThumb1"],
		ohio = ["Hips", "Spine", "LeftUpLeg", "LeftLeg", "RightToeBase", "LeftForeArm", "", "", "LeftShoulder", ""],
		biped = ["Bip01", "Bip01 Spine1", "Bip01 L Thigh", "Bip01 L Calf", "Bip01 R Toe0", "Bip01 L Forearm", "Bip01 R Finger11", "Bip01 L Finger42", "Bip01 L Clavicle", "Bip01 L Finger0"]}
	var want := ["pelvis", "spine_02", "thigh_l", "calf_l", "ball_r", "lowerarm_l", "index_02_r", "pinky_03_l", "clavicle_l", "thumb_01_l"]
	for s: String in sets:
		var sk := Skeleton3D.new()
		for n: String in sets[s]: if n != "": sk.add_bone(n.replace(":", "_"))
		var k := Names.know(sk)
		var miss := []
		for i in want.size(): if k.get(want[i], "") != sets[s][i].replace(":", "_"): miss.append(sets[s][i])
		var odd := Skeleton3D.new()               # and no name of the one side is taken for the other
		for n: String in ["leftover", "root", "Leg", "LeftHip"]: odd.add_bone(n)
		if not Names.know(odd).is_empty(): miss.append("too much: " + str(Names.know(odd)))
		odd.free()
		say(miss.is_empty(), "names from %s%s" % [s, "" if miss.is_empty() else ": not known " + str(miss)])
		sk.free()
# ---- A body like Mixamo's ------------------------------------------------------
func mixamo(skin: bool, act := "") -> Node3D:
	var top := Node3D.new()
	top.name = "Body"
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	top.add_child(sk)
	sk.scale = Vector3.ONE * 0.01
	var P := "mixamorig_"
	var bone := func (n: String, up: String, at: Vector3, turn := Basis()) -> void:
		var i := sk.add_bone(P + n)
		var p := sk.find_bone(P + up) if up != "" else -1
		if p >= 0: sk.set_bone_parent(i, p)
		var g := Transform3D(turn, at * 100.0)
		sk.set_bone_rest(i, (sk.get_bone_global_rest(p).affine_inverse() if p >= 0 else Transform3D()) * g)
	bone.call("Hips", "", Vector3(0, .98, 0))
	bone.call("Spine", "Hips", Vector3(0, 1.08, -.01))
	bone.call("Spine1", "Spine", Vector3(0, 1.20, -.015))
	bone.call("Spine2", "Spine1", Vector3(0, 1.33, -.02))
	bone.call("Neck", "Spine2", Vector3(0, 1.49, -.02))
	bone.call("Head", "Neck", Vector3(0, 1.58, 0))
	bone.call("HeadTop_End", "Head", Vector3(0, 1.78, 0))
	for s: float in [1.0, -1.0]:
		var L := "Left" if s > 0.0 else "Right"
		var arm := Basis(Vector3(0, 0, -s), Vector3(s, 0, 0), Vector3(0, -1, 0))      # +y along the arm, as theirs
		bone.call(L + "Shoulder", "Spine2", Vector3(.05 * s, 1.44, -.02), arm)
		bone.call(L + "Arm", L + "Shoulder", Vector3(.18 * s, 1.44, -.03), arm)
		bone.call(L + "ForeArm", L + "Arm", Vector3(.46 * s, 1.44, -.03), arm)
		bone.call(L + "Hand", L + "ForeArm", Vector3(.73 * s, 1.44, -.03), arm)
		for f in 5:
			for k in 4:
				var at := Vector3((.82 + .035 * k) * s, 1.44, -.03 + [0.0, .03, .01, -.012, -.034][f])
				if f == 0: at = Vector3((.75 + .022 * k) * s, 1.43 - .008 * k, .0 + .021 * k)
				bone.call(L + "Hand" + ["Thumb", "Index", "Middle", "Ring", "Pinky"][f] + str(k + 1), L + "Hand" + (["Thumb", "Index", "Middle", "Ring", "Pinky"][f] + str(k) if k > 0 else ""), at, arm)
		var leg := Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))
		bone.call(L + "UpLeg", "Hips", Vector3(.09 * s, .93, 0), leg)
		bone.call(L + "Leg", L + "UpLeg", Vector3(.09 * s, .51, .005), leg)
		bone.call(L + "Foot", L + "Leg", Vector3(.09 * s, .085, -.02), leg)
		bone.call(L + "ToeBase", L + "Foot", Vector3(.09 * s, .02, .10), Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)))
		bone.call(L + "Toe_End", L + "ToeBase", Vector3(.09 * s, .02, .17), Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)))
	sk.reset_bone_poses()
	if skin:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(-10, 90, 0), Vector3(10, 90, 0), Vector3(0, 120, 0)]:
			st.set_normal(Vector3.BACK)
			st.set_bones([0, 1, 0, 0])
			st.set_weights([1.0, 0.0, 0.0, 0.0])
			st.add_vertex(v)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.skin = sk.create_skin_from_rest_transforms()
		sk.add_child(m)
		m.skeleton = NodePath("..")
	var ap := AnimationPlayer.new()
	top.add_child(ap)
	if act != "":
		var an := Animation.new()
		an.length = 1.0
		var many := 30
		var tr := {}
		for i in sk.get_bone_count():
			tr[i] = an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(tr[i], "Skeleton3D:" + sk.get_bone_name(i))
		var hip := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(hip, "Skeleton3D:" + P + "Hips")
		for f in many + 1:
			var g := f / 30.0
			var w := TAU * g
			for i in sk.get_bone_count():
				var n := sk.get_bone_name(i).trim_prefix(P)
				var s := 1.0 if n.begins_with("Left") else -1.0
				var q := Quaternion()
				if n.ends_with("UpLeg"): q = Quaternion(Vector3.RIGHT, 0.45 * sin(w) * s * (1.0 if act == "full_walk" else 0.0))
				elif n.ends_with("Leg"): q = Quaternion(Vector3.RIGHT, 0.5 * maxf(0.0, cos(w) * s) * (1.0 if act == "full_walk" else 0.0))
				elif n.ends_with("ForeArm"): q = Quaternion(Vector3.RIGHT, -0.6 - 0.4 * sin(w))
				elif n.ends_with("Arm"): q = Quaternion(Vector3.RIGHT, 0.9) * Quaternion(Vector3.BACK, 0.2 * sin(w) * s)
				elif "Hand" in n and n[-1].is_valid_int():       # every finger on its own
					var k := int(n[-1])
					q = Quaternion(Vector3.RIGHT, (0.55 + 0.5 * sin(w + n.length() * 0.7 + k)) * (0.5 if "Thumb" in n else 1.0) if k < 4 else 0.0)
				elif n == "Hips" and act == "full_turn": q = Quaternion(Vector3.UP, g * 1.5)
				an.rotation_track_insert_key(tr[i], g, (sk.get_bone_rest(i).basis.get_rotation_quaternion() * q).normalized())
			an.position_track_insert_key(hip, g, Vector3(0, 98.0, 140.0 * g if act == "full_walk" else 0.0))
		var l := AnimationLibrary.new()
		l.add_animation("mixamo_com", an)
		ap.add_animation_library("", l)
		if not skin:                          # as Mixamo's files without skin may do: they begin in the first pose
			ap.play("mixamo_com")
			ap.seek(0.0, true)
			for i in sk.get_bone_count(): sk.set_bone_rest(i, sk.get_bone_pose(i))
	for c in top.find_children("*", "", true, false): c.owner = top
	return top
func save(n: Node3D, path: String) -> void:
	var d := GLTFDocument.new()
	var s := GLTFState.new()
	d.append_from_scene(n, s)
	d.write_to_filesystem(s, path)
	n.free()
# ---- The checks ----------------------------------------------------------------
func still(b: Native) -> void:
	b.actor.firm = false
	b.actor.over("")
	b.actor.lean = Vector2.ZERO
# Every bone, against the file it came from, played by Godot alone.
func exact(b: Native, k: String, path: String) -> void:
	if not b.acts.has(k): return say(false, "%s did not arrive" % k)
	var n: Node3D
	if path.get_file().begins_with("full_"): n = mixamo(false, k)
	else:
		var doc: GLTFDocument = FBXDocument.new() if path.get_extension().to_lower() == "fbx" else GLTFDocument.new()
		var st: GLTFState = FBXState.new() if doc is FBXDocument else GLTFState.new()
		doc.append_from_file(path, st)
		n = doc.generate_scene(st, 30.0, false, false)
	root.add_child(n)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var theirs := Names.know(sk)
	still(b)
	b.global_transform = Transform3D()
	b.actor.play(k, {again = true, from = 0.0, join = 0.0001})
	var act := ap.get_animation_list()[0]
	ap.play(act)
	var long := Moves.length(k)
	var all := []
	var fingers := []
	var goes := 0.0
	for f in 24:
		var t := long * 0.78 * f / 24.0        # the last fifth of a loop is allowed to close it
		ap.seek(t, true)
		b.actor.time = t - 0.0001
		b.actor.rate = 0.0001 / DT
		b.step(DT)
		var yaw := Quaternion(Vector3.UP, PI + Moves.path_at(k, t, false).z)
		for c: String in theirs:
			if not b.known.has(c): continue
			var i := b.bones.find_bone(b.known[c])
			var want: Quaternion = (n.global_transform * sk.global_transform).basis.orthonormalized().get_rotation_quaternion() * sk.get_bone_global_pose(sk.find_bone(theirs[c])).basis.get_rotation_quaternion()
			var got := yaw * (b.bones.get_bone_global_pose(i).basis.get_rotation_quaternion())
			var a := rad_to_deg((Quaternion(Vector3.UP, PI) * want).angle_to(got))
			(fingers if Moves.NAMES.find(c) < 0 else all).append(a)
	all.sort()
	fingers.sort()
	say(all[-1] < 1.0 and (fingers.is_empty() or fingers[-1] < 1.0), "%s like its file: body middle %.3f, worst %.3f degrees; %d fingers middle %.3f, worst %.3f" % [k, all[all.size() / 2], all[-1], fingers.size() / 24, fingers[fingers.size() / 2] if fingers.size() else 0.0, fingers[-1] if fingers.size() else 0.0])
	n.free()
# ---- Motion captures -----------------------------------------------------------
# A file as Godot alone plays it: the joints by our names, in metres, upright.
class Source:
	var top: Node3D
	var sk: Skeleton3D
	var ap: AnimationPlayer
	var known := {}
	var long := 0.0
	func _init(n: Node3D, tree: SceneTree) -> void:
		top = n
		tree.root.add_child(n)
		sk = n.find_children("*", "Skeleton3D", true, false)[0]
		ap = n.find_children("*", "AnimationPlayer", true, false)[0]
		known = Names.know(sk)
		var k := ap.get_animation_list()[0]
		long = ap.get_animation(k).length
		ap.play(k)
	func at(t: float) -> Dictionary:
		ap.seek(t, true)
		var out := {}
		for c: String in known: out[c] = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(known[c])).origin
		return out
static func load_source(path: String, tree: SceneTree) -> Source:
	var doc: GLTFDocument = FBXDocument.new() if path.get_extension().to_lower() == "fbx" else GLTFDocument.new()
	var st: GLTFState = FBXState.new() if doc is FBXDocument else GLTFState.new()
	if doc.append_from_file(path, st) != OK: return null
	return Source.new(doc.generate_scene(st, 30.0, false, false), tree)
# Where the joints of the character are at a moment, its way and its turn put back, looking along +z.
static func hers(b: Native, k: String, t: float) -> Dictionary:
	b.actor.time = t - 0.0001
	b.actor.rate = 0.0001 / DT
	b.step(DT)
	var w: Vector3 = Moves.path_at(k, t, false)
	var out := {}
	for c: String in b.known: if Moves.NAMES.has(c): out[c] = b.bones.get_bone_global_pose(b.bones.find_bone(b.known[c])).origin.rotated(Vector3.UP, w.z)
	return out
static func limb(p: Dictionary, l: Array, s: String) -> Vector3: return (p[l[1] + s] - p[l[0] + s]).normalized()
# The quarter turn between a recording and the character.
static func quarter(from: Array, to: Array) -> float:
	var best := 0.0
	var least := INF
	for n in 4:
		var sum := 0.0
		for i in from.size(): for l: Array in LIMBS: for s in ["_l", "_r"]: sum += limb(from[i], l, s).rotated(Vector3.UP, n * PI * 0.5).angle_to(limb(to[i], l, s))
		if sum < least:
			least = sum
			best = n * PI * 0.5
	return best
func captured(b: Native, k: String, src: Source, turned := -1.0) -> void:
	if not b.acts.has(k): return say(false, "%s did not arrive" % k)
	still(b)
	b.global_transform = Transform3D()
	b.actor.play(k, {again = true, from = 0.0, join = 0.0001})
	var long := Moves.length(k)
	var late := src.long - long                # a T at the beginning is left out
	var theirs := []
	var ours := []
	for f in 40:
		var t := long * 0.78 * f / 40.0
		theirs.append(src.at(late + t))
		ours.append(hers(b, k, t))
	var q := quarter(theirs, ours)
	var worst := 0.0
	var sum := 0.0
	var where := ""
	var sides := 0.0
	var low := [INF, INF]
	var gap := [INF, -INF]
	var leg: float = b.actor.leg / ((theirs[0].thigh_l - theirs[0].calf_l).length() + (theirs[0].calf_l - theirs[0].foot_l).length())
	for i in ours.size():
		for l: Array in LIMBS: for s in ["_l", "_r"]:
			var x := rad_to_deg(limb(theirs[i], l, s).rotated(Vector3.UP, q).angle_to(limb(ours[i], l, s)))
			sum += x / (ours.size() * 8)
			if x > worst:
				worst = x
				where = l[0] + s
		# the line from hip to hip, left to right, is told by our own names on both
		sides = maxf(sides, rad_to_deg((theirs[i].thigh_l - theirs[i].thigh_r).normalized().rotated(Vector3.UP, q).angle_to((ours[i].thigh_l - ours[i].thigh_r).normalized())))
		var a := minf(theirs[i].foot_l.y, theirs[i].foot_r.y) * leg
		var c := minf(ours[i].foot_l.y, ours[i].foot_r.y)
		low = [minf(low[0], a), minf(low[1], c)]
		gap = [minf(gap[0], c - a), maxf(gap[1], c - a)]      # its floor may have been moved, but once for all
	var ahead: Vector3 = (ours[0].thigh_l - ours[0].thigh_r).cross(Vector3.UP)
	var front := rad_to_deg(atan2(ahead.x, ahead.z))
	say(worst < 1.5 and sides < 12.0, "%s: limbs lie as recorded, middle %.2f, worst %.2f degrees (%s); hips %.1f" % [k, sum, worst, where, sides])
	say(absf(low[1] - 0.095 * b.actor.leg) < 0.06 and gap[1] - gap[0] < 0.04, "%s: lowest ankle %.1f cm, recorded %.1f; the height between them changes by %.1f cm" % [k, low[1] * 100.0, low[0] * 100.0, (gap[1] - gap[0]) * 100.0])
	say(absf(front) < 100.0 and (turned < 0.0 or absf(angle_difference(q, turned)) < 0.01), "%s: begins with its hips %.0f degrees from the front (recording turned by %.0f)" % [k, front, rad_to_deg(q)])
	src.top.free()
func real(a: Array) -> void:
	var b := Native.new()
	root.add_child(b)
	b.open(a[0])
	for s: String in a.slice(2):
		var src := load_source(s.get_slice("=", 1), self)
		if src == null: say(false, "cannot read " + s)
		else: captured(b, s.get_slice("=", 0), src)
	print("ALL GOOD" if bad == 0 else "FAILURES %d" % bad)
	quit(mini(bad, 1))
# Two skeletons as Carnegie Mellon's and Ohio State's recordings have them:
# their names and axes, made-up lengths and a made-up movement.
func capture(which: int, about: float, open_t: bool, spins := 0.0) -> Node3D:
	var stand: Dictionary = Make.STANDS[which]
	var ohio := which == 0
	var top := Node3D.new()
	top.name = "Capture"
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	top.add_child(sk)
	var spin := {}                   # bone -> how it is turned in the T
	var add := func (n: String, up: String, at: Vector3) -> void:
		var i := sk.add_bone(n)
		var p := sk.find_bone(up) if up != "" else -1
		if p >= 0: sk.set_bone_parent(i, p)
		var g := Transform3D(Basis((stand.turn.get(n, Quaternion()) as Quaternion).normalized()), at)
		spin[n] = g.basis.get_rotation_quaternion()
		sk.set_bone_rest(i, (sk.get_bone_global_rest(p).affine_inverse() if p >= 0 else Transform3D()) * g)
	var back := ["Hips", "ToSpine", "Spine", "Spine1", "Neck", "Head"] if ohio else ["hip", "abdomen", "chest", "neck", "head"]
	for i in back.size(): add.call(back[i], back[i - 1] if i > 0 else "", Vector3(0, 0.92 + 0.62 * i / (back.size() - 1), 0))
	for s: float in [1.0, -1.0]:
		var L: String = ("Left" if s > 0 else "Right") if ohio else ("l" if s > 0 else "r")
		var w := func (o: String, m: String) -> String: return L + (o if ohio else m)
		add.call(w.call("Shoulder", "Collar"), "Spine1" if ohio else "chest", Vector3(.04 * s, 1.42, 0))
		add.call(w.call("Arm", "Shldr"), w.call("Shoulder", "Collar"), Vector3(.18 * s, 1.40, 0))
		add.call(w.call("ForeArm", "ForeArm"), w.call("Arm", "Shldr"), Vector3(.45 * s, 1.40, 0))
		add.call(w.call("Hand", "Hand"), w.call("ForeArm", "ForeArm"), Vector3(.70 * s, 1.40, 0))
		if not ohio:
			for f: Array in [["Thumb", .05, .02], ["Index", .09, .03], ["Mid", .09, .01], ["Ring", .09, -.01], ["Pinky", .08, -.03]]:
				add.call(L + f[0] + "1", L + "Hand", Vector3((.70 + f[1]) * s, 1.40, f[2]))
				add.call(L + f[0] + "2", L + f[0] + "1", Vector3((.73 + f[1]) * s, 1.40, f[2]))
			add.call(L + "Buttock", "hip", Vector3(.08 * s, .94, 0))
		add.call(w.call("UpLeg", "Thigh"), "Hips" if ohio else L + "Buttock", Vector3(.09 * s, .90, 0))
		add.call(w.call("Leg", "Shin"), w.call("UpLeg", "Thigh"), Vector3(.09 * s, .49, 0))
		add.call(w.call("Foot", "Foot"), w.call("Leg", "Shin"), Vector3(.09 * s, .08, 0))
		if ohio: add.call(L + "ToeBase", L + "Foot", Vector3(.09 * s, .02, .13))
	sk.reset_bone_poses()
	# How each bone is turned against the one above, seen from the whole body in its T.
	var bend := func (n: String, t: float) -> Quaternion:
		var s := 1.0 if n.begins_with("Left") or n.begins_with("l") else -1.0
		var w := TAU * t
		if n.ends_with("Buttock") or n == "ToSpine": return Quaternion()
		if n.ends_with("UpLeg") or n.ends_with("Thigh"): return Quaternion(Vector3.RIGHT, -0.5 - 0.3 * sin(w) * s)
		if n.ends_with("Leg") or n.ends_with("Shin"): return Quaternion(Vector3.RIGHT, 0.9 + 0.3 * sin(w) * s)
		if n.ends_with("ForeArm"): return Quaternion(Vector3.UP, -s * (1.6 + (0.6 * sin(w) if s > 0 else 0.0)))
		if n.ends_with("Arm") or n.ends_with("Shldr"): return Quaternion(Vector3.BACK, -s * 1.1) * Quaternion(Vector3.UP, -0.4 * s)
		if n in ["Hips", "hip"]: return Quaternion(Vector3.UP, about + 0.2 * sin(w) + spins * t)
		return Quaternion()
	var an := Animation.new()
	an.length = 1.0 + (1.0 / 30.0 if open_t else 0.0)
	var hip := an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(hip, "Skeleton3D:" + back[0])
	for i in sk.get_bone_count():
		var n := String(sk.get_bone_name(i))
		var g: Quaternion = spin[n]
		var up: Quaternion = spin[String(sk.get_bone_name(sk.get_bone_parent(i)))] if i > 0 else Quaternion()
		var tr := an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(tr, "Skeleton3D:" + n)
		for f in int(round(an.length * 30.0)) + 1:
			var t := (f - 1 if open_t else f) / 30.0
			var q: Quaternion = bend.call(n, t) if t >= 0.0 else Quaternion()
			an.rotation_track_insert_key(tr, f / 30.0, (up.inverse() * q * g).normalized())
			if i == 0: an.position_track_insert_key(hip, f / 30.0, Vector3(0.3 * maxf(t, 0.0), 0.87, 0).rotated(Vector3.UP, about))
	var ap := AnimationPlayer.new()
	top.add_child(ap)
	var l := AnimationLibrary.new()
	l.add_animation("Scene", an)
	ap.add_animation_library("", l)
	ap.play("Scene")
	ap.seek(an.length * 0.3, true)
	for i in sk.get_bone_count(): sk.set_bone_rest(i, sk.get_bone_pose(i))      # as theirs: no rest to be found in the file
	for c in top.find_children("*", "", true, false): c.owner = top
	return top
func made_up() -> void:
	var at := ProjectSettings.globalize_path("user://")
	for d in ["one", "two"]: DirAccess.make_dir_recursive_absolute(at + "captures/" + d)
	var files := {ohio_t = [0, 0.6, false], mellon = [1, PI, true], mellon_side = [1, -PI * 0.5 + 0.2, false], ohio_spin = [0, 0.0, false, 9.0]}
	for k: String in files: save(capture.callv(files[k]), at + "captures/one/" + k + ".glb")
	# the same name in another folder
	save(capture(0, 0.6, false), at + "captures/two/mellon.glb")
	var run := func (args: Array) -> Array:
		var out := []
		var e := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "make/native.gd", "--"] + args, out, true)
		return [e, out[0]]
	var hero := at + "check_captures.glb"
	var r: Array = run.call([hero, at + "check_body.glb", at + "captures/one", at + "captures/two"])
	say(r[0] == 0 and not "careful" in r[1] and not "ERROR" in r[1], "the converter knows both recorded skeletons by itself")
	if bad > 0: print(r[1])
	var b := Native.new()
	root.add_child(b)
	b.open(hero)
	say(b.acts.size() == 5 and b.acts.has("mellon") and b.acts.has("two_mellon") and "is called two_mellon" in r[1], "five files in, %d movements out; one name in two folders: %s" % [b.acts.size(), ", ".join(b.acts.keys())])
	captured(b, "ohio_t", Source.new(capture.callv(files.ohio_t), self), 0.0)
	captured(b, "mellon", Source.new(capture.callv(files.mellon), self), PI)
	captured(b, "mellon_side", Source.new(capture.callv(files.mellon_side), self), PI * 0.5)
	captured(b, "ohio_spin", Source.new(capture.callv(files.ohio_spin), self), 0.0)      # more turns than hero.txt can say
	captured(b, "two_mellon", Source.new(capture.callv(files.ohio_t), self), 0.0)
	b.free()
	var bad_one := capture(1, 0.0, false)
	var sk: Skeleton3D = bad_one.get_node("Skeleton3D")
	sk.set_bone_name(sk.find_bone("lShin"), "Strange")
	var an: Animation = (bad_one.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation("Scene")
	for i in an.get_track_count(): if String(an.track_get_path(i)).ends_with(":lShin"): an.track_set_path(i, "Skeleton3D:Strange")
	DirAccess.make_dir_recursive_absolute(at + "captures/bad")
	save(bad_one, at + "captures/bad/bad.glb")
	r = run.call([at + "check_bad.glb", at + "check_body.glb", at + "captures/one/mellon.glb", at + "captures/bad/bad.glb"])
	say(r[0] == 1 and "no bone known as calf_l" in r[1] and not "SCRIPT ERROR" in r[1], "a bone that is not found is named, without a script error")
func pose(b: Native) -> Array:
	var l := []
	for i in b.bones.get_bone_count(): l.append(b.bones.get_bone_global_pose(i).basis.get_rotation_quaternion())
	return l
func plays(b: Native) -> void:
	for k: String in b.acts:
		still(b)
		b.actor.play(k, {again = true, from = 0.0, join = 0.0001})
		var way := Vector3.ZERO
		var n := int(Moves.length(k) / DT)
		for i in mini(n, 600): 
			b.step(DT)
			way += b.motion
		var e := Moves.info(k)
		if n <= 600: say(absf(way.length() - Vector2(e.go[0], e.go[1]).length() * b.actor.leg / 0.9) < 0.06, "%s goes as far as it says: %.2f m" % [k, way.length()])
# From anything to anything, full ones and those on 22 bones: no bone may jump.
func joins(b: Native) -> void:
	seed(7)
	var old := Moves.all.keys().filter(func (k: String) -> bool: return not Moves.info(k).has("full") and Moves.info(k).start == "stand" and Moves.info(k).end == "stand")
	b.actor.firm = true
	b.actor.play("idle")
	b.step(DT)
	var worst := 0.0
	var at := ""
	for n in 160:
		var k: String = b.acts.keys()[randi() % b.acts.size()] if n % 2 == 0 else old[randi() % old.size()]
		var was: String = b.actor.clip
		b.actor.play(k, {flip = randf() < 0.3, again = true})
		for i in 10 + randi() % 30:
			var l := pose(b)
			b.step(DT)
			var now := pose(b)
			if i > 1: continue                 # only the join itself; afterwards the movement is as quick as it is
			for j in now.size():
				var x := rad_to_deg((l[j] as Quaternion).angle_to(now[j]))
				if x > worst:
					worst = x
					at = "%s -> %s, %s" % [was, k, b.bones.get_bone_name(j)]
	say(worst < 40.0, "160 joins between old and full ones: at most %.1f degrees in a frame (%s)" % [worst, at])
func mirror(b: Native) -> void:
	still(b)
	var k: String = b.acts.keys()[0]
	var worst := 0.0
	var where := ""
	for f in 10:
		var t := Moves.length(k) * f / 10.0
		var p := []
		for flip in [false, true]:
			b.actor.play(k, {again = true, from = t, join = 0.0001, flip = flip, rate = 0.0})
			for i in 40: b.step(DT)       # until the feet have let go of where they stood
			var d := {}
			for c: String in b.known: d[c] = b.bones.get_bone_global_pose(b.bones.find_bone(b.known[c])).origin
			p.append(d)
		for c: String in p[0]:
			var twin := c.left(-1) + ("r" if c.ends_with("l") else "l") if c[-2] == "_" else c
			if not p[1].has(twin): continue
			var off: float = (p[0][c] * Vector3(-1, 1, 1)).distance_to(p[1][twin])
			if off > worst:
				worst = off
				where = c
	b.actor.play(k, {again = true, flip = false})
	say(worst < 0.03, "%s mirrored, fingers too: %.1f cm off at most (%s)" % [k, worst * 100.0, where])
func stands(b: Native) -> void:
	if b.acts.has("full_walk"): return       # the made-up body swings its legs, it does not walk
	b.actor.firm = true
	b.carry = true
	for k: String in b.acts:
		var e := Moves.info(k)
		if not e.loop or e.speed < 0.3: continue
		b.actor.play(k, {again = true, from = 0.0})
		for i in 30: b.step(DT)
		var slid := 0.0
		var last := b.actor.ankles()
		for i in 240:
			var held := [b.actor._pin[0] != null, b.actor._pin[1] != null]
			b.step(DT)
			var now := b.actor.ankles()
			for s in 2: if held[s] and b.actor._pin[s] != null: slid = maxf(slid, Vector2(now[s].x - last[s].x, now[s].z - last[s].z).length())
			last = now
		say(not e.on.l.is_empty() and not e.on.r.is_empty() and slid < 0.004, "%s: a standing foot moves %.1f mm at most" % [k, slid * 1000.0])
	b.carry = false
	b.global_transform = Transform3D()
# An arm movement over a walk, a grip on top of that.
func over(b: Native) -> void:
	var with: Array = b.acts.keys().filter(func (k: String) -> bool: return b.acts[k].size() > 30)
	if with.is_empty() or b._ex.is_empty(): return
	var k: String = with[-1]
	var tip := b.bones.find_bone(b.known["index_02_r"])
	b.actor.play("walk", {again = true})
	b.actor.over(k, {from = 0.3, rate = 0.0, again = true})
	for i in 60: b.step(DT)
	var want := b.player.get_animation(k).rotation_track_interpolate(b.acts[k][tip], 0.3)
	say(b.bones.get_bone_pose_rotation(tip).angle_to(want) < 0.02, "fingers of %s over an old walk" % k)
	b.grip("r", k, 0.7)
	b.actor.over("")
	for i in 40: b.step(DT)
	want = b.player.get_animation(k).rotation_track_interpolate(b.acts[k][tip], 0.7)
	say(b.bones.get_bone_pose_rotation(tip).angle_to(want) < 0.02, "a grip holds while something else plays")
	b.grip("r")
func tree(b: Native) -> void:
	var k: String = b.acts.keys()[0]
	var l: String = b.acts.keys()[-1]
	var t := AnimationNodeBlendTree.new()
	for q: Array in [["a", k], ["b", l]]:
		var n := AnimationNodeAnimation.new()
		n.animation = q[1]
		t.add_node(q[0], n)
	t.add_node("mix", AnimationNodeBlend2.new())
	t.connect_node("mix", 0, "a")
	t.connect_node("mix", 1, "b")
	t.connect_node("output", 0, "mix")
	b.add_tree("blend", t, k)
	still(b)
	var got := []
	for x in [0.0, 1.0]:
		b.trees.blend.set("parameters/mix/blend_amount", x)
		b.actor.play("blend", {again = true, from = 0.0, join = 0.0001})
		for i in 12: b.step(DT)
		got.append(pose(b))
	var far := 0.0
	for i in got[0].size(): far = maxf(far, (got[0][i] as Quaternion).angle_to(got[1][i]))
	say(far > 0.1, "an AnimationTree blends two movements (%.0f degrees between its ends)" % rad_to_deg(far))
# Blows are told by the same actor.
func blow(b: Native) -> void:
	var foe := Native.Actor.new()
	foe.play("idle")
	foe.place = Transform3D(Basis(), Vector3(0, 0, 0.35))
	foe.step(DT)
	b.actor.play("idle", {again = true})
	b.step(DT)
	var h := Hits.new()
	h.start(b.actor, {hold = "r", low = 0.0, high = 1.0, r = 0.05})
	b.actor.reach.r = [foe.spot(2), 1.0, null]
	var hit := []
	for i in 20:
		b.step(DT)
		hit += h.test([foe], true)
	b.actor.reach = {}
	say(hit.size() == 1, "a blow from a full body lands once")
func speed(b: Native) -> void:
	still(b)
	for k: String in [b.acts.keys()[0], "walk"]:
		b.actor.play(k, {again = true})
		b.step(DT)
		var best := INF
		for r in 5:
			var t := Time.get_ticks_usec()
			for i in 200: b.step(DT)
			best = minf(best, (Time.get_ticks_usec() - t) / 200.0)
		print("     %s: %.0f microseconds a step, %s" % [k, best, "full" if b.acts.has(k) else "22 bones"])
