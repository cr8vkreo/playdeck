extends "body.gd"
# A character with all of its bones, played by Godot's own AnimationPlayer or
# AnimationTree, with our joins, feet, aim, reach and blows on top.
#
#   var b := Native.new(); add_child(b); b.open("res://hero.glb")
#   b.actor.play("reload"); every frame b.step(delta); position += b.motion
#
# hero.glb and hero.txt come from tools/library/native.sh. Everything GUIDE.md
# says about an actor holds here too, and movements from moves.txt mix with
# full ones freely.
#   b.grip("r", "sword_idle")         the fingers of a hand as in that movement; grip("r") lets go
#   b.add_tree("move", node, "walk")  any AnimationTree node as one more movement
const Names := preload("names.gd")
const Full := preload("native_actor.gd")
const Moves := Actor.Moves
static var kept := {}                # file -> its scene, read once
var model: Node3D
var player: AnimationPlayer
var acts := {}                       # movements this character has in full: name -> its bones that move
var trees := {}                      # name -> AnimationTree
var known := {}                      # our bone name -> theirs
var ease_act := ""                   # hands hang as in this movement when nothing says otherwise
var _order := []                     # [bone, the row of its parent or -1, which of ours or -1]
var _up: Array[Quaternion] = []      # what stands above a bone without a row
var _back: Array[Quaternion] = []
var _g: Array[Quaternion] = []
var _t: Array[Quaternion] = []
var _ex := PackedInt32Array()        # all the other bones that move: fingers, hair, cloth
var _ex_of := PackedInt32Array()     # the bone of ours each hangs on
var _ex_twin := PackedInt32Array()
var _ex_a: Array[Quaternion] = []    # how its parent, and it itself, are turned at rest
var _ex_b: Array[Quaternion] = []
var _ex_pose := [[], []]             # now, for the body and for what lies over it
var _ex_ease: Array[Quaternion] = []
var _ex_seen: Array[Quaternion] = []
var _ex_left: Array[Quaternion] = []
var _grips := {}
var _inv_face := Quaternion()
var _mid := Vector3.ZERO
var _tree_at := {}
func _init() -> void:
	var a := Full.new()
	a.rig = self
	actor = a
func open(path: String) -> bool:
	if not kept.has(path):
		var side := path.get_basename() + ".txt"
		var fps := 30.0
		if FileAccess.file_exists(side):
			Moves.open(side)
			var f := FileAccess.open(side, FileAccess.READ)
			fps = float(JSON.parse_string(f.get_line()).get("fps", 30.0))
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_buffer(FileAccess.get_file_as_bytes(path), "", st) != OK:
			push_error("cannot read " + path)
			return false
		var n := doc.generate_scene(st, fps, false, false)
		var p := PackedScene.new()
		p.pack(n)
		n.free()
		kept[path] = p
	take(kept[path].instantiate())
	return true
# A character that is loaded already.
func take(character: Node3D) -> void:
	model = character
	add_child(model)
	var all := model.find_children("*", "AnimationPlayer", true, false)
	player = all[0] if not all.is_empty() else AnimationPlayer.new()
	if all.is_empty(): model.add_child(player)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	fit(sk, Vector3.BACK)
	# our bodies look along -z
	model.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * model.transform
	for k in player.get_animation_list():
		if not Moves.has(k): continue
		var a := player.get_animation(k)
		var mine := {}
		for i in a.get_track_count(): mine[bones.find_bone(a.track_get_path(i).get_concatenated_subnames())] = i
		acts[k] = mine
	_others()
	actor.play("idle" if Moves.has("idle") else acts.keys()[0]) if not acts.is_empty() or Moves.has("idle") else null
# Learns a skeleton: which bone is which and how each stands in our T.
func fit(sk: Skeleton3D, ahead: Vector3) -> void:
	known = Names.know(sk)
	setup(sk, known, {}, ahead)
	_inv_face = _face.inverse()
	# Palms: with the knuckles known, a hand is laid flat in the T whatever way the arms hung.
	for s: String in ["l", "r"]:
		var h := 9 if s == "l" else 13
		var a := sk.find_bone(known.get("index_01_" + s, "?"))
		var b := sk.find_bone(known.get("pinky_01_" + s, "?"))
		if _i[h] < 0 or a < 0 or b < 0: continue
		var rest := _inv_face * sk.get_bone_global_rest(_i[h]).basis.get_rotation_quaternion()
		var line := (_post[h] * rest.inverse()) * (_inv_face * (sk.get_bone_global_rest(a).origin - sk.get_bone_global_rest(b).origin))
		var x: Vector3 = POINT[h]
		line -= x * line.dot(x)
		if line.length() > 0.005: _post[h] = (Quaternion(x, line.normalized().signed_angle_to(Vector3.BACK, x)) * _post[h]).normalized()
	_mid = (actor.off[14] + actor.off[18]) * 0.5
	var need := {}
	for i in N:
		var b := _i[i]
		while b >= 0:
			need[b] = true
			b = sk.get_bone_parent(b)
	var row := {}
	_order = []
	_up = []
	for b in sk.get_bone_count():         # Godot keeps no order: parents first, by hand
		_row(b, sk, need, row)
	_back.resize(N)
	for i in N: _back[i] = _post[i].inverse()
	_g.resize(_order.size())
	_t.resize(N)
func _row(b: int, sk: Skeleton3D, need: Dictionary, row: Dictionary) -> void:
	if row.has(b) or not need.has(b): return
	var p := sk.get_bone_parent(b)
	if p >= 0: _row(p, sk, need, row)
	row[b] = _order.size()
	_order.append([b, row.get(p, -1), _i.find(b)])
func _others() -> void:
	var moves_ := {}
	for k: String in acts: for b: int in acts[k]: if b >= 0 and _i.find(b) < 0: moves_[b] = true
	_ex = PackedInt32Array(moves_.keys())
	var told := []
	for b in _ex: told.append(Names.read(bones.get_bone_name(b)))
	for b in _ex:
		var up := bones.get_bone_parent(b)
		_ex_a.append(_inv_face * (bones.get_bone_global_rest(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion()))
		_ex_b.append(_inv_face * bones.get_bone_global_rest(b).basis.get_rotation_quaternion())
		while up >= 0 and _i.find(up) < 0: up = bones.get_bone_parent(up)
		_ex_of.append(maxi(0, _i.find(up)))
		# the same on the other side; what is in the middle is its own twin
		var mine: Array = told[_ex_a.size() - 1]
		_ex_twin.append(told.find([mine[0], {l = "r", r = "l"}.get(mine[1], "")]))
	for l: Array in [_ex_pose[0], _ex_pose[1], _ex_ease, _ex_seen, _ex_left]:
		l.resize(_ex.size())
		l.fill(Quaternion())
	for i in _ex.size(): _ex_ease[i] = bones.get_bone_rest(_ex[i]).basis.get_rotation_quaternion()
	for k: String in acts:
		if ease_act == "" and "idle" in k and not _ex.is_empty() and acts[k].has(_ex[0]): ease_act = k
	if ease_act != "": relax(ease_act)
# Hands hang as in this moment of a movement whenever the one playing says nothing about fingers.
func relax(act: String, t := 0.0) -> void:
	ease_act = act
	var a := player.get_animation(act)
	for i in _ex.size(): if acts[act].has(_ex[i]): _ex_ease[i] = a.rotation_track_interpolate(acts[act][_ex[i]], t)
# The fingers of one hand stay as they are at a moment of a movement, whatever
# else plays: round a hilt, on a trigger. `much` from 0 to 1. Without a movement: free again.
func grip(side: String, act := "", t := 0.0, much := 1.0) -> void:
	if act == "" or much <= 0.0:
		_grips.erase(side)
		return
	var h := 9 if side == "l" else 13
	var a := player.get_animation(act)
	var l := []
	for i in _ex.size(): if _ex_of[i] == h and acts[act].has(_ex[i]): l.append([i, a.rotation_track_interpolate(acts[act][_ex[i]], t)])
	_grips[side] = [l, much]
# Anything Godot's AnimationTree can do, as one more movement: a blend space, a
# state machine, a blend tree. `like` names the movement whose feet, length and
# way it has. Its parameters: trees[name].set("parameters/...", value)
func add_tree(name_: String, node: AnimationRootNode, like: String) -> AnimationTree:
	var t := AnimationTree.new()
	t.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	t.tree_root = node
	model.add_child(t)
	t.anim_player = t.get_path_to(player)
	t.root_node = t.get_path_to(player.get_node(player.root_node))
	t.active = true
	trees[name_] = t
	acts[name_] = acts[like]
	var e: Dictionary = Moves.info(like).duplicate()
	e.name = name_
	Moves.all[name_] = e
	Moves.ready_made[name_] = Moves.frames(like)
	return t
# ---- Reading a pose that Godot has made --------------------------------------
func read(act: String, t: float, flip: bool, out: Array[Quaternion], layer: int) -> Vector3:
	var long := Moves.length(act)
	if trees.has(act):
		var last: float = _tree_at.get(act, t)
		var by := t - last
		if by < -long * 0.5: by += long
		(trees[act] as AnimationTree).advance(clampf(by, 0.0, 0.1))
		_tree_at[act] = t
	else:
		if player.assigned_animation != act: player.assigned_animation = act
		player.seek(fposmod(t, long) if Moves.info(act).loop else clampf(t, 0.0, long), true)
	var hip := lib(out)
	var e: Array = _ex_pose[layer]
	var has: Dictionary = acts[act]
	for i in _ex.size(): e[i] = bones.get_bone_pose_rotation(_ex[i]) if has.has(_ex[i]) else _ex_ease[i]
	if not flip: return hip
	var q := out.duplicate()
	for i in N: out[Moves.SWAP[i]] = Quaternion(q[i].x, -q[i].y, -q[i].z, q[i].w)
	var was: Array = e.duplicate()
	for i in _ex.size():
		var j := _ex_twin[i]
		if j < 0: continue
		var d: Quaternion = _ex_a[j] * (was[j] as Quaternion) * _ex_b[j].inverse()
		e[i] = (_ex_a[i].inverse() * Quaternion(d.x, -d.y, -d.z, d.w) * _ex_b[i]).normalized()
	return Vector3(-hip.x, hip.y, hip.z)
# The skeleton as it stands, told in our own bones; back come the hips.
func lib(out: Array[Quaternion]) -> Vector3:
	for r in _order.size():
		var o: Array = _order[r]
		var g := bones.get_bone_pose_rotation(o[0])
		if o[1] >= 0: g = _g[o[1]] * g
		_g[r] = g
		if o[2] >= 0: _t[o[2]] = (_inv_face * g * _back[o[2]]).normalized()
	for i in N:
		var p: int = Actor.UP[i]
		if _i[i] < 0: _t[i] = _t[p] if p >= 0 else Quaternion()
		out[i] = (_t[p].inverse() * _t[i]).normalized() if p >= 0 else _t[i]
	var b := _i[0]
	var at := bones.get_bone_pose_position(b)
	at = _hip_up.affine_inverse() * at
	return _inv_face * at + out[0] * _mid
func at_ease(layer: int) -> void:
	for i in _ex.size(): _ex_pose[layer][i] = _ex_ease[i]
func lay_over(mask: int) -> void:
	for i in _ex.size(): if mask & (1 << _ex_of[i]): _ex_pose[0][i] = _ex_pose[1][i]
func join() -> void:
	for i in _ex.size(): _ex_left[i] = (_ex_seen[i] * (_ex_pose[0][i] as Quaternion).inverse()).normalized()
# ---- Writing it back ---------------------------------------------------------
func _write() -> void:
	var w: float = (actor as Full).left_of_join()
	var e: Array = _ex_pose[0]
	if w > 0.0: for i in _ex.size(): e[i] = Quaternion().slerp(_ex_left[i], w) * (e[i] as Quaternion)
	for s: String in _grips: for g: Array in _grips[s][0]: e[g[0]] = (e[g[0]] as Quaternion).slerp(g[1], _grips[s][1])
	for i in _ex.size():
		bones.set_bone_pose_rotation(_ex[i], e[i])
		_ex_seen[i] = e[i]
	for r in _order.size():
		var o: Array = _order[r]
		var p := _g[o[1]] if o[1] >= 0 else Quaternion()
		if o[2] < 0:
			_g[r] = p * bones.get_bone_pose_rotation(o[0])
			continue
		_g[r] = _face * actor.turn[o[2]] * _post[o[2]]
		bones.set_bone_pose_rotation(o[0], (p.inverse() * _g[r]).normalized())
	bones.set_bone_pose_position(_i[0], _hip_up * (_face * actor.at[0]))
