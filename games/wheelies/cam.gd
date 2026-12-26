extends Camera3D
# Behind one kart. It swings out in a drift, leans back in a boost and holds still when you fall.
var yaw := 0.0
var y := 0.0
var jolt := 0.0
var t := 0.0
var turned := 0.0
var gaze := 0.0                  # where it looks; it gets there before the camera itself comes round
var roll := 0.0
var dip := 0.0
var dip_v := 0.0
var flew := 0.0
var luck := RandomNumberGenerator.new()
func _init() -> void:
	near = 0.12
	far = 900.0
func start(c: RefCounted) -> void:
	yaw = c.yaw
	gaze = c.yaw
	roll = 0.0
	dip = 0.0
	dip_v = 0.0
	y = c.p.y
	turned = 0.0
	follow(c, 1.0, false)
func shake(a: float) -> void: jolt = maxf(jolt, a)
func follow(c: RefCounted, dt: float, back: bool, wide := 1.0) -> void:
	t += dt
	jolt = maxf(0.0, jolt - dt * 2.6)
	var fall: bool = c.rescue <= 0.0 and c.air and c.p.y < c.road.vec(c.road.P, c.s).y - 1.5
	# It follows the way the kart goes, and looks a little into the bend. The kart is free to turn in front of it.
	var want: float = c.yaw + c.lean * 0.10
	var look: float = c.yaw + c.lean * 0.16 + c.cr * 0.05
	if c.spin > 0.0:
		want = yaw
		look = yaw
	if absf(wrapf(want - yaw, -PI, PI)) > 2.2:
		yaw = want
		gaze = want
	yaw = lerp_angle(yaw, want, 1.0 - exp(-6.2 * dt))
	gaze = lerp_angle(gaze, look, 1.0 - exp(-9.0 * dt))
	# A landing presses it down for a moment.
	if c.air: flew = minf(0.0, c.vy)
	elif flew < 0.0:
		dip_v += clampf(flew * 0.20, -2.6, 0.0) if flew < -4.5 else 0.0
		flew = 0.0
	dip_v += (-dip * 120.0 - dip_v * 15.0) * minf(dt, 0.03)
	dip += dip_v * minf(dt, 0.03)
	# The height follows the road, not each little hop.
	var low: float = c.p.y if not c.air or c.rescue > 0.0 else maxf(c.p.y - 0.9, minf(y, c.p.y))
	if not fall: y = lerpf(y, low, 1.0 - exp(-11.0 * dt))
	var fast: float = clampf(c.v / 24.0, 0.0, 1.4)
	dist = lerpf(dist, 4.3 + 0.5 * fast + clampf(c.pull * 0.022, -0.45, 0.55) + (0.55 if c.boost > 0.0 else 0.0), 1.0 - exp(-4.5 * dt))
	fov = lerpf(fov, (64.0 + 7.0 * fast + (9.0 if c.boost > 0.0 else 0.0)) * wide, 1.0 - exp(-6.0 * dt))
	turned = lerpf(turned, 1.0 if c.done > 0.0 else 0.0, 1.0 - exp(-1.6 * dt))
	var way := yaw + (PI if back else 0.0) + turned * (PI * 0.86 + 0.25 * sin(t * 0.5))
	var f := Vector3(cos(way), 0, sin(way))
	var see := gaze + (PI if back else 0.0) + turned * (PI * 0.86 + 0.25 * sin(t * 0.5))
	var to := Vector3(cos(see), 0, sin(see))
	var at := Vector3(c.p.x, y + dip, c.p.z)
	var from := at - f * dist * (1.0 + 0.10 * turned) + Vector3.UP * (2.25 - turned * 0.7)
	var q: Vector2 = c.road.find(from, c.s)
	var g: float = c.road.ground(q.x, clampf(q.y, -c.road.side(q.x), c.road.side(q.x)))
	if g > -900.0 and not fall and absf(q.y) < c.road.side(q.x) + 3.0: from.y = maxf(from.y, g + 1.15)
	if fall: from = position
	var aim := at + to * (3.2 - turned * 2.6) + Vector3.UP * (0.95 - turned * 0.25)
	position = from + Vector3(luck.randf_range(-1, 1), luck.randf_range(-1, 1), luck.randf_range(-1, 1)) * jolt * 0.14
	if aim.distance_to(position) > 0.1: look_at(aim if not fall else c.p)
	roll = lerpf(roll, clampf(c.cr * c.v * 0.0011, -0.05, 0.05) if turned < 0.5 and not back else 0.0, 1.0 - exp(-5.0 * dt))
	rotation.z -= roll
var dist := 4.7
