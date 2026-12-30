extends RefCounted
# A computer player. It only works the same stick and buttons a person has, and
# it sees the others a moment late, which is why fakes and crossovers work.
const C = preload("court.gd")
const H = preload("handles.gd")
const Baller = preload("baller.gd")
const LEVELS := ["ROOKIE", "STREET", "PRO", "LEGEND"]
const LATE := [27, 20, 15, 11]              # sixtieths behind what happens
const TOUCH := [5.5, 4.0, 3.0, 2.0]        # how far off the release tends to be
const GAP := [1.60, 1.45, 1.30, 1.15]       # how close he stands on the ball
const BITES := [0.75, 0.55, 0.35, 0.22]    # jumps at a fake
const SPOTS := [Vector2(-6.4, 0.6), Vector2(6.4, 0.6), Vector2(-5.7, 5.2), Vector2(5.7, 5.2), Vector2(0, 8.3), Vector2(-3.2, 7.4), Vector2(3.2, 7.4)]
var world
var me
var level := 1
var luck := RandomNumberGenerator.new()
var seen: Array = []          # what the ball handler did lately
var think := 0
var mood := "size"            # size, drive, wait
var goal := Vector2.ZERO
var spot := -1
var spot_for := 0
var flick := {left = 0, dir = Vector2.ZERO}
var rest := 0
var combo := 0
var aim_let := -1
var saw_shot := -1
var will_jump := false
var hold_s := Vector2.ZERO

func setup(w, b, level_: int, seed_: int): world = w; me = b; level = clampi(level_, 0, 3); luck.seed = seed_ * 7919 + b.seat * 131 + 5
func blank() -> Dictionary: return {m = Vector2.ZERO, s = Vector2.ZERO, turbo = false, guard = false, shoot = false, pass_ = false, steal = false, jump = false, pick = false, lights = false}

func play() -> Dictionary:
	var out := blank(); var b = me
	think -= 1; rest = maxi(0, rest - 1); spot_for -= 1
	var h = world.holder(); var man = world.match_up(b)
	seen.push_back({p = man.pos, v = man.vel, st = man.state, t = man.t, air = man.air, fake = man.shot.get("fake", false) if man.state == "shot" else false})
	if seen.size() > LATE[level] + 1: seen.pop_front()
	if world.phase in ["scored", "over", "dead"]: return out
	if h == b: with_ball(out)
	elif world.ball.mode in ["loose", "shot"] and not (world.ball.mode == "shot" and world.ball.age < 16 + LATE[level]): chase(out, man)
	elif world.ball.team == b.team: off_ball(out, h)
	else: defend(out, h, man)
	if flick.left > 0: flick.left -= 1; out.s = flick.dir if flick.left > 1 else Vector2.ZERO
	return out

func steer(out: Dictionary, to: Vector2, near := 0.35):
	var d: Vector2 = to - me.pos; var n := d.length()
	if n > 0.12: out.m = d / n * clampf(n / near, 0, 1)

# ---- With the ball
func guess(b, kind := "jumper") -> float:
	var keep: Dictionary = b.shot; b.shot = {kind = kind, chain = b.chain}; var c: float = world.contest(b).c; var q: float = world.quality(b, clampf(c * 1.7, 0, 1)); b.shot = keep; return q
func do_flick(dir: Vector2): flick = {left = 7, dir = dir.normalized()}

func with_ball(out: Dictionary):
	var b = me; var hoop: Vector2 = b.to_hoop(); var side := Vector2(-hoop.y, hoop.x); var d = world.guard_of(b); var gap: float = d.pos.distance_to(b.pos) if d else 9.0; var dist: float = b.dist()
	if world.phase == "check": return
	if b.state == "shot":
		out.shoot = true; out.turbo = true
		if aim_let < 0 or b.t <= 1: aim_let = int(b.shot.at) + int(round(luck.randfn(0.0, TOUCH[level] * (0.8 if b.shot.kind in Baller.FINISH else 1.0))))
		if b.t >= aim_let: out.shoot = false
		return
	aim_let = -1
	if b.meter_full() and world.lights.team < 0 and world.cleared and luck.randf() < 0.02: out.lights = true
	if world.lights.team == 1 - b.team and b.meter_full() and luck.randf() < 0.03: out.lights = true
	if not world.cleared:
		var u: Vector2 = b.pos.normalized(); if u.y < 0.35: u = Vector2(signf(u.x if u.x != 0 else 1.0) * 0.8, 0.6).normalized()
		steer(out, u * 8.0); out.turbo = gap < 2.0; return
	if b.picked_up:
		var q = world.best_mate(b, Vector2.ZERO)
		if q and luck.randf() < 0.1: out.pass_ = true; aim_pass(out, q)
		elif q == null and rest <= 0: out.shoot = world.tick % 12 < 6      # let go in between, or it is no new press
		return
	var late: float = clampf(1.0 - world.clock / 480.0, 0, 1) if world.rules.clock > 0 else 0.0
	if think <= 0:
		think = luck.randi_range(11, 21)
		var q: float = guess(b); var want: float = lerpf(0.54, 0.24, late)
		if world.per == 1: want = lerpf(0.49, 0.22, late)
		if dist < 8.6 and q > want and gap > 1.25 and b.vel.length() < 3.5 and b.state == "move": press_shoot(out); return
		if world.clock < 45 and dist < 9.5 and b.state == "move": press_shoot(out); return
		# somebody better placed
		if world.per > 1 and b.state == "move":
			var best = null; var top := q + lerpf(0.10, 0.02, late)
			for m in world.mates(b):
				var g: float = guess(m) if m.dist() > 3.2 else 0.78 - 0.5 * world.contest_of(m)
				if g > top and lane(b.pos, m.pos): top = g; best = m
			if best and luck.randf() < 0.55:
				out.m = (best.pos - b.pos).normalized(); out.pass_ = true if not (best.dist() < 4.5 and best.kit.dunk >= 80 and luck.randf() < 0.5) else false; out.jump = not out.pass_; return
		if b.advantage > 0 or gap > 2.4 or (d and (d.pos - b.pos).normalized().dot(hoop) < 0.15): mood = "drive"
		elif mood == "drive" and gap < 1.2 and dist > 4.0 and luck.randf() < 0.5: mood = "size"
		elif mood == "size" and luck.randf() < 0.10 + 0.25 * late + 0.10 * b.r("strength"): mood = "drive"
		goal = b.pos + side * luck.randf_range(-1.6, 1.6)
	if mood == "drive":
		var lane_to := Vector2.ZERO; var way := hoop
		if d and gap < 1.9:
			var s := signf(-(d.pos - b.pos).dot(side)); s = 1.0 if s == 0.0 else s; way = (hoop + side * s * 0.55).normalized()
		out.m = way; out.turbo = b.wind > 0.12
		if dist < (4.3 if b.kit.dunk >= 75 else 3.1) and b.state in ["move", "dribble"] and b.vel.dot(hoop) > 1.4:
			var help := 0
			for f in world.foes(b): if f.pos.length() < 2.6 and f.pos.distance_to(b.pos) < 2.6: help += 1
			if help > 0 and dist > 2.4 and b.kit.dunk < 80 and luck.randf() < 0.4 and b.state == "move": b.gest.on = false; out.s = -hoop; b.start_shot(-hoop, true); b.shot.by = "button"
			elif dist > 1.5 and dist < 3.3 and b.state == "move" and gap < 1.9 and luck.randf() < 0.30 + 0.12 * level: finish(b, hoop, side, d)
			elif dist < 3.4 or b.kit.dunk >= 75: press_shoot(out)
		elif gap < 1.5 and rest <= 0 and b.wind > 0.2 and luck.randf() < 0.05: trick(b, hoop, side, d); out.turbo = true
		return
	# sizing him up
	if dist > 8.8: steer(out, b.pos + hoop * 2.0)
	elif dist < 6.0 and gap < 1.6: steer(out, b.pos - hoop * 1.0)
	else: steer(out, goal, 1.2)
	out.m *= 0.55
	if rest <= 0 and gap < 2.6 and b.state in ["move", "dribble"] and b.wind > 0.15: trick(b, hoop, side, d); out.turbo = luck.randf() < 0.35 + 0.12 * level

func trick(b, hoop: Vector2, side: Vector2, d):
	combo += 1
	if combo > luck.randi_range(1, 2 + level): combo = 0; rest = luck.randi_range(80, 170); mood = "drive" if luck.randf() < 0.5 else mood; return
	rest = luck.randi_range(50, 95); var off: Vector2 = -side * b.hand; var u := luck.randf()
	# go where he is not going
	if d and d.vel.dot(off) < -0.8 and u < 0.6: return do_flick(off)
	if u < 0.28: do_flick(off)
	elif u < 0.42: do_flick(off * 0.8 - hoop * 0.8)
	elif u < 0.56: do_flick(-hoop)
	elif u < 0.72: do_flick(-off)
	elif u < 0.84: do_flick(hoop * 0.8 + off * 0.5)
	else: do_flick(hoop)
	if luck.randf() < 0.05 + 0.05 * level and b.kit.handle >= 80: b.plan.street = 10

# At the rim it goes round whoever is there: a step across, a hop to the open side, or simply the other hand.
func finish(b, hoop: Vector2, side: Vector2, d):
	b.gest.on = false; aim_let = -1; var open: float = -signf((d.pos - b.pos).dot(side)) if d and absf((d.pos - b.pos).dot(side)) > 0.08 else (1.0 if luck.randf() < 0.5 else -1.0); var ahead_: float = (d.pos - b.pos).dot(hoop) if d else -1.0; var u := luck.randf()
	if ahead_ > 0.35 and u < 0.45: b.start_shot((-hoop * 0.6 - side * open).normalized(), true)
	elif ahead_ > 0.2 and u < 0.65: b.pad.turbo = true; b.start_shot(side * open, true)
	elif b.pos.y < 1.5 and absf(b.pos.x) > 0.9: b.start_shot(Vector2(-signf(b.pos.x), -0.8).normalized(), true)
	else: b.start_shot((hoop + side * open).normalized(), true)
	if b.state == "shot": b.shot.by = "button"

# Everybody can dunk, but the ones who do it for a living go for it more often.
func press_shoot(out: Dictionary):
	out.shoot = true; aim_let = -1
	if me.dist() < 5.0: out.turbo = luck.randf() < clampf((me.kit.dunk - 45.0) / 45.0, 0.04, 0.85)
func aim_pass(out: Dictionary, q): out.m = (q.pos - me.pos).normalized()
func lane(a: Vector2, b: Vector2) -> bool:
	for d in world.men:
		if d.team == me.team: continue
		var u := (b - a); var k := clampf((d.pos - a).dot(u) / u.length_squared(), 0, 1)
		if k > 0.08 and k < 0.95 and (a + u * k).distance_to(d.pos) < 0.6: return false
	return true

# ---- Without it
func off_ball(out: Dictionary, h):
	var b = me
	if b.plan.get("screen_for", 0) > 0 and h:
		b.plan.screen_for -= 1; var d = world.guard_of(h); b.plan.screen = true
		if d:
			var way: Vector2 = Vector2(-h.to_hoop().y, h.to_hoop().x) * h.hand; steer(out, d.pos + way * 0.72, 0.25); out.turbo = b.pos.distance_to(d.pos) > 2.0
		if b.plan.screen_for == 0: b.plan.screen = false; spot_for = 0; b.plan.cut = 70
		return
	b.plan.screen = false
	if b.plan.get("cut", 0) > 0: b.plan.cut -= 1; steer(out, b.pos.normalized() * 1.0); out.turbo = true; return
	var d = world.guard_of(b); var driving: bool = h != null and h.dist() < 4.5
	if h and d and d.pos.length() > b.pos.length() + 0.1 and b.dist() > 3.0 and luck.randf() < 0.02: b.plan.cut = 70
	if h and luck.randf() < 0.0016 and b.dist() > 4.0: b.plan.cut = 75
	if spot < 0 or spot_for <= 0 or taken(spot, h):
		var best := -1; var top := -99.0
		for k in SPOTS.size():
			var p: Vector2 = SPOTS[k]; if taken(k, h): continue
			var v: float = -p.distance_to(b.pos) * 0.35 + luck.randf() * 2.2 + (1.5 * b.r("three") if C.outside(p) else 0.0)
			if h: v += minf(p.distance_to(h.pos), 6.0) * 0.4
			if v > top: top = v; best = k
		spot = best; spot_for = luck.randi_range(150, 330)
	if spot >= 0:
		var p: Vector2 = SPOTS[spot]
		if b.r("three") < 0.6: p *= 0.62
		steer(out, p); out.turbo = b.pos.distance_to(p) > 4.0 and b.wind > 0.5
	if driving and b.dist() < 3.0 and b.r("three") > 0.6: spot_for = 0

func taken(k: int, h) -> bool:
	for m in world.mates(me): if m.pos.distance_to(SPOTS[k]) < 2.2: return true
	return h != null and h != me and h.pos.distance_to(SPOTS[k]) < 2.4

# ---- Against it
func defend(out: Dictionary, h, man):
	var b = me; var s: Dictionary = seen[0]; var p: Vector2 = s.p + s.v * 0.10; var hoop: Vector2 = -p.normalized() if p.length() > 0.1 else Vector2(0, -1)
	if world.phase == "check": return
	if h == man:
		var d: float = p.length(); var gap: float = GAP[level] if d < 8.2 else 2.0
		gap += 0.45 * (1.0 - man.r("three")) if d > 6.5 else 0.0
		if d < 3.5: gap = 0.75
		steer(out, p + hoop * gap, 0.45); var n: float = b.pos.distance_to(p + hoop * gap); out.guard = n < 2.4; out.turbo = n > 1.3
		if b.pos.length() > p.length() + 0.2: out.guard = false; out.turbo = true; steer(out, p * 0.55)
		var near: float = b.pos.distance_to(man.pos)
		if s.st == "shot":
			if saw_shot != world.tick - s.t: saw_shot = world.tick - s.t; will_jump = luck.randf() < (BITES[level] if s.fake else 0.25 + 0.10 * level)
			steer(out, p + hoop * 0.95, 0.3); out.guard = false; out.turbo = true; out.s = b.to_hoop() * -1.0 if near < 2.4 else Vector2.ZERO
			# jump so as to be up there when it leaves his hand
			if will_jump and near < 1.7 and man.shot.has("at") and s.t >= int(man.shot.at) - 15 - LATE[level] * 0.4 - (4 if man.shot.kind == "dunk" else 0): out.jump = true; will_jump = false
		elif near < 1.35 and b.state == "move" and luck.randf() < (0.004 + 0.006 * b.r("steal")) * (2.2 if man.state == "dribble" else 1.0): out.steal = true
		elif near < 1.6 and d < 7.5 and man.state == "move" and luck.randf() < 0.3: out.s = Vector2.ZERO
		return
	# help first, then his own man
	if h:
		var hd: float = h.pos.length(); var g = null
		for q in world.men: if q.team == b.team and q != b and world.match_up(q) == h: g = q
		if hd < 5.2 and (g == null or g.state in ["fall", "stumble"] or g.pos.length() > hd + 0.15):
			var first := true
			for q in world.men: if q.team == b.team and q != b and q != g and q.pos.distance_to(h.pos * 0.5) < b.pos.distance_to(h.pos * 0.5): first = false
			if first:
				steer(out, h.pos * 0.62, 0.4); out.turbo = true
				if h.state == "shot" and h.shot.has("at") and h.t > int(h.shot.at) - 15 and b.pos.distance_to(h.pos) < 1.5 and h.shot.kind != "jumper" and luck.randf() < 0.3: out.jump = true
				return
		var spot_: Vector2 = p.lerp(h.pos, 0.16 if p.length() > 6 else 0.12) + (Vector2.ZERO - p) * (0.24 if hd < 7 else 0.16); steer(out, spot_, 0.6); out.guard = b.pos.distance_to(spot_) < 1.2; out.turbo = b.pos.distance_to(spot_) > 3.0
	else: steer(out, p * 0.75, 0.6)

# ---- The ball is nobody's
func chase(out: Dictionary, man):
	var b = me; var p: Vector3 = world.ball.p; var v: Vector3 = world.ball.v; var top: float = b.reach + 0.35; var t := 0.0
	if p.y > top or v.y > 0: var q := v.y * v.y + 2.0 * C.G * maxf(0.0, p.y - top); t = (v.y + sqrt(maxf(0.0, q))) / C.G
	var land := Vector2(p.x + v.x * t, p.z + v.z * t)
	if world.ball.mode == "shot": land = Vector2(0, 0.9) - Vector2(world.ball.from).normalized() * 0.4 if world.ball.from.y > 0 else Vector2(0, 1.2)
	var closest := true
	for q in world.mates(b): if q.pos.distance_to(land) - q.r("rebound") * 0.8 < b.pos.distance_to(land) - b.r("rebound") * 0.8: closest = false
	if closest or b.pos.distance_to(land) < 2.0: steer(out, land, 0.2); out.turbo = b.pos.distance_to(land) > 1.6
	else: steer(out, land.lerp(man.pos, 0.55), 0.4)
	if world.ball.mode == "loose" and p.y > b.reach - 0.1 and t < 0.30 and t > 0.05 and b.pos.distance_to(land) < 0.9 and luck.randf() < 0.10 + 0.06 * level + 0.1 * b.r("rebound"): out.jump = true
