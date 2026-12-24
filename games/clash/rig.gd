extends RefCounted
# How a body is held, seen as if looking right; motion.gd says more.
const NONE := Quaternion.IDENTITY
var hip := Vector3.ZERO
var b: Array = [NONE, NONE, NONE, NONE, NONE]      # hip, belly, chest, neck, head
var hand: Array = [Vector3.ZERO, Vector3.ZERO]     # from the shoulder
var elbow: Array = [Vector3.DOWN, Vector3.DOWN]    # which way it points
var palm: Array = [NONE, NONE]                     # turn of the hand, and how
var held: Array = [0.0, 0.0]                       # much of it is captured
var curl: Array = [0.8, 0.8]
var flat: Array = [0.0, 0.0]                       # palms forward, by hand
var foot: Array = [Vector3.ZERO, Vector3.ZERO]
var knee: Array = [Vector3.RIGHT, Vector3.RIGHT]
var sole: Array = [NONE, NONE]
var set_: Array = [0.0, 0.0]
var toe: Array = [0.0, 0.0]
var roll := 0.0
var yaw := 0.0
func copy():
	var o = get_script().new()
	o.toward(self, 1.0)
	return o
func toward(o, k: float):
	if k <= 0.0: return
	roll = lerpf(o.roll + wrapf(roll - o.roll, -PI, PI), o.roll, k)
	yaw = lerpf(o.yaw + wrapf(yaw - o.yaw, -PI, PI), o.yaw, k)
	hip = hip.lerp(o.hip, k)
	for i in 5: b[i] = turn(b[i], o.b[i], k)
	for i in 2:
		hand[i] = around(hand[i], o.hand[i], k)
		elbow[i] = (elbow[i] as Vector3).lerp(o.elbow[i], k)
		palm[i] = o.palm[i] if held[i] < 0.02 else (palm[i] if o.held[i] < 0.02 else turn(palm[i], o.palm[i], k))
		held[i] = lerpf(held[i], o.held[i], k)
		curl[i] = lerpf(curl[i], o.curl[i], k)
		flat[i] = lerpf(flat[i], o.flat[i], k)
		foot[i] = hip + around(foot[i] - hip, o.foot[i] - hip, k)
		knee[i] = (knee[i] as Vector3).lerp(o.knee[i], k)
		sole[i] = o.sole[i] if set_[i] < 0.02 else (sole[i] if o.set_[i] < 0.02 else turn(sole[i], o.sole[i], k))
		set_[i] = lerpf(set_[i], o.set_[i], k)
		toe[i] = lerpf(toe[i], o.toe[i], k)

static func turn(a: Quaternion, b_: Quaternion, k: float) -> Quaternion:
	if a.dot(b_) < 0.0: b_ = -b_
	return Quaternion(lerpf(a.x, b_.x, k), lerpf(a.y, b_.y, k), lerpf(a.z, b_.z, k), lerpf(a.w, b_.w, k)).normalized()

# Round the joint, not straight through the body.
static func around(a: Vector3, b_: Vector3, k: float) -> Vector3:
	var la := a.length()
	var lb := b_.length()
	if la < 0.03 or lb < 0.03 or a.dot(b_) < -0.95 * la * lb: return a.lerp(b_, k)
	return (a / la).slerp(b_ / lb, k) * lerpf(la, lb, k)

