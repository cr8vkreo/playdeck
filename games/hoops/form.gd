extends RefCounted
# The jump shot, told once: where the ball is, what each hand does on it, and
# how the legs and the trunk go with it. Dip, up past the chest while the legs
# push, set over the brow with the elbow under it, then arm and wrist go
# through and stay there. Feet are in metres, heights in body heights.
#   place  [side to the shooting hand, height, ahead]
#   shoot  [fingers x y z, palm x y z]   the hand behind the ball; x to the other hand
#   guide  the same for the hand at its side
#   elbow  which way the elbow points; x outwards
const KEYS := [
	{at = 0.00, place = [0.15, 0.545, 0.29], shoot = [0.10, 0.30, 0.95, 0.80, 0.30, 0.35], guide = [-0.05, 0.35, 0.90, -0.90, 0.35, 0.15], elbow = [0.35, -0.45, -0.80]},
	{at = 0.31, place = [0.14, 0.500, 0.30], shoot = [0.05, 0.30, 0.95, 0.72, 0.45, 0.35], guide = [-0.05, 0.35, 0.90, -0.92, 0.30, 0.10], elbow = [0.30, -0.45, -0.80]},
	{at = 0.66, place = [0.12, 0.740, 0.30], shoot = [0.02, 0.85, 0.45, 0.35, 0.35, 0.80], guide = [-0.02, 0.85, 0.45, -0.96, 0.10, 0.10], elbow = [0.20, -0.85, 0.10]},
	{at = 1.00, place = [0.10, 1.000, 0.27], shoot = [0.00, 0.74, -0.62, 0.06, 0.64, 0.74], guide = [0.00, 0.97, 0.10, -0.97, 0.02, 0.10], elbow = [0.12, -0.80, 0.62]}]
# From set to let go: how far along the arm is.
const SET := {place = [0.095, 1.035, 0.25], shoot = [0.00, 0.62, -0.76, 0.02, 0.76, 0.62]}
const GO := {shoot = [0.00, 1.00, 0.12, 0.00, -0.10, 1.00]}
# He holds it there: fingers over the front of the ring.
const HOLD := [0.00, -0.42, 0.91, 0.00, -0.91, -0.42]

static func blend(a: Array, b: Array, u: float) -> Array:
	var out := []
	for k in a.size(): out.append(lerpf(a[k], b[k], u))
	return out
# start: when the step before it (a hop, a step back) is done.
static func start(shot: Dictionary) -> float: return maxf(0.0, float(shot.gather) - 9.0)
# {place, shoot, guide, elbow, go: 0 set to 1 let go}
static func at(shot: Dictionary, t: float) -> Dictionary:
	var s := start(shot); var set_at := float(shot.lift) + 2.0; var x := clampf((t - s) / (set_at - s), 0.0, 1.0); var i := 0
	while i < KEYS.size() - 2 and x > KEYS[i + 1].at: i += 1
	var a: Dictionary = KEYS[i]; var b: Dictionary = KEYS[i + 1]; var u: float = clampf((x - a.at) / (b.at - a.at), 0, 1); var e := u * u * (3.0 - 2.0 * u)
	# it dips and stops there, but it does not stop at the chest
	if i == 1: e = pow(u, 1.7)
	elif i == 2: e = 1.0 - pow(1.0 - u, 1.7)
	var out := {place = blend(a.place, b.place, e), shoot = blend(a.shoot, b.shoot, e), guide = blend(a.guide, b.guide, e), elbow = blend(a.elbow, b.elbow, e), go = 0.0}
	if t > set_at:
		var let := float(shot.at); var h := smoothstep(set_at, let - 6.0, t); out.place = blend(out.place, SET.place, h); out.shoot = blend(out.shoot, SET.shoot, h)
		out.go = clampf((t - (let - 6.0)) / 6.0, 0.0, 1.0); out.go = pow(out.go, 1.35)
		out.shoot = blend(out.shoot, GO.shoot, out.go)
	return out
# [how deep the knees are, how far he bends, turned]  0 to 1
static func legs(shot: Dictionary, t: float) -> Array:
	var s := start(shot); var up := float(shot.lift) + 1.0; var x := clampf((t - s) / (up - s), 0.0, 1.0); var down := smoothstep(0.0, 0.40, x); var push := pow(clampf((x - 0.48) / 0.52, 0.0, 1.0), 1.4)
	return [down * (1.0 - push), down * (1.0 - smoothstep(0.42, 0.85, x)), smoothstep(0.0, 0.5, x)]
