extends Camera3D
# The eye behind him. It keeps out of walls, looks a little ahead of a jump, and draws back when he hangs under the roof.
var game: Node
var yaw := 0.0
var pitch := -0.26
var far_ := 5.0
var now := 5.0
var at := Vector3.ZERO
var idle_ := 9.0
var lift := 0.0
var shake := 0.0
var clock := 0.0
var show_ := {}                      # {from, to, look, look2, long, t}: a picture by itself
func snap() -> void:
	var h: Node3D = game.hero
	yaw = h.yaw + PI
	pitch = -0.24
	at = h.feet + Vector3(0, 1.25, 0)
	now = far_
	show_ = {}
	tick(0.0, Vector2.ZERO)
func behind() -> void: want_ = game.hero.yaw + PI
var want_ := INF
func tick(dt: float, turn: Vector2) -> void:
	clock += dt
	shake = maxf(0.0, shake - dt * 2.6)
	var h: Node3D = game.hero
	if not show_.is_empty():
		show_.t += dt
		h.fig.visible = true
		var g := smoothstep(0.0, 1.0, clampf(show_.t / show_.long, 0.0, 1.0))
		var with_: Vector3 = h.feet - show_.on if show_.has("on") else Vector3.ZERO           # goes where he is taken
		look_at_from_position((show_.from as Vector3).lerp(show_.to, g) + with_, (show_.look as Vector3).lerp(show_.look2, g) + with_)
		fov = lerpf(fov, 46.0, minf(1.0, dt * 3.0)) if dt > 0.0 else 46.0
		return
	idle_ = 0.0 if turn != Vector2.ZERO else idle_ + dt
	if turn != Vector2.ZERO: want_ = INF
	yaw = wrapf(yaw - turn.x, -PI, PI)
	pitch = clampf(pitch + turn.y, -1.15, 0.45)
	if want_ != INF:
		yaw = lerp_angle(yaw, want_, minf(1.0, dt * 11.0))
		pitch = lerpf(pitch, -0.24, minf(1.0, dt * 8.0))
		if absf(wrapf(want_ - yaw, -PI, PI)) < 0.02: want_ = INF
	var flat := Vector2(h.v.x, h.v.z).length()
	if idle_ > 1.1 and want_ == INF:
		if h.state in ["hang", "cloth", "pole"]: yaw += wrapf(h.yaw + PI - yaw, -PI, PI) * minf(1.0, dt * 1.6)
		elif flat > 1.5 and h.state in ["stand", "roll", "air", "ram", "grind"]:              # swings round behind him, unless he comes towards you
			var a := wrapf(atan2(-h.v.x, -h.v.z) - yaw, -PI, PI)
			if absf(a) < 2.2: yaw += a * dt * 0.95 * minf(1.0, flat / 4.0)
		pitch = lerpf(pitch, -0.26 if h.state != "grind" else -0.36, minf(1.0, dt * 0.7))
	var goal := 5.4 if h.state != "grind" else 6.6
	far_ = lerpf(far_, goal, minf(1.0, dt * 2.4))
	# a jump on the spot does not throw the picture about
	var up: float = h.feet.y + 1.25
	var y := at.y
	if h.state in ["air", "slam", "ram"] and up > y - 0.4 and up < y + 1.2: y = lerpf(y, up, minf(1.0, dt * 2.0))
	else: y = lerpf(y, up, minf(1.0, dt * 9.0))
	var want := Vector3(h.feet.x, y, h.feet.z)
	var k := minf(1.0, dt * 16.0)
	at = Vector3(lerpf(at.x, want.x, k), y, lerpf(at.z, want.z, k)) if dt > 0.0 and at.distance_to(want) < 5.0 else Vector3(h.feet.x, up, h.feet.z)
	# something close behind him: over it rather than into his neck
	var tight := far_ * float(game.room.ray(at, at + (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z * far_, 0.22, false, 2.2)) < 2.2
	lift = lerpf(lift, 1.0 if tight and pitch > -0.9 else 0.0, minf(1.0, dt * (5.0 if tight else 1.5))) if dt > 0.0 else (1.0 if tight else 0.0)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, maxf(-1.25, pitch - 0.75 * lift))
	var free_: float = game.room.ray(at, at + b.z * (far_ + 0.2), 0.22, false, 2.2)
	var room := maxf(0.7, (far_ + 0.2) * free_ - 0.12)
	now = room if room < now else lerpf(now, minf(room, far_), minf(1.0, dt * 3.5))
	now = minf(now, far_)
	var p := at + b.z * now
	# out through a wall only when it looks straight at it from behind; along a wall it slides on the inside
	var e: Array = game.room.info.bound
	var ox := 2.2 * smoothstep(0.55, 0.92, absf(b.z.x)) - 0.25
	var oz := 2.2 * smoothstep(0.55, 0.92, absf(b.z.z)) - 0.25
	p.x = clampf(p.x, e[0] - ox, e[2] + ox)
	p.z = clampf(p.z, e[3] - oz, e[1] + oz)
	if shake > 0.0: p += Vector3(sin(clock * 71.0), sin(clock * 83.0 + 1.0), sin(clock * 67.0 + 2.0)) * shake * shake * 0.10
	var see := at + b.y * 0.12 * smoothstep(1.0, 4.0, now)
	look_at_from_position(p, see)
	fov = lerpf(fov, 60.0, minf(1.0, dt * 6.0)) if dt > 0.0 else 60.0
	h.fig.visible = now > 0.95
