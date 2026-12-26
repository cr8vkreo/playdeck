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
var scene := {}                      # {from, to, look, time, long}: a look at something else
func snap() -> void:
	yaw = game.you.yaw
	pitch = -0.16
	at = game.you.position + Vector3(0, 1.55, 0)
	now = far_
	tick(0.0, Vector2.ZERO)
func tick(dt: float, turn: Vector2) -> void:
	clock += dt
	var y: Node3D = game.you
	var foe: Node3D = y.lock if y.lock and is_instance_valid(y.lock) else null
	var goal := 3.9
	if foe:
		var d: Vector3 = foe.position - y.position
		var flat := Vector2(d.x, d.z).length()
		if flat > 0.4: yaw = lerp_angle(yaw, atan2(-d.x, -d.z), minf(1.0, dt * 6.5))
		var up: float = clampf((foe.size - 1.0) * 0.16 / maxf(0.35, flat * 0.22), 0.0, 0.16)
		pitch = lerpf(pitch, -0.23 + up + clampf(d.y * 0.04, -0.2, 0.2), minf(1.0, dt * 4.0))
		goal = 3.9 + (foe.size - 1.0) * 2.6
	else:
		yaw = wrapf(yaw - turn.x, -PI, PI)
		pitch = clampf(pitch + turn.y, -1.15, 0.62)
		if turn.x == 0.0 and y.vel.length() > 2.0 and y.state == "stand":        # drifts behind you while you walk
			var a := wrapf(y.turned(y.vel) - yaw, -PI, PI)
			if absf(a) < 2.2: yaw += a * dt * 0.55
	far_ = lerpf(far_, goal, minf(1.0, dt * 2.5))
	var want: Vector3 = y.position + Vector3(0, 1.55, 0)
	at = at.lerp(want, minf(1.0, dt * 14.0)) if dt > 0.0 and at.distance_to(want) < 4.0 else want
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	off = lerpf(off, 0.62 if foe else 0.32, minf(1.0, dt * 3.0))
	var side := b.x * off
	var back := b.z * far_
	var pivot := at + Vector3(0, 0.12, 0)
	var free_: float = game.land.ray(pivot, pivot + side + back, 0.16)
	var room := maxf(0.55, far_ * free_ - 0.18)
	now = room if room < now else lerpf(now, room, minf(1.0, dt * 5.0))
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
