extends RefCounted
# Two people, one chase: one wears the badge, the other one runs. Two rounds, then everybody has done both; who stayed out longer wins.
# race.me is always the police car and race.them the one that runs, whoever sits in them.
const Racer := preload("racer.gd"); const Shop := preload("shop.gd"); const Car := preload("car.gd")
const LONG := 120.0          # seconds the one who runs has to last
const LOSE := 450.0          # metres ahead, for that long, and they are gone
const GONE_FOR := 4.0
const STILL := 1.6           # standing with the police beside you
const AHEAD := 62.0          # the start: this far up the road, in plain sight
const UNIT := 210.0          # a police car that was wrecked is replaced by the next one, never further back than this
var race: Node3D; var road: RefCounted; var t := 0.0; var over := false; var away := false; var why := ""; var secs := 0.0; var calls := 2; var due := {}; var said := 0.0; var siren := true
var still := 0.0; var far := 0.0; var top := 0.0; var last := -9.0; var worst := 0.0; var smoke := 0.0; var touched := -9.0; var jam := [0.0, 0.0]; var referee := true          # false: the other computer says when it is over
# Every car can run: the light ones get more engine, the monsters a little less. How it feels stays its own.
static func getaway(id: String) -> Dictionary:
	var s: Dictionary = Shop.same(id, 1).duplicate(); var want: float = s.kg * 0.355; s.hp = lerpf(s.hp, want, 0.72); s.top = lerpf(s.top, 88.0, 0.72); s.grip = lerpf(s.grip, 1.40, 0.55); s.nitro = 1.0; return s
func build(r: Node3D, how: Dictionary) -> void:
	race = r; road = r.road; var c := Racer.new(); c.who = "me"; c.name = "Runner"; c.spec = how.spec2; c.info = Car.read(how.look2.car).info; c.wet = race.slick; c.solid_only = false; c.fuel = true; c.fine = 4
	race.them = c; race.racers.append(c); race.order.append(c); race.dress(c, how.look2, true); race.looks[race.me].bar = race.law_.lamp(race.looks[race.me].car)
	var s := place(how.get("spot", 0)); race.me.put(road, s, -3.4, 0.0); c.put(road, road.lap(s + AHEAD), 0.0, 0.0); race.me.total = 0.0; c.total = AHEAD
	for q: RefCounted in [race.me, c]: q.nitro = 0.8; race.aid(how.aids[0 if q == race.me else 1], q)
	race.go = -4.6; race.heat = 1.0
# A quiet straight, one of four round the lap.
func place(spot: int) -> float:
	var want: float = road.len * (0.06 + spot * 0.25)
	for i in 160:
		var s: float = road.lap(want + (i % 80 + 1) / 2 * (12.0 if i % 2 else -12.0)); if race.quiet(s, i < 80) and race.quiet(road.lap(s + AHEAD), false): return s
	return want
func gap() -> float: return road.gap(race.me.s, race.them.s)          # how far they are ahead of the police
func left() -> float: return maxf(0.0, LONG - t)
# Whoever is behind gets a breath of help, so that one mistake is not the end of it.
func pace(c: RefCounted) -> void:
	var g := gap(); c.help = 1.0
	if c == race.me: c.pace = 1.0 + clampf((g - 40.0) * 0.0004, 0.0, 0.09)
	else: c.pace = 1.03 if absf(g) < 26.0 else clampf(1.0 - (g - 160.0) * 0.0002, 0.94, 1.0)
func step(dt: float, wish: Dictionary, wish2: Dictionary) -> void:
	var a: RefCounted = race.me; var b: RefCounted = race.them; said = maxf(0.0, said - dt); make_way()
	if race.wire: race.wire.step(dt)
	if race.wire == null or race.wire.police: stuck(a, wish, 0, dt)
	if race.wire == null or not race.wire.police: stuck(b, wish2, 1, dt)
	if b.hurt > 0.45 and b.wrecked <= 0.0: smoke -= dt; if smoke <= 0.0: smoke = lerpf(0.16, 0.05, b.hurt); race.fx.puff(b.where() * Vector3(0, 0.8, 1.5), road.along(b.s, b.d) * b.v * 0.6 + Vector3.UP * 1.5, 1.1, 0.5, 2.4, Color(0.16, 0.16, 0.17), 0.30 + 0.35 * b.hurt)
	if over: return
	t += dt; top = maxf(top, b.v); if wish.get("call", false): block()
	if not due.is_empty():
		var q: float = road.gap(b.s, due.post.s)
		if q < maxf(150.0, b.v * 6.0) and q > 60.0: post_up(race.law_.posts.find(due.post)); due = {}
		elif q <= 60.0: due = {}
	if not referee: return
	var g := gap()
	if b.wrecked > 0.0:
		if b.crash.t > 0.9:
			var by: bool = b.crash.by == a or t - touched < 4.0
			if by: end(false, "Taken out"); return
			if b.crash.why in ["Roadblock", "Rammed"]: end(false, "Into the roadblock"); return
			if b.hurt >= 1.0: end(false, "Wrecked the car"); return
	elif b.hurt >= 1.0: end(false, "The car gave up"); return
	still = still + dt if b.wrecked <= 0.0 and b.ghost <= 0.0 and b.v < 1.4 and absf(g) < 13.0 and t > 4.0 else maxf(0.0, still - dt * 2.0); if still > STILL: end(false, "Stopped dead"); return
	far = far + dt if absf(g) > LOSE else maxf(0.0, far - dt * 2.0); if far > GONE_FOR: t = LONG; end(true, "Out of sight"); return
	if t >= LONG: end(true, "Lasted two minutes")
func end(got_away: bool, how: String) -> void:
	if over: return
	over = true; away = got_away; why = how; secs = minf(t, LONG); siren = got_away; var b: RefCounted = race.them
	if not away: b.spent = true; b.fuel = false
	if race.wire and referee: race.wire.tell("o", {away = away, why = why, secs = secs, hurt = b.hurt})
	race.told.emit("p_over", [away, why, secs, b.hurt])
# Gas and no way forward: back on the road, like in every other mode.
func stuck(c: RefCounted, w: Dictionary, i: int, dt: float) -> void:
	if c.v < 2.0 and c.wrecked <= 0.0 and not c.frozen and not over and w.get("gas", 0.0) > 0.4 and not c.get_meta("far", false): jam[i] += dt
	else: jam[i] = 0.0
	if jam[i] > 2.2: jam[i] = 0.0; c.back()
# The bodywork of the one who runs. Leaning on it is one blow, not sixty a second.
func hit(by: RefCounted, on: RefCounted, hard: float) -> void:
	if over: return
	touched = t; if t - last < 0.35 and hard < worst + 1.5: return
	last = t; worst = hard; if by == race.me: wound((0.03 + hard * 0.024) * sqrt(race.me.spec.kg / 1600.0))
func wound(much: float) -> void: race.them.hurt = minf(1.0, race.them.hurt + much)
func wall(c: RefCounted, hard: float) -> void: if not over and c == race.them and hard > 2.0 and t - touched < 4.0: wound(hard * 0.010)
# The police car that was wrecked: the next unit takes over, not much further back than the last one.
func again(c: RefCounted) -> void:
	c.nitro = maxf(c.nitro, 0.6); if c != race.me: return
	var g := gap(); if g > UNIT and g < LOSE + 200.0: c.s = road.lap(race.them.s - UNIT); c.d = 0.0; c.was_s = c.s; c.total += g - UNIT; c.u = minf(race.them.v * 0.8, road.num(road.plan, c.s)); c.v = c.u; race.told.emit("p_unit", 0)
# A roadblock at the next police post they come to.
func block() -> void:
	if said > 0.0: return
	said = 0.6; if calls <= 0 or not due.is_empty(): race.told.emit("p_no", "NO MORE UNITS" if calls <= 0 else "THEY ARE ON IT"); return
	var best: Dictionary = {}; var near := 1700.0
	for o: Dictionary in race.law_.posts: var g: float = road.gap(race.them.s, o.s); if g > 200.0 and g < near and o.units.all(func(u: Dictionary) -> bool: return u.state == "parked") and absf(road.num(road.k, o.s + 16.0)) < 0.008: near = g; best = o
	if best.is_empty(): race.told.emit("p_no", "NO POST AHEAD"); return
	calls -= 1; due = {post = best}; race.told.emit("p_call", int(near))
func post_up(i: int) -> void:
	var z := randi() % 1000000; if race.wire: race.wire.tell("b", {i = i, z = z})
	stand_there(i, z)
func stand_there(i: int, z: int) -> void:          # the same two cars across the same road on both computers
	if race.wire: seed(z)
	var o: Dictionary = race.law_.posts[i]; for u: Dictionary in o.units: if u.state != "parked": return
	race.heat = 3.0; race.law_.block(o); race.heat = 1.0; race.told.emit("p_block", int(road.gap(race.them.s, o.s)))
func make_way() -> void:          # who hears them coming goes to the side
	if race.wire and not race.wire.keeper: return
	for o: Dictionary in race.others.all:
		if o.gone > 0.0 or o.dir < 0.0 or o.has("stalled"): continue
		var near := false
		for c: RefCounted in [race.me, race.them]: var g: float = road.gap(c.s, o.s); if g > -12.0 and g < 140.0: near = true; if g > 6.0 and g < 95.0 and c.v > o.v + 4.0 and not o.has("aside"): o.aside = true; var to: float = (road.half - 1.5) * (1.0 if o.d >= 0.0 else -1.0); if race.others.clear(o, to, 12.0): o.to = to
		if o.has("aside") and not near: o.erase("aside"); o.to = o.home
func let_go() -> void: race = null; due = {}
# ---- the match: who has run how long. [{secs, away, hurt, why}] by seat; -1: nobody
static func winner(runs: Array) -> int:
	var a: Dictionary = runs[0]; var b: Dictionary = runs[1]
	if absf(a.secs - b.secs) > 0.05: return 0 if a.secs > b.secs else 1
	return -1 if absf(a.hurt - b.hurt) < 0.01 else 0 if a.hurt < b.hurt else 1
