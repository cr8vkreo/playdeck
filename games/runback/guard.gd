extends "res://performer.gd"
# The night watch. He walks his round, looks and listens the same way every time: only what you change changes him.
const FAR := 8.0
const OUT := 960                  # six bars on the floor
const WIDE_ := 0.70               # half of what he sees, radians
const STEPS := ["walk_stern", "walk", "walk_heavy", "walk_brisk", "jog"]
var job: Node
var state := "round"              # round, stand, look, tempt, turned, thrown, down, got
var clock := 0
var long := 0
var next := 0
var back: Array = []              # the way he still has to go before the round goes on
var tempt := -1
var face := 0.0
var frame_ := Transform3D()
var look_at_ := Vector3.ZERO
var vel := Vector3.ZERO
var worry := 0.0                  # how sure he is, for what is drawn over his head
func begin() -> void:
	state = "stand"
	clock = 0
	long = 60
	next = 1
	back = []
	tempt = -1
	vel = Vector3.ZERO
	worry = 0.0
	riding = false
	transform.basis = Basis()
	actor.look = Vector2.ZERO
	var p: Array = job.told_.round[0]
	position = Vector3(p[0], 0, p[1])
	yaw = -0.6
	face = yaw
	fig.fist = {l = 0.6, r = 0.8}
	actor.play("idle", {join = 0.01, again = true})
	show_(1.0 / 60.0)
func enter(s: String, t := 0) -> void:
	state = s
	clock = 0
	long = t
func up() -> bool: return not state in ["thrown", "down", "rise"]
func tick(dt: float) -> void:
	clock += 1
	var goal := Vector3.INF
	var r: Array = job.told_.round
	var m: Array = job.told_.tempt
	match state:
		"round":
			if not back.is_empty(): goal = back[0]
			else: goal = Vector3(r[next][0], 0, r[next][1])
			if position.distance_to(goal) < 0.12:
				if not back.is_empty(): back.pop_front()
				else:
					var wait := int(r[next][2]) * 40
					next = (next + 1) % r.size()
					if wait > 0:
						enter("stand", wait)
						face = yaw + (0.9 if next % 2 == 0 else -0.9)
				goal = Vector3.INF
			if job.lured() and _way_free(): _go()
		"stand":
			if job.lured() and _way_free(): _go()
			elif job.lured() and clock > 20: enter("round")
			elif clock >= long: enter("round")
		"tempt":
			if tempt < m.size():
				goal = Vector3(m[tempt][0], 0, m[tempt][1])
				if position.distance_to(goal) < 0.12: tempt += 1
			else: face = turned(Vector3(1, 0, 0))
			if not job.lured() and tempt > 0:
				back = []
				for i in range(mini(tempt, m.size()) - 1, -1, -1): back.append(Vector3(m[i][0], 0, m[i][1]))
				next = 5
				enter("round")
		"look":                                  # heard or half saw something
			face = turned(look_at_ - position)
			if clock >= long: enter("round")
		"got": face = turned(look_at_ - position)
		"turned":
			face = turned(look_at_ - position)
			if clock >= 18:
				mount(frame_)
				actor.play("hip_throw_b", {join = 0.08})
				enter("thrown")
		"thrown":
			mount(frame_)
			if clock == 67: job.thud(actor.spot(1))
			if actor.ended or clock > 124: enter("down", OUT)
		"down":
			if clock >= long:
				dismount()
				carry = false
				yaw = rotation.y
				actor.play("up_back_slow", {join = 0.2})
				actor.then("idle")
				job.told.emit("woke", null)
				enter("rise")
		"rise":
			if clock > 270:
				face = yaw
				vel = Vector3.ZERO
				var r_ := r.size()
				for i in r_:                               # back to a corner of his round that he can walk to
					var k := (next + i) % r_
					if _free_to(Vector3(r[k][0], 0, r[k][1])):
						next = k
						break
				enter("round")
	var want := Vector3.ZERO
	if goal != Vector3.INF:
		var d := goal - position
		d.y = 0.0
		face = turned(d)
		want = d.normalized() * minf(1.9 if job.lured() else 1.35, d.length() * 8.0) * clampf(1.4 - absf(wrapf(face - yaw, -PI, PI)), 0.0, 1.0)
	vel = vel.move_toward(want, dt * 7.0)
	if up():
		position += vel * dt
		yaw = rotate_toward(yaw, face, dt * (7.0 if state in ["turned", "got", "look"] else 3.4))
		actor.look = actor.look.lerp(Vector2(sin(job.tick * 0.021) * 0.45, 0.0) if state in ["round", "stand"] else Vector2.ZERO, 0.08)
		var l := Basis(Vector3.UP, yaw).inverse() * vel
		actor.roam(Vector3(-l.x, 0, -l.z), "idle", STEPS)
	else: actor.look = actor.look.lerp(Vector2.ZERO, 0.2)
	if state == "rise":
		position += motion
		position = job.stage.keep_in(position, 0.3)
		yaw += spin
	if state != "down" or clock < 20:
		if not riding: rotation = Vector3(0, yaw, 0)
		step(dt)
		fig.finish()
		_bits()
func _bits() -> void: for b: Array in bits: b[0].transform = fig.skel.get_bone_global_pose(b[1]) * (b[2] as Transform3D)
func _way_free() -> bool: return _free_to(Vector3(job.told_.tempt[0][0], 0, job.told_.tempt[0][1]))
func _free_to(p: Vector3) -> bool:
	var d := p - position
	var s := d.normalized().cross(Vector3.UP) * 0.3
	for q: Vector3 in [s, -s]: if not job.clear(position + q + Vector3(0, 0.4, 0), position + q + d + Vector3(0, 0.4, 0)): return false
	return true
func _go() -> void:
	tempt = 0
	enter("tempt")
func hear(p: Vector3) -> void:
	if state in ["round", "stand"]:
		look_at_ = p
		enter("look", 50)
# How well he sees somebody, 0 to 1.
func sees(o: Node3D) -> float:
	if not up() or state == "turned": return 0.0
	var d := o.position - position
	d.y = 0.0
	var far_ := d.length()
	if far_ > FAR or far_ < 0.05: return 0.0
	var turn := yaw + actor.look.x
	var a := absf(wrapf(turned(d) - turn, -PI, PI))
	if a > (WIDE_ if far_ > 1.6 else 1.25): return 0.0
	if not job.clear(position + Vector3(0, 1.65, 0), o.position + Vector3(0, 0.62 if o.low else 1.25, 0)): return 0.0
	return clampf(1.25 - far_ / FAR * 0.8, 0.35, 1.0) * (0.7 if o.low and far_ > 3.0 else 1.0)
func reel(p: Vector3, y: float, tape: RefCounted, t: float) -> void:
	transform = Transform3D(Basis(Vector3.UP, y), p)
	tape.show(fig.skel, _i, fig.fist, t)
	fig.finish()
	_bits()
