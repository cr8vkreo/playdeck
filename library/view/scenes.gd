extends RefCounted
# Scenes to judge movements by. Each sets people up; each() runs a frame.
const Who := preload("who.gd")
const Moves := preload("../play/moves.gd")
var world: Node3D
var cam: Camera3D
var frames := 90
var people := []
var do := Callable()
var eye := Vector3(2.6, 1.5, -2.6)
var see := Vector3(0, 0.95, 0)
var follow := true
func person(who: String, at := Vector3.ZERO, looks := 0.0) -> Who:
	var w := Who.new()
	world.add_child(w)
	w.dress(who)
	w.position = at
	w.rotation.y = looks
	w.carry = true
	people.append(w)
	return w
func each(dt: float, n: int) -> void:
	if do.is_valid(): do.call(n)
	for p: Who in people:
		p.step(dt * 0.5)
		p.step(dt * 0.5)
	var at := see
	if follow and not people.is_empty(): at += people[0].actor.place * people[0].actor.at[0] * Vector3(1, 0, 1)
	cam.look_at_from_position(at + eye - see + Vector3(0, 0, 0), at)
# Every clip named in CLIPS, one after the other.
func clips() -> void:
	var w := person(OS.get_environment("WHO") if OS.has_environment("WHO") else "keeper")
	for h in OS.get_environment("HOLD").split(",", false): w.arm(h.get_slice(":", 0), h.get_slice(":", 1))
	var list := OS.get_environment("CLIPS").split(" ", false)
	w.actor.play(list[0])
	var long := Moves.length(list[0])
	for k in list.slice(1):
		w.actor.then(k)
		long += Moves.length(k)
	frames = int(long * 30.0)
	if OS.has_environment("EYE"):
		var a := OS.get_environment("EYE").split_floats(",")
		eye = Vector3(a[0], a[1], a[2])
const Horse := preload("../kit/horse.gd")
func horse() -> void:
	var h := Horse.new()
	world.add_child(h)
	h.setup("res://kit/horse.txt")
	h.position = Vector3.ZERO
	eye = Vector3(3.6, 1.6, -0.6)
	see = Vector3(0, 0.95, 0)
	follow = false
	frames = 100
	h.speed = float(OS.get_environment("SPEED"))
	do = func (_n: int) -> void:
		h.step(1.0 / 30.0)
# Walks up to a horse, gets on, rides off, pulls up and gets down again: one take.
func mount() -> void:
	var right := OS.has_environment("RIGHT")
	var g := 1.0 if right else -1.0
	var h := Horse.new()
	world.add_child(h)
	h.setup("res://kit/horse.txt")
	var up := "horse_on_right" if right else "horse_on"
	var e: Dictionary = Moves.info(up)
	# where he has to stand to begin: the movement says so itself
	var spot := Vector3(-e.place[0], 0, -e.place[1])
	var w := person(OS.get_environment("WHO") if OS.has_environment("WHO") else "keeper", spot + Vector3(1.6 * g, 0, -2.6))
	h.position = Vector3(0, 0, 0)
	follow = false
	frames = int(OS.get_environment("LAST")) if OS.has_environment("LAST") else 660
	var st := {how = "walk", on = 0.0}
	w.actor.play("idle")
	do = func (n: int) -> void:
		var dt := 1.0 / 30.0
		if st.how == "walk":
			var d := spot - w.position
			d.y = 0.0
			var far := d.length()
			var yaw := atan2(-d.x, -d.z)
			if n < 15: yaw = w.rotation.y
			elif far > 0.32:
				w.rotation.y = rotate_toward(w.rotation.y, yaw, dt * 3.5)
				w.actor.roam(Vector3(0, 0, 1.45), "idle", ["walk"])
			else:
				st.how = "up"
				w.actor.play(up, {join = 0.55})
		if st.how == "up":
			# the join carries him from where he stopped to where the movement begins
			w.mount(h.seat())
			h.load_ = Vector2(clampf((w.actor.time - 1.25) * 3.0, 0.0, 1.0) * (1.0 if w.actor.time < 2.2 else 0.0) * -g, clampf((w.actor.time - 1.9) * 2.0, 0.0, 1.0))
			if w.actor.ended:
				st.how = "ride"
				st.t = 0.0
				w.actor.play("horse_sit")
		if st.how == "ride":
			st.t += dt
			var t: float = st.t
			h.speed = 0.0 if t < 0.8 else 1.7 if t < 3.2 else 3.7 if t < 5.4 else 10.5 if t < 9.0 else 0.0
			h.bend = 0.0 if t < 1.6 else -0.22 * g if t < 7.0 else 0.0
			if t >= 9.0 and w.actor.clip == "horse_gallop": w.actor.play("horse_halt")
			elif t < 9.0: w.actor.play("horse_sit" if h._fast < 0.4 else "horse_walk" if h._fast < 2.7 else "horse_trot" if h._fast < 5.2 else "horse_gallop")
			if t > 11.6:
				st.how = "down"
				w.actor.play("horse_off_right" if right else "horse_off")
				h.load_ = Vector2.ZERO
			w.mount(h.seat())
		if st.how == "down": w.mount(h.seat())
		if st.how == "down" and w.actor.ended:
			st.how = "done"
			w.dismount()
			w.actor.play("idle")
		h.step(dt)
		h.rotate_y(h.bend * dt * clampf(h._fast / 1.5, 0.0, 1.0))
		h.position += h.went
		var a := w.actor
		var on: bool = st.how in ["up", "ride", "down"]
		for i in 2:
			var ball: Vector3 = a.spot(17 if i == 0 else 21)
			var iron: Vector3 = h.seat() * Vector3(-0.375 if i == 0 else 0.375, 0.64, -0.20)
			h.feet[i] = ball if on and ball.distance_to(iron) < (0.10 if h.feet[i] == null else 0.20) else null
			var hand: Vector3 = a.held("l" if i == 0 else "r", 0, 0)[0]
			var ready: bool = st.how == "ride" or st.how == "up" and a.time > 2.6
			h.hands[i] = hand if ready else null
		var near: float = 0.6 if st.how in ["walk", "done"] else 0.0
		st.near = lerpf(st.get("near", 0.6), near, 0.06)
		var m := h.position.lerp(w.position, st.near)
		see = m + Vector3(0, 1.15, 0)
		var away := lerpf(4.2, 5.4, maxf(clampf(h._fast / 9.0, 0.0, 1.0), st.near))
		eye = see + Basis(Vector3.UP, h.rotation.y * 0.9 + (0.0 if not right else PI)) * Vector3(-away, 0.7, -away * 0.45)
