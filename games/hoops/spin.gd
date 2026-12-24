extends RefCounted
# How the ball is turned. In a hand it turns with the hand and not by itself;
# let go it keeps the turn it was given; the floor, the iron and the glass
# change it (world.gd, rub) as they do with a real one.
const R := 0.121
const UP := Vector3.UP
var q := Quaternion.IDENTITY
var w := Vector3.ZERO            # radians a second, in the world
var _hand := -1
var _in := Quaternion.IDENTITY   # the ball as the hand sees it
var _was := Quaternion.IDENTITY
var _p := Vector3.ZERO
var _low := false
# square: he turns it in his hands so that the seams lie across, before a shot.
# hands: [[which, how it is turned], …] those that touch the ball now.
func step(ball: Dictionary, p: Vector3, hands: Array, dt: float, square: Variant = null) -> void:
	var v := (p - _p) / maxf(dt, 0.001); _p = p
	if ball.mode == "held" and not hands.is_empty():
		var h: Array = hands[0]
		for k: Array in hands: if k[0] == _hand: h = k
		if h[0] != _hand: _hand = h[0]; _in = h[1].inverse() * q; _was = h[1]
		# a hand that swings round quickly lets the ball slip a little, it does not whip it round
		var to_: Quaternion = (h[1] * _in).normalized(); var gap := q.angle_to(to_)
		if gap > 10.0 * dt: q = q.slerp(to_, 10.0 * dt / gap).normalized(); _in = h[1].inverse() * q
		else: q = to_
		if square != null:
			var to: Quaternion = square; var near := to
			for k in 4: var c := to * Quaternion(Vector3.RIGHT, k * PI * 0.5); near = c if absf(c.dot(q)) > absf(near.dot(q)) else near
			q = q.slerp(near, 1.0 - exp(-9.0 * dt)).normalized(); _in = h[1].inverse() * q
		var d: Quaternion = (h[1] * _was.inverse()).normalized(); if d.w < 0.0: d = -d
		_was = h[1]; w = w.lerp((d.get_axis() * d.get_angle() / maxf(dt, 0.001)).limit_length(5.0) if d.get_angle() > 0.0005 else Vector3.ZERO, 0.3)
		return
	_hand = -1
	if ball.mode != "held": w = ball.get("w", Vector3.ZERO)
	else:
		# between hand and floor: a little of the way it goes, taken up from the ground
		var low := p.y < R + 0.05
		if low and not _low: w = w * 0.5 + (UP.cross(Vector3(v.x, 0, v.z)) / R * 0.12).limit_length(6.0)
		_low = low
	if w.length() > 0.05: q = (Quaternion(w.normalized(), w.length() * dt) * q).normalized()
