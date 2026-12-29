extends Camera3D
# The eye behind you. It keeps out of walls and looks where you fight.
var game: Node
var yaw := 0.0
var pitch := -0.16
var far_ := 3.9
var now := 3.9
var at := Vector3.ZERO
var shake := 0.0
var clock := 0.0
var wide := 62.0
var off := 0.32
const PULL := 6.0                    # how hard it follows the one you watch
const MOST := 5.0                    # radians a second, never faster
var swing := 0.0                     # how fast it turns now
var along := 0.0                     # how fast the one you watch goes round you
var bearing_ := 0.0
var foe_: Node3D
var free_t := 0.0
var scene := {}                      # {from, to, look, time, long}: a look at something else
func snap() -> void:
	yaw = game.you.yaw
	pitch = -0.16
	at = game.you.position + Vector3(0, 1.55, 0)
	now = far_
	tick(0.0, Vector2.ZERO)
# How far up or down to look so that your knees and its head are both in the picture, also with a wall at your back.
func framing(foe: Node3D, up: float, flat: float) -> float:
	var half := deg_to_rad(wide) * 0.5 - 0.09
	var high := 1.67 + now * sin(-pitch)
	var back := now * cos(pitch)
	var head := atan2(up + foe.tall() * 1.05 - high, back + flat) - half
	var knees := atan2(0.4 - high, maxf(0.3, back)) + half
	var best := -0.23 + clampf(up * 0.04, -0.2, 0.2)
	return clampf(clampf(best, head, knees) if head <= knees else head * 0.7 + knees * 0.3, -0.7, 0.45)
func tick(dt: float, turn: Vector2) -> void:
	clock += dt
	var y: Node3D = game.you
	var foe: Node3D = y.lock if y.lock and is_instance_valid(y.lock) else null
	var goal := 3.9
	if foe != foe_: along = 0.0
	if foe:
		var d: Vector3 = foe.position - y.position
		var flat := Vector2(d.x, d.z).length()
		var bearing := atan2(-d.x, -d.z)
		if dt > 0.0:
			# Turns along with the one you watch, and only then makes up what is missing. Close under him it hardly turns.
			var by := wrapf(bearing - bearing_, -PI, PI) / dt if foe == foe_ else 0.0
			along = lerpf(along, clampf(by, -3.0, 3.0), 1.0 - exp(-10.0 * dt))
			var near := smoothstep(0.5, 1.4, flat)
			swing = lerpf(swing, clampf(along + wrapf(bearing - yaw, -PI, PI) * PULL, -MOST, MOST) * near, 1.0 - exp(-20.0 * dt))
			yaw = wrapf(yaw + swing * dt, -PI, PI)
		bearing_ = bearing
		pitch = lerpf(pitch, framing(foe, d.y, flat), 1.0 - exp(-4.0 * dt))
		goal = 3.9 + (foe.size - 1.0) * 2.6
	else:
		swing = 0.0
		along = 0.0
		yaw = wrapf(yaw - turn.x, -PI, PI)
		pitch = clampf(pitch + turn.y, -1.15, 0.62)
		if turn.x == 0.0 and y.vel.length() > 2.0 and y.state == "stand":        # drifts behind you while you walk
			var a := wrapf(y.turned(y.vel) - yaw, -PI, PI)
			if absf(a) < 2.2: yaw += a * dt * 0.55
	foe_ = foe
	far_ = lerpf(far_, goal, 1.0 - exp(-2.5 * dt))
	var want: Vector3 = y.position + Vector3(0, 1.55, 0)
	at = at.lerp(want, 1.0 - exp(-14.0 * dt)) if dt > 0.0 and at.distance_to(want) < 4.0 else want
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	off = lerpf(off, 0.62 if foe else 0.32, 1.0 - exp(-3.0 * dt))
	var side := b.x * off
	var back := b.z * far_
	var pivot := at + Vector3(0, 0.12, 0)
	var free_: float = game.land.ray(pivot, pivot + side + back, 0.16)
	var room := maxf(0.55, far_ * free_ - 0.18)
	free_t = 0.0 if room < now else free_t + dt       # in at once, out again only when the way stays free
	if room < now: now = room
	elif free_t > 0.15: now = lerpf(now, room, 1.0 - exp(-5.0 * dt))
	var p := pivot + side * minf(1.0, now / far_ * 1.3) + b.z * now
	var floor_: float = game.land.ground(p.x, p.z, p.y + 0.8)
	if floor_ > -50.0: p.y = maxf(p.y, floor_ + 0.22)
	else: p.y = maxf(p.y, 0.25)
	position = p
	basis = b
	fov = lerpf(fov, wide + clampf((y.vel.length() - 4.5) * 3.0, 0.0, 5.0), minf(1.0, dt * 4.0))
	game.world.clear(maxf(0.0, now - 0.75) if scene.is_empty() else 0.0)
	if not scene.is_empty():
		scene.time += dt
		var g: float = clampf(scene.time / scene.long, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, g)
		position = (scene.from as Vector3).lerp(scene.to, e)
		look_at((scene.look as Vector3).lerp(scene.get("look2", scene.look), e))
		if g >= 1.0 and not scene.has("stay"): scene = {}
	if shake > 0.001:
		shake = maxf(0.0, shake - dt * (0.9 + shake * 2.5))
		var s := shake * shake * 1.6 + shake * 0.06
		position += b.x * sin(clock * 71.0) * s * 0.5 + b.y * sin(clock * 83.0 + 1.0) * s * 0.5
		rotation.z += sin(clock * 47.0) * s * 0.06
