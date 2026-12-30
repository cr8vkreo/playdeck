extends RefCounted
# The run: the ball, the score, who guards whom, and what counts. Half court,
# ones and twos. Decisions come from hands (or brain.gd); pictures read this.
const C = preload("court.gd")
const H = preload("handles.gd")
const Baller = preload("baller.gd")
const People = preload("people.gd")
const DT := 1.0 / 60.0
const FULL := 100.0
const LIGHTS := 780           # thirteen seconds of darkness
var men: Array = []
var per := 1                  # a side
var rules := {to = 11, by2 = true, winners = false, clock = 24, clear = true, window = 1.0, aim = false}
var score := [0, 0]
var meter := [0.0, 0.0]
var pot := [0.0, 0.0]         # style that has not been cashed yet
var lights := {team = -1, t = 0, level = 1}
var phase := "check"
var phase_t := 0
var ball := {mode = "held", by = 0, team = 0, p = Vector3(0, 1, 8), v = Vector3.ZERO, age = 0}
var cleared := true
var clock := 0
var tick := 0
var events: Array = []
var luck := RandomNumberGenerator.new()
var next_team := 0
var last_touch := 0
var winner := -1
var passer := {seat = -1, tick = -9999, to = -1}
var practice := false
var streak := [0, 0]

func setup(crews: Array, seed_ := 1):      # [[who, who], [who, who]]
	luck.seed = seed_; per = crews[0].size(); men = []
	for team in 2:
		for who in crews[team]:
			var b := Baller.new(); b.setup(self, men.size(), team, who, People.ALL[who]); men.append(b)
	check(0)

func say(kind: String, d: Dictionary = {}): d.kind = kind; events.append(d)
func mates(b) -> Array: return men.filter(func (q): return q.team == b.team and q != b)
func foes(b) -> Array: return men.filter(func (q): return q.team != b.team)
func holder(): return men[ball.by] if ball.mode == "held" else null
func match_up(b): return men[(b.seat + per) % (per * 2)]
func guard_of(b):
	var best = null; var far := 99.0
	for q in foes(b):
		if q.state == "fall": continue
		var d: float = q.pos.distance_to(b.pos)
		if d < far: far = d; best = q
	return best
func pressure(b) -> float:
	var d = guard_of(b); return clampf(1.0 - (d.pos.distance_to(b.pos) - 0.8) / 2.0, 0, 1) if d else 0.0

# ---------------------------------------------------------------- one step
func step():
	tick += 1; phase_t += 1
	for b in men: b.step()
	shove()
	fly()
	if lights.team >= 0:
		lights.t -= 1
		if lights.t <= 0: lights_on("over")
	match phase:
		"check": if phase_t >= 90: phase = "live"; phase_t = 0; say("live")
		"live":
			if ball.mode == "held":
				if not cleared and C.outside(men[ball.by].pos): cleared = true; say("clear", {seat = ball.by})
			if rules.clock > 0 and not practice and ball.mode != "loose":
				clock -= 1
				if clock <= 0 and ball.mode == "held": say("clock"); turnover(1 - ball.team, "SHOT CLOCK")
			for b in men:
				if b.pressed_lights(): call_lights(b)
				if b.pad.pick and not b.was_pick and ball.mode == "held" and ball.by == b.seat: ask_pick(b)
				b.was_pick = b.pad.pick
		"scored", "dead":
			if phase_t >= (125 if phase == "scored" else 70): check(next_team)

func check(team: int):
	phase = "check"; phase_t = 0; cleared = true; clock = int(rules.clock) * 60; passer.seat = -1; pot = [0.0, 0.0]
	var spots := [Vector2(0, 8.7), Vector2(-5.6, 5.6), Vector2(5.6, 5.6)]
	if per == 2: spots = [Vector2(-1.2, 8.6), Vector2(4.8, 5.8)]
	for k in per:
		var a = men[team * per + k]; var d = men[(1 - team) * per + k]
		for b in [a, d]: b.reset()
		a.pos = spots[k]; d.pos = spots[k] - spots[k].normalized() * (1.9 if k == 0 else 1.6)
		a.face = Baller.yaw_of(-a.pos); d.face = Baller.yaw_of(a.pos - d.pos)
	give(men[team * per], false); men[team * per].triple = true
	say("check", {team = team})

func turnover(team: int, word: String):
	if practice and word == "SHOT CLOCK": return
	phase = "dead"; phase_t = 0; next_team = team; ball.mode = "loose" if ball.mode != "held" else "held"
	if lights.team >= 0: lights_on("over")
	say("dead", {word = word, team = team})

func give(b, live := true):
	var before: int = ball.team
	ball.mode = "held"; ball.by = b.seat; ball.team = b.team; last_touch = b.team; b.picked_up = false; b.triple = live; b.bounce = 0.0; b.chain = 0; ball.age = 0
	if live and before != b.team:
		pot[before] *= 0.5; clock = int(rules.clock) * 60; cleared = C.outside(b.pos) or not rules.clear
		if lights.team == before: lights_on("over")
		say("change", {team = b.team})

# ---------------------------------------------------------------- bodies
func shove():
	for i in men.size():
		for j in range(i + 1, men.size()):
			var a = men[i]; var b = men[j]; var d: Vector2 = b.pos - a.pos; var n := d.length(); var room := 0.77
			if a.state == "fall" or b.state == "fall": continue
			if absf(a.air - b.air) > 1.3: continue
			if n >= room or n < 0.0001: continue
			var u := d / n; var over := room - n
			var ma: float = lerpf(0.8, 1.6, a.r("strength")) * (3.0 if a.plan.get("screen", false) and a.vel.length() < 0.6 else 1.0) * (1.5 if a.stance else 1.0); var mb: float = lerpf(0.8, 1.6, b.r("strength")) * (3.0 if b.plan.get("screen", false) and b.vel.length() < 0.6 else 1.0) * (1.5 if b.stance else 1.0)
			a.pos -= u * over * mb / (ma + mb); b.pos += u * over * ma / (ma + mb)
			var rel: float = (a.vel - b.vel).dot(u); var va: Vector2 = a.vel; var vb: Vector2 = b.vel
			if rel > 0:
				a.vel -= u * rel * mb / (ma + mb) * 0.9; b.vel += u * rel * ma / (ma + mb) * 0.9
				body_up(a, b, u, rel, va, vb)
				if rel > 3.4 and a.team != b.team: say("bump", {seat = i, on = j, power = rel})

# The man with the ball runs into his defender. Chest to chest with one who is set he is stopped; with a shoulder past
# him he goes on, slower, and carries him along; one who is late or beaten does not hold him up at all.
func body_up(a, b, u: Vector2, rel: float, va: Vector2, vb: Vector2):
	if a.team == b.team or phase != "live" or ball.mode != "held": return
	var o = a if a.has() else b if b.has() else null
	if o == null or not o.state in ["move", "dribble"] or o.air > 0.05 or rel < 1.3 or o.bumped > 0: return
	var d = b if o == a else a; var to: Vector2 = u if o == a else -u; var v: Vector2 = va if o == a else vb
	if v.length() < 1.8: return
	var square: float = v.normalized().dot(to); var late: bool = d.advantage > 0 or d.state != "move" or (not d.stance and d.vel.length() > 2.2 and d.vel.normalized().dot(o.to_hoop()) < 0.2); var way := "past"
	if late: o.vel = v * 0.94
	elif square > 0.86:
		way = "stopped"; var push: float = clampf(o.r("strength") - d.r("strength"), -0.4, 0.4); o.vel = to * (0.2 + 1.6 * maxf(0.0, push)); d.vel = to * (1.8 + 1.4 * maxf(0.0, push)); o.bumped = 24; o.bump_k = 0.45 + 0.35 * push; o.burst = 0; o.planted = 12; d.planted = 8
	else:
		way = "ride"; var side := (v - to * v.dot(to)).normalized(); o.vel = side * v.length() * lerpf(0.86, 0.62, clampf((square - 0.45) / 0.4, 0, 1)) + to * 0.3; o.bumped = 18; o.bump_k = 0.78 + 0.2 * (o.r("strength") - d.r("strength")); d.vel = d.vel.lerp(o.vel, 0.45)
	say("body", {seat = o.seat, on = d.seat, way = way, power = rel})

# ---------------------------------------------------------------- handles
func style(b, word: String, points: float):
	# showing off alone in a corner fills nothing
	if phase != "live": return
	var d = guard_of(b); var near := 1.0 if d and d.pos.distance_to(b.pos) < 3.4 else 0.25
	var again: int = b.last_moves.count(word); var p := points * near * maxf(0.2, 1.0 - 0.35 * again)
	b.last_moves.append(word)
	if b.last_moves.size() > 6: b.last_moves.pop_front()
	pot[b.team] += p; b.stats.style += int(p)
	say("style", {seat = b.seat, word = word, points = int(round(p)), chain = b.chain})

func bite(b, k: Dictionary):
	style(b, k.name, k.style)
	var d = guard_of(b)
	if d == null or d.state in ["fall", "stumble"]: return
	var gap: float = d.pos.distance_to(b.pos)
	if gap > 2.7: return
	var push: Vector2 = b.push; var lean: float = clampf(-d.vel.dot(push) / 3.0, -1.0, 1.6)           # going the wrong way
	if k.get("freeze", false): lean = clampf(d.vel.length() / 3.6, 0, 1.2) * 0.8
	var v: float = k.shake * lerpf(0.55, 1.15, b.r("handle")) * (1.0 + 0.55 * lean) - 0.62 * d.r("guard") * lerpf(0.5, 1.0, d.wind) - (0.14 if d.stance else 0.0) - maxf(0.0, gap - 1.5) * 0.35
	if d.air > 0.0 or d.state == "reach": v += 0.45
	v += minf(b.chain - 1, 3) * 0.07 - 0.22 * b.last_moves.slice(0, -1).count(k.name) + luck.randf_range(-0.10, 0.10)
	if b.soft: v = v * 0.5 - 0.10
	if lights.team == b.team: v += 0.25
	if v > 0.84:
		d.enter("fall"); d.stagger = 130; d.push = -push; d.vel = -push * 1.6; b.stats.ankles += 1; b.advantage = 60
		style(b, "ANKLE BREAKER", 60); say("ankles", {seat = b.seat, on = d.seat, big = true})
	elif v > 0.54:
		d.enter("stumble"); d.stagger = 56; d.push = -push; b.advantage = 40
		style(b, "SHOOK", 25); say("ankles", {seat = b.seat, on = d.seat, big = false})
	elif v > 0.10: d.advantage = int(remap(v, 0.10, 0.54, 10, 30))

func faked(b):
	var d = guard_of(b)
	if d and d.pos.distance_to(b.pos) < 2.2 and d.air > 0.0: style(b, "PUMP FAKE", 14); b.advantage = 30

func lost_nutmeg(b) -> bool:
	var d = guard_of(b)
	if d == null or b.plan.get("nut_done", -1) == tick - b.t: return false
	var p: Vector3 = b.ball_at()
	if C.flat(p).distance_to(d.pos) < 0.45:
		b.plan.nut_done = tick - b.t
		if luck.randf() < 0.16 + 0.30 * d.r("steal") - 0.22 * b.r("handle") and d.state == "move": loose(p, Vector3(d.ahead().x * 1.5, 1.0, d.ahead().y * 1.5)); b.enter("move"); say("strip", {seat = d.seat, on = b.seat}); return true
		d.advantage = 40
	return false

func try_steal(d):
	if ball.mode != "held" or ball.team == d.team or d.plan.get("reached", -1) == tick - d.t: return
	var b = men[ball.by]; var p: Vector3 = b.ball_at(); var gap: float = C.flat(p).distance_to(d.pos + d.ahead() * 0.35)
	if gap > 0.72 or lights.team == b.team: return
	d.plan.reached = tick - d.t
	var show := 0.10
	if b.state == "dribble": show = float(H.ALL[b.move].show) * (0.9 if b.t > 3 and b.t < int(H.ALL[b.move].next) else 0.3)
	elif b.state == "shot": show = 0.05
	elif b.picked_up: show = 0.12
	else: show = 0.20 + (0.18 if (d.pos - b.pos).normalized().dot(b.right() * b.hand) > 0.45 else 0.0) + 0.10 * clampf(b.vel.length() / 6.0, 0, 1)
	var c: float = show * 0.62 + (d.r("steal") - b.r("handle")) * 0.32 - 0.04
	if luck.randf() < c:
		d.stats.steals += 1; style(d, "STEAL", 25); say("strip", {seat = d.seat, on = b.seat}); b.enter("stumble"); b.stagger = 20; b.push = -b.ahead()
		if luck.randf() < 0.55: give(d)
		else: loose(p, Vector3(d.ahead().x * -2.0, 1.6, d.ahead().y * -2.0) + Vector3(luck.randf_range(-1, 1), 0, luck.randf_range(-1, 1)))
	else: d.advantage = 22; say("miss_steal", {seat = d.seat})

# ---------------------------------------------------------------- passing
func best_mate(b, dir: Vector2):
	var best = null; var top := -99.0
	for q in mates(b):
		var u: Vector2 = (q.pos - b.pos).normalized(); var v: float = u.dot(dir) * 2.0 if dir.length() > 0.3 else 0.0
		var d = guard_of(q); v += minf(d.pos.distance_to(q.pos), 4.0) * 0.25 if d else 1.0
		if v > top: top = v; best = q
	return best

func pass_from(b, lob: bool):
	if phase != "live" or ball.mode != "held" or ball.by != b.seat: return
	var q = best_mate(b, b.pad.m)
	if lob and b.dist() < 6.4 and b.dist() > 1.4 and b.kit.dunk >= 60 and (q == null or (b.vel.dot(b.to_hoop()) > 2.5 and b.pad.turbo)) and cleared: return off_glass(b)
	if q == null: return
	var from: Vector3 = b.place(0.05, b.tall * 0.70, 0.45); b.face = lerp_angle(b.face, Baller.yaw_of(q.pos - b.pos), 0.7); b.enter("pass"); b.push = q.pos - b.pos
	passer = {seat = b.seat, tick = tick, to = q.seat}; last_touch = b.team
	ball.merge({mode = "pass", to = q.seat, age = 0, lob = lob, rolled = {}, oop = false}, true)
	if lob and cleared and q.dist() < 6.2 and q.kit.dunk >= 60 and q.state == "move" and q.air <= 0.0:
		var time := clampf((q.dist() - 0.5) / 5.6 + 0.30, 0.72, 1.25); ball.oop = true; send_up(q, time); var at := Vector3(q.shot.to.x, C.RIM.y + 0.22, q.shot.to.y)
		ball.p = from; ball.v = C.reach_in(from, at, time - 0.03); ball.w = back(ball.v) * 7.0; ball.time = int(time * 60); say("lob", {seat = b.seat}); style(b, "LOB", 10); return
	var gap: float = from.distance_to(Vector3(q.pos.x, 1.3, q.pos.y)); var time := clampf(gap / (8.0 if lob else lerpf(8.6, 11.2, b.r("passing"))), 0.16, 1.4) + (0.22 if lob else 0.0)
	var lead: Vector2 = q.pos + q.vel * time * 0.85; lead.x = clampf(lead.x, -C.SIDE, C.SIDE); lead.y = clampf(lead.y, C.BASE_Z, C.TOP_Z)
	ball.p = from; ball.v = C.reach_in(from, Vector3(lead.x, q.tall * 0.66, lead.y), time); ball.w = back(ball.v) * 8.0; ball.time = int(time * 60)
	say("pass", {seat = b.seat})

# A dunk that starts without the ball: it meets him up there.
func send_up(q, time: float):
	q.enter("shot"); var at := int(round(time * 60)); var need := maxf(0.62, C.RIM.y + 0.20 - q.reach + (0.12 if q.tall < 1.9 else 0.0)); var jump := sqrt(2.0 * C.G * need) + 0.15; var land: Vector2 = q.pos.normalized() * 0.52
	if land.y < 0.05: land = Vector2(signf(land.x) * 0.50, 0.18)
	q.shot = {kind = "dunk", by = "button", dir = Vector2.ZERO, from = q.pos, chain = 0, side = 1.0, sp = q.vel.length(), start_d = q.dist(), ball0 = ball.p, flashy = luck.randf() < 0.5, two = true, gather = 1, at = at, jump = jump, lift = maxi(2, at - int(jump / C.G * 60.0) - 1), to = land, oop = true}

func off_glass(b):
	var time := clampf((b.dist() - 0.5) / 5.4 + 0.42, 0.86, 1.3); var from: Vector3 = b.place(0.1, b.tall * 0.8, 0.4); send_up(b, time)
	passer = {seat = b.seat, tick = tick, to = b.seat}
	var hit := Vector3(clampf(b.pos.x * 0.12, -0.5, 0.5), 3.75, C.BOARD_Z + C.BALL_R); var half := time * 0.55
	ball.merge({mode = "pass", to = b.seat, age = 0, lob = true, rolled = {}, oop = true, glass = {at = int(half * 60), to = Vector3(b.shot.to.x, C.RIM.y + 0.22, b.shot.to.y), left = time - half - 0.03}}, true)
	ball.p = from; ball.v = C.reach_in(from, hit, half); ball.time = int(time * 60); style(b, "OFF THE GLASS", 40); say("lob", {seat = b.seat, glass = true})

func ask_pick(b):
	var best = null; var far := 99.0
	for q in mates(b): if q.pos.distance_to(b.pos) < far: far = q.pos.distance_to(b.pos); best = q
	if best: best.plan.screen_for = 170; say("pick", {seat = best.seat})

# ---------------------------------------------------------------- shooting
func contest(b) -> Dictionary:
	var most := 0.0; var who = null
	for d in foes(b):
		if d.state in ["fall", "stumble"]: continue
		var g: float = d.pos.distance_to(b.pos)
		if g > 2.0: continue
		var front: float = clampf((d.pos - b.pos).normalized().dot(b.to_hoop()) * 0.6 + 0.6, 0.15, 1.0)
		var up: float = 0.90 if d.air > 0.12 else 0.66 if d.hands_up else 0.30
		var c: float = clampf(1.0 - (g - 0.70) / 1.30, 0, 1) * front * up * clampf(1.0 + (d.reach + d.air - b.reach - b.air) * 0.9, 0.45, 1.25) * lerpf(0.75, 1.1, d.r("guard"))
		if b.shot.get("kind", "") in Baller.FINISH and b.shot.has("fin"):
			# the body is between him and the ball, or it is not
			var where: float = (d.pos - b.pos).normalized().dot(b.right()) * float(b.shot.fin); c *= lerpf(0.55, 1.18, clampf(where * 0.8 + 0.5, 0, 1)) * (0.75 if b.shot.has("clutch") else 0.8 if b.shot.kind == "reverse" else 1.0)
		if c > most: most = c; who = d
	return {c = clampf(most, 0, 1), who = who}

func contest_of(b) -> float: return contest(b).c
func quality(b, c: float) -> float:
	var k: String = b.shot.kind; var d: float = b.dist(); var q := 0.0
	match k:
		"layup": q = lerpf(0.52, 0.88, b.r("layup")) - maxf(0, d - 1.8) * 0.10
		"euro", "prohop", "reverse": q = lerpf(0.50, 0.87, b.r("layup")) - maxf(0, d - 1.8) * 0.10
		"floater": q = lerpf(0.36, 0.72, (b.r("layup") + b.r("mid")) * 0.5) - maxf(0, d - 3.6) * 0.09
		_:
			var three: float = lerpf(0.10, 0.66, pow(b.r("three"), 1.6)) - maxf(0, d - 7.6) * (0.16 - 0.08 * b.r("three")); var mid: float = lerpf(0.28, 0.70, b.r("mid")) + maxf(0, 4.5 - d) * 0.03
			q = lerpf(mid, three, clampf((d - 5.6) / 1.4, 0, 1))
			q -= {jumper = 0.0, pullup = 0.03, fade = 0.09, stepback = 0.05, hop = 0.04}.get(k, 0.0)
	q *= 1.0 - (0.72 if k in ["jumper", "pullup", "fade", "stepback", "hop"] else 0.74) * c
	q -= 0.045 * maxf(0, float(b.shot.chain) - 3.0)                # too much dancing
	q -= 0.16 * clampf(0.45 - b.wind, 0, 0.45) / 0.45
	q += 0.025 * mini(b.hot, 3)
	if lights.team == b.team: q += 0.22
	return clampf(q, 0.03, 0.97)

# How many sixtieths either side of the peak are green.
func window(q: float) -> float: return clampf((q - 0.22) * 5.6, 0.0, 4.2) * rules.window

func launch(b, let: int):
	var con := contest(b); var q := quality(b, con.c); var e := let - int(b.shot.at); var w := window(q); var k: String = b.shot.kind; var green: bool = absf(e) <= w and w > 0.6; b.shot.gone = true
	# a hand on it
	for d in foes(b):
		if d.air < 0.10 or lights.team == b.team or d.state != "jump": continue
		var bp: Vector3 = b.ball_at(); var g: float = d.pos.distance_to(b.pos)
		if g < 1.15 and d.reach + d.air > bp.y - 0.10 and (d.pos - b.pos).normalized().dot(b.to_hoop()) > -0.35:
			var c: float = (0.13 if k in Baller.FINISH else -0.03) + 0.45 * (d.r("block") - 0.45) + 0.35 * (d.reach + d.air - bp.y) - (g - 0.75) * 0.5 - (0.12 if k == "floater" or k == "fade" or k == "stepback" else 0.0)
			if luck.randf() < c: return blocked(b, d, bp)
	var sure: bool = green or luck.randf() < q * clampf(1.0 - (absf(e) - w) / (30.0 if k in Baller.FINISH else 14.0), 0.0, 1.0)
	var p: Vector3 = b.ball_at(); var outside := C.outside(b.shot.from if b.shot.start_d < b.dist() and k == "fade" else b.pos); var d2: float = b.dist()
	var aim := C.RIM; var angle := deg_to_rad(lerpf(58.0, 50.0, clampf((d2 - 3.0) / 5.0, 0, 1))); var bank := false
	if k in ["layup", "euro", "prohop", "reverse"]: angle = deg_to_rad(66.0); bank = absf(b.pos.x) > 0.35 and b.pos.y > -0.1 and d2 < 3.0
	elif k == "floater": angle = deg_to_rad(64.0)
	if not sure:
		var u: Vector2 = -b.to_hoop(); var side := Vector2(-u.y, u.x); var far := luck.randf_range(0.20, 0.31); var out := u * (1.0 if e < 0 else -1.0) * far
		if absf(e) <= 3 or luck.randf() < 0.3: out = out.rotated(luck.randf_range(-1.2, 1.2))
		# pulled to a side, it misses to that side
		if b.shot.has("needle") and not b.shot.has("let"): out = -side * signf(b.shot.needle) * far
		aim += Vector3(out.x, 0, out.y); bank = false
	elif not green: var a := luck.randf() * TAU; aim += Vector3(cos(a), 0, sin(a)) * 0.06
	ball.merge({mode = "shot", p = p, by = b.seat, age = 0, sure = sure, green = green, outside = outside, from = b.pos, live = false, touched = false, kind = k, bank = {}, through = false, lip = false}, true)
	if sure: way_in(b, p, aim, angle, bank)
	else: ball.v = C.throw_(p, aim, angle)
	ball.w = back(ball.v) * (3.0 if k in ["layup", "euro", "prohop", "reverse"] else 9.0 if k == "floater" else 14.0)
	b.stats.taken += 1; last_touch = b.team; b.picked_up = false; b.triple = false
	if green: b.stats.greens += 1
	b.shot.result = {e = e, green = green, c = con.c, q = q, w = w}
	say("release", {seat = b.seat, e = e, green = green, c = con.c, q = q, w = w, three = outside, kind_ = k, sure = sure, at = int(b.shot.at), v = b.meter(), needle = b.shot.get("needle", null) if not b.shot.has("let") else null})

# The way a ball that goes in takes: the natural one when nothing hangs in it, else steeper, else off the board.
func way_in(b, p: Vector3, aim: Vector3, angle: float, bank: bool):
	var ways: Array = []; for up in [0.0, 5.0, 10.0, 15.0, 19.0, 22.0]: ways.append({v = C.throw_(p, aim, minf(angle + deg_to_rad(up), deg_to_rad(84.0))), bank = {}})
	if p.z > C.BOARD_Z + 0.1 and b.dist() < 4.5:
		var off: Array = []
		for time in [0.34, 0.42, 0.28, 0.50]:
			for y in [3.42, 3.55, 3.68]:
				for x in [0.22, 0.10, 0.34]: var n := int(time * 60); off.append({v = C.reach_in(p, Vector3(clampf(b.pos.x * x, -0.6, 0.6), y, C.BOARD_Z + C.BALL_R + 0.006), n / 60.0), bank = {at = n, sure = true}})
		ways = off + ways if bank else ways + off
	var best: Dictionary = ways[0]; var low := 1e9
	for w in ways:
		var deep := scrape(p, w.v, w.bank); if deep < low: low = deep; best = w
		if deep <= 0.006: break
	ball.v = best.v; ball.bank = best.bank.duplicate(); ball.scraped = low

# How deep a ball thrown like this would go into the iron on its way down through the ring.
func scrape(p: Vector3, v: Vector3, bank: Dictionary) -> float:
	var worst := 0.0; var on := not bank.is_empty()
	for i in 150:
		for k in 3:
			v.y -= C.G * DT / 3.0; var was := p.y; p += v * DT / 3.0
			if on and i + 1 >= int(bank.at): v = C.reach_in(p, C.RIM + Vector3(0, 0.02, 0), 0.30); on = false
			if was >= C.RIM.y and p.y < C.RIM.y and v.y < 0.0: return worst if Vector2(p.x, p.z).length() < C.RIM_R - 0.03 else 9.0
			if p.y > 2.4 and absf(p.x) < 1.2 and p.z < 0.6 and p.z > -2.6: worst = maxf(worst, maxf(C.in_iron(p, C.BALL_R - 0.004), C.in_net(p, C.BALL_R - 0.004) if p.y < C.RIM.y else 0.0))
		if worst > 0.05 or p.y < 0.5: return worst + 1.0
	return 9.0

func blocked(b, d, p: Vector3):
	var away: Vector2 = (d.ahead() * 1.0 + Vector2(luck.randf_range(-0.8, 0.8), luck.randf_range(0.0, 0.8))).normalized() * luck.randf_range(3.0, 6.5)
	b.picked_up = false; b.stats.taken += 1; d.stats.blocks += 1; last_touch = d.team; loose(p, Vector3(away.x, luck.randf_range(0.5, 2.8), away.y)); style(d, "GET THAT OUT", 40); say("block", {seat = d.seat, on = b.seat})

func slam(b):
	if b.shot.get("oop", false) and ball.mode != "held":
		var near: float = ball.p.distance_to(b.place(0.1, b.reach + b.air, 0.24))
		if ball.mode == "pass" and ball.to == b.seat and near < 1.1: give(b); b.picked_up = true
		else: return
	if ball.mode != "held" or ball.by != b.seat: return
	var q := lerpf(0.72, 0.99, b.r("dunk")); var over = null
	for d in foes(b):
		var g: float = d.pos.distance_to(b.pos)
		if g > 1.25 or d.state in ["fall", "stumble"]: continue
		var high: float = d.reach + d.air
		if d.air > 0.15 and high > C.RIM.y - 0.05 and lights.team != b.team:
			var c: float = 0.04 + 0.55 * (d.r("block") - 0.5) + 0.35 * (d.r("strength") - b.r("strength")) - 0.55 * (b.r("dunk") - 0.7)
			if luck.randf() < c: return blocked(b, d, b.ball_at())
			over = d
		elif g < 0.95: over = d if over == null and d.air > 0.0 else over; q -= 0.05
	b.stats.taken += 1; b.picked_up = false; last_touch = b.team
	var good: bool = luck.randf() < q or lights.team == b.team
	var from: Vector3 = b.ball_at(); if from.y < C.RIM.y + 0.16 or from.distance_to(C.RIM) > 0.75: from = C.RIM + Vector3(0, 0.20, 0)
	ball.merge({mode = "shot", p = from, by = b.seat, age = 0, sure = good, green = good, outside = false, from = b.pos, live = false, touched = false, kind = "dunk", bank = {}, through = false, w = Vector3.ZERO}, true)
	if good:
		ball.v = (C.RIM - from).normalized() * 7.5; b.stats.dunks += 1; b.hang = 26 if b.shot.flashy or lights.team == b.team else 12
		var oop: bool = b.shot.get("oop", false)
		style(b, "ALLEY-OOP" if oop else "POSTER" if over else "SLAM", 45 if oop or over else 25); say("slam", {seat = b.seat, over = over.seat if over else -1, oop = oop, big = over != null or oop or b.shot.flashy})
	else: ball.v = Vector3(luck.randf_range(-2, 2), 4.0, luck.randf_range(2, 4)); ball.touched = true; ball.live = true; say("clank", {power = 6.0})

# ---------------------------------------------------------------- the ball
# Backspin, once round a second is 6.3; a jump shot has a good two of them.
func back(v: Vector3) -> Vector3: var f := Vector3(v.x, 0, v.z); return -Vector3.UP.cross(f.normalized()) if f.length() > 0.1 else Vector3.ZERO
# What a touch does to the spin, and the spin to the way it goes: a hollow ball that grips for a moment.
func rub(n: Vector3, into: float):
	var w: Vector3 = ball.get("w", Vector3.ZERO); var r := -n * C.BALL_R; var v: Vector3 = ball.v; var slip := v - n * v.dot(n) + w.cross(r); var push := (-slip * 0.4).limit_length(0.5 * absf(into) * 1.7); ball.v = v + push; ball.w = (w + r.cross(push) * 1.5 / (C.BALL_R * C.BALL_R)).limit_length(40.0)
func loose(p: Vector3, v: Vector3): ball.merge({mode = "loose", p = p, v = v, age = 0, live = true, sure = false, from_shot = ball.mode == "shot"}, true)

func fly():
	ball.age += 1
	match ball.mode:
		"held": ball.p = men[ball.by].ball_at(); return
		"pass": passing(); return
	for _k in 3:
		ball.v.y -= C.G * DT / 3.0; var before: Vector3 = ball.p; ball.p += ball.v * DT / 3.0
		if ball.mode == "shot" and not ball.bank.is_empty() and ball.age >= int(ball.bank.at):
			ball.v = C.reach_in(ball.p, C.RIM + Vector3(0, 0.02, 0), 0.30); ball.bank = {}; say("glass", {power = 3.0})
		if not ball.get("sure", false) or ball.get("through", false): iron(ball.get("through", false) or ball.get("lip", false))
		if ball.mode == "shot" and not ball.through and before.y >= C.RIM.y and ball.p.y < C.RIM.y and ball.v.y < 0:
			if Vector2(ball.p.x, ball.p.z).length() < C.RIM_R - 0.03: through()
			else: ball.live = true; ball.lip = Vector2(ball.p.x, ball.p.z).length() < C.RIM_R      # on the lip: in or out, the iron decides
		elif ball.get("lip", false):
			if absf(ball.p.y - C.RIM.y) > 0.17 or ball.mode != "shot": ball.lip = false
			elif ball.p.y < C.RIM.y and Vector2(ball.p.x, ball.p.z).length() < C.RIM_R - 0.03 and ball.v.y < 0: ball.lip = false; through()
		floor_()
	if ball.get("through", false) and ball.p.y > 2.45 and ball.p.y < C.RIM.y: ball.v.x *= 0.80; ball.v.z *= 0.80; ball.v.y *= 0.93; ball.w = ball.get("w", Vector3.ZERO) * 0.90      # the net takes the spin out
	if ball.mode == "shot" and not ball.through and ((ball.live and (ball.p.y < 2.95 or ball.touched)) or (ball.p.y < 2.7 and ball.v.y < 0 and ball.age > 12)): ball.mode = "loose"; ball.from_shot = true
	if ball.mode in ["shot", "loose"]: unstick()
	if ball.mode == "loose" and phase == "live": hands()

# A ball that has come to rest up there, between ring and board, rolls off by itself.
func unstick():
	if ball.p.y < 2.4 or ball.p.distance_to(ball.get("rest_at", Vector3.ZERO)) > 0.02: ball.rest_at = ball.p; ball.rest = 0; return
	ball.rest += 1
	if ball.rest < 45: return
	ball.rest = 0; ball.live = true; ball.touched = true; ball.lip = false; ball.sure = false; ball.bank = {}
	ball.p.y = maxf(ball.p.y, C.RIM.y + C.BALL_R + 0.03); ball.v = Vector3(1.5 if luck.randf() < 0.5 else -1.5, 1.6, 1.0)

func iron(inside: bool):
	if ball.p.y < 2.0 or absf(ball.p.x) > 1.2 or ball.p.z > 0.7: 
		if ball.p.y > 0.0 and not (ball.p.z < -1.9 and absf(ball.p.x) < 0.5): return
	for k in C.IRON.size():
		var o := C.box_out(ball.p, C.BALL_R, C.IRON[k]); if o.w > 0.0: bump(Vector3(o.x, o.y, o.z), o.w, 1.62, "glass" if k == 0 else "clank")
	var r := C.ring_out(ball.p, C.BALL_R); if r.w > 0.0: bump(Vector3(r.x, r.y, r.z), r.w, 1.58, "clank")
	# the net gives, but nothing goes into it from the side
	var n := 0.0 if inside or ball.p.y > C.RIM.y - 0.05 else C.in_net(ball.p, C.BALL_R)
	if n > 0.0:
		var a := Vector2(ball.p.x, ball.p.z); if a.length() < 0.02: return
		a = a.normalized(); var u := Vector3(a.x, 0, a.y); if C.net_r(ball.p.y) + C.BALL_R - Vector2(ball.p.x, ball.p.z).length() > n + 0.001: u = Vector3(0, -1, 0)
		bump(u, n, 1.25, "")

func bump(u: Vector3, deep: float, bounce: float, noise: String):
	ball.p += u * deep; var into: float = ball.v.dot(u); if into >= 0.0: return
	ball.v -= u * into * bounce; ball.v *= 0.98; ball.touched = true; rub(u, into)
	if noise != "" and into < -0.7: say(noise, {power = -into})

func floor_():
	if ball.p.y < C.BALL_R and ball.v.y < 0:
		ball.p.y = C.BALL_R; var hit: float = -ball.v.y; ball.v.y = hit * 0.74 if hit > 0.7 else 0.0
		if hit > 0.7: rub(Vector3.UP, hit); ball.v.x *= 0.95; ball.v.z *= 0.95
		else: ball.v.x *= 0.985; ball.v.z *= 0.985; ball.w = Vector3.UP.cross(Vector3(ball.v.x, 0, ball.v.z)) / C.BALL_R      # it rolls
		if hit > 0.8: say("thud", {power = hit, p = ball.p})
	# the fence
	var out := Vector2(ball.p.x, ball.p.z)
	if phase == "live" and ball.mode == "loose" and (absf(out.x) > C.SIDE + 0.35 or out.y < C.BASE_Z - 0.35 or out.y > C.TOP_Z + 0.35): turnover(1 - last_touch, "OUT OF BOUNDS")
	if absf(ball.p.x) > C.SIDE + 1.9: ball.p.x = signf(ball.p.x) * (C.SIDE + 1.9); ball.v.x *= -0.4; say("fence", {power = 2.0})
	if ball.p.z < C.BASE_Z - 1.6: ball.p.z = C.BASE_Z - 1.6; ball.v.z = absf(ball.v.z) * 0.4; say("fence", {power = 2.0})

func passing():
	ball.v.y -= C.G * DT; ball.p += ball.v * DT
	if not ball.oop and not ball.has("glass") and ball.p.y > 2.4:
		ball.touched = false; iron(false); if ball.touched: return loose(ball.p, ball.v)
	if ball.has("glass") and ball.glass is Dictionary and ball.age >= int(ball.glass.at): ball.v = C.reach_in(ball.p, ball.glass.to, ball.glass.left); ball.erase("glass"); say("glass", {power = 5.0})
	var q = men[ball.to]; var p := C.flat(ball.p)
	if phase != "live": return loose(ball.p, ball.v)
	for d in men:
		if d.team == q.team or d.state in ["fall", "stumble"] or ball.rolled.has(d.seat): continue
		if d.pos.distance_to(p) < 0.55 and ball.p.y < d.reach + d.air - 0.1:
			ball.rolled[d.seat] = true
			if luck.randf() < 0.16 + 0.42 * d.r("steal") + (0.2 if d.hands_up else 0.0): d.stats.steals += 1; style(d, "PICKED OFF", 30); say("strip", {seat = d.seat, on = passer.seat}); ball.erase("glass"); return give(d)
	if ball.oop:
		if q.state != "shot": ball.oop = false
		elif ball.age > ball.time + 14: ball.erase("glass"); loose(ball.p, ball.v)
		return
	if q.pos.distance_to(p) < 0.62 and ball.p.y < q.reach + q.air and q.state != "fall": give(q); q.enter("move"); q.free_for = 10; say("catch", {seat = q.seat}); return
	if ball.age > ball.time + 10: loose(ball.p, ball.v * 0.7)
	if ball.p.y < C.BALL_R: ball.p.y = C.BALL_R; ball.v.y = absf(ball.v.y) * 0.6

func hands():
	if ball.age < 7: return
	var best = null; var top := -99.0
	for b in men:
		if b.state in ["fall", "stumble", "shot"] or ball.p.y > b.reach + b.air + 0.03: continue
		var g: float = b.pos.distance_to(C.flat(ball.p))
		if g > 0.62 + 0.10 * b.r("rebound"): continue
		var v: float = -g + b.r("rebound") * 0.45 + b.air * 0.5 + luck.randf() * 0.12
		if v > top: top = v; best = b
	if best:
		if ball.get("from_shot", false): best.stats.rebounds += 1; say("board", {seat = best.seat})
		else: say("pickup", {seat = best.seat})
		ball.from_shot = false; give(best)
		if best.state == "jump": pass
		elif best.state != "move": best.enter("move")

func through():
	ball.through = true; ball.sure = false; ball.p.x *= 0.5; ball.p.z *= 0.5
	if ball.kind == "dunk": ball.v.x *= 0.1; ball.v.z *= 0.1
	say("net", {speed = ball.v.length(), green = ball.green})
	if phase == "live": count(men[ball.by])

func count(b):
	var worth := 2 if ball.outside else 1; var dark: bool = lights.team == b.team; var took := 0
	if practice: worth = 0
	if dark: took = mini(score[1 - b.team], int(lights.level)); worth += int(lights.level)
	score[b.team] += worth; score[1 - b.team] -= took; b.stats.points += worth; b.stats.made += 1; b.hot += 1
	for d in men: if d.team != b.team: d.hot = 0
	var gain := minf(70.0, pot[b.team] * 0.30 + (6.0 if ball.green else 3.0)); if not dark: meter[b.team] = minf(200.0, meter[b.team] + gain)
	pot = [0.0, 0.0]; streak[b.team] += 1; streak[1 - b.team] = 0
	var helped := -1
	if passer.seat >= 0 and passer.seat != b.seat and passer.to == b.seat and tick - passer.tick < 260: men[passer.seat].stats.assists += 1; helped = passer.seat
	say("score", {seat = b.seat, team = b.team, worth = worth, took = took, dark = dark, green = ball.green, gain = gain, helped = helped, kind_ = ball.kind})
	next_team = b.team if rules.winners else 1 - b.team; phase = "scored"; phase_t = 0
	if dark: lights_on("cashed")
	var a: int = score[b.team]; var o: int = score[1 - b.team]
	if not practice and a >= rules.to and (a - o >= 2 or not rules.by2 or a >= rules.to + 6): phase = "over"; winner = b.team; say("over", {team = b.team})
	for q in men:
		if q.state == "move": q.enter("win" if q.team == b.team else "sad")

# ---------------------------------------------------------------- lights out
func call_lights(b):
	if meter[b.team] < FULL: return
	if lights.team == 1 - b.team:
		meter[b.team] -= FULL; say("snuffed", {seat = b.seat}); lights = {team = -1, t = 0, level = 1}; return
	if lights.team >= 0 or ball.team != b.team or ball.mode == "loose": return
	lights = {team = b.team, t = LIGHTS, level = 2 if meter[b.team] >= 200.0 else 1}; meter[b.team] = 0.0; say("lights", {seat = b.seat, team = b.team, level = lights.level})
func lights_on(why: String): lights = {team = -1, t = 0, level = 1}; say("lights_on", {why = why})
