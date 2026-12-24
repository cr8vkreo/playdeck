extends RefCounted
# One level being played: the cells, everybody in it, and what happens when they meet. Knows nothing about the picture: show.gd looks at it.
const Tiles := preload("tiles.gd")
const Pal := preload("pal.gd")
const Foe := preload("foe.gd")
const S := 1; const SHELF := 2; const HURT := 4
const KINDS := {"1": "peg", "2": "hop", "3": "moth", "4": "cushion", "5": "roller", "I": "iron"}
signal cued(kind: String, at: Vector2, more: Variant)
var w := 0; var h := 0
var grid := PackedByteArray(); var flags := PackedByteArray()
var data := {}
var pals: Array = []; var foes: Array = []; var lifts: Array = []; var fans: Array = []
var start := Vector2(3, 3); var spot := Vector2(3, 3); var goal := Vector2(-1, -1)
var time := 0.0
var wishes: Array = [{}, {}, {}, {}]
var red := true
var crumbs := {}                 # cell: time left until it falls or comes back
var dirty := true                # the picture has to look at the cells again
var bumped := {}                 # cell: how long ago, for the picture
var golds: Array = []; var got: Array = [false, false, false]
var buttons := 0; var pops := 0; var broken := 0
var state := "on"                # on, won, lost
var since := 0.0
var eye := Vector2.ZERO; var span := 20.0; var aspect := 1.6; var hold := false
var grabs := true; var versus := false
var rule: Variant = null         # a mini-game's own rules
var luck := RandomNumberGenerator.new()
var lost_for := 0.0
func cue(k: String, at: Vector2, more: Variant = null) -> void: cued.emit(k, at, more)
func load_(d: Dictionary, many: int) -> void:
	Tiles.ready_(); data = d; flags = Tiles.flags.duplicate(); flags[101] = S; h = d.rows.size(); w = d.rows[0].length(); grid.resize(w * h); luck.seed = 7
	for y in h:
		var row: String = d.rows[h - 1 - y]
		for x in w:
			var c := row[x]; var at := Vector2(x + 0.5, y); var keep := c
			match c:
				"P": start = at; keep = "."
				"G": goal = at
				"1", "2", "3", "4", "5", "I": add_foe(KINDS[c], at); keep = "."
				"H", "V": lifts.append({p = at + Vector2(0, 0.5), base = at + Vector2(0, 0.5), half = 1.5, up = c == "V", d = Vector2.ZERO, t = 0.0}); keep = "."
				"f": fans.append(Vector2i(x, y))
				"O": golds.append(Vector2i(x, y))
			grid[y * w + x] = keep.unicode_at(0)
	golds.sort_custom(func (a: Vector2i, b: Vector2i) -> bool: return a.x < b.x); golds = golds.slice(0, 3); got = golds.map(func (_q: Vector2i) -> bool: return false)
	spot = start; switch(true); eye = start + Vector2(2, 3)
	for i in many: var a := Pal.new(); a.stage = self; a.seat = i; a.p = start + Vector2(0.0 if many == 1 else (i - (many - 1) * 0.5) * 0.8, 0.0); pals.append(a)
	for a: Variant in pals: if blocked(Rect2(a.p.x - 0.3, a.p.y + 0.05, 0.6, 0.8)): a.p = start
	frame(9.0)
func add_foe(k: String, at: Vector2) -> Variant: var f := Foe.new(); f.stage = self; f.set_(k, at); foes.append(f); return f

# ---- cells
func at(x: int, y: int) -> int: return grid[y * w + x] if x >= 0 and y >= 0 and x < w and y < h else 0
func flag(x: int, y: int) -> int: return S if x < 0 or x >= w else 0 if y < 0 or y >= h else flags[grid[y * w + x]]
func put(c: Vector2i, letter: String) -> void: if c.x >= 0 and c.y >= 0 and c.x < w and c.y < h: grid[c.y * w + c.x] = letter.unicode_at(0); dirty = true
func switch(on: bool) -> void: red = on; flags[114] = S if red else 0; flags[98] = 0 if red else S; dirty = true
func blocked(r: Rect2) -> bool:
	for y in range(floori(r.position.y), floori(r.end.y - 0.0001) + 1): for x in range(floori(r.position.x), floori(r.end.x - 0.0001) + 1): if flag(x, y) & S: return true
	return false
func floor_at(q: Vector2) -> bool: return flag(floori(q.x), floori(q.y)) & (S | SHELF) != 0
func grippy(b: Variant, side: int) -> bool: var x := floori(b.p.x + side * (b.half + 0.1)); return x >= 0 and x < w and flag(x, floori(b.p.y + 0.55)) & S != 0
func push(b: Variant, dx: float) -> float: return 0.0 if blocked(Rect2(b.p.x - b.half + dx, b.p.y + 0.03, b.half * 2.0, b.tall - 0.06)) else dx
func wind(q: Vector2) -> float:
	for f: Vector2i in fans: if absf(q.x - f.x - 0.5) < 0.75 and q.y > f.y and q.y < f.y + 7.5: return 92.0 * clampf((f.y + 7.5 - q.y) * 0.8, 0.0, 1.0)
	return 0.0
# Moves something and stops it at what is solid. Sideways first, then up or down.
func shift(b: Variant, dt: float) -> void:
	b.wall = 0; b.head = Vector2i(-1, -1); var was: float = b.p.y
	if b.ride: b.p += b.ride.d; was = b.p.y; if blocked(Rect2(b.p.x - b.half, b.p.y + 0.05, b.half * 2.0, b.tall - 0.1)): b.p.x -= b.ride.d.x
	var dx: float = b.v.x * dt
	if dx != 0.0:
		var nx: float = b.p.x + dx; var side := 1 if dx > 0.0 else -1; var cx := floori(nx + side * b.half)
		for y in range(floori(b.p.y + 0.03), floori(b.p.y + b.tall - 0.03) + 1):
			if flag(cx, y) & S:
				# A lip of a few centimetres is no wall.
				nx = cx - b.half - 0.001 if side > 0 else cx + 1 + b.half + 0.001; b.v.x = 0.0; b.wall = side; break
		b.p.x = nx
	else: for side: int in [-1, 1]: if flag(floori(b.p.x + side * (b.half + 0.03)), floori(b.p.y + 0.4)) & S: b.wall = side
	var dy: float = b.v.y * dt; var ny: float = b.p.y + dy; var was_on: bool = b.ground; b.ground = false; var x0 := floori(b.p.x - b.half + 0.02); var x1 := floori(b.p.x + b.half - 0.02)
	if dy <= 0.0:
		var cy := floori(ny - 0.002); var land := -1.0; b.under = 0; var close := 9.0; var from := floori(was - 0.002)
		for y in range(from, cy - 1, -1):
			for x in range(x0, x1 + 1):
				var f := flag(x, y)
				if f & S or (f & SHELF and b.drop <= 0.0 and was >= y + 0.98): land = y + 1.0; var far := absf(x + 0.5 - b.p.x); if far < close: close = far; b.under = at(x, y); if b is Pal and b.under == 67: crumble(Vector2i(x, y))
			if land >= 0.0: break
		if land >= 0.0 and ny <= land + 0.002: ny = land; b.ground = true; b.v.y = 0.0; b.ride = null
		else: b.under = 0
	else:
		var cy := floori(ny + b.tall)
		if cy > floori(was + b.tall) or flag(x0, cy) & S or flag(x1, cy) & S:
			var hit := false; for x in range(x0, x1 + 1): if flag(x, cy) & S: hit = true
			if hit:
				# Around a corner instead of against it.
				var out := false
				if b is Pal: for s: float in [0.12, -0.12, 0.24, -0.24]: if not blocked(Rect2(b.p.x + s - b.half + 0.02, ny, b.half * 2.0 - 0.04, b.tall)): b.p.x += s; out = true; break
				if not out:
					ny = cy - b.tall - 0.001; b.v.y = 0.0; var cx := floori(b.p.x)
					if not flag(cx, cy) & S: cx = x0 if flag(x0, cy) & S else x1
					b.head = Vector2i(cx, cy)
	# Moving platforms: only from above.
	if dy <= 0.0 and not b.ground and b.drop <= 0.0:
		var on: Variant = null
		for l: Dictionary in lifts:
			if absf(b.p.x - l.p.x) > l.half + b.half * 0.6: continue
			if was >= l.p.y - 0.12 - absf(l.d.y) and ny <= l.p.y + (0.08 if was_on and b.ride == l else 0.0): on = l; break
		if on: ny = on.p.y; b.ground = true; b.v.y = 0.0; b.ride = on; b.under = 45
		else: b.ride = null
	elif dy > 0.0: b.ride = null
	b.p.y = ny
func crumble(c: Vector2i) -> void: if not crumbs.has(c): crumbs[c] = 0.42; cue("crack", Vector2(c) + Vector2(0.5, 1.0), c)

# ---- blocks
func bump(c: Vector2i, by: Variant) -> void:
	bumped[c] = 0.0; var mid := Vector2(c) + Vector2(0.5, 0.5)
	for f: Variant in foes: if f.awake and f.dead <= 0.0 and f.ground and absf(f.p.x - mid.x) < 0.9 and absf(f.p.y - c.y - 1.0) < 0.1 and f.kind != "iron": f.v.y = 9.0; if f.kind in ["peg", "hop", "cushion"]: f.dies("flip")
	hit_block(c, by)
func hit_block(c: Vector2i, by: Variant) -> void:
	var mid := Vector2(c) + Vector2(0.5, 0.5)
	match at(c.x, c.y):
		66: put(c, "."); broken += 1; cue("break", mid)
		63: put(c, "e"); gain(by, 5, mid + Vector2(0, 0.8)); cue("present", mid)
		33:
			put(c, "e"); cue("present", mid); var many := maxi(1, pals.filter(func (q: Variant) -> bool: return q.alive()).size())
			for i in many: var f: Variant = add_foe("patch", Vector2(c.x + 0.5, c.y + 0.6)); f.dir = 1.0 if i % 2 == 0 else -1.0; f.awake = true; f.clock = -0.12 * i; f.v = Vector2.ZERO
		120: switch(not red); cue("switch", mid, red); unstick()
		_: cue("knock", mid)
func unstick() -> void: for a: Variant in pals: if a.alive() and a.state != "held": for up in 4: if blocked(Rect2(a.p.x - 0.25, a.p.y + 0.05, 0.5, 0.8)): a.p.y = floorf(a.p.y) + 1.0
func gain(by: Variant, n: int, where: Vector2) -> void: buttons += n; if by: by.buttons += n; cue("button", where, n)
func smash_under(a: Variant) -> void: pass
func slam(a: Variant) -> void:
	cue("slam", a.p, 1.0); var y := floori(a.p.y - 0.5); var done := false
	for x in [floori(a.p.x - 0.28), floori(a.p.x + 0.28)]:
		var c := at(x, y); if c in [66, 63, 33, 120] and (c != 120 or not done): bumped[Vector2i(x, y)] = 0.0; hit_block(Vector2i(x, y), a); done = true
		if done and at(x, y) == 46: a.ground = false
	for f: Variant in foes: if f.awake and f.dead <= 0.0 and f.ground and f.kind in ["peg", "hop", "cushion"] and f.p.distance_to(a.p) < 1.9: f.dies("flip")
	for o: Variant in pals: if o != a and o.alive() and o.ground and o.p.distance_to(a.p) < 2.3: o.v.y = 9.5; o.ground = false; if versus: o.stun = 0.45; o.v.x = signf(o.p.x - a.p.x) * 6.0; hit_pal(a, o)
func yarn(a: Variant) -> void:
	if foes.filter(func (f: Variant) -> bool: return f.kind == "yarn" and f.owner == a).size() >= 3: return
	var f: Variant = add_foe("yarn", a.p + Vector2(a.face * 0.45, 0.35)); f.awake = true; f.owner = a; f.dir = a.face; f.v = Vector2(a.face * 13.0, 2.0); cue("yarn", f.p)
func poke(a: Variant) -> void:
	if not versus: return
	cue("poke", a.mid() + Vector2(a.face * 0.5, 0))
	for o: Variant in pals: if o != a and o.alive() and o.safe <= 0.0 and absf(o.p.y - a.p.y) < 0.8 and (o.p.x - a.p.x) * a.face > 0.0 and (o.p.x - a.p.x) * a.face < 1.25: o.v = Vector2(a.face * 11.0, 6.0); o.stun = 0.3; o.ground = false; hit_pal(a, o)
func hit_pal(a: Variant, o: Variant) -> void: cue("bonk", o.mid()); if rule: rule.hit(a, o)
func steam(f: Variant) -> void:
	for a: Variant in pals: if a.alive() and a.ground and absf(a.p.x - f.p.x) < 3.4 and absf(a.p.y - f.p.y) < 0.4: a.v = Vector2(signf(a.p.x - f.p.x) * 7.0, 9.0); a.stun = 0.35; a.ground = false
func beaten() -> void: if goal.x < 0.0: goal = nearest(eye, null).p if nearest(eye, null) else eye; finish(null)

# ---- everybody
func nearest(q: Vector2, but: Variant) -> Variant:
	var best: Variant = null; var far := 1e9
	for a: Variant in pals: if a != but and a.alive(): var d: float = a.p.distance_squared_to(q); if d < far: far = d; best = a
	return best
func living() -> Array: return pals.filter(func (a: Variant) -> bool: return a.alive() or a.state == "won")
func popped(a: Variant) -> void: pops += 1; if rule: rule.popped(a)
func step(dt: float) -> void:
	time += dt; since += dt
	for l: Dictionary in lifts:
		l.t += dt; var s := sin(l.t * 1.05) * 3.0; var n: Vector2 = l.base + (Vector2(0, s) if l.up else Vector2(s, 0)); l.d = n - l.p; l.p = n
	for c: Vector2i in crumbs.keys():
		crumbs[c] -= dt
		if crumbs[c] > 0.0: continue
		if at(c.x, c.y) == 67: put(c, "."); crumbs[c] = 4.0 if not rule else 999.0; cue("crumble", Vector2(c) + Vector2(0.5, 0.5))
		elif not pals.any(func (a: Variant) -> bool: return a.box().intersects(Rect2(Vector2(c), Vector2.ONE))): put(c, "C"); crumbs.erase(c)
	for c: Vector2i in bumped.keys(): bumped[c] += dt; if bumped[c] > 0.3: bumped.erase(c)
	for a: Variant in pals: if a.by == null: a.step(dt, a.brain.think(dt) if a.brain else wish(a.seat))
	for a: Variant in pals: if a.by != null: a.step(dt, a.brain.think(dt) if a.brain else wish(a.seat))
	for a: Variant in pals: if a.alive(): touch(a)
	among()
	var wide := span * 0.5 + 3.0
	for f: Variant in foes:
		if not f.awake: f.awake = absf(f.p.x - eye.x) < wide + (8.0 if f.kind == "iron" else 0.0) and absf(f.p.y - eye.y) < 16.0
		if f.awake: f.step(dt)
	foes = foes.filter(func (f: Variant) -> bool: return not f.gone)
	if rule: rule.step(dt)
	frame(dt); story(dt)
func wish(seat: int) -> Dictionary: return Pal.blank().merged(wishes[seat], true) if seat < wishes.size() and state == "on" else Pal.blank()
func touch(a: Variant) -> void:
	if a.p.y < -2.0: a.pop(); return
	var r: Rect2 = a.box()
	for y in range(floori(r.position.y - 0.02), floori(r.end.y) + 1):
		for x in range(floori(r.position.x), floori(r.end.x) + 1):
			match at(x, y):
				94: if r.position.y < y + 0.42 and r.end.x > x + 0.16 and r.position.x < x + 0.84 and a.v.y <= 0.5 and r.end.y > y: a.hurt(Vector2(x + 0.5, y)); if not a.alive(): return
				118: if r.end.y > y + 0.58 and r.end.x > x + 0.16 and r.position.x < x + 0.84 and r.position.y < y + 1: a.hurt(Vector2(x + 0.5, y)); if not a.alive(): return
				111: if a.mid().distance_to(Vector2(x + 0.5, y + 0.5)) < 0.78: put(Vector2i(x, y), "."); gain(a, 1, Vector2(x + 0.5, y + 0.5))
				79: if a.mid().distance_to(Vector2(x + 0.5, y + 0.5)) < 0.95: put(Vector2i(x, y), "."); var i := golds.find(Vector2i(x, y)); cue("gold", Vector2(x + 0.5, y + 0.5), i); if i >= 0: got[i] = true
				107: put(Vector2i(x, y), "."); a.keys += 1; cue("key", Vector2(x + 0.5, y + 0.5))
				115: if a.v.y <= 0.0 and r.position.y < y + 0.6 and r.position.y > y - 0.1 and absf(a.p.x - x - 0.5) < 0.7: a.p.y = y + 0.6; a.v.y = 24.5; a.rising = true; a.ground = false; a.hovers = 1; a.ride = null; bumped[Vector2i(x, y)] = 0.0; cue("spring", Vector2(x + 0.5, y)); if a.state == "pound": a.be("free")
				99: if spot.x < x: spot = Vector2(x + 0.5, y); cue("half", spot)
				71: if state == "on" and not rule: finish(a)
	if a.wall != 0 or a.ground:
		var hand: Variant = pals.filter(func (q: Variant) -> bool: return q.keys > 0)
		if not hand.is_empty(): for side: int in [-1, 1]: var c := Vector2i(floori(a.p.x + side * 0.42), floori(a.p.y + 0.4)); if at(c.x, c.y) == 68: hand[0].keys -= 1; open(c); break
	for f: Variant in foes:
		if not f.awake or f.dead > 0.0 or f.gone or not a.meets(f): continue
		match f.kind:
			"yarn": if versus and f.owner != a and a.safe <= 0.0: f.gone = true; a.v = Vector2(f.dir * 9.0, 7.0); a.stun = 0.4; hit_pal(f.owner, a)
			"patch": if f.clock > 0.35: f.gone = true; a.power = mini(2, a.power + 1); a.squash = 0.6; cue("patch", a.mid(), a.power)
			"button": if f.clock > 0.35: f.gone = true; gain(a, 1, f.mid())
			"bomb": pass
			_:
				var above: bool = a.v.y < -1.0 and a.p.y > f.p.y + f.tall * 0.42
				if above and f.kind == "iron" and f.safe <= 0.0 and f.phase in ["stuck", "rise", "wait"]: a.bounce(true); f.struck()
				elif f.kind == "iron" and (f.safe > 0.0 or f.phase == "stuck" and a.p.y > f.p.y + 0.9): pass
				elif above and not f.kind in Foe.TOUGH and f.kind != "iron": a.bounce(a.state != "pound" and (wish(a.seat).jump if a.brain == null else true))
				else: a.hurt(f.mid()); continue
				if f.kind == "iron": continue
				a.row += 1; f.dies("flat"); gain(a, mini(a.row, 5), f.mid())
func open(c: Vector2i) -> void:
	cue("open", Vector2(c) + Vector2(0.5, 0.5)); var todo: Array = [c]
	while not todo.is_empty(): var q: Vector2i = todo.pop_back(); if at(q.x, q.y) == 68: put(q, "."); for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: todo.append(q + d)
# Friends stand on each other's heads and push past each other softly.
func among() -> void:
	for i in pals.size():
		var a: Variant = pals[i]; if not a.state in ["free", "pound"]: continue
		for j in pals.size():
			var b: Variant = pals[j]; if i == j or not b.state in ["free", "pound"] or a.carry == b or b.carry == a or not a.meets(b): continue
			if a.v.y < b.v.y - 1.0 and a.p.y > b.p.y + b.tall * 0.45:
				var hard: bool = a.state == "pound"; a.p.y = maxf(a.p.y, b.p.y + b.tall); a.bounce(wish(a.seat).jump if a.brain == null else hard); b.squash = 1.0; b.v.y = minf(b.v.y, -2.0); cue("head", b.mid() + Vector2(0, 0.5))
				if versus and b.safe <= 0.0: b.stun = 0.55 if hard else 0.32; hit_pal(a, b)
			elif i < j and absf(a.p.y - b.p.y) < 0.5: var d: float = signf(a.p.x - b.p.x) if a.p.x != b.p.x else 1.0; var by := minf(0.05, (a.half + b.half - absf(a.p.x - b.p.x)) * 0.3); a.p.x += push(a, d * by); b.p.x += push(b, -d * by)
func finish(a: Variant) -> void:
	if state != "on": return
	state = "won"; since = 0.0; cue("finish", goal); for q: Variant in pals: if q.alive() or q.state == "bubble": q.let_go(); if q.state == "bubble": q.p = (a.p if a else nearest(eye, q).p) + Vector2(0, 0.5)
	for q: Variant in pals: if q.state != "gone": q.be("won")
func story(dt: float) -> void:
	if rule or state != "on": return
	lost_for = lost_for + dt if living().is_empty() else 0.0
	if lost_for > 1.3: again()
	for a: Variant in pals: if a.alive() and absf(a.p.x - eye.x) > span * 0.5 + 2.2 and pals.size() > 1: a.let_go(); a.be("bubble"); a.v = Vector2.ZERO; cue("free", a.mid())
# Nobody left: back to the last flag, all of us.
func again() -> void:
	lost_for = 0.0; cue("again", spot); var i := 0
	for a: Variant in pals: a.put(spot + Vector2((i - (pals.size() - 1) * 0.5) * 0.7 if pals.size() > 1 else 0.0, 0.0)); i += 1; if blocked(a.box().grow(-0.05)): a.p = spot
	var there := {}
	for f: Variant in foes: there[f.home] = true
	for y in h:
		for x in w:
			var c: String = data.rows[h - 1 - y][x]
			if KINDS.has(c) and not there.has(Vector2(x + 0.5, y)): add_foe(KINDS[c], Vector2(x + 0.5, y))
			elif c == "B" and at(x, y) == 46: put(Vector2i(x, y), "B")
	for f: Variant in foes: f.awake = false; f.p = f.home; f.v = Vector2.ZERO; f.gone = f.kind in ["yarn", "patch"]; f.phase = "wait"; f.hits = 0; f.clock = 0.0
	eye = spot + Vector2(2, 3); frame(9.0)

# ---- what the camera has to show
func tall_view() -> float: return span / aspect
func frame(dt: float) -> void:
	if hold: return
	var who := pals.filter(func (a: Variant) -> bool: return a.alive() or a.state == "won"); if who.is_empty(): return
	var lo: Vector2 = who[0].p; var hi := lo; var lead := 0.0
	for a: Variant in who: lo = lo.min(a.p); hi = hi.max(a.p); lead += a.v.x / who.size()
	var want := clampf(maxf(hi.x - lo.x + 10.0, (hi.y - lo.y + 8.5) * aspect), 19.0, 29.0); span = lerpf(span, want, 1.0 - exp(-2.2 * dt)); var tall := tall_view()
	var to := (lo + hi) * 0.5 + Vector2(clampf(lead * 0.42, -3.2, 3.2), tall * 0.13)
	to.x = clampf(to.x, span * 0.5, maxf(span * 0.5, w - span * 0.5)); to.y = clampf(to.y, tall * 0.5 + 1.3, maxf(tall * 0.5 + 1.3, h - tall * 0.5 + 1.5))
	eye.x = lerpf(eye.x, to.x, 1.0 - exp(-5.0 * dt)); eye.y = lerpf(eye.y, to.y, 1.0 - exp(-(5.5 if absf(to.y - eye.y) > 2.0 else 2.6) * dt))
# Everything here knows everything else; taken apart by hand so that the memory comes back.
func let_go() -> void:
	for a: Variant in pals:
		if a.brain: a.brain.shade.stage = null; a.brain.stage = null; a.brain.me = null
		a.brain = null; a.carry = null; a.by = null; a.stage = null
	for f: Variant in foes: f.stage = null; f.owner = null
	pals = []; foes = []; if rule: rule.stage = null
	rule = null
