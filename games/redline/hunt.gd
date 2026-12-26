extends RefCounted
# The other side of the law: you sit beside the road with the radar on, somebody comes past far too fast, and you go after them.
# Stop them by hitting them until the car gives up, by turning them round, by boxing them in, or with a roadblock from the next patrol post.
const Racer := preload("racer.gd"); const Car := preload("car.gd"); const Mind := preload("mind.gd"); const Shop := preload("shop.gd")
const NAMES := ["Silas", "Brandt", "Noor", "Tully", "Mirek", "Joss", "Fenn", "Arlo", "Petra", "Quill", "Ansel", "Rhea", "Dov", "Lune"]
const TONES := ["Red", "Orange", "Yellow", "Green", "Teal", "Blue", "Navy", "Violet", "Magenta", "White", "Silver", "Black"]
const BEATS := {interceptor = {car = "mako", name = "INTERCEPTOR", hint = "Quick, light on its feet. For drivers who catch them", kg = 1620.0, hp = 590.0, top = 90.0, grip = 1.42, press = 0.00013, front = 0.25, loose = 0.0, nitro = 1.0, hard = 1.35, tank = 1.3, stop = 1.08},
	heavy = {car = "bruiser", name = "HEAVY UNIT", hint = "Two tonnes. Slower to get going, hits like a door", kg = 2080.0, hp = 700.0, top = 86.0, grip = 1.34, press = 0.00010, front = 0.30, loose = 0.0, nitro = 1.0, hard = 1.9, tank = 1.2, stop = 1.0}}
const LOSE := 430.0; const LEFT := 3          # that far ahead they are gone; that many may get away
var race: Node3D; var road: RefCounted; var state := "wait"; var t := 1.6; var sus: RefCounted; var pool: Array = []; var n := 0; var left := 0.0; var away := 0.0; var boxed := 0.0; var got: Array = []; var gone := 0; var calls := 1; var due := {}; var said := 0.0; var fast := 0.0; var siren := false; var over := false; var how := ""; var burst := 4.0; var close_ := 0.0; var smoke := 0.0
static func suit(which: String, look: Dictionary, own: Dictionary) -> Array:          # [how it looks, how it drives]
	if BEATS.has(which): return [{car = BEATS[which].car, paint = 11, livery = 6, mark = 9}, BEATS[which].duplicate()]
	var s := own.duplicate(); s.hard = s.get("hard", 1.0) * 1.15; return [{car = look.car, paint = 11, livery = 6, mark = 9}, s]
func build(r: Node3D) -> void:
	race = r; road = r.road; var ids := Shop.ALL.duplicate(); ids.shuffle(); race.looks[race.me].bar = race.law_.lamp(race.looks[race.me].car)
	for i in 3: var c := Racer.new(); c.who = "rival"; c.info = Car.read(ids[i]).info; c.wet = race.slick; c.set_meta("car", ids[i]); c.spec = Racer.SPECS[ids[i]]; c.put(road, 0.0, 0.0, 0.0); race.dress(c, {car = ids[i], paint = i * 3, livery = 0, mark = 9}, false); race.brain(c, 0.9); race.rest(c); c.set_meta("free", true); pool.append(c)
	var o: Dictionary = race.law_.posts[randi() % race.law_.posts.size()]; race.me.put(road, road.lap(o.s + 19.0), o.side * (road.half - 1.5), 0.0); var fs: Array = road.info.get("fuel", []); if not fs.is_empty(): var f: Dictionary = fs.pick_random(); race.me.put(road, road.lap(f.s - 185.0), f.side * (road.half - 1.5), 0.0)
	race.me.total = 0.0; race.go = 0.2; race.heat = 1.0; race.me.nitro = 1.0
func good() -> float: return clampf(1.0 - sus.hurt, 0.0, 1.0) if sus else 0.0
func gap() -> float: return road.gap(race.me.s, sus.s) if sus else 0.0
# Somebody has robbed the gas station up the road: you see the lights of the car at the pumps, then it comes out sideways and you go after it.
const NEAR := 235.0; var pump := {}; var ride := {}
func station(least: float, most: float) -> Dictionary:
	var me: RefCounted = race.me; var best := {}; var far := most
	for f: Dictionary in road.info.get("fuel", []): var g: float = road.gap(me.s, f.s); if g > least and g < far and not race.hazards.any(func(h: Dictionary) -> bool: return absf(road.gap(f.s + 20.0, h.s)) < 60.0): far = g; best = f
	return best
func lurk(c: RefCounted, f: Dictionary) -> void:          # stands beside the pumps with the engine running
	pump = f; race.racers.erase(c); race.order.erase(c); ride = {car = race.looks[c].car, s = road.lap(f.s + 3.0), d = f.side * (road.half + 8.0), yaw = 0.0, v = 0.0, t = 0.0, gone = 0.0, away = false}; ride.at = [ride.s, ride.d, 0.0]; sit(c, 0.0)
func sit(c: RefCounted, steer: float) -> void: race.law_.put(ride, ride.at[0], ride.at[1], ride.at[2], steer); c.s = ride.at[0]; c.was_s = c.s; c.d = clampf(ride.at[1], -road.half, road.half); c.u = ride.v; c.w = 0.0; c.r = 0.0; c.tell_(); race.looks[c].shadow.visible = false
func burst_out(c: RefCounted, dt: float) -> void:
	var d1: float = pump.side * road.half * 0.32; var long := 52.0; ride.t += dt; ride.v = minf(ride.v + dt * 12.0, 34.0); if race.law_.in_the_way(ride): ride.v = maxf(0.0, ride.v - dt * 34.0)
	ride.gone = minf(long, ride.gone + ride.v * dt); var q: float = ride.gone / long; var e := q * q * (3.0 - 2.0 * q); var was: float = ride.at[1]; var d: float = lerpf(ride.d, d1, e); var way := atan((d1 - ride.d) * 6.0 * q * (1.0 - q) / long); var kick: float = signf(d1 - ride.d) * sin(q * PI * 1.6) * 0.20 * (1.0 - q); ride.at = [road.lap(ride.s + ride.gone), d, way + kick]; sit(c, -kick * 1.6)
	if ride.v > 1.0 and ride.gone < 40.0 and randf() < dt * 40.0: race.fx.puff(road.at(ride.at[0] - 1.6, d, 0.3) if absf(d) < road.half else ride.car.global_position + Vector3.UP * 0.3, Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)), 0.9, 3.2, 0.9, Color(0.72, 0.72, 0.74), 0.4)
	if q >= 1.0:
		c.put(road, ride.at[0], d, ride.v); c.turned = ride.at[2]; c.tell_(); c.total = race.me.total + gap(); race.racers.append(c); race.order.append(c); race.looks[c].shadow.visible = true; pump = {}; ride = {}; fast = c.v; go_()
func go_() -> void: state = "chase"; t = 0.0; left = maxf(62.0, 100.0 - n * 3.0); siren = true; calls = maxi(1, calls)
# Or they come from behind, from further back than you can see, and they have been driving like that for a while.
func come() -> void:
	var ready := pool.filter(func(c: RefCounted) -> bool: return c.get_meta("free")); if ready.is_empty(): t = 1.0; return
	n += 1; sus = ready.pick_random(); sus.set_meta("free", false); var me: RefCounted = race.me; var back: float = 260.0 if me.v < 25.0 else 210.0; var c := sus; c.wrecked = 0.0; c.shell = null; c.crash = {}; c.hurt = 0.0; c.spent = false; c.frozen = false; c.ghost = 0.0; c.burn = 0; c.nitro = 1.0; c.done = false; c.body = Vector3.ZERO; c.bodyv = Vector3.ZERO
	var at: float = road.lap(me.s - back); c.spec = Shop.same(c.get_meta("car"), clampi(n / 3, 0, 3)); c.spec.hp *= 1.06; c.put(road, at, road.num(road.best, at), minf(maxf(road.num(road.plan, at) * 0.97, me.v + 16.0), 76.0)); c.total = me.total - back; c.name = NAMES[(n * 5 + randi() % 3) % NAMES.size()]; c.tough = 1.25 + 0.06 * n; var m: RefCounted = race.minds[c]; m.skill = minf(0.985, 0.865 + 0.014 * n); m.rage = minf(0.8, 0.2 + 0.06 * n); m.asked = -1
	var l: Dictionary = race.looks[c]; var p := randi() % 12; if p == 11: p = 0
	l.car.heal(); l.car.paint({paint = p, livery = [0, 0, 1, 2, 3][randi() % 5], mark = [9, 11, 0][randi() % 3]}); l.car.visible = true; l.shadow.visible = true; race.racers.append(c); race.order.append(c); c.set_meta("tone", TONES[p]); state = "coming"; t = 0.0; fast = 0.0; boxed = 0.0; away = 0.0; how = ""; close_ = 0.0; pump = {}; ride = {}; var f := station(120.0, 760.0); if not f.is_empty(): lurk(c, f); race.told.emit("h_rob", [n, "%s %s" % [TONES[p], c.get_meta("car").capitalize()]]); return
	race.told.emit("h_call", [n, "%s %s" % [TONES[p], c.get_meta("car").capitalize()]])
func pace(c: RefCounted) -> void:          # they know how near you are
	var g := gap(); c.pace = clampf(1.03 - (g - 40.0) * 0.0007, 0.90, 1.04) + minf(0.03, n * 0.003); c.help = 1.0
func step(dt: float) -> void:
	var me: RefCounted = race.me; t += dt; said = maxf(0.0, said - dt); me.set_meta("tired", not siren or over)
	for c: RefCounted in pool: if c != sus and not c.get_meta("free") and absf(road.gap(me.s, c.s)) > 190.0: put_away(c)
	if over: return
	if me.hurt >= 1.0 and not me.spent: me.spent = true; over = true; race.told.emit("spent", 0); return
	match state:
		"wait":
			if t > 3.0 and me.wrecked <= 0.0 and me.d < 500.0: come()
		"coming":
			if not pump.is_empty():
				if not ride.away and t > 2.6 and (gap() < NEAR or t > 14.0 and gap() < 330.0): ride.away = true; siren = true; race.told.emit("h_flee", 0)
				if ride.away: burst_out(sus, dt)
				else: sit(sus, 0.0); if t > 45.0 or gap() < -20.0: ride.away = true; siren = true; race.told.emit("h_flee", 0)
				return
			fast = maxf(fast, sus.v); if gap() > -12.0 or t > 22.0: go_(); race.told.emit("h_go", [n, fast])
			elif sus.wrecked > 0.0: n -= 1; sus.spent = true; sus.frozen = true; sus = null; state = "wait"; t = 1.5          # that one never got here
		"chase": chase(dt)
		"caught":
			if t > 3.4: state = "wait"; t = 0.0; siren = false; sus = null
		"gone":
			if t > 2.2: state = "wait"; t = 0.0; siren = false; if gone >= LEFT: over = true; me.frozen = true; race.told.emit("h_over", 0)
func chase(dt: float) -> void:
	var me: RefCounted = race.me; var c := sus; var g := gap(); fast = maxf(fast, c.v); left -= dt; make_way(); units()
	if c.wrecked > 0.0:
		c.spent = true; if c.crash.t > 1.3: caught("Taken out" if c.crash.by == me else "Into the roadblock" if c.crash.why in ["Roadblock", "Rammed"] else "Wrecked by a patrol car" if c.crash.by and c.crash.by.who == "cop" else "Ran out of road")
		return
	if c.hurt > 0.45: smoke -= dt; if smoke <= 0.0: smoke = lerpf(0.16, 0.05, c.hurt); race.fx.puff(c.where() * Vector3(0, 0.8, 1.5), road.along(c.s, c.d) * c.v * 0.6 + Vector3.UP * 1.5, 1.1, 0.5, 2.4, Color(0.16, 0.16, 0.17), 0.30 + 0.35 * c.hurt)
	burst -= dt; if burst <= 0.0 and absf(g) < 30.0 and c.hurt < 0.8: burst = randf_range(5.0, 9.0) - minf(3.0, n * 0.25); race.minds[c].use = 1.6; c.nitro = maxf(c.nitro, 0.5)
	if c.hurt >= 1.0 and c.v < 2.0: caught("The car gave up"); return
	boxed = boxed + dt if c.v < 4.0 and absf(g) < 10.0 and t > 2.5 else maxf(0.0, boxed - dt); if boxed > 1.5: caught("Boxed in"); return
	if not due.is_empty():
		var o: Dictionary = due.post; var q: float = road.gap(c.s, o.s)
		if q < maxf(150.0, c.v * 6.0) and q > 60.0: race.heat = 3.0 if n > 2 or randf() < 0.5 else 2.0; race.law_.block(o); race.heat = 1.0; due = {}
		elif q < 60.0: due = {}
	away = away + dt if g > LOSE else maxf(0.0, away - dt * 2.0)
	if away > 4.0 or left <= 0.0: gone += 1; state = "gone"; t = 0.0; siren = false; race.told.emit("h_gone", [LEFT - gone, left <= 0.0]); drop(c)
func caught(why: String) -> void:
	how = why; state = "caught"; t = 0.0; due = {}; sus.spent = true; sus.frozen = true; sus.u = minf(sus.u, 2.0); var me: RefCounted = race.me; var worth := 1000 + 250 * n + int(maxf(0.0, left) * 15.0); got.append({name = sus.name, car = sus.get_meta("car"), tone = sus.get_meta("tone"), fast = fast, why = why}); race.score += worth; calls = mini(2, calls + 1); me.nitro = minf(1.0, me.nitro + 0.5); me.hurt = maxf(0.0, me.hurt - 0.35); race.looks[me].car.heal(0.35); race.told.emit("h_got", [got.size(), why, worth])
	for c: RefCounted in race.cops: c.set_meta("tired", true)
# Away over the hills: they stay on the road until nobody can see them.
func drop(c: RefCounted) -> void: c.set_meta("fled", true)
func put_away(c: RefCounted) -> void: race.racers.erase(c); race.order.erase(c); race.rest(c); c.remove_meta("fled"); c.frozen = false; c.spent = false; c.wrecked = 0.0; c.shell = null; c.remove_meta("edge"); c.remove_meta("parked"); c.set_meta("free", true)
# Your blows and those of the others, the walls, the traffic: it all adds up.
func hit(by: RefCounted, on: RefCounted, hard: float) -> void:
	if state != "chase" or on != sus and by != sus: return
	var mine: bool = by == race.me or on == race.me; sus.hurt = minf(1.0, sus.hurt + (0.03 + hard * 0.026) * (1.0 if by != sus else 0.5) * sqrt((race.me.spec.kg if mine else 1700.0) / 1600.0) / (1.0 + 0.09 * n))
	if mine and hard > 2.0: race.score += hard * 8.0
	if sus.hurt >= 1.0 and how == "": how = "done"; race.told.emit("h_done", 0)
func wall(hard: float) -> void: if state == "chase" and hard > 2.0: sus.hurt = minf(1.0, sus.hurt + hard * 0.012)
# What the suspect does with the pedals once the car is finished.
func drive(c: RefCounted, dt: float) -> Dictionary:
	var m: RefCounted = race.minds[c]
	if c.spent and not (c == sus and state == "caught" and t < 1.0): return aside(c, dt)
	if state == "caught" or c.spent: return m.halt(c)
	if c.hurt >= 1.0: var z: Dictionary = m.aim(c, dt, (road.half - 1.6) * (1.0 if c.d >= 0.0 else -1.0) if c.d < 500.0 else road.LANE, 12.0 + c.v * 0.5, maxf(0.0, c.v - 9.0), 3.0); z.gas = 0.0; z.boost = 0; z.stop = maxf(z.stop, 0.45); z.brake = true; return z
	var g: float = road.gap(race.me.s, c.s); if state == "chase" and absf(g) < 6.0 and absf(race.me.d - c.d) < 4.6: close_ += dt; if close_ > 0.7 and randf() < m.rage * dt * 1.6: m.push = 0.9; close_ = 0.0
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
# Who hears you coming goes to the side.
func make_way() -> void:
	var me: RefCounted = race.me
	for o: Dictionary in race.others.all:
		if o.gone > 0.0 or o.dir < 0.0 or o.has("stalled"): continue
		var g: float = road.gap(me.s, o.s); if g > 6.0 and g < 85.0 and me.v > o.v + 4.0 and not o.has("aside"): o.aside = true; var to: float = (road.half - 1.5) * (1.0 if o.d >= 0.0 else -1.0); if race.others.clear(o, to, 12.0): o.to = to
		if o.has("aside") and (g < -12.0 or g > 140.0): o.erase("aside"); o.to = o.home
func units() -> void:          # from the second one on somebody from the next post comes along
	var most := clampi(n / 2, 0, 2); if race.law_.live().size() >= most or t < 4.0: return
	for o: Dictionary in race.law_.posts: var g: float = road.gap(race.me.s, o.s); if g > -10.0 and g < 20.0 + race.me.v * 0.6 and o != due.get("post"): if race.law_.call_out(o): return
# The one call you have: a roadblock at the next post they come to.
func call_block() -> void:
	if state != "chase" or said > 0.0: return
	said = 0.6; if calls <= 0 or not due.is_empty(): race.told.emit("h_no", "NO MORE UNITS" if calls <= 0 else "THEY ARE ON IT"); return
	var best: Dictionary = {}; var near_ := 1700.0
	for o: Dictionary in race.law_.posts: var g: float = road.gap(sus.s, o.s); if g > 200.0 and g < near_ and o.units.all(func(u: Dictionary) -> bool: return u.state == "parked") and absf(road.num(road.k, o.s + 16.0)) < 0.008: near_ = g; best = o
	if best.is_empty(): race.told.emit("h_no", "NO POST AHEAD"); return
	calls -= 1; due = {post = best}; race.told.emit("h_block", int(near_))
