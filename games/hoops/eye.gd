extends Camera3D
# The camera behind the ball. Everything about it can be set, and kept.
const C = preload("court.gd")
const ORDER := ["PARK", "BEHIND THE BALL", "OVER THE SHOULDER", "STREET HIGH", "BROADCAST", "OVERHEAD"]
# zoom 0 near to 10 far, height, side -5..5, view (degrees), swing 0 stays square to the hoop, 10 is always right behind the ball
const PRESET := {"PARK": {zoom = 3, height = 4, side = 0, view = 45, swing = 4}, "BEHIND THE BALL": {zoom = 5, height = 5, side = 0, view = 46, swing = 5}, "OVER THE SHOULDER": {zoom = 1, height = 2, side = 2, view = 54, swing = 9}, "STREET HIGH": {zoom = 7, height = 8, side = 0, view = 44, swing = 2}, "BROADCAST": {zoom = 8, height = 6, side = 0, view = 36, swing = 0}, "OVERHEAD": {zoom = 8, height = 10, side = 0, view = 42, swing = 0}}
var o := {preset = "PARK", zoom = 3, height = 4, side = 0, view = 45, swing = 4, keyzoom = true, behind = false, shake = true}
var yaw := 0.0                     # 0 looks from the top of the court to the hoop
var focus := Vector3(0, 1.1, 8)
var reach_ := 7.0
var high := 3.0
var jolt := 0.0
var clock := 0.0
var fresh := true
var drift := Vector2.ZERO          # it runs a little ahead of whoever has the ball, and comes to rest after him
func ahead() -> Vector2: return Vector2(sin(yaw), -cos(yaw))
func turned(v: Vector2) -> Vector2: var f := ahead(); return f * v.y + Vector2(-f.y, f.x) * v.x

func follow(world, me, dt: float, ball: Vector3):
	clock += dt; var h = world.holder(); var ours: bool = h != null and h.team == me.team if h else world.ball.team == me.team; var at: Vector2 = me.pos; var b := Vector2(ball.x, ball.z)
	if h == me or (h == null and world.ball.mode == "shot" and world.ball.get("by", -1) == me.seat): at = me.pos.lerp(Vector2(0, 0.6), 0.16)
	elif h and ours: at = me.pos.lerp(h.pos, 0.45)
	else: at = b.lerp(me.pos, 0.42)
	drift = drift.lerp(me.vel * 0.16 if h == me else Vector2.ZERO, 1.0 - exp(-2.2 * dt)); at += drift
	var want := 0.0; var dir := Vector2(0, -1); var from: Vector2 = h.pos if h else b
	if o.behind and not ours and h: dir = (h.pos - me.pos).normalized() if h.pos.distance_to(me.pos) > 0.5 else -me.pos.normalized(); want = atan2(dir.x, -dir.y)
	elif from.length() > 1.4: dir = -from.normalized(); want = clampf(atan2(dir.x, -dir.y), -1.25, 1.25) * float(o.swing) / 10.0
	if world.phase == "scored" or world.phase == "over": want = yaw + 0.10
	var near: float = clampf(1.0 - (from.length() - 2.0) / 5.0, 0, 1) if o.keyzoom else 0.0
	var dist := lerpf(4.0, 11.5, o.zoom / 10.0) * (1.0 - 0.22 * near); var tall := lerpf(1.45, 8.2, pow(o.height / 10.0, 1.35)) * (1.0 - 0.10 * near)
	if o.preset == "BROADCAST": want = -PI / 2; dist *= 1.35
	var k := 1.0 if fresh else 1.0 - exp(-3.4 * dt); var kf := 1.0 if fresh else 1.0 - exp(-7.5 * dt); fresh = false
	yaw = lerp_angle(yaw, want, k); reach_ = lerpf(reach_, dist, k); high = lerpf(high, tall, k); var up: float = 1.15 + clampf(ball.y - 2.0, 0, 2.2) * 0.34; focus = focus.lerp(Vector3(at.x, up, at.y), kf); place(dt)

func place(dt: float):
	var f := ahead(); var r := Vector2(-f.y, f.x); var p: Vector3 = focus - Vector3(f.x, 0, f.y) * reach_ + Vector3(0, high - 0.35, 0) + Vector3(r.x, 0, r.y) * o.side * 0.28
	jolt *= exp(-6.0 * dt); var s: float = jolt if o.shake else 0.0; p += Vector3(sin(clock * 61.0), cos(clock * 53.0), sin(clock * 47.0)) * s * 0.07; p.y = maxf(p.y, 0.35); fov = o.view; var to: Vector3 = focus + Vector3(f.x, 0, f.y) * lerpf(2.6, 1.5, o.height / 10.0) + Vector3(r.x, 0, r.y) * o.side * 0.12
	if o.preset == "PARK": to.y -= 0.30      # the whole man in the picture, shoes too, and the board
	if p.distance_to(to) > 0.2: look_at_from_position(p, to)
func choose(name_: String): o.preset = name_; o.merge(PRESET[name_], true)
