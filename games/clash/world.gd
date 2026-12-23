extends RefCounted
# The stage, the shots and who hits whom. Pure numbers, like fighter.gd.
const Fighter = preload("fighter.gd")
const STAGES := {
	apex = {name = "THE APEX", line = "Nothing but floor. No ledges, no excuses.", solid = [[-85.0, 85.0, 0.0, -30.0]], thin = [], blast = [-245.0, 245.0, -140.0, 188.0]},
	terrace = {name = "SKY TERRACE", line = "Three ledges over the clouds", solid = [[-68.0, 68.0, 0.0, -34.0]], thin = [[-57.0, -20.0, 27.0], [20.0, 57.0, 27.0], [-18.8, 18.8, 54.0]], blast = [-222.0, 222.0, -110.0, 200.0]}}
const START := [-38.0, 38.0, -14.0, 14.0]
var stage: Dictionary
var id := ""
var fighters: Array = []
var shots: Array = []
var events: Array = []       # what happened this frame, for eyes and ears
var frame := 0
var clock := 0               # frames left, 0 for no limit
var thin: Array = []
var done := false
var training := false

func setup(stage_id: String, who: Array, stocks := 4, minutes := 8):
	id = stage_id
	stage = STAGES[id]
	thin = stage.thin.duplicate(true)
	clock = minutes * 3600
	for i in who.size():
		var f := Fighter.new()
		f.setup(self, i, who[i])
		f.stocks = stocks
		f.pos = Vector2(START[i], 0)
		f.was = f.pos
		f.face = 1 if f.pos.x < 0 else -1
		fighters.append(f)

func step(pads: Array):
	events.clear()
	frame += 1
	if clock > 0:
		clock -= 1
		if clock == 0: done = true
	# Who acts first changes every frame, so no seat has an edge.
	var order := fighters.duplicate()
	if frame % 2: order.reverse()
	for f in order: f.step(pads[f.seat])
	for f in order:
		if f.state == Fighter.HOLD or f.state == Fighter.THROW and f.holds: f.carry(f.t / float(maxi(1, f.move.get("rel", 1))) if f.state == Fighter.THROW else 0.0)
	fly_shots()
	clanks()
	strikes()
	bounds()
	shove()

# ---- The stage -------------------------------------------------------------
func stands(f) -> bool:
	if f.plat >= 0:
		var p: Array = thin[f.plat]
		if f.pos.x < p[0] or f.pos.x > p[1]: return false
		f.pos.y = p[2]
		return true
	for s in stage.solid:
		if f.pos.x >= s[0] and f.pos.x <= s[1] and absf(f.pos.y - s[2]) < 0.5:
			f.pos.y = s[2]
			return true
	return false

# The floor between two places: -1 solid, a number for a thin one, -2 none.
func floor_under(f, from: Vector2) -> int:
	for s in stage.solid:
		if f.pos.x >= s[0] and f.pos.x <= s[1] and from.y >= s[2] - 0.01 and f.pos.y <= s[2]:
			f.pos.y = s[2]
			return -1
	for i in thin.size():
		var p: Array = thin[i]
		if i == f.drop or f.stick.y <= -0.66 and f.state in [Fighter.AIR, Fighter.HELPLESS] and f.tap_y > 3: continue
		if f.pos.x >= p[0] and f.pos.x <= p[1] and from.y >= p[2] - 0.01 and f.pos.y <= p[2]:
			f.pos.y = p[2]
			return i
	return -2

func over(i: int, f) -> bool: return f.pos.y > thin[i][2] - f.kit.h * 0.5 and f.pos.x > thin[i][0] and f.pos.x < thin[i][1]

# Walls and ceilings.
func keep_out(f, from: Vector2):
	for s in stage.solid:
		var W: float = f.kit.w
		var H: float = f.kit.h
		# Somebody coming from above lands instead, see floor_under().
		if f.pos.y >= s[2] - 0.5 or f.pos.y + H * 0.8 <= s[3] or from.y >= s[2] - 0.01 and f.pos.x >= s[0] and f.pos.x <= s[1]: continue
		if f.pos.x + W <= s[0] or f.pos.x - W >= s[1]: continue
		if from.y + H * 0.8 <= s[3] + 0.01 and from.x + W > s[0] and from.x - W < s[1]:
			f.pos.y = s[3] - H * 0.8
			if f.state in [Fighter.HURT, Fighter.TUMBLE] and f.kv.y > 1.0: bounce(f, Vector2(0, -1))
			else: f.v.y = minf(f.v.y, 0.0); f.kv.y = minf(f.kv.y, 0.0)
			continue
		var left: bool = from.x + f.pos.x < s[0] + s[1]
		f.pos.x = s[0] - W if left else s[1] + W
		var into := 1.0 if left else -1.0
		if f.state in [Fighter.HURT, Fighter.TUMBLE] and f.kv.x * into > 1.0: bounce(f, Vector2(-into, 0))
		elif f.v.x * into > 0: f.v.x = 0

func bounce(f, out: Vector2):
	if f.tech_at <= 20:
		f.tech_at = 999
		f.kv = Vector2.ZERO
		f.v = Vector2.ZERO
		f.stun = 0
		if out.x: f.face = int(out.x)
		f.enter(Fighter.WALLED)
		f.safe = 14
		f.call_out("WALL TECH" if out.x else "CEILING TECH")
		f.say("tech_hit")
	else:
		f.kv = f.kv.bounce(out) * 0.8
		f.say("slam", 2.0)

func wall_at(f) -> int:
	for s in stage.solid:
		if f.pos.y > s[2] - 2.0 or f.pos.y + f.kit.h < s[3]: continue
		if absf(f.pos.x + f.kit.w - s[0]) < 1.2: return 1
		if absf(f.pos.x - f.kit.w - s[1]) < 1.2: return -1
	return 0

func ledges() -> Array:
	var out := []
	for s in stage.solid:
		out.append({at = Vector2(s[0], s[2]), face = 1})
		out.append({at = Vector2(s[1], s[2]), face = -1})
	return out

func catch_edge(f) -> bool:
	if f.edge_wait > 0 or f.stick.y <= -0.5: return false
	var move_ok: bool = f.state == Fighter.ATTACK and f.move.get("ledge", false) and f.t > 6
	if not (f.state in [Fighter.AIR, Fighter.HELPLESS, Fighter.TUMBLE] and f.v.y + f.kv.y <= 0.0 or move_ok): return false
	var all := ledges()
	for i in all.size():
		var e: Dictionary = all[i]
		if f.face != e.face and not move_ok: continue
		var d: Vector2 = e.at - f.pos
		if d.x * e.face < -1.0 or d.x * e.face > 9.5 or d.y < f.kit.h * 0.35 or d.y > f.kit.h + 6.5: continue
		if fighters.any(func (o): return o != f and o.edge == i and o.state in [Fighter.LEDGE, Fighter.CLIMB]):
			continue                 # taken: edge hogged
		f.enter(Fighter.LEDGE)
		f.edge = i
		f.face = e.face
		f.pos = e.at + Vector2(-e.face * f.kit.w, -f.kit.h * 0.9)
		f.was = f.pos
		f.v = Vector2.ZERO
		f.kv = Vector2.ZERO
		f.fast = false
		f.jumps = f.kit.jumps
		f.used_side = false
		f.safe = 37
		f.say("ledge")
		return true
	return false

# People standing in each other are pushed apart a little.
func shove():
	for i in fighters.size():
		for k in range(i + 1, fighters.size()):
			var a = fighters[i]
			var b = fighters[k]
			if not a.ground or not b.ground or a.hitlag or b.hitlag or a.held_by or b.held_by or a.holds or b.holds: continue
			if absf(a.pos.y - b.pos.y) > 2.0 or a.state in [Fighter.ROLL, Fighter.TECH, Fighter.DEAD, Fighter.DASH, Fighter.CLIMB] or b.state in [Fighter.ROLL, Fighter.TECH, Fighter.DEAD, Fighter.DASH, Fighter.CLIMB]: continue
			var gap: float = b.pos.x - a.pos.x
			if absf(gap) < (a.kit.w + b.kit.w) * 0.8:
				var way: float = signf(gap) if gap else 1.0
				for f in [[a, -way], [b, way]]:
					var from: Vector2 = f[0].pos
					f[0].pos.x += f[1] * 0.3
					if not stands(f[0]): f[0].pos = from

# ---- Hits ------------------------------------------------------------------
static func near(p: Vector2, a: Vector2, b: Vector2) -> float: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

# Two blows meet when the limbs behind them cross.
static func crossed(a, p: Array, b, q: Array) -> bool:
	var one := Geometry2D.get_closest_points_between_segments(Vector2(a.pos.x, p[0].y), p[0], Vector2(b.pos.x, q[0].y), q[0])
	return one[0].distance_to(one[1]) <= p[2] + q[2]

func clanks():
	for i in fighters.size():
		for k in range(i + 1, fighters.size()):
			var a = fighters[i]
			var b = fighters[k]
			if not a.ground or not b.ground or a.state != Fighter.ATTACK or b.state != Fighter.ATTACK or a.key.length() == 2 or b.key.length() == 2: continue
			var met := false
			for p in a.circles():
				for q in b.circles():
					if met or a.struck.get(b.seat, -1) >= p[3].n or b.struck.get(a.seat, -1) >= q[3].n or not crossed(a, p, b, q): continue
					met = true
					var x: float = a.power(p[3])
					var y: float = b.power(q[3])
					var at: Vector2 = (p[0] + q[0]) / 2.0
					events.append({kind = "clank", at = at, power = maxf(x, y), seat = a.seat})
					for f in [[a, x - y, x], [b, y - x, y]]:
						f[0].hitlag = Fighter.pause_of(f[2], {})
						if f[1] < 9.0:
							f[0].enter(Fighter.CLASH, 12 + int(f[2] * 0.7))
							f[0].v.x = -f[0].face * 0.8
					a.struck[b.seat] = 99
					b.struck[a.seat] = 99
	return

func strikes():
	var found := []
	for a in fighters:
		var list: Array = a.circles()
		if list.is_empty(): continue
		for o in fighters:
			if o == a or o.state in [Fighter.DEAD, Fighter.REBIRTH] or a.holds == o: continue
			for p in list:
				var q: Dictionary = p[3]
				if a.struck.get(o.seat, -1) >= q.n or q.only == "ground" and not o.ground: continue
				var how := touch(o, p[0], p[1], p[2])
				if how == 0: continue
				if how == 2 and q.has("through"): how = 1
				a.struck[o.seat] = q.n
				found.append([a, o, q, p[0], how])
				break
	for x in found:
		if x[4] == 2: land_on_shield(x[0], x[1], x[2], x[3])
		else: connect_hit(x[0], x[1], x[2], x[3])

# 0 nothing, 1 the body, 2 the shield.
func touch(o, at: Vector2, from: Vector2, r: float) -> int:
	if o.state in [Fighter.SHIELD, Fighter.BLOCKED]:
		var s: Array = o.bubble()
		if near(s[0], from, at) < s[1] + r: return 2
	if o.safe > 0 and not o.answering(): return 0
	for b in o.body():
		if near(b[0], from, at) < b[1] + r: return 1
	return 0

func land_on_shield(a, o, q: Dictionary, at: Vector2):
	var d: float = a.power(q)
	var way := 1 if o.pos.x >= a.pos.x else -1
	o.blocked(d, q.shield, way)
	a.hitlag = Fighter.pause_of(d, {})
	a.landed = true
	if a.ground: a.kv.x = -way * minf(1.4, d * 0.06 + 0.1)
	events.append({kind = "guarded", at = at, power = d, seat = a.seat})

func connect_hit(a, o, q: Dictionary, at: Vector2):
	var d: float = a.power(q) if a.state == Fighter.ATTACK and not a.move.is_empty() else q.d
	if o.answering():
		o.answer(d, a)
		a.hitlag = 12
		return
	var first: bool = not a.landed
	a.landed = true
	a.struck[o.seat] = maxi(a.struck.get(o.seat, -1), q.n)
	a.hitlag = Fighter.pause_of(d, q)
	o.hit_by = a.seat
	if o.armored(d):
		o.percent += d
		o.hitlag = Fighter.pause_of(d, q)
		events.append({kind = "armor", at = at, power = d, seat = a.seat})
		return
	var way = 1 if o.pos.x > a.pos.x + 0.01 else -1 if o.pos.x < a.pos.x - 0.01 else a.face
	o.take(d, q, way)
	if q.has("drink"): a.percent = maxf(0.0, a.percent - q.drink)
	if first and a.key != "": a.learn(a.key)
	events.append({kind = "hit", at = at, power = d, seat = a.seat, on = o.seat, fx = "fire" if a.hot > 0 and q.fx == "hit" else q.fx, kb = o.kb, ang = q.ang, way = way, sweet = q.has("sweet")})

func try_grab(a, reach: float):
	var best = null
	for o in fighters:
		if o == a or o.safe > 0 or o.held_by or o.holds or o.state in [Fighter.DEAD, Fighter.REBIRTH, Fighter.LEDGE, Fighter.CLIMB, Fighter.DOWN]: continue
		var d: Vector2 = o.pos - a.pos
		if d.x * a.face < -2.0 or d.x * a.face > reach + o.kit.w or absf(d.y) > a.kit.h * 0.7: continue
		if best == null or absf(d.x) < absf(best.pos.x - a.pos.x): best = o
	if not best: return
	best.enter(Fighter.HELD)
	best.held_by = a
	best.stun = 0
	best.hitlag = 0
	best.launch = {}
	best.kv = Vector2.ZERO
	best.ground = true
	best.plat = a.plat
	a.enter(Fighter.HOLD)
	a.holds = best
	a.grip = 90.0 + 1.7 * best.percent
	a.say("grab")

# ---- Shots -----------------------------------------------------------------
func shoot(f, s: Dictionary):
	var out := s.duplicate()
	out.at = f.pos + Vector2(s.at.x * f.face, s.at.y)
	out.v = Vector2(s.v.x * f.face, s.v.y)
	out.owner = f.seat
	out.from = f.seat
	out.old = out.at
	out.age = 0
	out.struck = {}
	shots.append(out)
	events.append({kind = "fire", at = out.at, power = s.d, seat = f.seat, shot = s.kind})

func fly_shots():
	for s in shots:
		s.age += 1
		s.old = s.at
		if s.has("weight"): s.v.y = maxf(s.v.y - s.weight, -1.6)
		if s.has("steer"):          # the one who sent it guides it, and it picks up speed
			s.v = Vector2(move_toward(s.v.x, signf(s.v.x) * 4.6, 0.14), move_toward(s.v.y, fighters[s.owner].stick.y * 1.7, 0.18))
		if s.has("home") and s.age > 26:
			var back: Vector2 = fighters[s.owner].middle() - s.at
			s.v = s.v.move_toward(back.normalized() * 3.4, 0.22)
			if s.age == 40: s.struck = {}
			if s.age > 44 and back.length() < 5.0: s.life = 0
		s.at += s.v
		for w in stage.solid:
			if s.at.x > w[0] and s.at.x < w[1] and s.at.y < w[2] and s.at.y > w[3]:
				if s.has("weight") and s.old.y >= w[2] - 0.5: s.at.y = w[2]; s.v.y = s.get("bounce", absf(s.v.y) * 0.45)
				elif not s.has("home"): s.life = 0
		s.life -= 1
		if s.kind == "snare":
			snare(s)
			continue
		if s.kind == "mine":
			if s.life <= 0: burst(s); continue
			for o in fighters:
				if o.seat != s.owner and s.age > 8 and touch(o, s.at, s.at, s.r) and s.life > 0: s.life = 1
			continue
		for o in fighters:
			if s.life <= 0 or o.seat == s.owner or s.struck.has(o.seat) or o.state in [Fighter.DEAD, Fighter.REBIRTH]: continue
			# Pip swallows it.
			if o.magnetic() and s.at.distance_to(o.middle()) < 9.0 + s.r:
				o.percent = maxf(0.0, o.percent - s.d * 1.5)
				s.life = 0
				events.append({kind = "absorb", at = s.at, power = s.d, seat = o.seat})
				continue
			# Kite's Burst and a perfect shield send it back.
			if o.state == Fighter.ATTACK and o.key == "db" and o.kit.id == "kite" and o.t >= 4 and s.at.distance_to(o.middle()) < 9.0 + s.r:
				turn(s, o, 1.2)
				continue
			var how := touch(o, s.at, s.old, s.r)
			if how == 0: continue
			s.struck[o.seat] = 1
			if how == 2:
				if o.blocked(s.d, 0.0, int(signf(s.v.x)), true): turn(s, o, 1.0)
				elif not s.has("home"): s.life = 0
				continue
			if o.answering(): o.answer(s.d, fighters[s.owner]); s.life = 0; continue
			if s.has("soft"):
				o.percent += s.d
				o.hit_by = s.owner
			else:
				o.hit_by = s.owner
				if o.armored(s.d): o.percent += s.d
				else: o.take(s.d, {base = s.base, grow = s.grow, ang = s.ang, fx = "zap" if s.kind == "orb" else "hit"}, int(signf(s.v.x)) if s.v.x else 1)
			events.append({kind = "hit", at = s.at, power = s.d, seat = s.owner, on = o.seat, fx = "soft" if s.has("soft") else "zap", kb = 0.0 if s.has("soft") else o.kb, ang = s.ang, way = int(signf(s.v.x)), sweet = false})
			if not s.has("home"): s.life = 0
		# A good hit knocks a shot out of the air.
		for o in fighters:
			if s.life <= 0 or o.seat == s.owner: continue
			for p in o.circles():
				if p[0].distance_to(s.at) < p[2] + s.r and s.d - p[3].d < 9.0:
					s.life = 0
					events.append({kind = "clank", at = s.at, power = s.d, seat = o.seat})
					break
	for s in shots:
		if s.at.y < stage.blast[2]: s.life = 0
		if s.kind == "snare" and (s.life <= 0 or s.at.x <= stage.blast[0] or s.at.x >= stage.blast[1]): s.life = 0; fighters[s.from].traps = 0
	shots = shots.filter(func (s): return s.life > 0 and s.at.x > stage.blast[0] and s.at.x < stage.blast[1])

# Lies still until somebody steps in it.
func snare(s: Dictionary):
	if s.age < 24: return
	for o in fighters:
		if o.seat == s.owner or s.life <= 0 or not o.ground or touch(o, s.at, s.at, s.r) != 1: continue
		s.life = 0
		o.hit_by = s.owner
		o.take(s.d, {base = s.base, grow = s.grow, ang = s.ang, fx = "zap"}, -o.face, 18)
		o.stun += 14
		events.append({kind = "snap", at = s.at, power = s.d, seat = s.owner})
		events.append({kind = "hit", at = o.middle(), power = s.d, seat = s.owner, on = o.seat, fx = "slash", kb = o.kb, ang = s.ang, way = 1, sweet = false})

func turn(s: Dictionary, o, more: float):
	s.v.x = absf(s.v.x) * (1 if o.pos.x < s.at.x else -1) if s.v.x * o.face > 0 else -s.v.x
	s.owner = o.seat
	s.d *= more
	s.life = maxi(s.life, 40)
	s.struck = {}
	events.append({kind = "reflect", at = s.at, power = s.d, seat = o.seat})

func burst(s: Dictionary):
	fighters[s.from].mines = maxi(0, fighters[s.from].mines - 1)
	events.append({kind = "boom", at = s.at, power = s.d, seat = s.owner})
	for o in fighters:
		if o.state in [Fighter.DEAD, Fighter.REBIRTH]: continue
		if o.seat == s.owner:
			# The one who laid it is lifted, and keeps the jumps.
			if not o.ground and o.middle().distance_to(s.at) < s.blast + 4.0 and o.state in [Fighter.AIR, Fighter.ATTACK]: o.v.y = 1.7; o.fast = false
			continue
		var how := touch(o, s.at, s.at, s.blast)
		var way := 1 if o.pos.x >= s.at.x else -1
		if how == 2: o.blocked(s.d, 0.0, way, true)
		elif how == 1:
			o.hit_by = s.owner
			o.take(s.d, {base = s.base, grow = s.grow, ang = s.ang, fx = "fire"}, way)
			events.append({kind = "hit", at = o.middle(), power = s.d, seat = s.owner, on = o.seat, fx = "fire", kb = o.kb, ang = s.ang, way = way, sweet = false})

# ---- Going out -------------------------------------------------------------
func bounds():
	var b: Array = stage.blast
	for f in fighters:
		if f.state in [Fighter.DEAD, Fighter.REBIRTH]: continue
		var out: bool = f.pos.x < b[0] or f.pos.x > b[1] or f.pos.y < b[2] or f.pos.y > b[3] and f.state in [Fighter.HURT, Fighter.TUMBLE, Fighter.BROKEN]
		if out: ko(f)
	for f in fighters:
		if f.state == Fighter.REBIRTH: f.pos.y = lerpf(100.0, 62.0, smoothstep(0, 40, f.t)) + (0.0 if id == "apex" else 10.0)
	var left := fighters.filter(func (f): return f.stocks > 0)
	if not training and left.size() <= 1 and fighters.size() > 1: done = true

func ko(f):
	events.append({kind = "ko", at = Vector2(clampf(f.pos.x, stage.blast[0], stage.blast[1]), clampf(f.pos.y, stage.blast[2], stage.blast[3])), power = f.percent, seat = f.seat, by = f.hit_by})
	if f.holds or f.held_by: f.let_go(false)
	if not training: f.stocks -= 1
	f.percent = 0.0
	f.v = Vector2.ZERO
	f.kv = Vector2.ZERO
	f.launch = {}
	f.hitlag = 0
	f.stun = 0
	f.hp = 60.0
	f.stale = []
	f.stored = 0
	f.hot = 0
	f.hit_by = -1
	f.edge = -1
	f.fast = false
	f.ground = false
	f.plat = -1
	f.jumps = f.kit.jumps
	f.enter(Fighter.REBIRTH if f.stocks > 0 else Fighter.DEAD)
	f.pos = Vector2([-24.0, 24.0, -8.0, 8.0][f.seat], 100.0)
	f.was = f.pos
	f.face = 1 if f.pos.x < 0 else -1
	f.safe = 9999 if f.stocks > 0 else 0

# Everything that decides what happens next, as one number.
func print_of() -> int:
	var all := []
	for f in fighters: all.append([f.pos, f.v, f.kv, f.state, f.t, f.percent, f.stocks, f.hitlag, f.stun, f.hp, f.face, f.jumps, f.stored, f.hot, f.charge])
	for s in shots: all.append([s.kind, s.at, s.v, s.life])
	return hash(var_to_str(all))

func leader() -> int:
	var best := 0
	for f in fighters:
		var o = fighters[best]
		if f.stocks > o.stocks or f.stocks == o.stocks and f.percent < o.percent: best = f.seat
	return best
