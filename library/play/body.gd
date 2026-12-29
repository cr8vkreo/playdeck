extends Node3D
# Puts an actor on a skeleton, whichever it is: a rig with the library's own
# bone names, one with other names (map them), arms down or arms out. The body
# looks along its own -z, as things do in Godot.
#
#   var b := Body.new(); add_child(b); b.setup(skeleton)
#   b.actor.play("walk"); every frame b.step(delta)
#   b.motion / b.spin: how far it went, for the game's own mover to use; or
#   b.carry = true and it moves itself.
const Actor := preload("actor.gd")
const N := 22
const ROUND := Quaternion(0, 1, 0, 0)      # the library looks along +z
var actor := Actor.new()
var bones: Skeleton3D
var carry := false
var motion := Vector3.ZERO                 # of the last step, in the world
var spin := 0.0
var things := {}                           # "r"/"l" -> [node, how it sits in the hand, scale kept]
var _i := PackedInt32Array()               # the skeleton's bone for each of ours, or -1
var _pre: Array[Quaternion] = []
var _post: Array[Quaternion] = []
var _hip_post := Quaternion()
var _hip_up := Transform3D()
const POINT := [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT,
	Vector3.DOWN, Vector3.DOWN, Vector3(0, -0.4801, 0.8772), Vector3.BACK, Vector3.DOWN, Vector3.DOWN, Vector3(0, -0.4801, 0.8772), Vector3.BACK]
# `map`: our bone name -> theirs, where they differ. `roll`: how far a bone is
# turned about its own length on this rig, by our name (radians), for rigs
# whose knees and elbows bend round another axis; `ahead`: which way the
# skeleton itself looks when at rest, in its own space.
func setup(skeleton: Skeleton3D, map := {}, roll := {}, ahead := Vector3.FORWARD) -> void:
	bones = skeleton
	var face := Quaternion(Vector3.UP, atan2(ahead.x, ahead.z))     # library space -> the skeleton's
	var away := face.inverse()
	_i.resize(N)
	_pre.resize(N)
	_post.resize(N)
	var place: Array[Vector3] = []
	place.resize(N)
	var rest: Array[Quaternion] = []
	rest.resize(N)
	var std: Array[Quaternion] = []        # how each of their bones is turned in our T
	std.resize(N)
	var bend: Array[Quaternion] = []       # from their rest to our T
	bend.resize(N)
	for i in N:
		_i[i] = bones.find_bone(map.get(Actor.Moves.NAMES[i], Actor.Moves.NAMES[i]))
		if _i[i] >= 0:
			var g := bones.get_bone_global_rest(_i[i])
			place[i] = away * g.origin
			rest[i] = away * g.basis.get_rotation_quaternion()
	var next := [-1, 2, 3, 4, 5, -1, -1, 8, 9, -1, -1, 12, 13, -1, 15, 16, 17, -1, 19, 20, 21, -1]
	for i in N:
		var p: int = Actor.UP[i]
		if _i[i] < 0: continue
		var b := Quaternion()
		if next[i] >= 0 and _i[next[i]] >= 0 and i >= 6:
			var way := place[next[i]] - place[i]
			if way.length() > 0.001: b = Quaternion(way.normalized(), POINT[i].normalized())
		elif i == 9 or i == 13 or i == 17 or i == 21: b = bend[p]
		if i == 9 or i == 13:
			var way := place[i] - place[p]
			b = Quaternion(way.normalized(), POINT[i])
		if i == 17 or i == 21: b = Quaternion()
		b = Quaternion(POINT[i].normalized(), roll.get(Actor.Moves.NAMES[i], 0.0)) * b
		bend[i] = b
		std[i] = (b * rest[i]).normalized()
	for i in N:
		if _i[i] < 0: continue
		var p: int = Actor.UP[i]
		while p >= 0 and _i[p] < 0: p = Actor.UP[p]
		var up := bones.get_bone_parent(_i[i])
		if p < 0:
			_hip_up = bones.get_bone_global_rest(up).affine_inverse() if up >= 0 else Transform3D()
			_pre[i] = _hip_up.basis.get_rotation_quaternion() * face
		else:
			# bones of theirs that we do not have keep still against ours
			var between := bones.get_bone_global_rest(_i[p]).basis.get_rotation_quaternion().inverse() * (bones.get_bone_global_rest(up).basis.get_rotation_quaternion())
			_pre[i] = (std[p] * between).inverse()
			actor.off[i] = bend[p] * (place[i] - place[p])
		_post[i] = std[i]
	actor.leg = (actor.off[15].length() + actor.off[16].length() + actor.off[19].length() + actor.off[20].length()) * 0.5
	var sole := minf(place[16].y, place[20].y) - _floor_of()
	actor.raise = sole - 0.077 * actor.leg / 0.9
	_face = face
var _face := Quaternion()
var sole_at := 0.0                        # where the floor is in the skeleton's rest pose
func _floor_of() -> float: return sole_at
func step(dt: float) -> void:
	if riding: _sit()
	actor.place = global_transform * Transform3D(Basis(ROUND), Vector3.ZERO)
	actor.step(dt)
	motion = global_transform.basis * (ROUND * actor.moved)
	spin = actor.turned
	if carry:
		global_position += motion
		rotate_y(spin)
		actor.place = global_transform * Transform3D(Basis(ROUND), Vector3.ZERO)
	show_pose()
# Goes with something: a horse's seat(), a motorcycle. Call it every frame with
# where the thing stands; what is played says where on it he is.
var _on := Transform3D()
var riding := false
func mount(frame: Transform3D) -> void:
	_on = frame
	carry = false
	if riding: return
	riding = true
	_sit(true)
func _sit(keep := false) -> void:
	global_transform = _on * Transform3D(Basis(), ROUND * actor.clip_place())
	if keep: actor.reframe(global_transform * Transform3D(Basis(ROUND), Vector3.ZERO))
# Back on his own feet, where and as he stands.
func dismount() -> void:
	riding = false
	carry = true
	var a := actor.place * actor.at[0]
	var f := actor.place.basis * (actor.turn[0] * Vector3.BACK)
	global_transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), Vector3(a.x, _on.origin.y, a.z))
	actor.reframe(global_transform * Transform3D(Basis(ROUND), Vector3.ZERO))
func show_pose() -> void:
	if bones == null: return
	_write()
	_hold()
func _write() -> void:
	# the skeleton may stand turned or scaled under the body
	var carry_ := Quaternion()
	for i in N:
		if _i[i] < 0:
			carry_ = carry_ * actor.q[i]
			continue
		bones.set_bone_pose_rotation(_i[i], (_pre[i] * carry_ * actor.q[i] * _post[i]).normalized())
		carry_ = Quaternion()
	bones.set_bone_pose_position(_i[0], _hip_up * (_face * actor.at[0]))
func _hold() -> void:
	for s: String in things:
		var t: Array = things[s]
		if t.size() > 2:                       # strapped to a bone of theirs
			(t[0] as Node3D).global_transform = bones.global_transform * bones.get_bone_global_pose(t[2]) * (t[1] as Transform3D)
			continue
		var h := 9 if s == "l" else 13
		(t[0] as Node3D).global_transform = actor.place * Transform3D(Basis(actor.turn[h]), actor.at[h]) * (t[1] as Transform3D)
# Straps something to a bone, as a shield to the forearm. `sits` is seen from
# the skeleton's own bone.
func strap(side: String, thing: Node3D, bone: String, sits: Transform3D) -> void:
	hold(side, thing)
	things[side] = [thing, sits, bones.find_bone(bone)]
# Gives something into a hand. `sits` places it: its grip at the origin and
# its length along +y by default; blades then point out on the thumb's side.
func hold(side: String, thing: Node3D, sits := Transform3D()) -> void:
	if things.has(side) and things[side][0] != thing: things[side][0].queue_free()
	if thing == null:
		things.erase(side)
		return
	if thing.get_parent() == null: add_child(thing)
	thing.top_level = true
	var x := 0.085 if side == "l" else -0.085
	# +y of the thing along +z of the hand, its edge (+z of the thing) to the knuckles
	var b := Basis(Vector3(0, 1, 0) * (1.0 if side == "l" else -1.0), Vector3(0, 0, 1), Vector3(signf(x), 0, 0))
	things[side] = [thing, Transform3D(b, Vector3(x, -0.022, 0.0)) * sits]
