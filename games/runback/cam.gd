extends Camera3D
# Behind her shoulder while you record, over the open roof while the tape runs back, and cut to the beat at the end.
var job: Node
var yaw := 0.0
var pitch := -0.16
var at := Vector3.ZERO
var now := 3.1
var idle := 0.0
var shake := 0.0
var clock := 0.0
var lift := 0.0                   # 0 behind her, 1 over the roof
var over_yaw := 0.0
func snap(y: Node3D) -> void:
	yaw = y.yaw
	pitch = -0.16
	at = y.position + Vector3(0, 1.42, 0)
	now = 3.1
	idle = 0.0
func behind(y: Node3D, turn: Vector2, dt: float) -> void:
	clock += dt
	idle = 0.0 if turn != Vector2.ZERO else idle + dt
	yaw = wrapf(yaw - turn.x, -PI, PI)
	pitch = clampf(pitch + turn.y, -1.1, 0.45)
	if idle > 0.6 and y.vel.length() > 1.4 and y.state == "free":
		var a := wrapf(y.turned(y.vel) - yaw, -PI, PI)
		if absf(a) < 2.4: yaw += a * dt * 1.5
		pitch = lerpf(pitch, -0.18, dt)
	var want: Vector3 = y.position + Vector3(0, 1.12 if y.low else 1.42, 0)
	at = at.lerp(want, 1.0 - exp(-dt * 11.0)) if at.distance_to(want) < 4.0 else want
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var side: Vector3 = b.x * 0.40
	side *= job.stage.ray(at, at + side * 1.2, 0.16)
	var long: float = 3.1 if y.state != "throw" else 3.7
	var free_: float = job.stage.ray(at + side, at + side + b.z * long, 0.17) * long
	now = minf(free_, lerpf(now, free_, 1.0 - exp(-dt * 5.0)))
	var p := at + side + b.z * maxf(0.35, now)
	p.y = clampf(p.y, 0.25, 2.98 if p.z < 10.2 else 5.0)
	shake = move_toward(shake, 0.0, dt * 1.8)
	p += Vector3(sin(clock * 61.0), sin(clock * 53.0 + 1.0), sin(clock * 47.0 + 2.0)) * shake * shake * 0.16
	look_at_from_position(p, at + side - b.z * 4.0)
	v_offset = 0.0
	fov = lerpf(fov, 62.0 + clampf(y.vel.length() - 3.8, 0.0, 2.0) * 3.0, 1.0 - exp(-dt * 5.0))
	y.fig.thin(smoothstep(0.95, 0.45, now))
	for c: Node3D in job.crew: if c != y and c.visible: c.fig.thin(smoothstep(0.9, 0.4, (c.position + Vector3(0, 1.3, 0)).distance_to(p)))
func over(dt: float, low_ := 0.0) -> void:
	clock += dt
	over_yaw = sin(clock * 0.13) * 0.10
	var mid := Vector3(0, 0, 4.6)
	var d := Vector3(sin(over_yaw) * 13.0, 23.5, cos(over_yaw) * 13.0)
	look_at_from_position(mid + d, mid)
	fov = 52.0
	v_offset = low_
func shot(from: Vector3, to: Vector3, f := 50.0) -> void:
	look_at_from_position(from, to)
	fov = f
	v_offset = 0.0
