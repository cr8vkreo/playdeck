extends Node
# One race: eight karts, what they pick up, what they throw, who is where. No pictures here either.
const Racer := preload("racer.gd")
const Mind := preload("mind.gd")
const Items := preload("items.gd")
const Road := preload("road.gd")
const NAMES := ["Knox", "Slick", "Diesel", "Drip", "Rook", "Nova", "Della", "Fuse"]
# Drivers: speed, pick-up, steering, weight. Karts add to them.
const FEEL := [[1.008, 0.98, 1.0, 1.1], [1.015, 0.90, 0.96, 1.15], [1.02, 0.86, 0.92, 1.3], [0.99, 1.10, 1.05, 0.85], [1.00, 1.02, 1.02, 0.95], [0.99, 1.08, 1.08, 0.85], [1.012, 0.92, 0.95, 1.25], [0.985, 1.16, 1.09, 0.75]]
const KARTS := [["Kicks", "Grips anywhere", [0.0, 0.02, 0.05, 0.0]], ["Deck", "Light and quick off the line", [-0.006, 0.12, 0.02, -0.1]], ["Boombox", "Heavy, and fast once it rolls", [0.014, -0.10, -0.04, 0.2]], ["Hot Rod", "Straight as a line, very fast", [0.018, -0.04, -0.07, 0.0]]]
const PACE := [20.5, 24.0, 27.5]
const SHARP := [[0.35, 0.90], [0.62, 0.955], [0.95, 0.995]]     # how the computer drives: how awake, how fast
const POINTS := [15, 12, 10, 8, 6, 4, 2, 1]
signal said(who, what, more)
var road: RefCounted
var racers: Array = []
var minds := {}
var boxes: Array = []
var coins: Array = []
var pads: Array = []
var things: Array = []          # marbles, yarn, planes, needles
var clock := 0.0                # also runs before the start
var time := -3.6                # 0 is the start
var laps := 3
var level := 1
var ended := false
var with_items := true
var luck := RandomNumberGenerator.new()
var last_beep := 4

# who: [{who, kart, seat}] in the order of the grid
func set_up(track: String, who: Array, how: Dictionary) -> void:
	road = Road.new().read(track)
	laps = how.get("laps", int(road.info.laps))
	level = how.get("level", 1)
	with_items = how.get("items", true)
	luck.seed = how.get("seed", randi())
	for i in who.size():
		var c := Racer.new()
		var w: Dictionary = who[i]
		var a: Array = FEEL[w.who]
		var b: Array = KARTS[w.kart][2]
		c.road = road
		c.who = w.who
		c.kart = w.kart
		c.seat = w.get("seat", -1)
		c.helped = c.seat >= 0 and how.get("help", false)
		c.name = NAMES[w.who]
		c.fast = PACE[how.get("pace", 1)] * (a[0] + b[0])
		c.keen = a[1] + b[1]
		c.agile = a[2] + b[2]
		c.weight = a[3] + b[3]
		c.put(-(5.0 + i * 3.1), -2.6 if i % 2 == 0 else 2.6)
		c.gone = -(5.0 + i * 3.1)
		c.place = i + 1
		c.said.connect(func (what: String, more: Variant) -> void: hear(c, what, more))
		racers.append(c)
		if c.seat < 0: brain(c)
	if with_items:
		for s: float in road.laid.boxes:
			for q in 5: boxes.append({s = s, d = (q - 2) * road.num(road.half, s) * 0.36, gone = 0.0, id = boxes.size()})
	for q: Array in road.laid.coins: for j in 5: coins.append({s = road.lap(q[0] + j * 3.4), d = float(q[1]), gone = 0.0, id = coins.size()})
	for q: Array in road.laid.pads: pads.append({s = float(q[0]), d = float(q[1])})
func brain(c: RefCounted) -> void: minds[c] = Mind.new(c, self, SHARP[level][0], luck.randi())
func hear(c: RefCounted, what: String, more: Variant) -> void: said.emit(c, what, more)
func leader() -> RefCounted:
	for c: RefCounted in racers: if c.place == 1: return c
	return racers[0]

# wish: seat -> what that person does
func step(dt: float, wish: Dictionary) -> void:
	clock += dt
	var before := time
	time += dt
	if time < 0.0:
		var beep := int(ceil(-time))
		if beep < last_beep and beep <= 3 and beep > 0:
			last_beep = beep
			said.emit(null, "beep", beep)
		for c: RefCounted in racers:
			if c.seat < 0: continue
			var gas: bool = wish.get(c.seat, {gas = 0.0}).gas > 0.0
			if gas and c.early < 0.0: c.early = -time
			if not gas: c.early = -1.0
		return
	if before < 0.0:
		said.emit(null, "go", 0)
		for c: RefCounted in racers:
			var e: float = c.early if c.seat >= 0 else (1.2 if luck.randf() < 0.25 + 0.5 * SHARP[level][0] else -1.0)
			if e > 2.05:
				c.burnt = 1.0
				hear(c, "burnt", 0)
			elif e >= 0.75 and e <= 1.65: c.push(1.0, "started")
			elif e > 0.0: c.push(0.35, "started")
	for b: Dictionary in boxes + coins: b.gone = maxf(0.0, b.gone - dt)
	for c: RefCounted in racers:
		var w: Dictionary = minds[c].think(dt) if minds.has(c) else wish.get(c.seat, {steer = 0.0, gas = 0.0, brake = 0.0, hop = false, hopped = false, use = false, behind = false})
		if c.seat < 0 and c.done <= 0.0: band(c)
		c.step(dt, w)
		if c.done <= 0.0 or c.seat < 0: takes(c, dt, w)
		rounds(c)
	bumps(dt)
	fly(dt)
	order()
	for c: RefCounted in racers: slip(c, dt)
# The computers wait a little for people, and hurry a little after them.
func band(c: RefCounted) -> void:
	var best := -1e9
	for r: RefCounted in racers: if r.seat >= 0: best = maxf(best, r.gone)
	var a: Array = FEEL[c.who]
	var b: Array = KARTS[c.kart][2]
	var base: float = c.get_meta("base", 0.0)
	if base == 0.0:
		base = c.fast * SHARP[level][1] * (1.0 - 0.006 * (c.place - 1))
		c.set_meta("base", base)
	c.fast = base * (1.0 + (clampf((best - c.gone) / 130.0, -[0.16, 0.10, 0.05][level], 0.05) if best > -1e8 else 0.0))
func rounds(c: RefCounted) -> void:
	var now := int(floorf(c.gone / road.len))
	if now > c.lap:
		c.lap = now
		if c.done > 0.0: return
		c.laps.append(time - c.lap_from)
		c.lap_from = time
		if now >= laps:
			c.done = time
			hear(c, "finish", c.place)
			if c.seat >= 0 and not minds.has(c): brain(c)
			c.item = ""
		else: hear(c, "lap", now + 1)
func order() -> void:
	var all := racers.duplicate()
	all.sort_custom(func (a: RefCounted, b: RefCounted) -> bool:
		if a.done > 0.0 or b.done > 0.0: return b.done <= 0.0 or (a.done > 0.0 and a.done < b.done)
		return a.gone > b.gone)
	for i in all.size(): all[i].place = i + 1
	if not ended and time > 0.0 and racers.all(func (c: RefCounted) -> bool: return c.done > 0.0 or c.seat < 0) and (racers.any(func (c: RefCounted) -> bool: return c.seat >= 0) or racers.all(func (c: RefCounted) -> bool: return c.done > 0.0)): ended = true
func standing() -> Array:
	var all := racers.duplicate()
	all.sort_custom(func (a: RefCounted, b: RefCounted) -> bool: return a.place < b.place)
	return all

func takes(c: RefCounted, dt: float, w: Dictionary) -> void:
	var low: bool = c.p.y - road.ground(c.s, c.d) < 1.8
	if c.rescue > 0.0: return
	for b: Dictionary in boxes:
		if b.gone > 0.0 or absf(road.gap(c.s, b.s)) > 1.5 or absf(c.d - b.d) > 1.5 or not low: continue
		b.gone = 2.6
		hear(c, "box", b)
		if c.item == "" and c.roll <= 0.0 and c.done <= 0.0:
			c.roll = 2.2
			c.next_item = Items.pick(c.place, racers.size(), luck, leader().gone - c.gone)
	for b: Dictionary in coins:
		if b.gone > 0.0 or absf(road.gap(c.s, b.s)) > 1.2 or absf(c.d - b.d) > 1.25 or not low: continue
		b.gone = 7.0
		if c.coins < 10: c.coins += 1
		hear(c, "coin", b)
	if not c.air: for b: Dictionary in pads: if absf(road.gap(c.s, b.s)) < 2.4 and absf(c.d - b.d) < 1.9 and c.boost < 0.8: c.push(1.0, "pad")
	for m: Array in road.laid.movers:
		if absf(road.gap(c.s, m[1])) > m[4] + 0.9 or not low: continue
		var q: Vector2 = road.mover(m, clock)
		if Vector2(road.gap(c.s, q.x), q.y - c.d).length() < m[4] + 0.7 and c.hurt(m[0]): c.lat = signf(c.d - q.y) * 6.0
	if c.roll > 0.0:
		c.roll -= dt
		if w.use and c.roll < 1.4: c.roll = 0.0
		if c.roll <= 0.0:
			c.item = c.next_item
			c.left = 3 if c.item == "fizz3" else 1
			hear(c, "got", c.item)
	elif w.use and c.item != "" and c.spin <= 0.0: use(c, w)
func use(c: RefCounted, w: Dictionary) -> void:
	var it: String = c.item
	c.left -= 1
	if c.left <= 0: c.item = ""
	hear(c, "used", it)
	match it:
		"fizz", "fizz3": c.push(1.35, "fizz")
		"buttons": c.coins = mini(10, c.coins + 2)
		"wrap": c.wrap = 12.0
		"gold":
			c.gold = 7.0
			c.small = 0.0
			c.spin = 0.0
		"wash":
			for r: RefCounted in racers:
				if r.gone > c.gone and r.done <= 0.0 and r != c and r.gold <= 0.0:
					if r.hurt("wash", 0.8): r.small = 4.0 + 2.5 * (racers.size() - r.place) / racers.size()
		"yarn":
			var rel := wrapf(c.yaw - road.heading(c.s), -PI, PI)
			var b: bool = w.behind
			throw(c, {kind = "yarn", s = road.lap(c.s + (-2.6 if b else 2.6)), d = c.d, v = (-24.0 if b else c.fast * 1.55) * cos(rel), side = (0.0 if b else c.fast * 1.55) * sin(rel), h = 0.6, life = 9.0})
		"marbles": throw(c, {kind = "marbles", s = road.lap(c.s - 2.6), d = c.d, v = 0.0, side = 0.0, h = 0.0, life = 60.0})
		"plane": throw(c, {kind = "plane", s = road.lap(c.s + 2.6), d = c.d, v = c.fast * 1.6, side = 0.0, h = 1.1, life = 14.0, aim = next_up(c)})
		"needle": throw(c, {kind = "needle", s = c.s, d = c.d, v = 62.0, side = 0.0, h = 3.0, life = 30.0, aim = leader()})
func throw(c: RefCounted, o: Dictionary) -> void:
	o.by = c
	o.age = 0.0
	o.id = luck.randi()
	things.append(o)
	if things.size() > 40: things.pop_front()
func next_up(c: RefCounted) -> RefCounted:
	for r: RefCounted in racers: if r.place == c.place - 1 and r.done <= 0.0: return r
	return null
func fly(dt: float) -> void:
	for o: Dictionary in things:
		o.age += dt
		if o.age > o.life:
			o.dead = true
			continue
		if o.kind == "plane" or o.kind == "needle":
			var a: RefCounted = o.aim
			if o.kind == "needle" and o.age < 1.0: a = leader()
			if a and (a.done > 0.0 and o.kind == "plane"): a = null
			o.aim = a
			if a:
				var q: float = road.gap(o.s, a.s)
				if q < -3.0 and o.kind == "plane": o.aim = null
				var fast := absf(o.v)
				if o.kind == "needle":
					fast = 62.0 if q > 30.0 or q < -5.0 else maxf(a.v + 9.0, 30.0)
					o.h = lerpf(o.h, 4.5 if q > 16.0 or q < -5.0 else 0.8, 1.0 - exp(-4.0 * dt))
				else: o.h = lerpf(o.h, 1.0, 1.0 - exp(-4.0 * dt))
				o.v = fast
				o.d = move_toward(o.d, a.d if q < 40.0 and q > -5.0 else 0.0, 11.0 * dt)
		o.s = road.lap(o.s + o.v * dt)
		if o.kind == "yarn":
			o.d += o.side * dt
			o.side += -o.v * road.num(road.k, o.s) * absf(o.v) * dt * 0.75      # it runs straight on while the road bends, tamed a little
			var e: float = road.side(o.s) - 0.6
			if absf(o.d) > e:
				if road.open(o.s) and absf(o.d) > e + 0.9: o.dead = true
				elif not road.open(o.s):
					o.d = signf(o.d) * e
					o.side = -o.side * 0.8
					said.emit(null, "bounce", o)
			if road.ground(o.s, o.d) < -900.0: o.dead = true
		for c: RefCounted in racers:
			if c == o.by and o.age < 0.7 or o.get("dead", false) or c.rescue > 0.0: continue
			if o.kind == "needle" and c != o.aim: continue
			var q: float = road.gap(o.s, c.s)
			if absf(q) > (2.2 if o.kind == "needle" else 1.5) or absf(o.d - c.d) > 1.45 or c.p.y - road.ground(c.s, c.d) > (1.3 if o.kind != "needle" else 9.0): continue
			o.dead = true
			if o.kind == "needle":
				said.emit(null, "burst", o)
				for r: RefCounted in racers:
					if absf(road.gap(o.s, r.s)) < 5.5 and absf(r.d - o.d) < 5.0 and r.hurt("needle", 1.5): hear(o.by, "struck", {who = r, how = "needle"})
			else:
				if c.hurt(o.kind, 1.15): hear(o.by, "struck", {who = c, how = o.kind})
				said.emit(null, "broke", o)
	# Yarn takes marbles and planes with it.
	for a: Dictionary in things:
		if a.kind != "yarn" or a.get("dead", false): continue
		for b: Dictionary in things:
			if b != a and b.kind in ["marbles", "yarn"] and not b.get("dead", false) and absf(road.gap(a.s, b.s)) < 1.3 and absf(a.d - b.d) < 1.2 and (a.age > 0.3 and b.age > 0.3):
				a.dead = true
				b.dead = true
				said.emit(null, "broke", a)
				said.emit(null, "broke", b)
	things = things.filter(func (o: Dictionary) -> bool: return not o.get("dead", false))
# How long and how wide each kart is, from its middle: [nose, tail, half the width], wheels and all.
const SHAPES := [[1.11, 1.30, 0.76], [1.21, 1.25, 0.74], [0.92, 1.20, 0.80], [1.15, 1.33, 0.79]]
# Where a kart is on the ground, as a box that turns with what you see of it: middle, which way it looks, half as long, half as wide.
func box(c: RefCounted) -> Array:
	var f: Array = SHAPES[c.kart]
	var k: float = c.size
	var way: float = c.yaw + c.lean
	if c.spin > 0.0: way += (1.0 - c.spin / c.spin_all) * TAU * 2.0
	if c.trick: way += clampf(c.air_t * 2.4, 0.0, 1.0) * TAU
	var on := Vector2(cos(way), sin(way))
	var room := 0.17 if c.air else 0.07 if c.spin > 0.0 else 0.0                      # in the air they tip and roll, and need more of it
	return [Vector2(c.p.x, c.p.z) + on * (f[0] - f[1]) * 0.5 * k, way, (f[0] + f[1]) * 0.5 * k + room, f[2] * k + room]
# Two boxes: the shortest way out of each other, seen from the first, and how deep. Empty when there is air between them.
static func meet(a: Array, b: Array) -> Array:
	var ax := Vector2(cos(a[1]), sin(a[1]))
	var bx := Vector2(cos(b[1]), sin(b[1]))
	var c: Vector2 = b[0] - a[0]
	var best := 1e9
	var way := Vector2.ZERO
	for n: Vector2 in [ax, Vector2(-ax.y, ax.x), bx, Vector2(-bx.y, bx.x)]:
		var far: float = absf(ax.dot(n)) * a[2] + absf(ax.cross(n)) * a[3] + absf(bx.dot(n)) * b[2] + absf(bx.cross(n)) * b[3]
		var q := c.dot(n)
		if far - absf(q) <= 0.0: return []
		if far - absf(q) < best:
			best = far - absf(q)
			way = n if q >= 0.0 else -n
	return [way, best]
func close(a: RefCounted, b: RefCounted) -> Array:
	if a.rescue > 0.0 or b.rescue > 0.0 or absf(a.p.y - b.p.y) > (1.75 if minf(a.vy, b.vy) < -6.0 else 1.3) or absf(a.p.x - b.p.x) > 3.2 or absf(a.p.z - b.p.z) > 3.2: return []
	return meet(box(a), box(b))
# Moved by somebody else: still on this side of the wall, and it knows where it is.
func moved(c: RefCounted, by: Vector2) -> void:
	c.p += Vector3(by.x, 0, by.y)
	var q: Vector2 = road.find(c.p, c.s)
	var edge: float = road.side(q.x) - 0.75
	if absf(q.y) > edge and not road.open(q.x):
		c.p -= road.vec(road.R, q.x) * signf(q.y) * (absf(q.y) - edge)
		q.y = signf(q.y) * edge
	c.gone += road.gap(c.s, q.x)
	c.s = q.x
	c.d = q.y
	if not c.air:
		var low: float = road.ground(c.s, c.d)
		if low > -900.0 and absf(low - c.p.y) < 0.6: c.p.y = low
func bumps(_dt: float) -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a: RefCounted = racers[i]
			var b: RefCounted = racers[j]
			var o := close(a, b)
			if o.is_empty(): continue
			if a.gold > 0.0 and b.gold <= 0.0 or b.small > 0.0 and a.small <= 0.0:
				if b.hurt("gold" if a.gold > 0.0 else "squash", 1.1): hear(a, "struck", {who = b, how = "gold"})
			elif b.gold > 0.0 and a.gold <= 0.0 or a.small > 0.0 and b.small <= 0.0:
				if a.hurt("gold" if b.gold > 0.0 else "squash", 1.1): hear(b, "struck", {who = a, how = "gold"})
			var u: Vector2 = o[0]
			var wa: float = b.weight / (a.weight + b.weight)
			moved(a, -u * o[1] * wa)
			moved(b, u * o[1] * (1.0 - wa))
			var ra: Vector3 = road.vec(road.R, a.s)
			var side := Vector2(ra.x, ra.z).dot(u)
			var va: Vector2 = Vector2(cos(a.yaw), sin(a.yaw)) * a.v
			var vb: Vector2 = Vector2(cos(b.yaw), sin(b.yaw)) * b.v
			var hard := maxf(0.0, (va - vb).dot(u))
			var kick := 2.6 + hard * 0.7
			a.lat -= side * kick * 2.0 * wa
			b.lat += side * kick * 2.0 * (1.0 - wa)
			a.lat = clampf(a.lat, -9.0, 9.0)
			# The nose is knocked aside too, and swings back.
			if hard > 1.5:
				a.sway = clampf(a.sway - side * hard * wa * 0.7, -4.0, 4.0)
				b.sway = clampf(b.sway + side * hard * (1.0 - wa) * 0.7, -4.0, 4.0)
				a.shaken = 0.3
				b.shaken = 0.3
			b.lat = clampf(b.lat, -9.0, 9.0)
			var along := Vector2(cos(a.yaw), sin(a.yaw)).dot(u)
			if hard > 0.5 and absf(along) > 0.6:
				a.v -= along * hard * wa * 0.8
				b.v += along * hard * (1.0 - wa) * 0.8
			if clock - float(a.get_meta("knock", -1.0)) > 0.3:
				a.set_meta("knock", clock)
				hear(a, "knock", {who = b, hard = hard, at = (a.p + b.p) * 0.5})
	# In a crowd one push makes the next one: goes on until everybody has room.
	for turn in 6:
		var again := false
		for i in racers.size():
			for j in range(i + 1, racers.size()):
				var o := close(racers[i], racers[j])
				if o.is_empty() or o[1] < 0.004: continue
				again = true
				var wa: float = racers[j].weight / (racers[i].weight + racers[j].weight)
				var was: Vector3 = racers[i].p
				moved(racers[i], -o[0] * (o[1] + 0.002) * wa)
				var got: float = Vector2(was.x - racers[i].p.x, was.z - racers[i].p.z).dot(o[0])
				moved(racers[j], o[0] * maxf(0.0, o[1] + 0.002 - got))          # what the wall did not let one do, the other does
		if not again: break
# In the wake of another kart.
func slip(c: RefCounted, dt: float) -> void:
	var in_ := false
	if c.v > 15.0 and c.boost <= 0.0 and not c.air and c.done <= 0.0:
		for r: RefCounted in racers:
			if r == c: continue
			var q: float = road.gap(c.s, r.s)
			if q > 2.0 and q < 11.0 and absf(r.d - c.d) < 1.3 and r.v > 13.0: in_ = true
	c.draft = c.draft + dt if in_ else maxf(0.0, c.draft - dt * 2.0)
	if c.draft > 1.5:
		c.draft = 0.0
		c.push(1.1, "slipped")
# Karts, their drivers and what they threw all know each other: untie them, or they stay in memory.
func _exit_tree() -> void:
	for c: RefCounted in racers: for q: Dictionary in c.said.get_connections(): c.said.disconnect(q.callable)
	minds.clear()
	things.clear()
