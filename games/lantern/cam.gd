extends Camera3D
# The eye behind you: close enough to feel it, far enough to see who comes from the side.
var game: Node
var yaw := 0.0
var pitch := -0.17
var far_ := 3.3
var now := 3.3
var at := Vector3.ZERO
var shake := 0.0
var clock := 0.0
var push := Vector3.ZERO
var push_v := Vector3.ZERO
var two := {}                       # a throw: {a, b, t, side}
var idle_ := 0.0
var wide := 60.0
var scene := {}                     # {from, to, look, look2, time, long, fov}
var speed := 1.0
func snap() -> void:
	yaw = game.you.yaw
	pitch = -0.15
	at = game.you.position + Vector3(0, 1.45, 0)
	now = far_
	two = {}
	scene = {}
	tick(0.0, Vector2.ZERO)
func kick(much: float, way: Vector3) -> void:
	shake = maxf(shake, much)
	push_v += way * much * 2.6
func duel(a: Node3D, b: Node3D) -> void: two = {a = a, b = b, t = 0.0, side = 1.0 if (basis.x).dot(a.to(b).cross(Vector3.UP)) > 0.0 else -1.0}
func tick(dt: float, turn: Vector2) -> void:
	clock += dt
	var y: Node3D = game.you
	var foe: Node3D = y.lock if y.lock and is_instance_valid(y.lock) else null
	idle_ = 0.0 if turn != Vector2.ZERO else idle_ + dt
	var goal := 3.3
	var up := 1.45
	var crowd := 0
	var mid := Vector3.ZERO
	for f: Node3D in game.foes:
		if f.alive() and f.here and y.to(f).length() < 5.0:
			crowd += 1
			mid += f.position
	if crowd > 0:
		goal = 3.45 + 0.28 * minf(crowd, 4)
		mid /= crowd
	if foe:
		var d: Vector3 = foe.position - y.position
		if Vector2(d.x, d.z).length() > 0.4: yaw = lerp_angle(yaw, atan2(-d.x, -d.z), minf(1.0, dt * 6.0))
		pitch = lerpf(pitch, -0.20, minf(1.0, dt * 4.0))
	else:
		yaw = wrapf(yaw - turn.x, -PI, PI)
		pitch = clampf(pitch + turn.y, -1.05, 0.5)
		if idle_ > 0.7:
			if y.vel.length() > 1.8 and y.state == "stand" and crowd == 0:
				var a := wrapf(y.turned(y.vel) - yaw, -PI, PI)
				if absf(a) < 2.3: yaw += a * dt * 0.75
			elif crowd > 0:                                   # turns by itself so that they stay in the picture
				var d: Vector3 = mid - y.position
				d.y = 0.0
				if d.length() > 0.6:
					var a := wrapf(atan2(-d.x, -d.z) - yaw, -PI, PI)
					if absf(a) > 0.55: yaw += (a - signf(a) * 0.55) * dt * 1.5
			pitch = lerpf(pitch, -0.17, minf(1.0, dt * 0.8))
	far_ = lerpf(far_, goal, minf(1.0, dt * 2.2))
	var want: Vector3 = y.position + Vector3(0, up, 0)
	if crowd > 0 and not foe: want += (mid - y.position).limit_length(1.0) * 0.28 * Vector3(1, 0, 1)
	at = at.lerp(want, minf(1.0, dt * 10.0)) if dt > 0.0 and at.distance_to(want) < 5.0 else want
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var side := b.x * 0.42
	var free_: float = game.stage.ray(at, at + side + b.z * far_, 0.18)
	var room := maxf(0.6, far_ * free_ - 0.12)
	now = room if room < now else lerpf(now, room, minf(1.0, dt * 4.0))
	var p := at + side * minf(1.0, now / far_ * 1.2) + b.z * now
	p.y = maxf(p.y, game.stage.floor_at(p) + 0.18)
	var f_ := wide
	if not two.is_empty():
		two.t += dt / maxf(0.2, game.slow)
		if game.busy.is_empty() and two.t > 0.5 or two.t > 4.0: two = {}
	var t := 0.0
	if not two.is_empty(): t = smoothstep(0.0, 0.28, two.t)
	mix_ = move_toward(mix_, t, dt * 3.5)
	position = p
	basis = b
	if mix_ > 0.001 and not two.is_empty():
		var m: Vector3 = (two.a.position + two.b.position) * 0.5 + Vector3(0, 1.0, 0)
		var s: Vector3 = (two.a.ahead() as Vector3).cross(Vector3.UP) * two.side
		var q: Vector3 = m + s * 2.5 - two.a.ahead() * 0.9 + Vector3(0, 0.25, 0)
		var g: float = game.stage.ray(m, q, 0.15)
		q = m + (q - m) * maxf(0.35, g - 0.05)
		last_two = Transform3D(Basis.looking_at(m - q, Vector3.UP), q)
	if mix_ > 0.001:
		var e := smoothstep(0.0, 1.0, mix_)
		position = position.lerp(last_two.origin, e)
		basis = Basis(basis.get_rotation_quaternion().slerp(last_two.basis.get_rotation_quaternion(), e))
		f_ = lerpf(f_, 48.0, e)
	fov = lerpf(fov, f_ - (6.0 if game.slow < 0.6 else 0.0), minf(1.0, dt * 6.0))
	if not scene.is_empty():
		scene.time += dt
		var g: float = clampf(scene.time / scene.long, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, g)
		position = (scene.from as Vector3).lerp(scene.to, e)
		look_at((scene.look as Vector3).lerp(scene.get("look2", scene.look), e))
		fov = scene.get("fov", 45.0)
		return
	push_v += (-push * 170.0 - push_v * 17.0) * dt
	push += push_v * dt
	if game.ring and game.ring.set_.shake:
		position += push * 0.6
		if shake > 0.001:
			shake = maxf(0.0, shake - dt * (1.1 + shake * 3.0))
			var s := shake * 0.07
			position += b.x * sin(clock * 73.0) * s + b.y * sin(clock * 89.0 + 1.0) * s
			rotation.z += sin(clock * 51.0) * s * 0.25
var mix_ := 0.0
var last_two := Transform3D()
