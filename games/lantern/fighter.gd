extends "res://body.gd"
# Somebody who fights: walks, hits, holds up the arms, gets hit, falls, stands up.
# you.gd adds the hands at the controller, foe.gd the head of somebody else.
const Person := preload("res://person.gd")
const Hits := preload("res://hits.gd")
const Footwork := preload("res://footwork.gd")
const Blows := preload("res://blows.gd")
const Clips := preload("res://moves.gd")
const WALKS := ["walk", "walk_back", "walk_left", "walk_right", "jog", "run"]
var game: Node
var fig := Person.new()
var who := "ren"
var hp := 100.0
var hp_max := 100.0
var tip := 0.0                    # how far out of balance, up to tip_max
var tip_max := 60.0
var state := "stand"              # stand, blow, guard, dodge, hurt, open, down, rise, pair, dead, play
var clock := 0.0                  # time in this state
var long := 0.0                   # how long it lasts
var yaw := 0.0
var vel := Vector3.ZERO           # in the world, metres a second
var face: Node3D = null           # whom he looks at
var stance := "brawl_idle"
var ready_ := false               # hands up
var size := 1.0
var wide := 0.33
var blow := {}
var blow_name := ""
var hit := Hits.new()
var steps := Footwork.new()
var landed := false
var safe := 0.0                   # nothing touches him this long
var held := ""                    # what is in the hand
var held_left := 0
var since_tip := 9.0
var frozen := 0.0                 # both stand still for a blink when a blow lands
var fling := Vector3.ZERO         # flies back
var bend := Vector3.ZERO          # what a blow does to the trunk: forward, left, turn
var bend_v := Vector3.ZERO
var nod := Vector2.ZERO
var nod_v := Vector2.ZERO
var arms := {l = 0.0, r = 0.0}    # hands up in front of the face
var catch_ := {}                  # {side, who, limb, t}: a hand that meets a blow
var flash := 0.0
var fade := 0.0                    # so close to the camera that you see through them
var tilt_far := 0.0
var foot_clock := 0.0
var down_way := "back"
var part_hit := ""
var resting := false              # lies there and costs nothing any more
var hurt_look := 0.0
var last_from := Vector3.ZERO
func make(name_: String, paint := {}) -> void:
	who = name_
	add_child(fig)
	fig.build(name_, paint)
	fig.rotation.y = PI            # the figure is made looking the other way
	setup(fig.skel, {}, {}, Vector3.BACK)
	size = float(fig.info.tall) / 1.80
	wide = 0.32 * lerpf(1.0, size, 0.9)
	actor.play("idle")
	step(1.0 / 60.0)
func alive() -> bool: return hp > 0.0
func ahead() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
static func turned(d: Vector3) -> float: return atan2(-d.x, -d.z)
func to(o: Node3D) -> Vector3:
	var d := o.position - position
	d.y = 0.0
	return d
func chest() -> Vector3: return actor.spot(3)
func head() -> Vector3: return actor.spot(5, Vector3(0, 0.08, 0))
func solid() -> bool: return not state in ["down", "dead"] and not resting
func enter(s: String, t := 0.0) -> void:
	state = s
	clock = 0.0
	long = t
func free() -> void: pass
func loose() -> void:
	hit.stop()
	blow = {}
	blow_name = ""
	catch_ = {}
	steps.stop(actor)
	actor.over("")
func stand() -> void:
	loose()
	enter("stand")
# ---- hands and things
func take(thing: String, left := 0) -> void:
	held = thing
	held_left = left if left > 0 else int(Blows.THINGS[thing].lasts)
	hold("r", game.things.make(thing))
func lose() -> String:
	var t := held
	held = ""
	hold("r", null)
	return t
func way_held() -> String: return Blows.THINGS[held].way if held != "" else ""
# ---- a blow
# `quick` is how fast it winds up: you start in the middle of it, foes show it first.
func strike(n: String, wind := 1.0, foe: Node3D = null) -> void:
	loose()
	blow = Blows.ALL[n]
	blow_name = n
	chosen = false
	landed = false
	enter("blow")
	var slow := wind < 0.999
	var i := Clips.info(blow.clip)
	actor.play(blow.clip, {from = 0.0 if slow else float(blow.from) / Clips.FPS, rate = wind if slow else float(blow.rate), join = 0.10 if not slow else 0.16})
	var what := {}
	if blow.has("hold"):
		var l: Array = Blows.THINGS[held].long if held != "" else [0.0, 0.1]
		what = {hold = "r", low = l[0], high = l[1], r = 0.07}
	else: what = {limb = i.limb, r = 0.10 if blow.has("kick") else 0.08}
	hit.start(actor, what)
	if foe: face = foe
func wind_left() -> float: return maxf(0.0, (float(Clips.info(blow.clip).hit) - actor.frame()) / Clips.FPS / maxf(actor.rate, 0.05)) if not blow.is_empty() else 0.0
# Where he has to be for the blow to meet them: the last bit is a step, not a slide.
func reach_of(n: String) -> float:
	var b: Dictionary = Blows.ALL[n]
	var i := Clips.info(b.clip)
	if b.has("hold"):
		var l: Array = Blows.THINGS[held].long if held != "" else [0.0, 0.2]
		return (0.62 + float(l[1]) * 0.75) * size
	return float(i.reach) * size + 0.02
func close_in(dt: float) -> void:
	if blow.is_empty() or face == null or not is_instance_valid(face) or landed: return
	var t := wind_left()
	if t <= 0.0: return
	var d := to(face)
	var far := d.length()
	if far < 0.05 or far > 3.4: return
	var now := Clips.path_at(actor.clip, actor.time, false)
	var then_ := Clips.path_at(actor.clip, float(actor.info.hit) / Clips.FPS, false)
	var comes := (then_.y - now.y) * actor.leg                    # what the movement itself still walks
	var rest := reach_of(blow_name) - (then_.y if not blow.has("hold") else 0.0) * actor.leg       # and how long the arm is at the end of it
	var need: float = far - (rest + face.wide * 0.42) - comes
	var most := (5.2 if blow.has("big") else 4.2) * (1.0 if self == game.you else 0.55)
	if chosen:                                        # picked with the stick: somebody who backs off is followed
		most = 6.0
		need += maxf(0.0, (face.vel as Vector3).dot(d / far)) * t + 0.06
	if need > most * t and far < 2.4: actor.rate = maxf(float(blow.rate) * 0.42, actor.rate * most * t / need)      # a little further: the blow waits for the step
	slide = d / far * clampf(need / maxf(t, dt), -2.0, most)
var slide := Vector3.ZERO
var chosen := false
# ---- being hit
# `h` is what hits.gd found: part, place, way
func bump(way: Vector3, much: float, high: bool) -> void:
	var l := way.rotated(Vector3.UP, -yaw)                       # seen from the body: -z ahead
	bend_v += Vector3(-l.z * -1.0, 0, 0) * much * 5.0 + Vector3(0, -l.x, -l.x * 1.4) * much * 5.5
	if high: nod_v += Vector2(-l.x * 1.6, 0.5 - l.y) * much * 9.0
func reel(way: Vector3, far: float, t: float) -> void:
	loose()
	enter("hurt", t)
	actor.play("brawl_idle" if ready_ else "idle", {join = 0.12})
	steps.go(actor, way * far, clampf(0.16 + far * 0.22, 0.16, 0.42), 0.05 + 0.04 * far)
func fall(way: Vector3, how: String) -> void:
	loose()
	enter("down")
	var front := way.dot(ahead())                                 # hit from behind: falls on the face
	if front > 0.35:
		down_way = "face"
		actor.play("fall_face", {rate = 1.35, from = 0.12})
	else:
		down_way = "back"
		if front > -0.5: yaw = rotate_toward(yaw, turned(-way), 1.2)
		var k: String = {sweep = "fall_back", lift = "knock_back", down = "knock_back"}.get(how, "die_back")
		actor.play(k, {rate = 1.15 if k != "die_back" else 1.4, from = 0.0 if k != "die_back" else 0.15, join = 0.10})
	fling = way
func rise() -> void:
	resting = false
	enter("rise")
	safe = 0.5
	actor.play("up_back_fast" if down_way == "back" else "up_face", {rate = 1.15 if down_way == "back" else 1.75})
func broken(t := 2.4) -> void:                                       # out of balance: open to a throw
	loose()
	enter("open", t)
	actor.play("shield_break", {rate = 1.1})
	actor.then("walk_drunk", {rate = 0.35})
	tip = tip_max
# ---- both together
func hold_on(frame: Transform3D, clip: String, mirror := false) -> void:
	loose()
	enter("pair")
	vel = Vector3.ZERO
	fling = Vector3.ZERO
	actor.play(clip, {join = 0.22, flip = mirror})
	mount(frame)
func let_go() -> void:
	riding = false
	position.y = 0.0
	var up := actor.place.basis * (actor.turn[0] * Vector3.UP)
	var f := actor.place.basis * (actor.turn[0] * Vector3.BACK)
	if absf(up.y) < 0.6: f = -up if actor.info.end == "back" else up
	var to_yaw := turned(f)
	if actor.info.end == "stand":
		yaw = to_yaw
		rotation = Vector3(0, yaw, 0)
		actor.reframe(global_transform * Transform3D(Basis(ROUND), Vector3.ZERO))
	else: yaw = rotation.y
# ---- every step
func tick(dt: float) -> void:
	if resting: return
	flash = maxf(0.0, flash - dt * 7.0)
	if frozen > 0.0:
		frozen -= dt
		look_on(0.0)
		return
	clock += dt
	safe = maxf(0.0, safe - dt)
	since_tip += dt
	if since_tip > 1.6 and state != "open" and alive(): tip = maxf(0.0, tip - dt * tip_max * 0.16)
	slide = Vector3.ZERO
	var go := Vector3.ZERO
	match state:
		"stand", "guard":
			go = vel
			var a := vel.rotated(Vector3.UP, -yaw)
			var up := ready_ or state == "guard"
			actor.roam(Vector3(-a.x, 0, -a.z), stance if up else rest_pose(), WALKS)
			actor.over("" if not up or vel.length() < 0.12 else stance)
		"blow":
			close_in(dt)
			go = slide
			if actor.ended: stand()
		"hurt": if clock >= long and not steps.on: stand()
		"dodge": if clock >= long: stand()
		"play": if actor.ended and long <= 0.0: stand()
		"open":
			if clock >= long:
				tip = tip_max * 0.35
				stand()
		"down":
			if alive() and actor.ended and clock > long + 0.9: rise()
			elif not alive() and self != game.you and actor.ended and clock > 3.0: settle()
		"rise": if actor.ended or actor.may_leave() and clock > 1.0: stand()
	if fling.length_squared() > 0.0004:
		go += fling * 3.6
		fling *= exp(-3.6 * dt)
	if not riding:
		position += go * dt + steps.step(actor, dt)
		if state in ["blow", "rise", "play"]: position += Basis(Vector3.UP, yaw) * (motion_before * 1.0)
		var was := position
		position = game.keep_in(position, wide)
		if steps.on and was != position: steps.way += position - was
		position.y = lerpf(position.y, game.floor_at(position), minf(1.0, dt * 14.0))
		rotation = Vector3(0, yaw, 0)
	# springs: what a blow does to the trunk and the head
	bend_v += (-bend * 190.0 - bend_v * 15.0) * dt
	bend += bend_v * dt
	nod_v += (-nod * 230.0 - nod_v * 15.0) * dt
	nod += nod_v * dt
	bend = bend.clamp(Vector3(-0.6, -0.5, -0.7), Vector3(0.7, 0.5, 0.7))
	nod = nod.clamp(Vector2(-0.9, -0.7), Vector2(0.9, 0.7))
	actor.lean = Vector2(bend.x + tilt_far, bend.y)
	actor.twist = bend.z
	actor.look = nod
	hands_(dt)
	step(dt)
	motion_before = motion if state in ["blow", "rise", "play"] else Vector3.ZERO
	if state in ["blow", "play"]: yaw += spin
	fig.finish()
	look_on(dt)
	sound_steps()
var motion_before := Vector3.ZERO
func rest_pose() -> String: return "idle"
func settle() -> void:
	resting = true
	step(1.0 / 60.0)
func turn_to(at_: Vector3, rate_: float, dt: float) -> void:
	var d := at_ - position
	d.y = 0.0
	if d.length() > 0.05: yaw = rotate_toward(yaw, turned(d), rate_ * dt)
# Hands that go somewhere on purpose: up before the face, or to the wrist that comes flying.
func hands_(dt: float) -> void:
	actor.reach = {}
	var b := Basis(Vector3.UP, yaw)
	var guard_ := state == "guard" and held == ""
	for s: String in ["l", "r"]:
		arms[s] = move_toward(arms[s], 1.0 if guard_ else 0.0, dt * 14.0)
		if arms[s] <= 0.0: continue
		var x := -1.0 if s == "l" else 1.0
		var h := actor.spot(5)
		var goal := h + b * Vector3(x * 0.115 * size, (0.03 if s == "l" else -0.03) * size, (-0.27 if s == "l" else -0.21) * size)
		actor.reach[s] = [goal, smoothstep(0.0, 1.0, arms[s])]
	if not catch_.is_empty():
		catch_.t -= dt
		if catch_.t <= 0.0 or not is_instance_valid(catch_.who): catch_ = {}
		else:
			var o: Node3D = catch_.who
			var i: int = {l = 9, r = 13}[catch_.limb] if catch_.limb in ["l", "r"] else int(catch_.limb)
			var at_: Vector3 = o.actor.spot(i)
			actor.reach[catch_.side] = [at_.lerp(chest() + b * Vector3(0, 0.1, -0.35), 0.35), smoothstep(0.0, 0.25, catch_.t)]
	var open_ := 0.0 if not catch_.is_empty() else 1.0
	for s: String in ["l", "r"]:
		var want := 1.0 if ready_ or state in ["blow", "guard"] or (s == "r" and held != "") else 0.35
		if state in ["down", "dead", "open"]: want = 0.25
		if not catch_.is_empty() and catch_.side == s: want = open_
		if not blow.is_empty() and (blow_name == "palm" or blow_name == "lunge" and self == game.you): want = 0.05 if s == "r" else want
		fig.fist[s] = move_toward(fig.fist[s], want, dt * 9.0)
func look_on(_dt: float) -> void:
	var c: PackedVector3Array = game.stage.around(position + Vector3(0, 0.9, 0))
	for k: String in fig.mats: fig.mats[k].set_shader_parameter("cube", c)
	var eye: Vector3 = game.cam.global_position - position
	var near := smoothstep(1.15, 0.65, Vector2(eye.x, eye.z).length()) if game.cam.scene.is_empty() and eye.y < 2.3 else 0.0
	if near != fade:
		fade = near
		for k: String in fig.mats: fig.mats[k].set_shader_parameter("fade", near * 1.01)
	for k: String in fig.mats: if k != "eyes" and k != "brows": fig.mats[k].set_shader_parameter("flash", flash)
	if fig.mats.has("skin"): fig.mats.skin.set_shader_parameter("hurt", clampf(1.0 - hp / hp_max, 0.0, 1.0) * hurt_look)
func sound_steps() -> void:
	if state in ["stand", "guard", "dodge", "blow", "hurt"]: for f: String in actor.fell: game.footfall(self, actor.spot(16 if f == "l" else 20))
