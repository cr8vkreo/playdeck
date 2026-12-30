extends RefCounted
# One player: what hands ask for becomes movement, handles, shots and defence.
# Sixty steps a second, no pictures, always the same outcome for the same hands.
const C = preload("court.gd")
const Form = preload("form.gd")
const H = preload("handles.gd")
const DT := 1.0 / 60.0
const FLICK := 13             # a flick is back in the middle within this
const HOLD := 12              # held this long, it is a shot
var world
var seat := 0
var team := 0
var kit := {}
var id := ""
var tall := 1.95
var reach := 2.55
# Hands. Directions are in the world (x, z).
var pad := {m = Vector2.ZERO, s = Vector2.ZERO, turbo = false, guard = false, shoot = false, pass_ = false, steal = false, jump = false, pick = false, lights = false}
var was := pad.duplicate()
# Body
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var face := 0.0
var air := 0.0
var vy := 0.0
var state := "move"
var t := 0
var hand := 1                 # 1 right, -1 left
var bounce := 0.0             # where the dribble is, 0..1
var wind := 1.0               # breath
var move := ""                # the dribble move he is in
var wish := ""                # and the one after it
var wish_age := 0
var push := Vector2.ZERO      # which way the move goes
var chain := 0
var chain_age := 0
var last_moves: Array = []
var advantage := 0            # defender is beaten for this long
var picked_up := false        # has stopped his dribble
var shot := {}                # the shot he is taking
var stagger := 0
var hands_up := false
var stance := false
var gest := {on = false, age = 0, sweep = 0.0, last = Vector2.ZERO, dir = Vector2.ZERO, used = false, sizing = false}
var used_shot := false
var hot := 0
var stats := {points = 0, made = 0, taken = 0, greens = 0, rebounds = 0, assists = 0, steals = 0, blocks = 0, ankles = 0, dunks = 0, style = 0}
var plan := {}                # for the computer
var spin_from := 0.0
var last_face := 0.0
var hang := 0
var crossing := 0             # the ball goes over to the other hand, while he keeps moving
var cross_from := Vector3.ZERO
var side_age := 0             # how long the stick has leaned to one side
var side_was := 0
var side_hand := 1            # and the hand that belongs to that side
var side_lock := 0            # just did a move of his own choice: leave the ball where he put it
var burst := 0                # the first steps of a sprint
var planted := 0              # a hard stop or turn: the foot digs in
var triple := false           # has it in both hands and has not put it on the floor yet
var own_at := 0               # where he is in his own size-up
var cut := 0                  # a sharp turn at speed: off the outside foot
var bumped := 0               # ran into somebody: this long he is slowed
var bump_k := 1.0             # and to how much of his speed
var free_for := 0             # nobody may shove him (just caught, getting up)

func setup(w, seat_: int, team_: int, who: String, people: Dictionary):
	world = w; seat = seat_; team = team_; id = who; kit = people; tall = kit.tall; reach = tall * 1.325 + (0.03 if who in ["osei", "stahl", "crowe"] else 0.0)

func r(key: String) -> float: return float(kit[key]) / 99.0
func ahead() -> Vector2: return Vector2(sin(face), cos(face))
func right() -> Vector2: return Vector2(-cos(face), sin(face))
func to_hoop() -> Vector2: return -pos.normalized() if pos.length() > 0.05 else Vector2(0, -1)
func dist() -> float: return pos.length()
func has() -> bool: return world.ball.mode == "held" and world.ball.by == seat
func place(side: float, up: float, fwd: float) -> Vector3:
	var p := pos + right() * side * hand + ahead() * fwd; return Vector3(p.x, up, p.y)
func pos3(off: Vector2, up: float) -> Vector3: return Vector3(pos.x + off.x, up, pos.y + off.y)
func enter(s: String): state = s; t = 0
func pressed(k: String) -> bool: return pad[k] and not was[k]
func released(k: String) -> bool: return was[k] and not pad[k]
func top_speed(turbo: bool) -> float:
	var v := lerpf(2.1, 2.7, r("speed")) if not turbo else lerpf(3.8, 5.3, r("speed"))
	if has(): v *= lerpf(0.84, 0.97, r("handle"))
	if stance and not has(): v = lerpf(2.3, 3.25, (r("speed") + r("guard")) * 0.5) * (1.12 if turbo else 1.0)
	if bumped > 0: v *= lerpf(1.0, bump_k, clampf(bumped / 14.0, 0, 1))
	return v * lerpf(0.86, 1.0, clampf(wind * 2.2, 0, 1)) * (1.08 if world.lights.team == team else 1.0)

var lit_press := false
var was_pick := false
func pressed_lights() -> bool: return lit_press
func meter_full() -> bool: return world.meter[team] >= world.FULL
func reset():
	vel = Vector2.ZERO; air = 0.0; vy = 0.0; state = "move"; t = 0; hand = 1; bounce = 0.0; move = ""; wish = ""; chain = 0; chain_age = 0; last_moves.clear(); advantage = 0; picked_up = false; shot = {}; hang = 0; swapped = false; stance = false; plan.clear(); wind = minf(1.0, wind + 0.35); gest.on = false; gest.sizing = false; cut = 0; bumped = 0; free_for = 0; triple = false; own_at = 0; crossing = 0; side_age = 0; side_was = 0; side_lock = 0; burst = 0; planted = 0

# ---------------------------------------------------------------- each step
func step():
	t += 1
	hands_up = false; lit_press = pressed("lights")
	if advantage > 0: advantage -= 1
	if free_for > 0: free_for -= 1
	if bumped > 0: bumped -= 1
	if chain_age > 0:
		chain_age -= 1
		if chain_age == 0: chain = 0; last_moves.clear()
	read_stick()
	match state:
		"move": moving()
		"dribble": dribbling()
		"shot": shooting()
		"pass": if t < 12: slow(0.90)
		"jump": jumping()
		"reach": reaching()
		"land":
			slow(0.86)
		"stumble":
			vel = vel.move_toward(push * 1.6, 0.25) if t < 14 else vel * 0.90
			if t >= stagger: enter("move")
		"fall":
			vel *= 0.90
			if t >= stagger: enter("move"); free_for = 30
		"check": slow(0.8)
		"win", "sad": slow(0.85)
	if state == "pass" and t >= 24: enter("move")
	if state == "land" and t >= stagger: enter("move")
	# breath
	var hard: bool = pad.turbo and vel.length() > 3.3
	wind = clampf(wind - (0.0021 if hard else -0.0026 if vel.length() < 2.0 else -0.0014), 0.0, 1.0)
	# up and down
	if air > 0.0 or vy > 0.0:
		vy -= C.G * DT; air += vy * DT
		if air <= 0.0: air = 0.0; vy = 0.0; landed()
	pos += vel * DT
	hold_in()
	# from one thing to the next the ball goes on from where it is: it never skips
	var key := state + move + str(triple) + str(picked_up); eased *= 0.80
	if has() and state != "shot":
		var now := ball_way()
		if key != was_key and was_has: eased = ball_seen + vel_3() * DT - now; if eased.length() > 0.6: eased = Vector3.ZERO
		ball_seen = now + eased; was_has = true
	else: was_has = has(); eased = Vector3.ZERO; ball_seen = shot_ball() if has() else world.ball.p
	was_key = key
	if side_lock > 0: side_lock -= 1
	if planted > 0: planted -= 1
	if cut > 0:
		cut -= 1
		if cut == 0 and pad.m.length() > 0.5: burst = maxi(burst, 13)      # and away from it
	if has() and state in ["move"] and not picked_up and not triple: carry()
	else: crossing = 0; side_age = 0
	was = pad.duplicate()

func hold_in():
	var m := 0.25 if not has() else 0.05
	if has(): m = -0.12          # he keeps the ball in play himself
	pos.x = clampf(pos.x, -C.SIDE - m, C.SIDE + m); pos.y = clampf(pos.y, C.BASE_Z - m, C.TOP_Z + m)
	# the post stands behind the board
	if pos.y < -1.2 and absf(pos.x) < 0.3: pos.y = -1.2
	# and up there the board itself is in the way of a head
	if tall + air > C.BOARD_Y - C.BOARD.y - 0.04 and absf(pos.x) < C.BOARD.x + 0.16:
		if pos.y > C.BOARD_Z - 0.03: pos.y = maxf(pos.y, C.BOARD_Z + 0.24)
		else: pos.y = minf(pos.y, C.BOARD_Z - 0.32)

func slow(k: float): vel *= k
func toward(v: Vector2, grip: float): vel = vel.move_toward(v, grip * DT)
func turn_to(a: float, rate: float): face = lerp_angle(face, a, clampf(rate, 0, 1)); face = wrapf(face, -PI, PI)
static func yaw_of(v: Vector2) -> float: return atan2(v.x, v.y)

func moving():
	var m: Vector2 = pad.m; var go: float = m.length()
	var own := has()
	if own and picked_up:
		# the dribble is gone: he may turn, no more
		slow(0.80); turn_to(yaw_of(m) if go > 0.4 else yaw_of(to_hoop()), 0.14); ball_keys(); return
	if world.phase == "check": slow(0.8); return
	if own and triple:
		var d: Object = world.guard_of(self); slow(0.78); turn_to(yaw_of(to_hoop()), 0.16)
		if go > 0.42 and world.phase == "live": triple = false; bounce = 0.36; burst = 14; side_lock = 14      # the first step puts it on the floor
		else: ball_keys(); return
	stance = pad.guard and not own
	var full := top_speed(pad.turbo and wind > 0.02); var want := m * full
	var sp := vel.length()
	run(want, 1.0 if not own else lerpf(0.82, 1.0, r("handle")), 0.5 if advantage > 0 and not own else 1.0)
	# where he looks
	if own:
		var a := yaw_of(to_hoop()); var d: Object = world.guard_of(self)
		if sp > 2.2 and go > 0.3: a = lerp_angle(yaw_of(vel), yaw_of(to_hoop()), 0.22 if sp > 4.5 else 0.42)
		elif d and d.pos.distance_to(pos) < 3.0: a = lerp_angle(a, yaw_of(d.pos - pos), 0.35) + 0.55 * hand * world.pressure(self)      # the shoulder between him and the ball
		turn_to(a, 0.20)
		ball_keys()
	else:
		var b: Vector2 = C.flat(world.ball.p); var a := yaw_of(b - pos)
		if stance: turn_to(a, 0.24)
		elif sp > 3.0 and go > 0.3: turn_to(yaw_of(vel), 0.20)
		else: turn_to(a, 0.13)
		free_keys()

# Weight. From a stand he pushes off, at speed he leans into a curve, a sharp
# turn has to be stopped first, and a sprint starts with a burst.
func run(want: Vector2, skill: float, fresh: float):
	var sp := vel.length(); var ws := want.length(); var quick := r("speed"); var loose_: bool = stance and not has()
	if pressed("turbo") or (pad.turbo and sp < 1.6 and ws > 3.0 and burst <= -30): burst = 16
	burst = maxi(burst - 1, -60)
	var up := lerpf(5.4, 7.4, quick) * skill * fresh; var stop := lerpf(7.0, 9.5, quick) * fresh
	# the first steps are the quick ones, the last bit of speed takes a while
	up *= lerpf(1.15, 0.60, clampf(sp / 5.2, 0, 1))
	if loose_: up *= 1.35; stop *= 1.35
	if burst > 0: up *= 1.12
	if ws < 0.3:
		if sp > 3.6 and planted <= 0: planted = 12
		vel = vel.move_toward(Vector2.ZERO, stop * DT); return
	if sp < 2.4: vel = vel.move_toward(want, up * 1.05 * DT); return
	var a := vel.angle_to(want)
	if absf(a) > 1.75:
		if planted <= 0 and sp > 3.1: planted = 12; cut = 12
		vel = vel.move_toward(want, stop * 1.65 * DT); return
	# between a curve and turning back: he plants the outside foot, gives up some speed and is off the other way
	if absf(a) > 0.85 and sp > 3.2 and planted <= 0 and cut <= 0: planted = 11; cut = 11
	if cut > 0:
		var hard := minf(absf(a), 9.0 * lerpf(0.85, 1.1, quick) * lerpf(0.85, 1.0, skill) * DT); vel = vel.normalized().rotated(signf(a) * hard) * move_toward(sp, maxf(2.0, ws * 0.60), stop * 1.25 * DT); return
	var turn := lerpf(6.0, 3.4, clampf((sp - 2.0) / 3.4, 0, 1)) * lerpf(0.9, 1.12, quick) * lerpf(0.9, 1.0, skill) * fresh * DT
	var da := clampf(a, -turn, turn); sp = move_toward(sp, ws * lerpf(1.0, 0.78, clampf(absf(a) / 1.6, 0, 1)), (up if ws > sp else stop) * DT)
	vel = vel.normalized().rotated(da) * sp

# The dribble under the left stick: lean the stick to a side and the ball goes
# over to that hand, on the next bounce, without breaking his stride.
const CROSS := 24
func carry():
	if crossing > 0:
		crossing += 1
		if crossing > CROSS: crossing = 0; hand = -hand; bounce = 0.0; side_age = 0
		return
	var h := to_hoop(); var seen: Vector2 = pad.get("across", Vector2(-h.y, h.x)); var lat: float = pad.m.dot(seen); var s := 0
	if absf(lat) > 0.38: s = int(signf(lat))
	# which hand that is depends on how he stands on the screen when the stick goes over
	if s != side_was:
		side_was = s; side_age = 0; side_hand = hand; var way := right().dot(seen)
		if s != 0: side_hand = s * int(signf(way)) if absf(way) > 0.12 else hand
	elif s != 0:
		side_age += 1
		# he has turned round in the meantime
		var way := right().dot(seen)
		if side_age > 14 and absf(way) > 0.5: side_hand = s * int(signf(way))
	var want := side_hand if s != 0 else hand
	var due: bool = want != hand and side_age >= 2 and side_lock <= 0 and world.phase == "live"
	bounce = fmod(bounce + DT * lerpf(1.35, 1.80, clampf(vel.length() / 5.0, 0, 1)) * (1.7 if due else 1.0), 1.0)
	if due and (bounce < 0.34 or bounce > 0.90): cross_from = Vector3(0.42, ball_at().y, lerpf(0.16, 0.52, clampf(vel.length() / 6.0, 0, 1))); crossing = 1; world.say("switch", {seat = seat})

func ball_keys():
	if world.phase != "live": return
	if wish != "":
		wish_age -= 1
		var w := wish
		if wish_age <= 0: wish = ""
		if not picked_up: wish = ""; start_move(w); return
	if pressed("shoot"): start_shot(Vector2.ZERO, false); return
	if pressed("pass_"): world.pass_from(self, false); return
	if pressed("jump"): world.pass_from(self, true); return

func free_keys():
	if world.phase != "live": return
	var foe: bool = world.ball.team != team or world.ball.mode == "loose"
	if pressed("jump"): leap(); return
	if foe and pressed("steal"): enter("reach"); push = (C.flat(world.ball.p) - pos).normalized(); return
	if foe and world.ball.mode == "held" and pad.s.length() > 0.55:
		var c: float = pad.s.normalized().dot(to_hoop())
		hands_up = true
		if absf(c) < 0.5 and gest.age == 3: enter("reach"); push = pad.s.normalized()

func leap():
	enter("jump"); vy = lerpf(3.0, 3.75, (r("block") + r("rebound")) * 0.5) + (0.35 if vel.length() > 3.0 else 0.0); air = 0.01; hands_up = true
	world.say("leap", {seat = seat})

func jumping():
	hands_up = true; vel *= 0.992
	turn_to(yaw_of(C.flat(world.ball.p) - pos), 0.10)

func landed():
	world.say("land", {seat = seat})
	if state == "jump": enter("land"); stagger = 14
	elif state == "shot": enter("land"); stagger = int(shot.get("rest", 14)); shot = {}

func reaching():
	slow(0.93)
	turn_to(yaw_of(C.flat(world.ball.p) - pos), 0.16)
	if t >= 8 and t <= 14: world.try_steal(self)
	if t >= 32: enter("move")

# ---------------------------------------------------------------- the stick
func read_stick():
	var s: Vector2 = pad.s; var n := s.length(); var g := gest
	if state == "shot":
		if shot.get("by") == "stick" and n < 0.35 and not shot.has("let"): shot.let = t
		return
	if not has(): 
		if n > 0.5: g.age += 1
		else: g.age = 0
		g.on = false; return
	if not g.on:
		if n > 0.55: g.on = true; g.age = 0; g.sweep = 0.0; g.last = s; g.dir = s; g.used = false; g.most = n
		return
	g.age += 1
	if n > 0.3:
		if g.last.length() > 0.3: g.sweep += g.last.angle_to(s)
		g.last = s
		if n >= g.most: g.most = n; g.dir = s
	if g.used:
		if g.sizing and n > 0.5 and not picked_up and world.phase == "live":
			# held at the hoop he keeps working; pulled down out of it he shoots
			var up := s.normalized().dot(to_hoop())
			if up < -0.55 and (state == "move" or (state == "dribble" and t >= 8)): g.sizing = false; start_shot(s.normalized(), true)
			elif up > 0.3 and ((state == "move" and t >= 1) or (state == "dribble" and t >= int(H.ALL[move].next))): start_move("own"); soft = true
			return
		if n < 0.3: g.on = false; g.sizing = false
		return
	if absf(g.sweep) > 3.6: g.used = true; ask(g.dir, g.sweep); return
	if n < (0.35 if absf(g.sweep) > 0.8 else maxf(0.35, g.most * 0.6)):          # the thumb is on its way back: that was the flick
		g.on = n >= 0.3; g.used = true
		if g.age <= FLICK + (10 if absf(g.sweep) > 1.2 else 0): ask(g.dir, g.sweep)
		return
	if g.age >= (HOLD if s.normalized().dot(to_hoop()) > -0.55 and (vel.dot(to_hoop()) < 1.8 or dist() > 5.6) else 9) and absf(g.sweep) < 1.0 and world.phase == "live" and state in ["move", "dribble"] and (state == "move" or t >= 8):
		g.used = true; held_stick(s.normalized())

# The stick held, not flicked. Pulled down, away from the hoop: the shot. At the hoop: his own size-up, for as long as
# it is held. To a side: one long escape dribble that way. On the way to the rim every side of it is a finish.
func held_stick(d: Vector2):
	var h := to_hoop(); var up := d.dot(h)
	if picked_up or up < -0.55 or (dist() < 5.4 and (vel.dot(h) > 1.4 or dist() < 2.2)): start_shot(d, true); return
	if triple: ask(d, 0.0); return
	if up > 0.55: gest.sizing = true; start_move("own"); soft = true; return
	var side := Vector2(-h.y, h.x) * hand; start_move("escape_out" if d.dot(side) > 0.0 else "escape")

func ask(d: Vector2, sweep: float):
	if picked_up or world.phase != "live" or not state in ["move", "dribble"]: return
	var h := to_hoop(); var side := Vector2(-h.y, h.x) * hand; var g: Object = world.guard_of(self); var close: bool = g != null and g.pos.distance_to(pos) < 1.75 and g.air < 0.1 and (g.pos - pos).normalized().dot(ahead()) > 0.45
	# sideways is read from how he stands towards the hoop, as on the screen
	var still: bool = vel.length() < 1.3 and pad.m.length() < 0.35
	if triple:
		triple = true if d.dot(h) > -0.5 else false
		if triple: jab_way = d.dot(side) * hand; start_move("jab"); return
	var mv := H.pick(d.dot(h), -d.dot(side), sweep, pad.turbo, pad.guard, close, still)
	if state == "dribble":
		# the hand he will have when the next one starts decides
		if H.ALL[move].get("swap", false) and not swapped: mv = H.pick(d.dot(h), d.dot(side), sweep, pad.turbo, pad.guard, close, still)
		wish = mv; wish_age = 50
	else: start_move(mv)

var swapped := false
var soft := false              # part of a size-up: it shows more than it hurts
var jab_way := 0.0
var lunge := 1.0
const PUSH := 10               # the legs need this long to get him going
var kick := Vector2.ZERO
func start_move(m: String):
	if m == "own": var l: Array = H.OWN.get(id, ["size", "cross"]); m = l[own_at % l.size()]; own_at += 1
	if m != "jab": triple = false
	var k: Dictionary = H.ALL[m]
	move = m; swapped = false; soft = false
	crossing = 0; side_lock = 34
	enter("dribble")
	chain += 1; chain_age = 95
	wind = maxf(0.0, wind - k.cost * lerpf(1.25, 0.75, r("handle")))
	var h := to_hoop(); var side := Vector2(-h.y, h.x) * hand; var go: Array = k.go
	# the left stick bends the push, the move decides most of it
	push = (side * go[1] + h * go[2]).normalized() if absf(go[1]) + absf(go[2]) > 0.01 else Vector2.ZERO
	# The left stick says whether he goes anywhere with it. Left alone the move stays where he stands.
	lunge = 0.24 if m != "retreat" else 0.75
	if pad.m.length() > 0.3 and not k.get("keep", false):
		var m2: Vector2 = pad.m.normalized(); var w := 0.58 if m != "retreat" else 0.25; var with_ := m2.dot(push); lunge = clampf(pad.m.length(), 0.3, 1.0) * lerpf(0.55, 1.0, clampf(with_ + 0.6, 0, 1))
		if with_ > -0.35: push = push.lerp(m2, w).normalized()
	elif vel.length() > 2.5: lunge = 0.7
	if k.get("far", false): lunge = maxf(lunge, 0.92) * pow(0.70, chain - 1)      # the first one gets room, the next ones less
	spin_from = face
	world.say("handle", {seat = seat, move = m})

func dribbling():
	var k: Dictionary = H.ALL[move]; var go: Array = k.go
	if k.get("held", false):
		slow(0.7); turn_to(yaw_of(to_hoop()), 0.16)
		if t == int(k.bite): push = (Vector2(-to_hoop().y, to_hoop().x) * signf(jab_way) + to_hoop() * 0.6).normalized(); world.bite(self, k)
		if t >= int(k.next):
			if pressed("shoot"): enter("move"); start_shot(Vector2.ZERO, false); return
			if pressed("pass_"): enter("move"); world.pass_from(self, false); return
			if wish != "": var w := wish; wish = ""; enter("move"); triple = false; start_move(w); return
			if pad.m.length() > 0.42: enter("move"); triple = false; bounce = 0.36; burst = 16; side_lock = 14; return
		if t >= int(k.len): enter("move")
		return
	if t < go[0]:
		toward(pad.m * 2.2 if k.get("keep", false) else vel * 0.90, 16.0)
		if not k.get("keep", false): vel *= 0.965
	elif t == int(go[0]) or t < int(go[0]) + PUSH:
		var tired := lerpf(0.70, 1.0, clampf(wind * 2.0, 0, 1)) * lerpf(1.0, 0.80, clampf((chain - 4) / 5.0, 0, 1))
		if t == int(go[0]): kick = push * go[3] * lunge * lerpf(0.82, 1.06, r("handle")) * tired
		vel = vel.move_toward(kick, maxf(kick.length(), 1.0) / PUSH)
	else:
		var out: Vector2 = pad.m * top_speed(pad.turbo)
		toward(out if t > go[0] + 14 else vel, 7.0)
	if k.has("turn"):
		var u := clampf((t - 4.0) / (k.next - 4.0), 0, 1); u = u * u * (3.0 - 2.0 * u)
		if k.turn >= 1.0: face = wrapf(spin_from + TAU * u * -hand if not swapped else spin_from + TAU * u * hand, -PI, PI)
		else: face = wrapf(spin_from + sin(u * PI) * 2.0 * -hand, -PI, PI)
	else: turn_to(yaw_of(to_hoop()) if vel.length() < 3.4 else lerp_angle(yaw_of(vel), yaw_of(to_hoop()), 0.45), 0.16)
	if t == int(k.bite): world.bite(self, k)
	if k.get("swap", false) and not swapped and t >= int(k.next) - 2: swapped = true; hand = -hand
	if t >= int(k.next):
		if pressed("shoot"): bounce = 0.0; enter("move"); start_shot(Vector2.ZERO, false); return
		if pressed("pass_"): enter("move"); world.pass_from(self, false); return
		if wish != "":
			var w := wish; wish = ""; start_move(w); return
	if t >= int(k.len): enter("move"); bounce = 0.0; side_lock = 34; side_was = 0
	if state == "dribble" and k.get("nut", false) and t >= 16 and t <= 35 and world.lost_nutmeg(self): return

# Where the ball is while he has it, in the world.
func ball_at() -> Vector3:
	var p := ball_way() + eased
	if p.y < 2.35: return shielded(p) if state == "move" or (state == "dribble" and not H.ALL[move].get("nut", false)) else p
	return C.clear_of(p, C.BALL_R + 0.004, pos)
var eased := Vector3.ZERO
var ball_seen := Vector3.ZERO
var was_key := ""
var was_has := false
func vel_3() -> Vector3: return Vector3(vel.x, 0, vel.y)
# He keeps his body between the ball and whoever is on him: it does not go through them.
func shielded(p: Vector3) -> Vector3:
	for d in world.foes(self):
		if d.state == "fall" or d.air > 0.3: continue
		var off: Vector2 = Vector2(p.x, p.z) - d.pos; var n: float = off.length(); var room := 0.50
		if n >= room: continue
		# round the side it is on, not back through his own body
		var line: Vector2 = d.pos - pos; var u := line.normalized() if line.length() > 0.05 else ahead(); var out := Vector2(-u.y, u.x); out *= 1.0 if out.dot(right() * hand) > 0.0 else -1.0
		var to := (off / maxf(n, 0.01) * 0.5 + out * 0.9 - u * 0.35).normalized(); var need := room - n; p += Vector3(to.x, 0, to.y) * need * 1.25
	return p
func ball_way() -> Vector3:
	match state:
		"dribble":
			var k: Dictionary = H.ALL[move]; var q: Vector3 = H.ball(k.path, t); var s := -1.0 if swapped else 1.0
			var h := q.y if q.y < 0.13 else q.y * (tall / 1.95)
			if k.get("held", false): return pos3(right() * q.x * (hand if absf(jab_way) < 0.3 else signf(jab_way)) + ahead() * q.z, h)
			return place(q.x * s, h, q.z)
		"shot": return shot_ball()
		"pass":
			return place(0.05, tall * 0.68, 0.42)
	if triple and not picked_up and world.phase != "check": return place(0.24, tall * 0.525, 0.24)
	if picked_up or world.phase == "check": return place(0.12, tall * 0.55, 0.30)
	var top := lerpf(0.86, 0.66, clampf(world.pressure(self), 0, 1)) * tall / 1.95; var sp := clampf(vel.length() / 6.0, 0, 1)
	top = lerpf(top, 0.98, sp)
	if crossing > 0:
		# hand, floor in front of him, other hand
		var c := clampf(crossing / float(CROSS), 0, 1); var ahead_ := lerpf(0.30, 0.62, sp); var low := top * 0.93
		if c < 0.42:
			var q := c / 0.42; return place(lerpf(cross_from.x, 0.02, q), lerpf(cross_from.y, C.BALL_R, pow(q, 1.5)), lerpf(cross_from.z, ahead_, q))
		var e := clampf((c - 0.42) / 0.58, 0, 1); return place(lerpf(0.02, -0.42, e), lerpf(C.BALL_R, lerpf(low, top, e), 1.0 - pow(1.0 - e, 1.5)), lerpf(ahead_, lerpf(0.16, 0.52, sp), e))
	var y := top; var u := bounce
	if u < 0.36: y = top + sin(u / 0.36 * PI) * 0.07
	elif u < 0.66: y = lerpf(top, C.BALL_R, pow((u - 0.36) / 0.30, 1.5))
	else: y = lerpf(C.BALL_R, top, 1.0 - pow(1.0 - (u - 0.66) / 0.34, 1.5))
	return place(0.42, y, lerpf(0.16, 0.52, sp))

# ---------------------------------------------------------------- shots
# How far out he can take off for a dunk. Everybody can, from close enough.
func dunk_from() -> float: return lerpf(2.2, 3.9, r("dunk")) + 0.40 * clampf(vel.dot(to_hoop()) - 2.6, 0.0, 3.0) + (1.3 if world.lights.team == team else 0.0)
# Sprint and shoot now, and it is a dunk: the page and the hoop say so.
func dunk_on() -> bool: return has() and state in ["move", "dribble"] and not picked_up and world.phase == "live" and (world.cleared or world.practice) and dist() < dunk_from() and dist() > 0.4 and (vel.dot(to_hoop()) > 0.4 or dist() < 2.0)
# What kind it is depends on where he is, how he moves and where the stick went.
func start_shot(dir: Vector2, stick: bool):
	if world.phase != "live": return
	if not world.cleared and world.ball.team == team:
		world.say("clear_first", {seat = seat}); return
	var d := dist(); var h := to_hoop(); var side := Vector2(-h.y, h.x); var sp := vel.length(); var in_ := vel.dot(h) if sp > 0.1 else 0.0
	var up := dir.dot(h); var across := dir.dot(side); var kind := "jumper"; var lit: bool = world.lights.team == team
	var drive := in_ > 1.4 or (d < 2.2)
	var far := dunk_from(); var fin := finish_hand(across if stick else pad.m.dot(side), stick)
	# Driving, the stick says how: towards the hoop lays it in, and which side of it says which hand. Away floats it,
	# away and to a side is the euro step, a flat side with R2 the hop step, along the baseline it goes in from the far side.
	if drive and d < 5.4:
		var base_ := pos.y < 1.5 and absf(pos.x) > 0.9 and pos.length() < 4.4
		if pad.turbo and d < far and (in_ > 0.4 or d < 2.0) and (not stick or up > 0.35 or up < -0.6): kind = "dunk"
		elif stick and pad.turbo and absf(across) > 0.7 and d > 1.4: kind = "prohop"
		elif stick and base_ and dir.y < -0.45 and dir.dot(Vector2(-signf(pos.x), 0)) > 0.15: kind = "reverse"
		elif stick and up < -0.25 and absf(across) > 0.5 and d > 1.3: kind = "euro"
		elif stick and up < -0.5 and d > 1.5: kind = "floater" if d < 3.7 else "jumper"
		elif d < 4.7 or (stick and up > 0.3): kind = "layup"
	if kind == "jumper":
		# R2 and the left stick put a step in front of it: away from the hoop back, to a side across
		var ms: Vector2 = pad.m if pad.m.length() > 0.4 else Vector2.ZERO
		if pad.turbo and ms.dot(h) < -0.35: kind = "stepback"
		elif pad.turbo and absf(ms.dot(side)) > 0.6 and d > 2.0: kind = "hop"; across = signf(ms.dot(side))
		elif sp > 2.0 or (pad.m.length() > 0.5 and pad.m.dot(h) < -0.2): kind = "fade" if pad.m.dot(h) < 0.35 and pad.m.length() > 0.4 else "pullup"
	shot = {kind = kind, by = "stick" if stick else "button", dir = dir, from = pos, chain = chain, side = signf(across) if absf(across) > 0.3 else float(-hand if stick else hand), fin = fin, fs = float(fin), sp = sp, start_d = d, ball0 = ball_at() if has() else world.ball.p, flashy = kind == "dunk" and (up < -0.5 if stick else pad.guard), two = kind == "dunk" and stick and up > 0.5 and absf(across) < 0.28}
	enter("shot")
	triple = false
	if kind in ["jumper", "pullup", "fade", "stepback", "hop"]: hand = 1
	elif kind == "euro": shot.fin = -int(shot.side); shot.fs = float(shot.fin); hand = shot.fin
	elif kind == "prohop": shot.fin = int(signf(across)); shot.fs = float(shot.fin); hand = shot.fin
	elif kind == "reverse": shot.fin = -1 if pos.x < 0.0 else 1; shot.fs = float(shot.fin); hand = shot.fin
	else: hand = fin
	shot.leg = hand
	var slowish := lerpf(1.12, 0.92, (r("three") + r("mid")) * 0.5); picked_up = true
	match kind:
		"jumper", "pullup", "fade": shot.gather = 9 if kind == "jumper" else 13; shot.at = int(round((42 if kind == "jumper" else 49) * slowish)); shot.jump = 2.35 if kind != "jumper" or d < 7.0 else 2.1; shot.lift = shot.at - 14
		"stepback": shot.gather = 22; shot.at = int(round(55 * slowish)); shot.jump = 2.3; shot.lift = shot.at - 14; world.style(self, "STEP BACK", 12)
		"hop": shot.gather = 19; shot.at = int(round(51 * slowish)); shot.jump = 2.3; shot.lift = shot.at - 14; world.style(self, "HOP STEP", 8)
		"floater": shot.gather = 12; shot.at = 39; shot.jump = 2.9; shot.lift = 22; world.style(self, "FLOATER", 8)
		"euro": shot.gather = 26; shot.at = 64; shot.jump = 3.1; shot.lift = 45; world.style(self, "EURO STEP", 16)
		"prohop": shot.gather = 20; shot.at = 56; shot.jump = 3.05; shot.lift = 37; world.style(self, "HOP STEP", 14)
		"reverse":
			shot.gather = 17; shot.at = 53; shot.jump = 3.1; shot.lift = 31; shot.to = Vector2(-signf(pos.x) * 0.62, 0.05); world.style(self, "REVERSE", 14)
		"layup": shot.gather = 17; shot.at = 49; shot.jump = 3.15; shot.lift = 30
		"dunk":
			shot.gather = 17; shot.lift = 25
			var need := maxf(0.62, C.RIM.y + 0.16 - reach); shot.jump = sqrt(2.0 * C.G * need) + 0.12; shot.at = shot.lift + int(shot.jump / C.G * 60.0) + 1
			if lit: shot.jump += 0.7; shot.at = shot.lift + int(shot.jump / C.G * 60.0) + 2
			# he flies as far as he has to
			var land := pos.normalized() * 0.52 if pos.length() > 0.1 else Vector2(0, 0.5)
			if land.y < 0.05: land = Vector2(signf(land.x) * 0.50 if absf(land.x) > 0.1 else 0.3, 0.18)
			shot.to = land
	# aimed with the stick: it pulls to one side and has to be held in the middle
	if world.rules.aim and stick and kind in ["jumper", "pullup", "fade", "stepback", "hop"]: shot.needle = 0.0; shot.pull = (1.0 if world.luck.randf() < 0.5 else -1.0) * world.luck.randf_range(0.018, 0.036)
	world.say("windup", {seat = seat, kind = kind})

# A step back or a hop leaves him standing for a moment, longer for good hands, shorter against a good defender.
func wrong_foot():
	var d: Object = world.guard_of(self)
	if d and d.state == "move" and d.pos.distance_to(pos) < 2.2: d.advantage = maxi(d.advantage, int(lerpf(24.0, 52.0, r("handle")) * lerpf(1.25, 0.75, d.r("guard"))))

func shooting():
	var k: String = shot.kind; var h := to_hoop(); var side := Vector2(-h.y, h.x); var lift: int = shot.lift
	if shot.by == "button" and not pad.shoot and not shot.has("let"): shot.let = t
	# let go at once: a fake
	if shot.has("let") and shot.let <= 9 and t <= lift - 4 and k in ["jumper", "pullup", "fade", "hop", "stepback"] and not shot.get("fake", false):
		shot.fake = true; shot.fake_at = float(t); shot.end = t + 22; world.say("fake", {seat = seat})
	if shot.get("fake", false):
		slow(0.85); turn_to(yaw_of(h), 0.2)
		if t == int(shot.end) - 12: world.faked(self)
		if t >= int(shot.end):
			shot = {}; enter("move")
			# a fake on the move keeps the dribble alive
			picked_up = false; bounce = 0.0
		return
	match k:
		"jumper": 
			if air <= 0.0: slow(0.84)
		"pullup": if t < 14: slow(0.90)
		"fade":
			if t < 14: slow(0.90)
			elif t == lift: vel = (pad.m if pad.m.length() > 0.4 else -h).normalized() * 1.9
		"stepback":
			if t == 2: wrong_foot()
			if t < 6: slow(0.8)
			elif t == 6: vel = -h * 3.7 + side * shot.side * 0.4
			elif t > 19 and air <= 0.0: slow(0.78)
		"hop":
			if t == 2: wrong_foot()
			if t == 3: vel = side * shot.side * 3.5
			elif t > 19 and air <= 0.0: slow(0.78)
		"floater": if t < 18: toward(h * 2.9, 13.0)
		"euro":
			if t == 3: vel = (h * 0.75 + side * shot.side * 0.95).normalized() * 4.3
			elif t == 24: vel = (h * 0.85 - side * shot.side * 0.90).normalized() * 4.1
			elif t > 41 and air <= 0.0: toward(h * 2.4, 14.0)
		"prohop":
			if t == 5: vel = (h * 0.62 + side * shot.side * 0.95).normalized() * 4.4
			elif t > 22 and air <= 0.0: slow(0.82)
			elif t == lift: vel = h * minf(1.6, dist())
		"reverse":
			if air <= 0.0 and t < lift: toward(Vector2(signf(shot.to.x) * 0.92, clampf((0.15 - pos.y) * 0.9, -0.5, 0.5)).normalized() * maxf(3.0, minf(float(shot.sp), 4.6)) if absf(pos.x) > 0.9 or signf(pos.x) != signf(shot.to.x) else Vector2.ZERO, 16.0)
			elif t == lift: vel = ((Vector2(shot.to) - pos) / ((int(shot.at) - lift) * DT)).limit_length(5.2)
			elif t > int(shot.at): vel *= 0.94
		"layup":
			if air <= 0.0 and t < lift and pos.y < 0.0 and absf(pos.x) < 0.95: toward((Vector2((1.0 if pos.x + 0.001 * float(shot.fin) > 0.0 else -1.0) * 0.85, 0.20) - pos).normalized() * 3.2, 22.0)      # out from under the board first
			elif air <= 0.0 and t < lift: toward((h - side * float(shot.fin) * -0.16) * clampf(float(shot.sp), 2.8, 4.3) if dist() > 1.1 else h * 1.0, 14.0)
		"dunk":
			if t < lift: toward(h * maxf(3.5, float(shot.sp)) if dist() > 1.0 else Vector2.ZERO, 22.0)
			elif t == lift: vel = (Vector2(shot.to) - pos) / ((int(shot.at) - lift) * DT)
			elif t > int(shot.at): vel *= 0.8
	if not k in ["dunk", "reverse"] and air > 0.0 and dist() < 0.75 and vel.dot(h) > 0: vel *= 0.85
	if k in FINISH: change_hands(side)
	if t == lift: air = 0.01; vy = shot.jump; world.say("leap", {seat = seat})
	turn_to(yaw_of(h) if k != "reverse" or t > lift + 6 else yaw_of(vel) if vel.length() > 0.5 else face, 0.16 if k != "euro" else 0.09)
	if k == "dunk":
		if hang > 0: hang -= 1; vy = 0.0; air = maxf(air, C.RIM.y - reach + 0.02); vel = Vector2.ZERO
		if t == int(shot.at): world.slam(self)
	elif not shot.has("gone"):
		if shot.has("needle") and t > int(shot.gather):
			shot.needle = clampf(float(shot.needle) + float(shot.pull) + pad.s.dot(side) * 0.055, -1.0, 1.0)
			if not shot.has("let") and t >= int(shot.at): world.launch(self, int(shot.at) + int(round(float(shot.needle) * 14.0))); return
		var late: int = int(shot.at) + 11
		if shot.has("let") and t >= maxi(lift + 2, int(shot.gather) + 4): world.launch(self, int(shot.let) if shot.let > lift + 2 else mini(t, int(shot.at) - 3))
		elif t >= late: world.launch(self, late)
	if t > 100: enter("move"); shot = {}      # never stuck

# Which hand lays it in: the side the stick is pushed to. Not pushed to a side, the hand away from the defender, or
# else the one on the outside, as everybody is taught.
const FINISH := ["layup", "euro", "prohop", "reverse", "floater"]
func finish_hand(across: float, _stick: bool) -> int:
	if absf(across) > 0.20: return int(signf(across))
	var h := to_hoop(); var side := Vector2(-h.y, h.x); var d: Object = world.guard_of(self)
	if d and d.pos.distance_to(pos) < 1.5 and absf((d.pos - pos).dot(side)) > 0.25: return -int(signf((d.pos - pos).dot(side)))
	if absf(pos.x) > 0.7 and pos.y > 0.0: return 1 if side.dot(Vector2(signf(pos.x), 0)) > 0.0 else -1
	return hand
# Until he leaves the floor the stick may change its mind. Once he is up there, a push to the other side is the
# double clutch: the ball goes across into the other hand, away from whoever jumped with him.
func change_hands(side: Vector2):
	var across: float = pad.s.dot(side) if shot.by == "stick" and pad.s.length() > 0.45 else pad.m.dot(side) if pad.m.length() > 0.6 else 0.0; var k: String = shot.kind
	if absf(across) > 0.45 and signf(across) != float(shot.fin):
		if t < int(shot.lift) - 3 and k in ["layup", "floater"] and shot.by == "stick": shot.fin = int(signf(across)); hand = shot.fin
		elif t >= int(shot.lift) + 2 and t <= int(shot.at) - 8 and not shot.has("clutch") and pad.s.length() > 0.45 and not shot.get("held_", true): shot.clutch = t; shot.fin = int(signf(across)); shot.at = int(shot.at) + 5; world.style(self, "DOUBLE CLUTCH", 18)
	# only a fresh push counts in the air
	if t >= int(shot.lift): shot.held_ = pad.s.length() > 0.45 and shot.get("held_", true)
	shot.fs = move_toward(float(shot.fs), float(shot.fin), 0.11)
	if absf(float(shot.fs)) > 0.5: hand = int(signf(float(shot.fs)))

# The ball on its way from the dribble to where it leaves the hand.
func shot_ball() -> Vector3:
	var k: String = shot.kind; var gather: float = shot.gather; var a: Vector3 = shot.ball0 + Vector3(pos.x - shot.from.x, 0, pos.y - shot.from.y); var pocket := place(0.14, tall * 0.60 + air, 0.30)
	if shot.get("fake", false):
		# the same way up as the real one, as far as the brow, and down again into both hands
		var q1: Array = Form.at(shot, fake_t()).place; var down := smoothstep(float(shot.end) - 9.0, float(shot.end), t); return a.lerp(place(q1[0], q1[1] * tall + air, q1[2]).lerp(pocket, down), smoothstep(0.0, gather, t))
	var fs: float = shot.get("fs", float(hand))
	if not k in FINISH and k != "dunk":
		# into both hands on the way, then the form has it
		var f0: Dictionary = Form.at(shot, t); var q0: Array = f0.place; var there := place(q0[0], q0[1] * tall + air, q0[2]).lerp(place(0.055, reach + air - 0.035, 0.35), f0.go); var in_ := smoothstep(0.0, gather, t); return a.lerp(there, in_)
	if t < gather:
		var u := t / gather; u = u * u * (3 - 2 * u)
		var q := pocket
		if k == "euro": q = pos3(right() * 0.42 * float(shot.side) * (1.0 if t < 23 else -1.0) + ahead() * 0.22, tall * 0.62)
		elif k == "prohop": q = pos3(right() * lerpf(-0.20, 0.30, u) * float(shot.side) + ahead() * 0.30, tall * lerpf(0.55, 0.66, u))
		return a.lerp(q, u)
	match k:
		"dunk":
			var u := clampf((t - gather) / float(int(shot.at) - gather), 0, 1); var top := place(0.10, reach + air + 0.06, 0.24); var back := place(0.24, tall * 1.10 + air, -0.12 if shot.flashy else 0.10)
			if shot.flashy: back = place(0.48 * cos(u * 6.0), tall * 0.8 + air + 0.55 * sin(u * 5.0 - 1.2), 0.25)
			return pocket.lerp(back, clampf(u * 2.0, 0, 1)) if u < 0.5 else back.lerp(top, clampf(u * 2.0 - 1.0, 0, 1))
		"layup", "euro", "floater", "prohop", "reverse":
			var u := clampf((t - gather) / float(int(shot.at) - gather), 0, 1); u = u * u * (3 - 2 * u); var wide := 0.20 if k != "reverse" else 0.30; var hi := pos3(right() * wide * fs + ahead() * (0.34 if k != "floater" else 0.22), reach + air - 0.02)
			var from := pos3(right() * 0.16 * fs + ahead() * 0.30, tall * 0.60 + air)
			if k == "euro": from = pos3(right() * -0.36 * float(shot.side) + ahead() * 0.26, tall * 0.66 + air)
			var out := from.lerp(hi, u)
			if shot.has("clutch"): out.y -= 0.34 * sin(clampf((t - int(shot.clutch)) / 14.0, 0, 1) * PI)
			return out
	return pocket

# Where in the jump shot a fake is: on to the brow quickly, a moment there, and back.
func fake_t() -> float:
	var s: float = shot.fake_at; var top: float = float(shot.lift) - 3.0; var u := clampf((t - s) / 10.0, 0.0, 1.0); var v := clampf((t - s - 13.0) / 9.0, 0.0, 1.0)
	return lerpf(s, top, u * u * (3.0 - 2.0 * u)) * (1.0 - v) + lerpf(s, float(shot.gather), 0.5) * v

func meter() -> float: return float(t) / float(shot.at) if state == "shot" and shot.has("at") else 0.0
