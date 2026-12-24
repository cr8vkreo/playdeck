extends Camera3D
# Behind one kart. It swings out in a drift, leans back in a boost and holds still when you fall.
var yaw := 0.0
var y := 0.0
var jolt := 0.0
var t := 0.0
var turned := 0.0
var luck := RandomNumberGenerator.new()
func _init() -> void:
	near = 0.12
	far = 900.0
func start(c: RefCounted) -> void:
	yaw = c.yaw
	y = c.p.y
	turned = 0.0
	follow(c, 1.0, false)
func shake(a: float) -> void: jolt = maxf(jolt, a)
func follow(c: RefCounted, dt: float, back: bool, wide := 1.0) -> void:
	t += dt
	jolt = maxf(0.0, jolt - dt * 2.6)
	var fall: bool = c.rescue <= 0.0 and c.air and c.p.y < c.road.vec(c.road.P, c.s).y - 1.5
	var want: float = c.yaw + c.drift * -0.16 - c.steer * 0.05
	if c.spin > 0.0: want = yaw
	if absf(wrapf(want - yaw, -PI, PI)) > 2.2: yaw = want
	yaw = lerp_angle(yaw, want, 1.0 - exp(-7.5 * dt))
	# The height follows the road, not each little hop.
	var low: float = c.p.y if not c.air or c.rescue > 0.0 else maxf(c.p.y - 0.9, minf(y, c.p.y))
	if not fall: y = lerpf(y, low, 1.0 - exp(-11.0 * dt))
	var fast: float = clampf(c.v / 24.0, 0.0, 1.4)
	dist = lerpf(dist, 4.3 + 0.5 * fast + (0.75 if c.boost > 0.0 else 0.0), 1.0 - exp(-5.0 * dt))
	fov = lerpf(fov, (64.0 + 7.0 * fast + (9.0 if c.boost > 0.0 else 0.0)) * wide, 1.0 - exp(-6.0 * dt))
	turned = lerpf(turned, 1.0 if c.done > 0.0 else 0.0, 1.0 - exp(-1.6 * dt))
	var way := yaw + (PI if back else 0.0) + turned * (PI * 0.86 + 0.25 * sin(t * 0.5))
	var f := Vector3(cos(way), 0, sin(way))
	var at := Vector3(c.p.x, y, c.p.z)
	var from := at - f * dist * (1.0 + 0.10 * turned) + Vector3.UP * (2.25 - turned * 0.7)
	var q: Vector2 = c.road.find(from, c.s)
	var g: float = c.road.ground(q.x, clampf(q.y, -c.road.side(q.x), c.road.side(q.x)))
	if g > -900.0 and not fall and absf(q.y) < c.road.side(q.x) + 3.0: from.y = maxf(from.y, g + 1.15)
	if fall: from = position
	var aim := at + f * (3.2 - turned * 2.6) + Vector3.UP * (0.95 - turned * 0.25)
	position = from + Vector3(luck.randf_range(-1, 1), luck.randf_range(-1, 1), luck.randf_range(-1, 1)) * jolt * 0.14
	if aim.distance_to(position) > 0.1: look_at(aim if not fall else c.p)
	rotation.z += c.lean * 0.05
var dist := 4.7
