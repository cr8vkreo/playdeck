extends SceneTree
# Puts movements from anywhere onto one character and writes hero.glb (Godot's
# own animations on every bone, opens in Blender too) and hero.txt (the same on
# our 22 bones, with where the feet stand, how far it goes, how it may be joined).
#   godot --headless --path library -s make/native.gd -- OUT.glb CHARACTER FILE-OR-FOLDER ... [-- settings.json]
# settings.json, all of it optional:
#   {"fps": 30, "rest": "a character of the same skeleton, standing in its T",
#    "clips": {"slash_1": {"file": "Sword And Shield Slash", "loop": false, "turn": true,
#              "walks": false, "from": 0.1, "to": 1.2, "tags": ["slash"], "live": [12, 17], "let": 24}}}
# Without settings every movement in the files comes along under its file's name.
const Native := preload("../play/native.gd")
const Actor := preload("../play/actor.gd")
const Moves := preload("../play/moves.gd")
const Names := preload("../play/names.gd")
var hero: Node3D
var on: Native                      # the character
var rest_from: Skeleton3D
var fps := 30.0
var clips := {}
var raw := PackedByteArray()
var frames := 0
var lib := AnimationLibrary.new()
var wrong := 0
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var set_ := {}
	if a.has("--"):
		set_ = JSON.parse_string(FileAccess.get_file_as_string(a[a.find("--") + 1]))
		a = a.slice(0, a.find("--"))
	if a.size() < 3:
		print("OUT.glb CHARACTER FILE-OR-FOLDER ... [-- settings.json]")
		return quit(2)
	fps = float(set_.get("fps", 30.0))
	hero = load_any(a[1])
	if hero == null: return quit(1)
	root.add_child(hero)            # a skeleton outside the tree does not keep its places up to date
	var sk: Skeleton3D = one(hero, "Skeleton3D")
	var place := face_of(sk, sk_place(sk, hero))
	if size_of(sk) * place.basis.get_scale().x > 5.0:      # centimetres that were never told to be
		place = Transform3D(Basis().scaled(Vector3.ONE * 0.01), Vector3.ZERO) * place
		print("  the character was in centimetres")
	straighten(sk, hero, place)
	on = Native.new()
	root.add_child(on)
	on.bones = sk
	on.fit(sk, Vector3.BACK)
	var lost := Array(Moves.NAMES).filter(func (k: String) -> bool: return not on.known.has(k))
	print("%s: %d bones, %d of our 22 body bones, %d of 30 finger bones%s" % [a[1].get_file(), sk.get_bone_count(), 22 - lost.size(), on.known.size() - 22 + lost.size(), "" if lost.is_empty() else ", without " + ", ".join(lost)])
	if lost.any(func (k: String) -> bool: return not k.begins_with("spine") and not k.begins_with("ball") and not k.begins_with("clav")):
		push_error("this skeleton is not a body I can read")
		return quit(1)
	if set_.has("rest"): rest_from = one(load_any(set_.rest), "Skeleton3D")
	var files := []
	for f: String in a.slice(2):
		if DirAccess.dir_exists_absolute(f):
			for g in DirAccess.get_files_at(f): if g.get_extension().to_lower() in ["fbx", "glb", "gltf"]: files.append(f.path_join(g))
		else: files.append(f)
	files.sort()
	var asked: Dictionary = set_.get("clips", {})
	for f: String in files:
		var mine := {}
		for k: String in asked: if String(asked[k].get("file", k)).to_lower() == f.get_file().get_basename().to_lower(): mine[k] = asked[k]
		if mine.is_empty() and not asked.is_empty() and not set_.get("rest_too", false): continue
		add(f, mine)
	if clips.is_empty():
		push_error("no movements found")
		return quit(1)
	write(a[0])
	print("%d movements, %d frames -> %s" % [clips.size(), frames, a[0]])
	quit(mini(wrong, 1))
# ---- Files -------------------------------------------------------------------
func load_any(path: String) -> Node3D:
	var doc: GLTFDocument = FBXDocument.new() if path.get_extension().to_lower() == "fbx" else GLTFDocument.new()
	var st: GLTFState = FBXState.new() if doc is FBXDocument else GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("cannot read " + path)
		return null
	var n: Node3D = doc.generate_scene(st, fps, false, false)
	# Without a skin nothing says which nodes are bones: then all of them are.
	var sk := one(n, "Skeleton3D")
	if sk == null or not Names.know(sk).has("pelvis"): bonify(n)
	return n
# Every node below becomes a bone, and what moved the nodes moves the bones.
func bonify(top: Node3D) -> void:
	var sk := Skeleton3D.new()
	sk.name = "Bones"
	var of := {}
	var big := {}                   # sizes set on nodes above go into the places below
	for n: Node in top.find_children("*", "Node3D", true, false):
		if n is MeshInstance3D or n is Skeleton3D: continue
		var name_ := String(n.name)
		while sk.find_bone(name_) >= 0: name_ += "_"
		var i := sk.add_bone(name_)
		of[n] = i
		if of.has(n.get_parent()): sk.set_bone_parent(i, of[n.get_parent()])
		var above: float = big.get(n.get_parent(), 1.0)
		var t := (n as Node3D).transform
		big[n] = above * t.basis.get_scale().x
		sk.set_bone_rest(i, Transform3D(t.basis.orthonormalized(), t.origin * above))
	top.add_child(sk)
	sk.owner = top
	sk.reset_bone_poses()
	for ap: AnimationPlayer in top.find_children("*", "AnimationPlayer", true, false):
		var from := ap.get_node(ap.root_node)
		for k in ap.get_animation_list():
			var a := ap.get_animation(k)
			for t in a.get_track_count():
				var n := from.get_node_or_null(NodePath(String(a.track_get_path(t)).get_slice(":", 0)))
				if not of.has(n) or a.track_get_path(t).get_subname_count() > 0: continue
				if a.track_get_type(t) == Animation.TYPE_POSITION_3D: for f in a.track_get_key_count(t): a.track_set_key_value(t, f, a.track_get_key_value(t, f) * big.get(n.get_parent(), 1.0))
				a.track_set_path(t, NodePath("%s:%s" % [from.get_path_to(sk) if from.is_inside_tree() else NodePath("Bones"), sk.get_bone_name(of[n])]))
func one(n: Node, what: String) -> Node:
	var l := n.find_children("*", what, true, false)
	return l[0] if not l.is_empty() else null
func sk_place(sk: Node3D, top: Node) -> Transform3D:
	var t := Transform3D()
	var n: Node = sk
	while n != null and n != top.get_parent():
		if n is Node3D: t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
# Turned so that it looks along +z, upright, in metres.
func face_of(sk: Skeleton3D, t: Transform3D) -> Transform3D:
	var k := Names.know(sk)
	var l := t * sk.get_bone_global_rest(sk.find_bone(k.get("thigh_l", ""))).origin
	var r := t * sk.get_bone_global_rest(sk.find_bone(k.get("thigh_r", ""))).origin
	var x := l - r
	var yaw := -atan2(-x.z, x.x)
	if absf(yaw - snappedf(yaw, PI * 0.5)) < 0.14: yaw = snappedf(yaw, PI * 0.5)      # hips that are not quite even do not turn anybody
	return Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * t
# The skeleton itself takes over how its nodes were scaled and turned.
func straighten(sk: Skeleton3D, top: Node3D, t: Transform3D) -> void:
	var was: Array[Transform3D] = []
	for i in sk.get_bone_count(): was.append(sk.get_bone_global_rest(i))
	rests(sk, t)
	for m: MeshInstance3D in top.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null: continue
		var s := m.skin.duplicate() as Skin
		for j in s.get_bind_count():
			var b := s.get_bind_bone(j) if s.get_bind_name(j) == &"" else sk.find_bone(s.get_bind_name(j))
			if b >= 0: s.set_bind_pose(j, sk.get_bone_global_rest(b).affine_inverse() * t * was[b] * s.get_bind_pose(j))
		m.skin = s
	var n: Node = sk
	while n != null and n != top.get_parent():
		if n is Node3D: (n as Node3D).transform = Transform3D()
		n = n.get_parent()
	sk.reset_bone_poses()
func rests(sk: Skeleton3D, t: Transform3D) -> void:
	var r := t.basis.orthonormalized()
	var big := t.basis.get_scale().x
	for i in sk.get_bone_count():
		var l := sk.get_bone_rest(i)
		if sk.get_bone_parent(i) < 0: l = Transform3D(r * l.basis.orthonormalized(), t * l.origin)
		else: l = Transform3D(l.basis.orthonormalized(), l.origin * big)
		sk.set_bone_rest(i, l)
# ---- One file ----------------------------------------------------------------
func add(path: String, asked: Dictionary) -> void:
	var n := load_any(path)
	if n == null:
		wrong += 1
		return
	var sk: Skeleton3D = one(n, "Skeleton3D")
	var ap: AnimationPlayer = one(n, "AnimationPlayer")
	if sk == null or ap == null:
		print("  skipped, nothing moves in it: ", path.get_file())
		n.free()
		return
	root.add_child(n)
	# A twin of its skeleton that stands straight; the movement is laid on that.
	var twin := Skeleton3D.new()
	for i in sk.get_bone_count(): twin.add_bone(sk.get_bone_name(i))
	for i in sk.get_bone_count():
		twin.set_bone_parent(i, sk.get_bone_parent(i))
		twin.set_bone_rest(i, sk.get_bone_rest(i))
	# Files without a body begin in the first frame, not in a T: how the
	# skeleton stands then comes from a character that has the same one.
	var bare := one(n, "MeshInstance3D") == null
	var t := sk_place(sk, n)
	var from: Skeleton3D = rest_from
	if from == null and bare and same(sk, on.bones) > 0.8: from = on.bones
	if from != null and same(sk, from) > 0.5:
		var big := size_of(sk) * t.basis.get_scale().x / maxf(0.001, size_of(from) * sk_place(from, from.owner if from.owner else from).basis.get_scale().x)
		for i in twin.get_bone_count():
			var j := from.find_bone(sk.get_bone_name(i))
			if j < 0: continue
			var r := from.get_bone_rest(j)
			twin.set_bone_rest(i, Transform3D(r.basis, r.origin * big))
		var place := sk_place(from, from.owner if from.owner else from) if from == rest_from else Transform3D()
		rests(twin, face_of(from, place))
		t = Transform3D(t.basis, Vector3.ZERO)
	else:
		if bare and not stands(twin): print("  careful: %s has no body in it and does not begin in a T; name a character of the same skeleton as \"rest\"" % path.get_file())
		t = face_of(sk, t)
		rests(twin, t)
	var by := Native.new()
	root.add_child(by)
	by.add_child(twin)
	by.bones = twin
	by.fit(twin, Vector3.BACK)
	var many := ap.get_animation_list().size()
	for k in ap.get_animation_list():
		if ap.get_animation(k).get_track_count() == 0 or k == "RESET": continue
		var plain := simple(path.get_file().get_basename() if many == 1 else String(k).get_slice("|", String(k).get_slice_count("|") - 1))
		var jobs := asked if not asked.is_empty() else {plain: {}}
		for name_: String in jobs:
			if jobs[name_].has("take") and jobs[name_].take != String(k): continue
			clip(name_, jobs[name_], sk, ap, k, by, t)
	n.free()
	by.free()
static func simple(s: String) -> String:
	var out := ""
	for c in s.to_lower(): out += c if c in "abcdefghijklmnopqrstuvwxyz0123456789" else "_"
	while "__" in out: out = out.replace("__", "_")
	return out.trim_prefix("_").trim_suffix("_")
func same(a: Skeleton3D, b: Skeleton3D) -> float:
	var hit := 0
	for i in b.get_bone_count(): if a.find_bone(b.get_bone_name(i)) >= 0: hit += 1
	return float(hit) / b.get_bone_count()
func size_of(sk: Skeleton3D) -> float:
	var k := Names.know(sk)
	return sk.get_bone_rest(sk.find_bone(k.calf_l)).origin.length() + sk.get_bone_rest(sk.find_bone(k.foot_l)).origin.length()
func stands(sk: Skeleton3D) -> bool:
	var k := Names.know(sk)
	var at := func (b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(k[b])).origin
	for p: Array in [["thigh_", "calf_"], ["calf_", "foot_"]]:
		var l: Vector3 = (at.call(p[1] + "l") - at.call(p[0] + "l")).normalized()
		var r: Vector3 = (at.call(p[1] + "r") - at.call(p[0] + "r")).normalized()
		if (l * Vector3(-1, 1, 1)).angle_to(r) > 0.09: return false
	return true
# ---- One movement ------------------------------------------------------------
func clip(name_: String, o: Dictionary, sk: Skeleton3D, ap: AnimationPlayer, k: String, by: Native, t: Transform3D) -> void:
	var a := ap.get_animation(k)
	var from: float = o.get("from", 0.0)
	var to: float = minf(o.get("to", a.length), a.length)
	var n := maxi(1, int(round((to - from) * 30.0)))          # frames of the 22 bones
	var m := int(round(n * fps / 30.0))                       # frames of the full one
	var turn_t := t.basis.orthonormalized().get_rotation_quaternion()
	var big := t.basis.get_scale().x
	var hers := on.bones
	# which bone takes from which
	var pairs := []                 # [hers, theirs, ours or -1, finger's lay hers, finger's lay theirs]
	var alike := same(sk, hers) > 0.8
	for i in hers.get_bone_count():
		var j := -1
		for key: String in on.known: if on.known[key] == hers.get_bone_name(i) and by.known.has(key) and Moves.NAMES.find(key) < 0:
			j = sk.find_bone(by.known[key])
			pairs.append([i, j, lay(on, key), lay(by, key), key])
			break
		if j < 0 and alike and on._i.find(i) < 0 and not above_hips(i):
			j = sk.find_bone(hers.get_bone_name(i))
			if j >= 0: pairs.append([i, j, null, null, ""])
	ap.play(k)
	var q: Array[Quaternion] = []
	q.resize(22)
	var out: Array = []             # per frame: [hips, 22 turns, other bones' own poses]
	for f in m + 1:
		ap.seek(minf(from + (to - from) * f / m, a.length), true)
		for i in sk.get_bone_count():
			var r := sk.get_bone_pose_rotation(i)
			var p := sk.get_bone_pose_position(i)
			if sk.get_bone_parent(i) < 0:
				r = turn_t * r
				p = t * p
			else: p *= big
			by.bones.set_bone_pose_rotation(i, r.normalized())
			by.bones.set_bone_pose_position(i, p)
		var hip := by.lib(q)
		var ex := []
		for p: Array in pairs:
			if p[2] == null:
				ex.append((hers.get_bone_rest(p[0]).basis.get_rotation_quaternion() * twin_rest(by, p[1]).inverse() * by.bones.get_bone_pose_rotation(p[1])).normalized())
			else: ex.append((by.bones.get_bone_global_pose(p[1]).basis.get_rotation_quaternion() * (p[3] as Quaternion).inverse() * (p[2] as Quaternion)).normalized())     # as a whole; its own comes below
		out.append([Vector3(hip.x, hip.y - by.actor.raise, hip.z) / by.actor.leg, q.duplicate(), ex])
	# ---- does it go round?
	var off := 0.0
	for i in range(1, 22): off = maxf(off, (out[0][1][i] as Quaternion).angle_to(out[m][1][i]))
	var words := ["idle", "walk", "run", "jog", "sprint", "strafe", "loop", "cycle", "crawl"]
	var loop: bool = o.get("loop", n > 10 and off < (0.45 if words.any(func (w: String) -> bool: return w in name_) else 0.10) and absf(out[0][0].y - out[m][0].y) < 0.06)
	if loop:                        # what is left at the seam goes away over the last fifth
		for i in 22:
			var d: Quaternion = ((out[m][1][i] as Quaternion).inverse() * (out[0][1][i] if i > 0 else Quaternion(Vector3.UP, heading(out[m][1][0]) - heading(out[0][1][0])) * (out[0][1][0] as Quaternion))).normalized()
			for f in range(int(m * 0.8), m + 1): out[f][1][i] = ((out[f][1][i] as Quaternion) * Quaternion().slerp(d, smoothstep(m * 0.8, m, f))).normalized()
		var y: float = out[0][0].y - out[m][0].y
		for f in range(int(m * 0.8), m + 1): out[f][0].y += y * smoothstep(m * 0.8, m, f)
	# ---- the way of the body
	var way: Array[Vector3] = []    # x, z in legs, turn
	var head: Array[float] = [0.0]
	for f in range(1, m + 1): head.append(head[-1] + wrapf(heading(out[f][1][0]) - heading(out[f - 1][1][0]), -PI, PI))
	var turns: bool = o.get("turn", absf(head[m]) > 0.45)
	var goes := Vector3(out[m][0].x - out[0][0].x, 0, out[m][0].z - out[0][0].z)
	var most := 0.0
	for f in m + 1: most = maxf(most, Vector2(out[f][0].x - out[0][0].x, out[f][0].z - out[0][0].z).length())
	var walks: bool = o.get("walks", goes.length() > 0.17 or most > 0.40)
	for f in m + 1:
		var g := float(f) / m
		var w := Vector3.ZERO
		if walks: w = goes * g if loop else Vector3(out[f][0].x - out[0][0].x, 0, out[f][0].z - out[0][0].z)
		var y := 0.0
		if turns:
			if loop: y = head[m] * g
			else:
				var many := 0
				for x in range(maxi(0, f - 4), mini(m, f + 4) + 1):
					y += head[x]
					many += 1
				y = y / many if f > 0 and f < m else head[f]
		way.append(Vector3(w.x, w.z, y))
	for f in range(m, -1, -1): if way[0] != Vector3.ZERO: way[f] -= way[0]
	# ---- on her: the pose without the way
	var x := on.actor
	for f in m + 1:
		var w := way[f]
		var back := Quaternion(Vector3.UP, -w.z)
		out[f][0] = back * (out[f][0] - Vector3(w.x, 0, w.y))
		out[f][1][0] = (back * (out[f][1][0] as Quaternion)).normalized()
		out[f].append(back)
	# ---- on the spot: a step says itself how fast it wants to go
	var feet: Array = []
	for f in m + 1: feet.append(feet_of(x, out[f]))
	var still: bool = loop and not walks and o.get("walks", true)
	if still:
		var low := INF
		for f in m + 1: for s in 2: low = minf(low, feet[f][s].y)
		var sum := Vector3.ZERO
		var many := 0
		for f in range(1, m + 1): for s in 2: if feet[f][s].y < low + 0.045 and feet[f - 1][s].y < low + 0.045:
			sum += feet[f - 1][s] - feet[f][s]
			many += 1
		var v := sum / maxi(1, many) * fps
		v.y = 0.0
		if v.length() > 0.45:
			for f in m + 1: way[f] = Vector3(v.x, v.z, 0) * (f / fps) / 0.9
			walks = true
	# ---- Godot's animation
	var an := Animation.new()
	an.length = m / fps
	an.step = 1.0 / fps
	var path := String(hero.get_path_to(hers)) + ":"
	var tr := {}
	for r: Array in on._order: if r[2] >= 0: tr[r[0]] = track(an, path, hers, r[0])
	for p: Array in pairs: tr[p[0]] = track(an, path, hers, p[0])
	var hips := an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(hips, NodePath(path + hers.get_bone_name(on._i[0])))
	for f in m + 1:
		for i in 22: x.q[i] = out[f][1][i]
		x.hip = out[f][0] * x.leg + Vector3(0, x.raise, 0)
		x._solve()
		hers.reset_bone_poses()
		for e in pairs.size(): if pairs[e][2] == null: hers.set_bone_pose_rotation(pairs[e][0], out[f][2][e])     # what lies between ours is there first
		on._write()
		for r: Array in on._order: if r[2] >= 0: an.rotation_track_insert_key(tr[r[0]], f / fps, hers.get_bone_pose_rotation(r[0]))
		an.position_track_insert_key(hips, f / fps, hers.get_bone_pose_position(on._i[0]))
		for e in pairs.size():
			var p: Array = pairs[e]
			var own: Quaternion = out[f][2][e]
			if p[2] != null:
				var up := hers.get_bone_global_pose(hers.get_bone_parent(p[0])).basis.get_rotation_quaternion()
				own = (up.inverse() * (out[f][3] as Quaternion) * own).normalized()
			hers.set_bone_pose_rotation(p[0], own)
			an.rotation_track_insert_key(tr[p[0]], f / fps, own)
	lib.add_animation(name_, an)
	tell(name_, o, out, way, feet, n, m, loop, walks, pairs.size())
func twin_rest(by: Native, b: int) -> Quaternion: return by.bones.get_bone_rest(b).basis.get_rotation_quaternion()
func above_hips(b: int) -> bool:
	var h := on._i[0]
	while h >= 0:
		if h == b: return true
		h = on.bones.get_bone_parent(h)
	return false
func track(an: Animation, path: String, sk: Skeleton3D, b: int) -> int:
	var i := an.add_track(Animation.TYPE_ROTATION_3D)
	an.track_set_path(i, NodePath(path + sk.get_bone_name(b)))
	return i
# How a finger bone is turned when the hand lies flat in the T, the finger straight.
func lay(rig: Native, key: String) -> Quaternion:
	var sk := rig.bones
	var b := sk.find_bone(rig.known[key])
	var h := 9 if key.ends_with("l") else 13
	var rest := sk.get_bone_global_rest(b)
	var hand := sk.get_bone_global_rest(rig._i[h])
	var flat: Quaternion = rig._post[h] * hand.basis.get_rotation_quaternion().inverse()
	var k := int(key.get_slice("_", 1))
	var next := key.replace("_%02d_" % k, "_%02d_" % (k + 1))
	var last := key.replace("_%02d_" % k, "_%02d_" % (k - 1))
	var way := Vector3.ZERO
	if rig.known.has(next): way = sk.get_bone_global_rest(sk.find_bone(rig.known[next])).origin - rest.origin
	elif rig.known.has(last): way = rest.origin - sk.get_bone_global_rest(sk.find_bone(rig.known[last])).origin
	if way.length() < 0.0001: return flat * rest.basis.get_rotation_quaternion()
	var x: Vector3 = rig.POINT[h]
	var want := x if not key.begins_with("thumb") else Vector3(x.x * 0.70, -0.25, 0.67).normalized()
	return (Quaternion((flat * way).normalized(), want) * flat * rest.basis.get_rotation_quaternion()).normalized()
static func heading(q: Quaternion) -> float:
	var f := q * Vector3.BACK
	return atan2(f.x, f.z)
# Both ankles, on the body of 1.80 m, without the way.
func feet_of(x: RefCounted, o: Array) -> Array:
	for i in 22: x.q[i] = o[1][i]
	x.hip = o[0] * x.leg
	x._solve()
	return [x.at[16] * 0.9 / x.leg, x.at[20] * 0.9 / x.leg, x.at[5] * 0.9 / x.leg, x.turn[3] * Vector3.UP, x.turn[3] * Vector3.BACK]
# ---- What is known about it, as in the other files of the library --------------
func tell(name_: String, o: Dictionary, out: Array, way: Array, feet: Array, n: int, m: int, loop: bool, walks: bool, fingers: int) -> void:
	var at := func (f: int) -> int: return mini(m, int(round(f * fps / 30.0)))
	var world := func (f: int, s: int) -> Vector3:
		var w: Vector3 = way[at.call(f)]
		return (feet[at.call(f)][s] as Vector3).rotated(Vector3.UP, w.z) + Vector3(w.x, 0, w.y) * 0.9
	var on_ := {}
	for s in 2:
		var low := INF
		for f in n + 1: low = minf(low, feet[at.call(f)][s].y)
		var l := []
		if low < 0.20:
			var began := -1
			for f in n + 2:
				var yes := false
				if f <= n:
					var a: int = maxi(0, f - 1)
					var b: int = mini(n, f + 1)
					var v: Vector3 = (world.call(b, s) - world.call(a, s)) * 30.0 / maxi(1, b - a)
					yes = feet[at.call(f)][s].y < minf(low + 0.05, 0.16) and v.length() < 0.55
				if yes and began < 0: began = f
				if not yes and began >= 0:
					if f - began >= 3: l.append([began, f - 1])
					began = -1
		on_["lr"[s]] = l
	var last: Vector3 = way[m]
	var goes := Vector2(last.x, last.y) * 0.9
	var hip_low := INF
	var hip_high := 0.0
	for f in out:
		hip_low = minf(hip_low, f[0].y * 0.9)
		hip_high = maxf(hip_high, f[0].y * 0.9)
	var sec := n / 30.0
	var e := {at = frames, n = n + 1, tags = Array(name_.split("_")), loop = loop, sec = snappedf(sec, 0.001), go = [snappedf(goes.x, 0.001), snappedf(goes.y, 0.001)], yaw = snappedf(last.z, 0.001), on = on_,
		start = posture(out[0], feet[0]), end = posture(out[m], feet[m]), low = snappedf(hip_low, 0.01), high = snappedf(hip_high, 0.01), src = "full", full = true}
	e["in"] = 0.0
	e["out"] = 0.0
	if loop: e.speed = snappedf(goes.length() / sec, 0.01)
	for k: String in o: if not k in ["file", "take", "loop", "turn", "walks", "from", "to"]: e[k] = o[k]
	var f6 := PackedByteArray()
	f6.resize((n + 1) * 6)
	var sum := PackedInt32Array()
	sum.resize(72)
	for f in n + 1:
		var p: Array = out[at.call(f)]
		for s in 2: for c in 3: f6.encode_s8(f * 6 + s * 3 + c, clampi(roundi(feet[at.call(f)][s][c] / 0.02), -127, 127))
		var w: Vector3 = way[at.call(f)]
		var hip: Vector3 = (p[0] as Vector3).rotated(Vector3.UP, w.z) + Vector3(w.x, 0, w.y)
		var now := [hip.x * 3000.0, hip.y * 3000.0, hip.z * 3000.0, w.x * 3000.0, w.y * 3000.0, w.z * 5000.0]
		for i in 22:
			var q: Quaternion = p[1][i]
			if i == 0: q = (Quaternion(Vector3.UP, w.z) * q).normalized()
			if q.w < 0.0: q = -q
			now.append_array([q.x * 32767.0, q.y * 32767.0, q.z * 32767.0])
		var o_ := raw.size()
		raw.resize(o_ + 144)
		for c in 72:
			var v := clampi(roundi(now[c]), -32768, 32767)
			raw.encode_s16(o_ + c * 2, wrapi(v - sum[c], -32768, 32768))
			sum[c] = v
	e.feet = Marshalls.raw_to_base64(f6)
	frames += n + 1
	clips[name_] = e
	print("  %-34s %5.2f s  %s%s%s, %d finger and other bones" % [name_, sec, "loop" if loop else "once", ", goes %.2f m" % goes.length() if walks else "", ", turns %d" % roundi(rad_to_deg(last.z)) if absf(last.z) > 0.02 else "", fingers])
func posture(o: Array, f: Array) -> String:
	var hip: float = o[0].y * 0.9
	if minf(f[0].y, f[1].y) > 0.36: return "air"
	if hip < 0.38 and f[3].y < 0.55: return "back" if f[4].y > 0.5 else "face" if f[4].y < -0.5 else "side"
	return "upside" if f[3].y < -0.2 else "floor" if hip < 0.30 else "low" if hip < 0.62 else "stand"
func write(path: String) -> void:
	on.bones.reset_bone_poses()
	for a in hero.find_children("*", "AnimationPlayer", true, false): a.free()
	# Bones no skin names are no bones in a .glb: the first skin names them all.
	for m: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null: continue
		var sk := on.bones
		var has := {}
		for j in m.skin.get_bind_count(): has[m.skin.get_bind_bone(j) if m.skin.get_bind_name(j) == &"" else sk.find_bone(m.skin.get_bind_name(j))] = true
		for i in sk.get_bone_count():
			if has.has(i): continue
			m.skin.add_bind(i, sk.get_bone_global_rest(i).affine_inverse())
			if m.skin.get_bind_name(0) != &"": m.skin.set_bind_name(m.skin.get_bind_count() - 1, sk.get_bone_name(i))
		break
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	hero.add_child(ap)
	ap.owner = hero
	ap.add_animation_library("", lib)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	st.bake_fps = fps
	if doc.append_from_scene(hero, st) != OK or doc.write_to_filesystem(st, path) != OK:
		push_error("cannot write " + path)
		return quit(1)
	var f := FileAccess.open(path.get_basename() + ".txt", FileAccess.WRITE)
	f.store_line(JSON.stringify({family = "full", width = 72, fps = fps, clips = clips}))
	f.store_line(Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE)))
