extends "res://performer.gd"
# Cass: the one you steer, and every take of her that plays back.
const Tape := preload("res://tape.gd")
const WALKS := ["walk_cool", "walk_brisk", "jog", "run", "sprint", "walk_back"]
const LOW := ["sneak", "crouch_walk"]
const WIDE := 0.27
var job: Node
var take := 0                     # which track
var live := false
var tape: Tape = null
var vel := Vector3.ZERO
var low := false
var state := "free"               # free, hold, busy, throw, dance, cut, gone
var clock := 0                    # ticks in this state
var long := 0
var stand_ := Vector3.ZERO        # where she steps to while she does something
var stand_yaw := 0.0
var grip := {}                    # hands on things: {r = [place, turn], l = ...}
var hold_ := 0.0
var carry_ := -1                  # what she carries
var seen := 0.0                   # how sure they are
var frame_ := Transform3D()
var on_beat := false
var busy_ := 0.0                  # how much of her layer is in the song just now
var spin_ := 0.0
func begin(i: int, live_: bool, t: Tape) -> void:
	take = i
	live = live_
	tape = t
	state = "free"
	vel = Vector3.ZERO
	low = false
	grip = {}
	hold_ = 0.0
	carry_ = -1
	seen = 0.0
	busy_ = 0.0
	clock = 0
	visible = true
	actor.reach.clear()
	actor.over("")
	if riding:
		riding = false
		transform.basis = Basis()
	var p: Array = job.told_.starts[i]
	position = Vector3(p[0], 0, p[1])
	yaw = 0.0
	track(i, live_)
	fade = 0.0
	fig.thin(0.0)
	actor.play("idle", {join = 0.01, again = true})
	if live: show_(1.0 / 60.0)
func there() -> bool: return state != "gone"
func enter(s: String, t := 0) -> void:
	state = s
	clock = 0
	long = t
func reel(t: float) -> void:                     # a take, at any moment, forwards or backwards
	if not tape or tape.n == 0: return
	position = tape.at(int(t)).lerp(tape.at(int(t) + 1), t - floorf(t))
	yaw = lerp_angle(tape.way(int(t)), tape.way(int(t) + 1), t - floorf(t))
	rotation = Vector3(0, yaw, 0)
	tape.show(fig.skel, _i, fig.fist, t)
	fig.finish()
	_bits()
func _bits() -> void: for b: Array in bits: b[0].transform = fig.skel.get_bone_global_pose(b[1]) * (b[2] as Transform3D)
# ---- live: one tick
func tick(w: Dictionary, dt: float) -> void:
	clock += 1
	var way: Vector3 = w.get("way", Vector3.ZERO)
	way.y = 0.0
	match state:
		"free": _walk(way.limit_length(1.0), w, dt)
		"dance":
			vel = vel.move_toward(Vector3.ZERO, dt * 14.0)
			if way.length() > 0.4 and clock > 10: enter("free")
			elif actor.ended or clock > Tape.BAR * 2: enter("free")
		"hold", "busy":
			vel = Vector3.ZERO
			position = position.lerp(stand_, 0.22)
			yaw = lerp_angle(yaw, stand_yaw, 0.25)
			hold_ = move_toward(hold_, 1.0, dt * 7.0)
			actor.roam(Vector3.ZERO, "idle", WALKS)
			if state == "busy" and clock >= long: loose()
		"throw":
			vel = Vector3.ZERO
			if clock < 18:
				position = position.lerp(frame_.origin, 0.2)
				yaw = lerp_angle(yaw, stand_yaw, 0.3)
			elif clock == 18:
				mount(frame_)
				actor.play("hip_throw_a", {join = 0.08})
			else:
				mount(frame_)
				if actor.ended or clock > 18 + 122:
					dismount()
					carry = false
					yaw = rotation.y
					enter("free")
					actor.play("idle")
	if state == "free" or state == "dance": hold_ = move_toward(hold_, 0.0, dt * 6.0)
	_hands()
	var gait := 0.0 if state != "free" else clampf(vel.length() / 1.6, 0.0, 1.0)
	busy_ = maxf(move_toward(busy_, 0.0, dt * 1.6), 1.0 if state in ["busy", "throw", "dance"] else (0.75 if state == "hold" else gait))
	fig.fist.r = 1.0 if carry_ >= 0 or state in ["hold", "busy"] else 0.35
	fig.fist.l = 1.0 if state == "busy" and grip.has("l") else 0.35
	if riding: step(dt)
	else:
		rotation = Vector3(0, yaw, 0)
		step(dt)
	fig.finish()
	_bits()
func _hands() -> void:
	for s: String in ["l", "r"]:
		if hold_ > 0.01 and grip.has(s): actor.reach[s] = [grip[s][0], smoothstep(0.0, 1.0, hold_), grip[s][1]]
		else: actor.reach.erase(s)
	if hold_ <= 0.01 and state == "free": grip = {}
func loose() -> void: enter("free")
func _walk(way: Vector3, w: Dictionary, dt: float) -> void:
	if w.get("sneak", false): low = not low
	var much := way.length()
	var fast := 0.0
	if much > 0.05:
		fast = 1.75 if low else (1.7 if much < 0.6 else 3.8)
		if w.get("run", false) and much > 0.3:
			low = false
			fast = 5.7
	var goal := way.normalized() * fast if much > 0.05 else Vector3.ZERO
	vel = vel.move_toward(goal, dt * (24.0 if goal != Vector3.ZERO else 20.0))
	var from := position
	position += vel * dt
	position = job.keep_out(self, position)
	var went := (position - from) / dt
	went.y = 0.0
	if vel.length() > 0.2 and went.length() < vel.length() * 0.85: vel = vel.lerp(went, 0.5)
	if vel.length() > 0.25: yaw = lerp_angle(yaw, turned(vel), 1.0 - exp(-dt * 13.0))
	var l := Basis(Vector3.UP, yaw).inverse() * vel
	actor.roam(Vector3(-l.x, 0, -l.z), "crouch_idle" if low else "idle", LOW if low else WALKS)
	var turn_ := wrapf(yaw - spin_, -PI, PI) / dt
	spin_ = yaw
	actor.lean = actor.lean.lerp(Vector2(0.0, clampf(turn_ * vel.length() * 0.010, -0.16, 0.16)), 0.15)
# Steps up to something and puts the hands on it.
func at_(spot: Vector3, look: Vector3, hands: Dictionary, t: int, s := "busy") -> void:
	stand_ = spot
	stand_yaw = turned(look)
	grip = hands
	low = false
	enter(s, t)
