extends RefCounted
# The other side of the law: somebody ahead of you is running, alone at first, later as a crew of up to four, and you go after them.
# Take them out: hit them until the car dies, wreck them, spin them to a dead stop, or call a roadblock at the next patrol post. Nobody is arrested for driving beside you.
const Racer := preload("racer.gd"); const Car := preload("car.gd"); const Mind := preload("mind.gd"); const Shop := preload("shop.gd")
const NAMES := ["Silas", "Brandt", "Noor", "Tully", "Mirek", "Joss", "Fenn", "Arlo", "Petra", "Quill", "Ansel", "Rhea", "Dov", "Lune"]
const TONES := ["Red", "Orange", "Yellow", "Green", "Teal", "Blue", "Navy", "Violet", "Magenta", "White", "Silver", "Black"]
const BEATS := {interceptor = {car = "mako", name = "INTERCEPTOR", hint = "Quick, light on its feet. For drivers who catch them", kg = 1620.0, hp = 590.0, top = 90.0, grip = 1.42, press = 0.00013, front = 0.25, loose = 0.0, nitro = 1.0, hard = 1.35, tank = 1.3, stop = 1.08},
	heavy = {car = "bruiser", name = "HEAVY UNIT", hint = "Two tonnes. Slower to get going, hits like a door", kg = 2080.0, hp = 700.0, top = 86.0, grip = 1.34, press = 0.00010, front = 0.30, loose = 0.0, nitro = 1.0, hard = 1.9, tank = 1.2, stop = 1.0}}
const LOSE := 520.0; const LEFT := 3          # that far ahead they are gone; that many crews may get away
var race: Node3D; var road: RefCounted; var state := "wait"; var t := 1.6; var sus: RefCounted; var pool: Array = []; var n := 0; var left := 0.0; var got: Array = []; var gone := 0; var calls := 1; var due := {}; var said := 0.0; var siren := false; var over := false; var gang: Array = []; var crew := 1; var down := 0; var fled := 0; var of := {}          # who is still running, how many they were, how many you took out, how many got away; and what each one is up to
static func suit(which: String, look: Dictionary, own: Dictionary) -> Array:          # [how it looks, how it drives]
	if BEATS.has(which): return [{car = BEATS[which].car, paint = 11, livery = 6, mark = 9}, BEATS[which].duplicate()]
	var s := own.duplicate(); s.hard = s.get("hard", 1.0) * 1.15; return [{car = look.car, paint = 11, livery = 6, mark = 9}, s]
func build(r: Node3D) -> void:
	race = r; road = r.road; var ids := Shop.ALL.duplicate(); ids.shuffle(); race.looks[race.me].bar = race.law_.lamp(race.looks[race.me].car)
	for i in 6: var c := Racer.new(); c.who = "rival"; c.info = Car.read(ids[i % ids.size()]).info; c.wet = race.slick; c.set_meta("car", ids[i % ids.size()]); c.spec = Racer.SPECS[ids[i % ids.size()]]; c.put(road, 0.0, 0.0, 0.0); race.dress(c, {car = ids[i % ids.size()], paint = (i * 3) % 11, livery = 0, mark = 9}, false); race.brain(c, 0.9); race.rest(c); c.set_meta("free", true); pool.append(c)
	var o: Dictionary = race.law_.posts[randi() % race.law_.posts.size()]; race.me.put(road, road.lap(o.s + 19.0), o.side * (road.half - 1.5), 0.0); var fs: Array = road.info.get("fuel", []); if not fs.is_empty(): var f: Dictionary = fs.pick_random(); race.me.put(road, road.lap(f.s - 185.0), f.side * (road.half - 1.5), 0.0)
	race.me.total = 0.0; race.go = 0.2; race.heat = 1.0; race.me.nitro = 1.0; partner()
func good(c: RefCounted = null) -> float: c = sus if c == null else c; return clampf(1.0 - c.hurt, 0.0, 1.0) if c else 0.0
func gap(c: RefCounted = null) -> float: c = sus if c == null else c; return road.gap(race.me.s, c.s) if c else 0.0
func riding(c: RefCounted) -> bool: return of.has(c) and not of[c].ride.is_empty()
# The one you are on: the nearest that still runs. It only changes for one that is clearly nearer.
func aim_() -> void:
	var best := sus if sus in gang else null; var least := absf(gap(best)) - 25.0 if best else INF
	for c: RefCounted in gang: var g := gap(c); g = absf(g) if g > -15.0 else 200.0 - g; if g < least: least = g; best = c
	if best: sus = best
# Somebody has robbed the gas station up the road: you see the lights of the car at the pumps, then it comes out sideways and you go after it.
const NEAR := 235.0; var pump := {}; var away_ := false
func station(least: float, most: float) -> Dictionary:
	var me: RefCounted = race.me; var best := {}; var far := most
	for f: Dictionary in road.info.get("fuel", []): var g: float = road.gap(me.s, f.s); if g > least and g < far and not race.hazards.any(func(h: Dictionary) -> bool: return absf(road.gap(f.s + 20.0, h.s)) < 60.0): far = g; best = f
	return best
func lurk(c: RefCounted, f: Dictionary, i: int) -> void:          # stands beside the pumps with the engine running
	pump = f; race.racers.erase(c); race.order.erase(c); of[c].ride = {car = race.looks[c].car, s = road.lap(f.s + 3.0 - i * 8.5), d = f.side * (road.half + 8.0), yaw = 0.0, v = 0.0, t = 0.0, gone = 0.0, wait = i * 1.15}; var o: Dictionary = of[c].ride; o.at = [o.s, o.d, 0.0]; sit(c, 0.0)
func sit(c: RefCounted, steer: float) -> void: var o: Dictionary = of[c].ride; race.law_.put(o, o.at[0], o.at[1], o.at[2], steer); c.s = o.at[0]; c.was_s = c.s; c.d = clampf(o.at[1], -road.half, road.half); c.u = o.v; c.w = 0.0; c.r = 0.0; c.tell_(); race.looks[c].shadow.visible = false
func burst_out(c: RefCounted, dt: float) -> void:
	var o: Dictionary = of[c].ride; o.wait -= dt; if o.wait > 0.0: sit(c, 0.0); return
	var d1: float = pump.side * road.half * [0.32, -0.30, 0.55, 0.0][gang.find(c) % 4]; var long := 52.0; o.t += dt; o.v = minf(o.v + dt * 12.0, 34.0); if race.law_.in_the_way(o): o.v = maxf(0.0, o.v - dt * 34.0)
	o.gone = minf(long, o.gone + o.v * dt); var q: float = o.gone / long; var e := q * q * (3.0 - 2.0 * q); var d: float = lerpf(o.d, d1, e); var way := atan((d1 - o.d) * 6.0 * q * (1.0 - q) / long); var kick: float = signf(d1 - o.d) * sin(q * PI * 1.6) * 0.20 * (1.0 - q); o.at = [road.lap(o.s + o.gone), d, way + kick]; sit(c, -kick * 1.6)
	if o.v > 1.0 and o.gone < 40.0 and randf() < dt * 40.0: race.fx.puff(road.at(o.at[0] - 1.6, d, 0.3) if absf(d) < road.half else o.car.global_position + Vector3.UP * 0.3, Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)), 0.9, 3.2, 0.9, Color(0.72, 0.72, 0.74), 0.4)
	if q >= 1.0:
		c.put(road, o.at[0], d, o.v); c.turned = o.at[2]; c.tell_(); c.total = race.me.total + gap(c); race.racers.append(c); race.order.append(c); race.looks[c].shadow.visible = true; of[c].ride = {}; if state == "coming": go_()
func go_() -> void: state = "chase"; t = 0.0; left = maxf(72.0, 104.0 - n * 3.0) + 26.0 * (crew - 1); siren = true; calls = maxi(1, calls)
func many() -> int: return clampi(1 + n / 2, 1, 4)          # one, two, two, three, three, four
# Always ahead of you: at the pumps of a gas station up the road, or out on the road, going along until they see your lamps.
func come() -> void:
	var ready := pool.filter(func(c: RefCounted) -> bool: return c.get_meta("free")); n += 1; crew = many()
	if ready.is_empty() or ready.size() < crew and t < 9.0: n -= 1; return
	crew = mini(crew, ready.size()); ready.shuffle(); gang.clear(); of.clear(); down = 0; fled = 0; pump = {}; away_ = false; var me: RefCounted = race.me; var f := station(120.0, 760.0); var at := spot() if f.is_empty() else 0.0
	for i in crew:
		var c: RefCounted = ready[i]; gang.append(c); of[c] = {ride = {}, fast = 0.0, still = 0.0, away = 0.0, how = "", burst = 3.0 + i * 1.7, close = 0.0, smoke = 0.0, over = -1.0, on = 0.0}; c.set_meta("free", false); c.wrecked = 0.0; c.shell = null; c.crash = {}; c.hurt = 0.0; c.spent = false; c.frozen = false; c.ghost = 0.0; c.burn = 0; c.nitro = 1.0; c.done = false; c.body = Vector3.ZERO; c.bodyv = Vector3.ZERO
		var s := empty(road.lap(at + (crew - 1 - i) * 21.0)); var go: float = race.me.total + road.gap(me.s, s); c.spec = Shop.same(c.get_meta("car"), clampi(n / 3, 0, 3)); c.spec.hp *= 1.06; c.put(road, s, clampf(road.num(road.best, s) + [0.0, 3.0, -3.0, 1.5][i], -road.half + 2.0, road.half - 2.0), minf(road.num(road.plan, s) * 0.6, 27.0)); c.total = go; c.name = NAMES[(n * 5 + i * 3 + randi() % 3) % NAMES.size()]; c.tough = 1.25 + 0.05 * minf(n, 8.0)
		var m: RefCounted = race.minds[c]; m.skill = minf(0.975, 0.89 + 0.012 * n) - 0.012 * i; m.rage = minf(0.8, 0.2 + 0.06 * n); m.asked = -1; m.lane = [0.0, 2.4, -2.4, 1.2][i]
		var l: Dictionary = race.looks[c]; var p := (randi() % 3 + i * 3) % 11; l.car.heal(); l.car.paint({paint = p, livery = [0, 0, 1, 2, 3][randi() % 5], mark = [9, 11, 0][randi() % 3]}); l.car.visible = true; l.shadow.visible = true; race.racers.append(c); race.order.append(c); c.set_meta("tone", TONES[p]); if not f.is_empty(): lurk(c, f, i)
	sus = gang[0]; state = "coming"; t = 0.0; aim_(); race.told.emit("h_call" if f.is_empty() else "h_rob", [n, "%s %s" % [sus.get_meta("tone"), sus.get_meta("car").capitalize()] if crew == 1 else "Crew of %s" % ["", "", "two", "three", "four"][crew], int(gap())])
# Where they join in: some way up the road, best where a bend hides it.
func spot() -> float:
	var me: RefCounted = race.me; var way: Vector3 = road.along(me.s, 0.0); var from: Vector3 = road.at(me.s, 0.0); var best := 300.0; var most := -1.0
	for i in 9: var g := 240.0 + i * 15.0; var to: Vector3 = road.at(road.lap(me.s + g), 0.0) - from; var hid := way.angle_to(to) + g * 0.0006; if hid > most: most = hid; best = g
	return road.lap(me.s + best)
func empty(s: float) -> float:          # not on top of the traffic, nor in roadworks
	for i in 8:
		if not race.others.all.any(func(o: Dictionary) -> bool: return o.gone <= 0.0 and absf(road.gap(o.s, s)) < 11.0) and not race.hazards.any(func(h: Dictionary) -> bool: return absf(road.gap(h.s, s)) < h.long * 0.5 + 14.0): return s
		s = road.lap(s + 9.0)
	return s
func pace(c: RefCounted) -> void:          # they look in the mirror: with you far behind they ease off, so that they can be caught
	var g := gap(c); c.help = 1.0; if state == "coming": c.pace = 0.60; return
	c.pace = clampf(1.02 - (g - 40.0) * 0.0009, 0.78, 1.03) + minf(0.02, n * 0.002)
func step(dt: float) -> void:
	var me: RefCounted = race.me; t += dt; said = maxf(0.0, said - dt); me.set_meta("tired", not siren or over)
	for c: RefCounted in pool: if not c in gang and not c.get_meta("free") and absf(road.gap(me.s, c.s)) > 190.0: put_away(c)
	if over: return
	backup(dt)
	if me.hurt >= 1.0 and not me.spent: me.spent = true; over = true; race.told.emit("spent", 0); return
	match state:
		"wait":
			if t > 3.0 and me.wrecked <= 0.0 and me.d < 500.0: come()
		"coming":
			if not pump.is_empty():
				if not away_ and (t > 2.6 and gap() < NEAR or t > 14.0 and gap() < 330.0 or t > 45.0 or gap() < -20.0): away_ = true; siren = true; race.told.emit("h_flee", 0)
				for c: RefCounted in gang:
					if riding(c) and away_: burst_out(c, dt)
					elif riding(c): sit(c, 0.0)
				return
			for c: RefCounted in gang.duplicate(): if c.wrecked > 0.0: gang.erase(c); c.spent = true; c.frozen = true; crew -= 1          # that one never got here
			if gang.is_empty(): n -= 1; sus = null; state = "wait"; t = 1.5; return
			aim_(); if gap() < 165.0 or t > 20.0: go_(); race.told.emit("h_go", [n, sus.v])
		"chase": chase(dt)
		"caught":
			if t > 3.4: state = "wait"; t = 0.0; siren = false; sus = null
		"gone":
			if t > 2.2: state = "wait"; t = 0.0; siren = false; if gone >= LEFT: over = true; me.frozen = true; race.told.emit("h_over", 0)
func chase(dt: float) -> void:
	var me: RefCounted = race.me; left -= dt; aim_(); make_way()
	for c: RefCounted in gang.duplicate():
		if riding(c): burst_out(c, dt)
		else: run_(c, dt, gap(c))
	if gang.is_empty(): return
	if not due.is_empty():
		var o: Dictionary = due.post; var q: float = road.gap(sus.s, o.s)
		if q < maxf(150.0, sus.v * 6.0) and q > 60.0: race.heat = 3.0 if n > 2 or randf() < 0.5 else 2.0; race.law_.block(o); race.heat = 1.0; due = {}
		elif q < 60.0: due = {}
	if left <= 0.0: for c: RefCounted in gang.duplicate(): lose(c, true)
func run_(c: RefCounted, dt: float, g: float) -> void:
	var me: RefCounted = race.me; var o: Dictionary = of[c]; o.fast = maxf(o.fast, c.v); o.on += dt
	if c.wrecked > 0.0:
		c.spent = true; if c.crash.t > 1.3: caught(c, "Taken out" if c.crash.by == me else "Into the roadblock" if c.crash.why in ["Roadblock", "Rammed"] else "Run off the road" if o.on - o.get("touched", -9.0) < 5.0 else "Wrecked by a patrol car" if c.crash.by and c.crash.by.who == "cop" else "Ran out of road")
		return
	if c.hurt > 0.45: o.smoke -= dt; if o.smoke <= 0.0: o.smoke = lerpf(0.16, 0.05, c.hurt); race.fx.puff(c.where() * Vector3(0, 0.8, 1.5), road.along(c.s, c.d) * c.v * 0.6 + Vector3.UP * 1.5, 1.1, 0.5, 2.4, Color(0.16, 0.16, 0.17), 0.30 + 0.35 * c.hurt)
	o.burst -= dt; if o.burst <= 0.0 and absf(g) < 30.0 and c.hurt < 0.8: o.burst = randf_range(5.5, 9.5) - minf(2.5, n * 0.2); race.minds[c].use = 1.4; c.nitro = maxf(c.nitro, 0.45)
	if c.hurt >= 1.0 and c.v < 2.0: caught(c, "The car gave up"); return
	o.still = o.still + dt if c.v < 1.2 and absf(g) < 14.0 and o.on > 2.5 else 0.0; if o.still > 1.2: caught(c, "Stopped dead"); return          # not crawling: standing
	o.away = o.away + dt if g > LOSE or g < -260.0 else maxf(0.0, o.away - dt * 2.0); if o.away > 4.0: lose(c, false)
func lose(c: RefCounted, late: bool) -> void:
	gang.erase(c); drop(c); fled += 1; if fled == 1: gone += 1          # one mark for the crew, however many of them get away
	if gang.is_empty(): state = "gone" if down == 0 or gone >= LEFT else "caught"; t = 0.0; siren = false; due = {}
	if fled == 1 or gang.is_empty(): race.told.emit("h_gone", [LEFT - gone, late])
func caught(c: RefCounted, why: String) -> void:
	var o: Dictionary = of[c]; o.how = why; o.over = 0.0; gang.erase(c); down += 1; c.spent = true; c.frozen = true; c.u = minf(c.u, 2.0); var me: RefCounted = race.me; var last := gang.is_empty(); var worth := 1000 + 250 * n + (int(maxf(0.0, left) * 15.0) if last else 0) + int(o.get("flair", 0.0)); got.append({name = c.name, car = c.get_meta("car"), tone = c.get_meta("tone"), fast = o.fast, why = why, by = "%s, hurt %.1f" % [c.crash.get("why", ""), c.hurt] if c.crash is Dictionary else ""}); race.score += worth; me.nitro = minf(1.0, me.nitro + 0.4); me.hurt = maxf(0.0, me.hurt - 0.35); race.looks[me].car.heal(0.35)
	if last: state = "caught"; t = 0.0; due = {}; calls = mini(2, calls + 1)
	else: left += 10.0; aim_()
	race.told.emit("h_got", [got.size(), why, worth, gang.size()])
# Away over the hills: they stay on the road until nobody can see them.
func drop(c: RefCounted) -> void: c.set_meta("fled", true)
func put_away(c: RefCounted) -> void: race.racers.erase(c); race.order.erase(c); race.rest(c); c.remove_meta("fled"); c.frozen = false; c.spent = false; c.wrecked = 0.0; c.shell = null; c.remove_meta("edge"); c.remove_meta("parked"); c.set_meta("free", true)
# Your blows and those of the others, the walls, the traffic: it all adds up.
func hit(by: RefCounted, on: RefCounted, hard: float) -> void:
	if on.who == "cop" and by != race.me and hard > 1.0 and on.wrecked <= 0.0:          # they fight back, and a patrol car does not last for ever either
		on.hurt = minf(1.0, on.hurt + hard * (0.030 + 0.004 * minf(n, 8.0))); if on.hurt >= 1.0 and hard > 2.2: on.shover = by; on.tell_(); on.wreck(Vector3(0, minf(1.2 + hard * 0.12, 2.6), 0), "Run off the road", by, Vector3(0, 0, randf_range(-1.8, 1.8)))
	if state != "chase": return
	var mine: bool = by == race.me or on == race.me
	for c: RefCounted in [by, on]:
		if not c in gang: continue
		if (by if c == on else on) in gang: continue          # among themselves they only scrape paint
		c.hurt = minf(1.0, c.hurt + (0.03 + hard * 0.026) * (1.0 if by != c else 0.5) * sqrt((race.me.spec.kg if mine else 1700.0) / 1600.0) / (1.0 + 0.07 * minf(n, 8.0)) * (1.0 + 0.12 * (crew - 1)))
		if mine: of[c].touched = of[c].on
		if mine and hard > 2.0: race.score += hard * 8.0
		if c.hurt >= 1.0 and of[c].how == "": of[c].how = "done"; race.told.emit("h_done", 0)
func wall(c: RefCounted, hard: float) -> void: if state == "chase" and c in gang and hard > 2.0: c.hurt = minf(1.0, c.hurt + hard * (0.012 if of[c].on - of[c].get("touched", -9.0) < 4.0 else 0.003))          # walls count when it was you who sent them there
# What the suspect does with the pedals once the car is finished.
func drive(c: RefCounted, dt: float) -> Dictionary:
	var m: RefCounted = race.minds[c]
	if c.spent:
		if of.has(c) and of[c].over >= 0.0 and of[c].over < 1.0: of[c].over += dt; return m.halt(c)
		return aside(c, dt)
	if c.hurt >= 1.0: var z: Dictionary = m.aim(c, dt, (road.half - 1.6) * (1.0 if c.d >= 0.0 else -1.0) if c.d < 500.0 else road.LANE, 12.0 + c.v * 0.5, maxf(0.0, c.v - 9.0), 3.0); z.gas = 0.0; z.boost = 0; z.stop = maxf(z.stop, 0.45); z.brake = true; return z
	var g: float = road.gap(race.me.s, c.s); var p := mate(); if p and state == "chase" and of.has(c) and absf(road.gap(p.s, c.s)) < 5.5 and absf(p.d - c.d) < 4.8 and m.push <= 0.0 and randf() < (0.5 + m.rage) * dt * 1.6: m.push = 0.9; m.set_meta("at", p)
	if state == "chase" and of.has(c) and absf(g) < 6.0 and absf(race.me.d - c.d) < 4.6: of[c].close += dt; if of[c].close > 0.7 and randf() < m.rage * dt * 1.6: m.push = 0.9; of[c].close = 0.0; m.remove_meta("at")
	return m.rival(c, dt)
# It is over for this one: the car rolls to the edge of the road by itself and stays there, so that nobody ends up pushing it along.
func aside(c: RefCounted, dt: float) -> Dictionary:
	var m: RefCounted = race.minds[c]; if c.wrecked > 0.0 or c.d > 500.0 or c.get_meta("parked", 0.0) > 9.0: c.frozen = true; return m.halt(c)
	if c.frozen and c.v > 5.0: return m.halt(c)          # brakes first
	if not c.has_meta("edge"):
		var way: float = 1.0 if c.d >= 0.0 else -1.0; var me: RefCounted = race.me; if absf(road.gap(c.s, me.s)) < 6.0 and (me.d - c.d) * way > 1.0: way = -way
		c.set_meta("edge", way)
	c.set_meta("parked", c.get_meta("parked", 0.0) + dt); var to: float = c.get_meta("edge") * (road.half - 1.2)
	if absf(c.d - to) < 0.5: c.set_meta("parked", 99.0)
	c.frozen = false; var o: Dictionary = m.aim(c, dt, to, 9.0, 6.0, 3.0); o.boost = 0; return o
# Your partner: one other patrol car, with you from the start. When it is wrecked or lost, the next one waits at a police post and pulls out as you come by.
var had := false; var mate_ := 0.0
func mate() -> RefCounted:
	for c: RefCounted in race.law_.live(): return c
	return null
func partner() -> void:
	var me: RefCounted = race.me; var s: float = road.lap(me.s - 11.0); var d: float = me.d - signf(me.d) * 3.6; var node: Node3D = race.law_.car("mako"); var u := {car = node, heavy = false, state = "out", t = 0.0, at = [s, d, 0.0], v = 0.0, path = [], post = null}; race.law_.join(u); had = true; u.car.get_meta("bar").set_shader_parameter("bright", 0.0)
func next_post() -> float:          # how far to the next place where one is waiting
	var best := 9999.0; for o: Dictionary in race.law_.posts: var g: float = road.gap(race.me.s, o.s); if g > -10.0 and g < best and o.units.any(func(u: Dictionary) -> bool: return u.state == "parked") and o != due.get("post"): best = g
	return best
func backup(dt: float) -> void:
	var c := mate(); mate_ += dt; if c: c.set_meta("tired", not siren)
	if had and c == null: had = false; mate_ = 0.0; race.told.emit("h_down", int(next_post()))
	elif not had and c != null: had = true; race.told.emit("h_mate", 0)
	if c == null and not race.law_.posts.any(func(o: Dictionary) -> bool: return o.units.any(func(u: Dictionary) -> bool: return u.state == "rolling" and u.fast >= 1.0)): units()
# Somebody who is far ahead takes it easy: slides from one side of the road to the other, fills the bottle, and every slide goes on the price on their head.
# With you close again it is over, and off they go. From afar it only has to look right, so the car follows a drawn line here, like the locals on the pass.
const FAR := 235.0; const NEAR_ := 120.0
func clear_way(c: RefCounted, far: float) -> bool:
	if c.d > 500.0 or absf(c.d) > road.half - 1.0: return false
	for l: Dictionary in road.lanes: var g: float = road.gap(c.s, l.sg); if g > -20.0 and g < 30.0: return false
	return not race.others.all.any(func(q: Dictionary) -> bool: var g: float = road.gap(c.s, q.s); return g > -11.0 and g < far) and not race.hazards.any(func(h: Dictionary) -> bool: var g: float = road.gap(c.s, h.s); return g > -8.0 and g < far + 30.0) and not (race.racers + race.cops).any(func(q: RefCounted) -> bool: return q != c and absf(road.gap(c.s, q.s)) < 9.0)
func show_off(c: RefCounted, dt: float) -> bool:
	if not of.has(c) or not c in gang or c.wrecked > 0.0 or riding(c): return false
	var o: Dictionary = of[c]; var g := gap(c); var on: float = o.get("show", 0.0)
	if on <= 0.0:
		if state != "chase" or g < FAR or g > 900.0 or c.hurt > 0.85 or o.on < 5.0 or c.air or o.get("rest", 0.0) > race.clock or not clear_way(c, 55.0): return false
		o.show = 0.001; o.turn = randf() * TAU; o.slip = 0.0; o.out = 0.0; o.bent = c.turned; o.mid = clampf(c.d, -1.0, 1.0); race.told.emit("h_show", c)
	var stop: bool = state != "chase" or g < NEAR_ or c.hurt >= 1.0 or not clear_way(c, 26.0) or o.get("touched", -9.0) > o.on - 0.5; if stop: o.out += dt * 2.4
	else: o.out = 0.0
	if o.out >= 1.0: o.show = 0.0; o.rest = race.clock + 2.5; c.turned = o.path; c.w = 0.0; c.r = 0.0; race.minds[c].use = 2.2; return false
	o.show += dt; o.turn += dt * 1.45; o.on += dt; o.fast = maxf(o.fast, c.v); var bend: float = road.num(road.k, c.s + 8.0); var turning := smoothstep(0.006, 0.014, absf(bend)); var wide: float = minf(2.9, road.half - 2.2)
	var want: float = lerpf(0.62 * sin(o.turn + 0.7), signf(bend) * 0.60, turning) * (1.0 - o.out); o.slip = lerpf(o.slip, want, 1.0 - exp(-dt * 5.0)); var d: float = lerpf(o.mid + wide * sin(o.turn), signf(bend) * -0.8 - signf(bend) * wide * 0.4 * cos(o.turn), turning)
	var to: float = clampf(19.0 + (14.0 if stop else 0.0), 0.0, road.num(road.plan, c.s + 10.0) * 0.8); c.v = move_toward(c.v, to, dt * (7.5 if c.v > to else 5.0)); var v: float = c.v; var side := clampf((d - c.d) * 1.8, -v * 0.24, v * 0.24); var before: float = c.s; c.d = clampf(c.d + side * dt, 1.4 - road.half, road.half - 1.4); var ahead := sqrt(maxf(0.0, v * v - side * side))
	c.s = road.lap(c.s + ahead * dt / maxf(0.35, 1.0 - road.num(road.k, c.s) * c.d)); c.total += road.gap(before, c.s); c.was_s = c.s; o.path = atan2(side, maxf(ahead, 0.5)); var was: float = c.turned; c.turned = lerp_angle(c.turned, o.path + o.slip, 1.0 - exp(-dt * 12.0)); var b: float = c.turned - o.path
	c.u = v * cos(b); c.w = -v * sin(b); c.r = clampf((c.turned - was) / maxf(dt, 0.001) + road.num(road.k, c.s) * v, -4.0, 4.0); var much := smoothstep(0.12, 0.40, absf(b)); c.gas = 0.6; c.stop = 0.0; c.ax = 0.0; c.ay = road.num(road.k, c.s) * v * v; c.kr = lerpf(c.kr, much * 0.5, 1.0 - exp(-dt * 8.0)); c.delta = lerpf(c.delta, clampf(-b * 0.95, -0.7, 0.7), 1.0 - exp(-dt * 12.0)); c.skid = lerpf(c.skid, much, 1.0 - exp(-dt * 12.0)); c.skid_rear = true; c.sing = c.skid
	c.height(dt); c.tell_(); c.sideways(dt); c.pose(dt); c.gear = 2; c.rpm = lerpf(c.rpm, 0.72 + 0.2 * much, 1.0 - exp(-dt * 6.0)); c.nitro = minf(1.0, c.nitro + dt * 0.16 * much); o.flair = minf(4000.0, o.get("flair", 0.0) + absf(b) * v * dt * 9.0); return true
func showing(c: RefCounted) -> bool: return of.has(c) and of[c].get("show", 0.0) > 0.0
# Who hears you coming goes to the side.
func make_way() -> void:
	var loud: Array = [race.me]; for c: RefCounted in gang: if not riding(c) and c.wrecked <= 0.0: loud.append(c)
	for o: Dictionary in race.others.all:
		if o.gone > 0.0 or o.dir < 0.0 or o.has("stalled"): continue
		var near := false
		for c: RefCounted in loud: var g: float = road.gap(c.s, o.s); if g > -12.0 and g < 140.0: near = true; if g > 6.0 and g < 95.0 and c.v > o.v + 4.0 and not o.has("aside"): o.aside = true; var to: float = (road.half - 1.5) * (1.0 if o.d >= 0.0 else -1.0); if race.others.clear(o, to, 12.0): o.to = to
		if o.has("aside") and not near: o.erase("aside"); o.to = o.home
func units() -> void:          # somebody from the post you are passing comes along
	if mate_ < 1.5: return
	for o: Dictionary in race.law_.posts: var g: float = road.gap(race.me.s, o.s); if g > -10.0 and g < 20.0 + race.me.v * 0.6 and o != due.get("post"): if race.law_.call_out(o): return
# The one call you have: a roadblock at the next post they come to.
func call_block() -> void:
	if state != "chase" or said > 0.0: return
	said = 0.6; if calls <= 0 or not due.is_empty(): race.told.emit("h_no", "NO MORE UNITS" if calls <= 0 else "THEY ARE ON IT"); return
	var best: Dictionary = {}; var near_ := 1700.0
	for o: Dictionary in race.law_.posts: var g: float = road.gap(sus.s, o.s); if g > 200.0 and g < near_ and o.units.all(func(u: Dictionary) -> bool: return u.state == "parked") and absf(road.num(road.k, o.s + 16.0)) < 0.008: near_ = g; best = o
	if best.is_empty(): race.told.emit("h_no", "NO POST AHEAD"); return
	calls -= 1; due = {post = best}; race.told.emit("h_block", int(near_))
