extends Node3D
# Everything that moves on the road, and what happens when two of them want the same place.
const Racer := preload("racer.gd"); const Mind := preload("mind.gd"); const Shop := preload("shop.gd"); const Hunt := preload("hunt.gd"); const Drama := preload("drama.gd"); const Fix := preload("service.gd"); const Car := preload("car.gd"); const Shade := preload("shade.gd"); const Stage := preload("events.gd"); const Fx := preload("fx.gd"); const Law := preload("law.gd"); const Others := preload("others.gd"); const Contact := preload("contact.gd"); const Drift := preload("drift.gd"); const Tandem := preload("tandem.gd"); const Street := preload("street.gd"); const Pursuit := preload("pursuit.gd"); var play: Node3D
const NAMES := ["Ines", "Kofi", "Marlow", "Yuna", "Dex", "Sable", "Rook", "Vega", "Tamsin", "Odell"]
signal told(what: String, more: Variant)
var world: Node3D; var road: RefCounted; var me: RefCounted; var racers: Array = []; var cops: Array = []; var minds := {}; var looks := {}; var traffic: Array = []; var hazards: Array = []; var clock := 0.0; var go := -3.6; var laps := 2; var kind := "race"; var events: Node3D; var fx: Node3D; var order: Array = []; var auto := false; var level := 1
var heat := 0.0; var chase: bool: get = chasing
var busted: float: get = held
var lost: float: get = losing
var busts: int: get = stops
var police := true; var busy := true; var law_: RefCounted; var others: RefCounted; var contact: RefCounted; var near_miss := 0; var stage := 1; var rival: RefCounted; var wild := 0.55; var stood := 0.0; var run_from := 0.0; var best_drift := 0.0; var sprint: RefCounted; var sprint_to := 0; var jam := 0.0; var score := 0.0; var felled := 0; var cop_felled := 0; var guard := false; var street := true; var helper: RefCounted; var tinted := 0.0; var judge: RefCounted; var judge2: RefCounted; var bends: Array = []; var tandem: RefCounted; var guest: RefCounted; var over_for := 0.0
var way: Node3D                      # what the street puts in the way of an endless run, and what it pays for
var hunt: RefCounted; var drama: Node3D; var fix: Node3D; var test := {}; var near_t := {}; var slick := 1.0; var duo: RefCounted; var them: RefCounted; var wish2 := {}; var wire: RefCounted; var ear: RefCounted; var trail: Array = []; var show_t := 0.0; var blocks: Array = []; var dark: Array = []
func set_up(w: Node3D, how: Dictionary) -> void:
	world = w; road = w.road; kind = how.kind; test = how.get("test", {}); laps = how.get("laps", 2); police = how.get("police", true); busy = how.get("traffic", true); level = how.get("level", 1); street = how.get("street", true) and not kind in ["time", "drift", "tandem", "roam"]; slick = road.slick; fx = Fx.new(); add_child(fx); fx.build(self); events = Stage.new(); add_child(events); events.race = self; events.road = road
	law_ = Law.new(); others = Others.new(); contact = Contact.new(); contact.race = self; contact.road = road
	if street: events.build(self); law_.build(self); events.odds = 0.5 + 0.12 * level if Shade.safe < 2 else 0.0
	blocks.clear(); var n: int = how.get("field", 8) if kind == "race" else 1; var ids: Array = Car.IDS; var names := NAMES.duplicate(); names.shuffle(); var where: int = mini(n - 1, how.get("start", 5))
	for i in n:
		var c := Racer.new(); var mine := i == where or n == 1; var l: Dictionary = how.look if mine else how.foe if how.has("foe") else {car = ids[(i * 2 + 1 + i / 5) % 5], paint = (i * 5 + 2) % 12, livery = [0, 1, 2, 0, 4, 3, 5, 0][i % 8], mark = [9, 11, 9, 2, 11, 11, 9, 0][i % 8]}
		c.who = "me" if mine else "rival"; c.spec = how.spec if mine and how.has("spec") else Shop.same(l.car, l.step) if l.has("step") else Shop.same(l.car, 1) if level == 2 and kind == "race" else Racer.SPECS[l.car]; c.name = "You" if mine else l.name if l.has("step") else names[i]; c.put(road, road.len - 14.0 - i * 7.5, (3.1 if i % 2 else -3.1) if n > 1 else 0.0); c.total = -14.0 - i * 7.5; c.info = Car.read(l.car).info; c.wet = slick; c.solid_only = not street; c.fuel = street or road.wide; c.fine = 4 if mine else 2; if not street: c.tough = 99.0
		racers.append(c); dress(c, l, mine)
		if mine: me = c; aid(how.get("aid", {}))
		elif l.has("step"): brain(c, l.skill); c.assist = 0.95
		else: brain(c, 0.875 + 0.032 * level + 0.007 * (n - i) + randf_range(-0.006, 0.006))
	if kind == "run" and how.get("spot", 0) > 0: set_out(how.spot)
	if not test.is_empty(): me.put(road, test.from, 0.0); me.total = 0.0; go = -2.2
	if kind in ["drift", "tandem"]: slide_up(how)
	if road.wide: laps = 9999; go = 0.5; me.nitro = 0.7; play = load("res://play.gd").new(); add_child(play); play.set_up(self); play.home(road, me, how.get("spot", 0)); gear_up(how.get("loose", false), how.get("aid", {}))
	order = racers.duplicate(); if how.has("seed"): seed(how.seed)          # two computers: the same people on the road
	if busy: others.build(self, 6 if kind in ["run", "hunt"] else 11 if kind == "pursuit" else 8); traffic = others.all
	if kind == "hunt": laps = 9999; hunt = Hunt.new(); hunt.build(self)
	if kind == "pursuit": laps = 9999; duo = Pursuit.new(); duo.build(self, how); events.odds *= 0.5
	if kind == "run": law_.calm = 12.0; me.nitro = 0.6; invite(); take_up(how.get("carry", {})); way = Street.new(); add_child(way); way.build(self); way.front = me.total + 150.0; way.next_eye = me.total + 420.0; drama = Drama.new(); add_child(drama); drama.build(self); fix = Fix.new(); add_child(fix); fix.build(self); if how.get("carry", {}).has("chain"): way.chain = how.carry.chain; way.chain_t = way.LAST
# A run does not always set out from the same place: four quiet straights, spread round the lap.
func set_out(spot: int) -> void:
	var want: float = road.len * spot * 0.25
	for i in 160:
		var s: float = road.lap(want + (i % 80 + 1) / 2 * (12.0 if i % 2 else -12.0)); if quiet(s, i < 80): me.put(road, s, 0.0); me.total = -14.0; return
func quiet(s: float, very: bool) -> bool:
	for q in (12 if very else 6): if absf(road.bend(road.lap(s + q * 12.0), 0.0)) > 0.0035: return false
	return road.info.events.all(func(e: Dictionary) -> bool: return absf(road.gap(e.s, s)) > (190.0 if very else 110.0)) and (road.info.posts + road.info.get("fuel", [])).all(func(e: Dictionary) -> bool: return absf(road.gap(e.s, s)) > 60.0) and not road.inside(s) and not road.inside(s + 60.0)
# Sliding: no laps and no hurry. Alone, or with somebody from up here in front of you or behind you.
func slide_up(how: Dictionary) -> void:
	bends = Drift.bends_of(road); world.mark_clips(bends); judge = Drift.judge(road, bends, func(what: String, more: Variant) -> void: told.emit("d_" + what, more)); judge.best = how.get("scores", {}); laps = 999; me.slide = true; aid(how.get("aid", {})); var from: float = how.get("from", 3690.0); me.put(road, from, 0.0); me.total = 0.0
	if kind != "tandem": return
	var w: Dictionary = Tandem.LOCALS[how.local]; var first: bool = how.get("first", true); guest = Racer.new(); guest.who = "rival"; guest.name = w.name; guest.spec = Racer.SPECS[w.car]; guest.info = Car.read(w.car).info; guest.solid_only = true; guest.tough = 99.0; guest.fuel = false; guest.slide = true; racers.append(guest); dress(guest, w, false); tandem = Tandem.new(); tandem.set_up(road, w, first, bends)
	me.put(road, Tandem.FROM - (9.0 if first else 0.0), 0.0); guest.put(road, Tandem.FROM - (0.0 if first else 9.0), 0.0); tandem.begin(guest); judge2 = Drift.judge(road, bends, func(_a: String, _b: Variant) -> void: pass)
# Back to before the bend you just had: that is how you learn it.
func once_more() -> void:
	judge.close_(); judge.at = -1; judge.was_s = -1.0
	if tandem: me.back(); tandem.faults.me += 6.0; return
	var b: Dictionary = bends[-1]; var near_ := 1e9
	for q: Dictionary in bends:
		var g: float = fposmod(me.s - q.s0, road.len); if g < near_: near_ = g; b = q
	var keep: float = me.total; me.put(road, road.lap(b.s0 - 46.0), 0.0, 14.0); me.total = keep; me.ghost = 0.0
func on_slide(dt: float) -> void:
	judge.step(dt, me); if tandem == null or me.done: return
	judge2.step(dt, guest); var lead: RefCounted = guest if tandem.leads else me; tandem.watch(lead, me if tandem.leads else guest, dt)
	if lead.s > Tandem.TO and lead.s < Tandem.TO + 300.0: me.done = true; judge.close_(); told.emit("run_done", scores_())
# What this run was worth: [you, them].
func scores_() -> Array:
	var a: float = judge.mean(); var b: float = judge2.mean(); var q: float = tandem.behind_score(); if tandem.leads: a = q
	else: b = q
	return [clampf(a - tandem.faults.me, 0.0, 100.0), clampf(b - tandem.faults.them, 0.0, 100.0)]
# The car's setting on the island: for grip, or for sliding.
func gear_up(loose: bool, a: Dictionary) -> void:
	me.slide = loose; me.hands = 0.0; me.glide = 1.0; me.short_ = 1.0; me.lent = false; aid(a)
func brain(c: RefCounted, skill: float) -> void: var m := Mind.new(); m.race = self; m.skill = skill; m.rage = 0.25 + 0.15 * level; m.lane = randf_range(-1.5, 1.5); minds[c] = m; c.assist = 0.92; c.tcs = 1; c.calm_ = 0; c.manual = false; c.follow = 0.0; c.brakes = false; if street and c != me: c.tough = 1.35
func aid(a: Dictionary, on: RefCounted = null) -> void: var c: RefCounted = on if on else me; c.sharp = 1.0; c.assist = [0.55, 0.76, 0.90][a.get("steer", 1)]; c.follow = [0.0, 0.0, 0.55][a.get("steer", 1)]; c.tcs = a.get("tcs", 1); c.calm_ = a.get("esc", 1); c.brakes = a.get("brakes", false); c.manual = a.get("manual", false); if c.slide: c.assist = 0.90; c.follow = 0.0; c.hands = [0.4, 0.85, 1.0][a.get("steer", 1)]; c.tcs = 0; c.calm_ = 0; c.brakes = false
func dress(c: RefCounted, l: Dictionary, near: bool) -> void:
	var node := Car.new(); add_child(node); node.dress(l, near, world.shade); node.light("gain", world.look.gain); node.light("solid", 1.0 if near else 0.0); var sh := MeshInstance3D.new(); sh.mesh = PlaneMesh.new(); sh.material_override = dark_mat(); sh.sorting_offset = 6; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sh); looks[c] = {car = node, shadow = sh, skid = [null, null], smoke = 0.0, flame = fx.flame(node, l.car)}
func adopt(c: RefCounted, node: Node3D) -> void:          # a patrol car that has pulled out: the same car, now with somebody driving
	var sh := MeshInstance3D.new(); sh.mesh = PlaneMesh.new(); sh.material_override = dark_mat(); sh.sorting_offset = 6; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sh); looks[c] = {car = node, shadow = sh, skid = [null, null], smoke = 0.0, flame = fx.flame(node, node.look.car), bar = node.get_meta("bar")}
func chasing() -> bool: return law_ != null and law_.chase
func held() -> float: return law_.busted if law_ else 0.0
func losing() -> float: return law_.lost if law_ else 0.0
func stops() -> int: return law_.busts if law_ else 0
func let_hunt(w: Dictionary) -> void: if hunt and w.get("call", false): hunt.call_block()
# Two people on one road: how near is this to either of them, how far ahead is the first of them, and who is that.
func near_to(s: float) -> float: var g: float = absf(road.gap(me.s, s)); return minf(g, absf(road.gap(them.s, s))) if them else g
func head() -> float: return maxf(0.0, road.gap(me.s, them.s)) if them else 0.0
func tail() -> float: return minf(0.0, road.gap(me.s, them.s)) if them else 0.0
func first() -> RefCounted: return them if them and road.gap(me.s, them.s) > 0.0 else me
func human(c: RefCounted) -> bool: return c != null and (c == me or c == them)
func near_end() -> bool: return kind == "race" and me.total > (laps - 0.25) * road.len
func dark_mat() -> ShaderMaterial:
	if dark.is_empty(): dark.append(world.shade.mat(Shade.SHADOW, ", blend_mix, depth_draw_never", {dark = 0.72 if world.look.night < 0.5 else 0.85}))
	return dark[0]
func me_car() -> String: return looks[me].car.look.car
func bye(c: RefCounted) -> void: looks[c].car.queue_free(); looks[c].shadow.queue_free(); looks.erase(c); minds.erase(c); cops.erase(c)

# ---- one step of the world
# A number that is no number any more would spread to everything it touches, down to the graphics driver.
func sane() -> void:
	for c: RefCounted in racers + cops:
		if is_finite(c.s) and is_finite(c.d) and is_finite(c.v) and is_finite(c.y): c.set_meta("good", c.s); continue
		c.put(road, c.get_meta("good", 0.0), 0.0, 10.0); c.wrecked = 0.0; c.air = false; if not is_finite(c.total): c.total = 0.0
var done_at := -1.0          # when the run was over
func ran() -> float: return clock if done_at < 0.0 else done_at
func step(dt: float, wish: Dictionary) -> void:
	clock += dt; go += dt; var before := go - dt; sane()
	for i in 3: if before < i - 3.0 and go >= i - 3.0: told.emit("count", 3 - i)
	if before < 0.0 and go >= 0.0:
		told.emit("go", 0); clock = 0.0; for c: RefCounted in racers: c.time = 0.0; if c.who != "me": c.v = randf_range(0.5, 4.0)
		if wish.gas > 0.5 and wish.get("rev", 0.0) > 0.15 and wish.rev < 0.75: me.v = 9.0; me.kr = 0.0; me.nitro = minf(1.0, me.nitro + 0.2); told.emit("launch", 0)
		if them and wish2.get("gas", 0.0) > 0.5 and wish2.get("rev", 0.0) > 0.15 and wish2.rev < 0.75: them.v = 9.0; them.kr = 0.0; them.nitro = minf(1.0, them.nitro + 0.2); told.emit("launch2", 0)
	if street: events.step(dt)
	if way and go >= 0.0 and not me.done: way.step(dt)
	if drama and go >= 0.0 and not me.done: drama.step(dt)
	if go < 0.0 and them: them.gas = wish2.get("gas", 0.0); them.rpm = lerpf(them.rpm, 0.18 + 0.72 * them.gas + 0.03 * sin(show_t * 45.0) * them.gas, 1.0 - exp(-dt * 9.0))
	if go < 0.0: me.gas = wish.gas; me.rpm = lerpf(me.rpm, 0.18 + 0.72 * wish.gas + 0.03 * sin(show_t * 47.0) * wish.gas, 1.0 - exp(-dt * 9.0)); draw(dt); return
	let_hunt(wish)
	for c: RefCounted in racers.duplicate():
		if hunt and c in hunt.pool:
			hunt.pace(c); c.time += dt; if hunt.show_off(c, dt): continue
			c.step(dt, hunt.drive(c, dt))
			continue
		if c == guest: tandem.drive(c, me, dt); continue
		if wire and c == wire.other: wire.ride(c, dt); continue
		var w: Dictionary = wish2 if c == them and not auto else wish if c == me and not auto and not guard else (helper.rival(c, dt) if c == me and helper and not auto else {}) if c == me and not auto else minds[c].rival(c, dt) if minds.has(c) else {x = 0.0, gas = 0.0, brake = false, boost = 0}
		if c.done and c == me and me.slide: w = {x = 0.0, gas = 0.0, stop = 0.35, brake = true, boost = 0}
		elif c.done and c == me:
			if not minds.has(c): brain(c, 0.8)
			w = minds[c].rival(c, dt); w.boost = 0
		c.time += dt if not c.done else 0.0; if c != me: var g: float = me.total - c.total; var k := 1.0 if street else 0.35; c.pace = clampf(1.0 + g * 0.0006 * k, 1.0 - 0.09 * k, 1.0 + (0.06 + 0.02 * level) * k) if not c.done else 0.8; c.help = 1.06 if street and g > 90.0 and not c.done else 1.0
		if duo: duo.pace(c)
		c.tow = 0.0; for o: RefCounted in racers: if o != c and o.wrecked <= 0.0: var q: float = road.gap(c.s, o.s); if q > 4.6 and q < 38.0 and absf(o.d - c.d) < 1.9 and c.v > 30.0: c.tow = maxf(c.tow, 1.0 - (q - 4.6) / 45.0)
		if c.tow > 0.0: c.nitro = minf(1.0, c.nitro + dt * 0.05)
		if c == me or c == them: c.want_v = minf(road.num(road.plan, c.s + c.v * 0.10), road.num(road.plan, c.s + c.v * 0.30) + 2.0) * sqrt(c.spec.grip / 1.30) * 0.97
		c.step(dt, w); if kind != "run" and not road.wide: lapped(c)
	# nobody has to stay stuck: gas and no way forward for two seconds puts the car back on the road
	if duo: duo.step(dt, wish, wish2)
	elif (street or judge) and go > 1.0 and me.v < 2.0 and me.wrecked <= 0.0 and not me.frozen and not me.done and held() <= 0.0 and (wish.gas > 0.4 or auto):
		jam += dt; if jam > (2.2 if street else 1.4): jam = 0.0; me.back()
	else: jam = 0.0
	if street: law(dt)
	if kind == "run": on_run(dt)
	if judge: on_slide(dt)
	if play: play.step(dt)
	for c: RefCounted in cops.duplicate(): var m: RefCounted = minds[c]; c.step(dt, m.cop(c, dt) if not c.frozen else {x = 0.0, gas = 0.0, brake = false, boost = 0}); if near_to(c.s) > (260.0 if c.get_meta("dead", false) else 420.0): bye(c)
	var all: Array = racers + cops
	for i in all.size():
		for j in range(i + 1, all.size()):
			if wire and wire.other in [all[i], all[j]]: wire.touch(all[i], all[j])
			else: touch(all[i], all[j])
	if busy: others.step(dt)
	solid(all); contact.step(); for c: RefCounted in all: tell(c)
	order.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return (a.done and (not b.done or a.time < b.time)) or (not b.done and a.total > b.total)); for i in order.size(): order[i].place = i + 1
	draw(dt)
func lapped(c: RefCounted) -> void:
	var l := int(floorf(c.total / road.len)); if l <= c.lap: return
	if c.lap >= 0 and l > 0: c.laps_t.append(c.time - c.lap_from); c.lap_from = c.time; if c == me and not c.done: told.emit("lap", [l, c.laps_t[-1]])
	c.lap = l; if l >= laps and not c.done: c.done = true; if c == me: told.emit("finish", c.place)
# ---- contact: two boxes that turn, meet at a corner, and push each other there
func touch(a: RefCounted, b: RefCounted) -> void:
	if absf(a.y - b.y) > 1.3 or (a.d > 500.0) != (b.d > 500.0): return
	if a.wrecked > 0.0 or b.wrecked > 0.0: into_wreck(a, b); return
	var g: float = road.gap(a.s, b.s); if absf(g) > 5.0 or absf(b.d - a.d) > 5.0: return
	var o: Array = contact.between(contact.thing(0, a), contact.thing(0, b)); if o.is_empty(): return
	var n: Vector2 = o[0]; var deep: float = o[1]; var at: Vector2 = o[2]; var ma: float = a.spec.kg; var mb: float = b.spec.kg; var fa := mb / (ma + mb)          # n looks from a to b
	a.s = road.lap(a.s - n.x * deep * fa); a.d -= n.y * deep * fa; b.s = road.lap(b.s + n.x * deep * (1.0 - fa)); b.d += n.y * deep * (1.0 - fa)
	var ra := at - Vector2(0.0, a.d); var rb := at - Vector2(g, b.d); var hit := bang(a, b, ma, mb, ra, rb, n); a.walls(); b.walls(); if a.ghost > 0.0 or b.ghost > 0.0: return
	if a.wrecked > 0.0 or b.wrecked > 0.0 or hit < 0.4: return
	# who did it: whoever was going into the other
	var va := speed_of(a).dot(n); var vb := -speed_of(b).dot(n); var atk: RefCounted = a if va > vb else b; var vic: RefCounted = b if atk == a else a; var from := ra if vic == a else rb; if hit > 1.6: vic.shoved = 1.4; vic.shover = atk; vic.set_meta("force", hit)
	if atk.who == "cop" and hit > 1.0 and absf(n.y) > 0.6 and from.x < -0.8: vic.r += signf(n.y) * (1.0 if vic == a else -1.0) * minf(0.35 + hit * 0.10, 1.2); vic.say("pit")
	if hit > 1.5: a.dent(ra.x, ra.y, -n, hit * 1.15); b.dent(rb.x, rb.y, n, hit * 1.15)
	if tandem and touch_fault(a, b, hit): pass
	if hunt: hunt.hit(atk, vic, hit); if atk == me and absf(n.y) > 0.5 and from.x < -0.8 and hit > 1.0: vic.r += signf(n.y) * (1.0 if vic == a else -1.0) * minf(0.4 + hit * 0.12, 1.3); vic.say("pit")
	if duo: duo.hit(atk, vic, hit); if atk == me and absf(n.y) > 0.5 and from.x < -0.8 and hit > 1.0: vic.r += signf(n.y) * (1.0 if vic == a else -1.0) * minf(0.4 + hit * 0.12, 1.3); vic.say("pit")
	var p: Vector3 = road.at(a.s + at.x, at.y, 0.6); if hit > 6.0: fx.shards(p, road.along(a.s, a.d) * a.v * 0.7, int(clampf(hit, 5.0, 14.0)))
	fx.sparks(p, road.along(a.s, a.d) * a.v * 0.8, int(clampf(hit * 2.0, 3.0, 14.0)), 5.0); a.bodyv.z -= n.y * minf(hit, 10.0) * 0.08; b.bodyv.z += n.y * minf(hit, 10.0) * 0.08; if hit > 1.0: told.emit("thump", [atk, vic, hit, p])
	if street and (hit > 17.0 or atk.burn == 2 and hit > 8.0) and absf(n.x) > 0.7: vic.shover = atk; vic.tell_(); vic.wreck(road.across(vic.s, vic.d) * randf_range(-2, 2) + Vector3(0, minf(hit * 0.10, 2.4), 0), "Hit from behind" if from.x < 0.0 else "Head on", atk, Vector3(randf_range(-0.8, 0.8), 0, randf_range(-1.6, 1.6)))
	elif street and hit > 11.0 and not (hunt and a in hunt.gang and b in hunt.gang) and absf(n.y) > 0.7 and (vic.who != "me" or vic == them and atk == me): vic.shover = atk; vic.tell_(); vic.wreck(Vector3(0, minf(hit * 0.13, 2.6), 0), "Hit from the side", atk, Vector3(0, 0, signf(n.y) * (1.0 if vic == b else -1.0) * 2.2))
# Touching in a tandem: the one behind has to look out.
func touch_fault(a: RefCounted, b: RefCounted, hit: float) -> bool:
	if hit < 1.2 or tandem.touch_t > 0.0 or go < 1.0 or me.done: return false
	tandem.touch_t = 1.5; var back_: RefCounted = me if tandem.leads else guest; var cost := clampf(hit * 1.6, 3.0, 12.0); if back_ == me: tandem.faults.me += cost
	else: tandem.faults.them += cost
	told.emit("d_touch", [back_ == me, cost]); return a == b
# How a wreck lies on the road, seen from above.
func lies(c: RefCounted) -> float: var z: Vector3 = c.shell.b.z if absf(c.shell.b.z.y) < 0.8 else c.shell.b.x; return atan2(z.dot(road.across(c.s, c.d)), z.dot(road.along(c.s, c.d)))
# A push for a car, however it is moving: driving, or tumbling. dv along the road and across it.
func shove(c: RefCounted, arm: Vector2, dv: Vector2, hard: float) -> void:
	if c.wrecked <= 0.0: c.take(dv.x, dv.y, arm.x, -arm.y); c.dent(arm.x, arm.y, dv.normalized(), hard); c.tell_(); return
	var T: Vector3 = road.along(c.s, c.d); var R: Vector3 = road.across(c.s, c.d); c.shell.push(c.shell.p + T * arm.x + R * arm.y + Vector3.UP * -0.15, T * dv.x + R * dv.y); var way: Vector3 = c.shell.b.transposed() * (T * dv.x + R * dv.y).normalized(); var at: Vector3 = c.shell.heart + c.shell.b.transposed() * (T * arm.x + R * arm.y); c.marks.append([at, way, hard])
func into_wreck(a: RefCounted, b: RefCounted) -> void:
	var g: float = road.gap(a.s, b.s); if absf(g) > 5.0 or absf(b.d - a.d) > 5.0: return
	var o: Array = contact.between(contact.thing(0, a), contact.thing(0, b)); if o.is_empty(): return
	var n: Vector2 = o[0]; var at: Vector2 = o[2]; var close: float = (speed_of(a) - speed_of(b)).dot(n); var ma: float = a.spec.kg; var mb: float = b.spec.kg
	if a.wrecked <= 0.0: a.s = road.lap(a.s - n.x * o[1]); a.d -= n.y * o[1]
	if b.wrecked <= 0.0: b.s = road.lap(b.s + n.x * o[1]); b.d += n.y * o[1]
	if close < 0.4: return
	var j := close * 1.15 * ma * mb / (ma + mb); shove(a, at - Vector2(0.0, a.d), -n * j / ma, close * 0.6); shove(b, at - Vector2(g, b.d), n * j / mb, close * 0.6); var p: Vector3 = road.at(a.s + at.x, at.y, 0.6); fx.sparks(p, road.along(a.s, a.d) * a.v * 0.5, int(clampf(close * 1.5, 3.0, 20.0)), 5.0); if close > 5.0: fx.shards(p, road.along(a.s, a.d) * a.v * 0.5, 9); told.emit("thump", [a, b, close, p])
	for c: RefCounted in [a, b]: if c.wrecked <= 0.0 and c.ghost <= 0.0 and close * 0.5 > 9.0 and street: c.tell_(); c.wreck(Vector3(0, minf(close * 0.06, 2.2), 0), "Into a wreck", null, Vector3(randf_range(-0.8, 0.8), 0, randf_range(-1.2, 1.2)))
func speed_of(c: RefCounted) -> Vector2: return Vector2(c.shell.v.dot(road.along(c.s, c.d)), c.shell.v.dot(road.across(c.s, c.d))) if c.wrecked > 0.0 else flat_speed(c)
static func flat_speed(c: RefCounted) -> Vector2: return Vector2(c.u * cos(c.turned) - c.w * sin(c.turned), c.u * sin(c.turned) + c.w * cos(c.turned))
static func bang(a: RefCounted, b: RefCounted, ma: float, mb: float, ra: Vector2, rb: Vector2, n: Vector2) -> float:
	var v: Vector2 = flat_speed(b) + Vector2(-rb.y, rb.x) * b.r - flat_speed(a) - Vector2(-ra.y, ra.x) * a.r; var vn: float = -v.dot(n); if vn <= 0.0: return 0.0
	var ia := 1.0 / ma; var ib := 1.0 / mb; var j: float = vn * 1.18 / (ia + ib + pow(ra.cross(n), 2.0) * ia / Racer.INERTIA + pow(rb.cross(n), 2.0) * ib / Racer.INERTIA); var t := Vector2(-n.y, n.x); var vt: float = v.dot(t); var f: float = clampf(-vt / (ia + ib + pow(ra.cross(t), 2.0) * ia / Racer.INERTIA + pow(rb.cross(t), 2.0) * ib / Racer.INERTIA), -0.28 * j, 0.28 * j); var P: Vector2 = n * j + t * f
	b.take(P.x * ib, P.y * ib, rb.x, -rb.y); a.take(-P.x * ia, -P.y * ia, ra.x, -ra.y); return vn
# Do two turned boxes overlap: the way out, how deep, and where they touch. Along the road is x, across it y.
static func meet(pa: Vector2, ta: float, la: float, wa: float, pb: Vector2, tb: float, lb: float, wb: float) -> Array:
	var ax := Vector2(cos(ta), sin(ta)); var ay := Vector2(-ax.y, ax.x); var bx := Vector2(cos(tb), sin(tb)); var by := Vector2(-bx.y, bx.x); var c := pb - pa; var best := 1e9; var way := Vector2.ZERO
	for n: Vector2 in [ax, ay, bx, by]:
		var far := absf(ax.dot(n)) * la + absf(ay.dot(n)) * wa + absf(bx.dot(n)) * lb + absf(by.dot(n)) * wb; var q := c.dot(n); var deep := far - absf(q); if deep <= 0.0: return []
		if deep < best: best = deep; way = n if q >= 0.0 else -n
	var sum := Vector2.ZERO; var k := 0
	for e: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var q := pa + ax * e.x * la + ay * e.y * wa; var h := q - pb; if absf(h.dot(bx)) <= lb + 0.02 and absf(h.dot(by)) <= wb + 0.02: sum += q; k += 1
		q = pb + bx * e.x * lb + by * e.y * wb; h = q - pa; if absf(h.dot(ax)) <= la + 0.02 and absf(h.dot(ay)) <= wa + 0.02: sum += q; k += 1
	return [way, best, sum / k if k > 0 else (pa + pb) * 0.5]
func tell(c: RefCounted) -> void:
	var node: Node3D = looks[c].car; var T: Vector3 = road.along(c.s, c.d)
	for m: Array in c.marks: harm(c, node, m)
	c.marks.clear()
	for n: Array in c.news:
		if n[0] == "wreck": fallen(c)
		if n[0] == "wall" and n[1] > 1.5 or n[0] == "crunch": var p: Vector3 = node.global_position; var hard: float = n[1]; fx.sparks(p + Vector3(0, 0.4, 0), (c.shell.v if c.shell else T * c.v) * 0.7, int(clampf(hard * 1.6, 5.0, 24.0)), 6.0); if hard > 6.0: fx.debris(p, Vector3(0, 2, 0) + T * c.v * 0.5, int(clampf(hard * 0.3, 2.0, 7.0)), node.look.paint)
		if judge and n[0] == "wall" and n[1] > 1.2: (judge if c == me else judge2).hit(n[1], c)
		if n[0] == "saved" and human(c) and contact.lane(contact.near_me().filter(func(q: Array) -> bool: return not is_same(q[1], c)), road.gap(me.s, c.s), c.d) < 12.0: c.back()          # rolling, but straight into the next thing
		if n[0] == "back": var free_: Vector2 = contact.free_place(c); c.s = road.lap(c.s + free_.x); c.was_s = c.s; c.total += free_.x; c.d = free_.y; c.gy = c.floor_(); c.y = c.gy; node.heal(0.55 if kind in ["run", "hunt"] and c == me or duo else 1.0); c.info = node.info; if duo: duo.again(c); if wire: wire.back_(c)
		if hunt and n[0] == "wall": hunt.wall(c, n[1])
		if duo and n[0] == "wall": duo.wall(c, n[1])
		if play and n[0] == "air": play.lifted(c)
		if play and n[0] == "land": play.landed(c, n[1])
		if n[0] == "saved" and c == me: score += 500.0
		if n[0] == "snap" and c == me: best_drift = maxf(best_drift, n[1])
		if human(c) or n[0] in ["wreck", "wall", "crunch"]: told.emit(n[0] if human(c) else "other_" + n[0], [c, n[1]])
	c.news.clear()
# A blow: the bodywork gives way there, glass breaks, pieces come off and fly on by themselves.
func harm(c: RefCounted, node: Node3D, m: Array) -> void:
	if m[2] > 5.0: node.fine_body()
	var off: Array = node.dent(m[0], m[1], m[2]); var t: Transform3D = c.where(); var v: Vector3 = c.shell.v if c.shell else road.along(c.s, c.d) * c.v; fx.q_s = c.s; fx.q_d = c.d
	if m[2] > 2.6: fx.scrap.burst(t * (m[0] as Vector3), v * 0.8 - t.basis * (m[1] as Vector3) * 1.5, clampi(int((m[2] - 1.0) * 0.75), 1, 12), Color(Car.PAINTS[node.look.paint]), 1.0 if m[0].z > 1.4 else -1.0 if m[0].z < -1.4 else 0.0, c.s, c.d)
	for q: Array in off:
		if q[0] == "glass": fx.shards(t * (q[1] as Vector3) + Vector3(0, 0.25, 0), v * 0.8, 16); told.emit("glass", c)
		elif q[0] == "loose": told.emit("works_loose", [c, q[2]])
		else: fx.throw(node, q[0], t, v * randf_range(0.72, 0.95) + Vector3(randf_range(-2.0, 2.0), randf_range(2.0, 5.0), randf_range(-2.0, 2.0)) - t.basis * (m[1] as Vector3) * 2.0, Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)))
	if c.shell and node.wheels_off: c.shell.lost = node.wheels_off
	if (kind in ["run", "hunt"] and c == me or c == them and duo and not duo.over and not (wire and c == wire.other)) and c.ghost <= 0.0 and m[2] > 2.0: c.hurt = minf(1.0, c.hurt + (m[2] * m[2] * 0.00033 + m[2] * 0.0022) * (1.0 if c.wrecked <= 0.0 else 0.55) / c.spec.get("hard", 1.0))
func fallen(c: RefCounted) -> void:
	var node: Node3D = looks[c].car; node.fine_body(); var p: Vector3 = node.global_position; fx.debris(p, road.along(c.s, c.d) * c.v * 0.6 + Vector3(0, 3, 0), 8, node.look.paint); var by: RefCounted = c.crash.by
	if c.who == "cop" and hunt: c.set_meta("dead", true); told.emit("felled", [c, by]); return
	if c.who == "cop": c.set_meta("dead", true); if by == me or me.wrecked <= 0.0 and absf(road.gap(c.s, me.s)) < 40.0: by = me; cop_felled += 1; heat = minf(3.0, heat + 0.25); score += 1500.0
	if by == me and c != me: me.nitro = minf(1.0, me.nitro + 0.5); if c.who == "rival": felled += 1; heat += 0.28; score += 1500.0
	told.emit("felled", [c, by])
# ---- things that stand in the way: fallen towers, roadblocks, spikes
func solid(all: Array) -> void:
	for h: Dictionary in hazards.duplicate():
		if h.has("until") and clock > h.until:
			hazards.erase(h); if h.has("node") and is_instance_valid(h.node): h.node.queue_free()
			continue
		for c: RefCounted in all:
			if c.wrecked > 0.0 or c.ghost > 0.0 and not h.get("soft", false): continue
			var g: float = road.gap(c.s, h.s); if wire and c == wire.other and (not h.has("unit") or h.has("knocked") or c.v < 9.0): continue          # their computer says what it did to them
			if absf(g) > h.long * 0.5 + 2.0 or c.d < h.d0 - 0.85 or c.d > h.d1 + 0.85 or c.y > road.at(h.s, c.d).y + h.high: continue
			if h.has("slag"):
				if absf(g) < h.long * 0.5 + 1.0 and c.whirl <= 0.0 and c.v > 9.0 and c.get_meta("slag", 0.0) < clock: c.set_meta("slag", clock + 3.0); c.whirl_round(signf(c.d - (h.d0 + h.d1) * 0.5) if absf(c.x) < 0.2 else signf(c.x)); c.hurt = minf(0.999, c.hurt + 0.06 / c.tough) if c == them or c == me and duo == null else c.hurt; fx.sparks(c.where() * Vector3(0, 0.3, 0), road.along(c.s, c.d) * c.v * 0.4 + Vector3.UP * 3.0, 26, 6.0); fx.puff(c.where() * Vector3(0, 0.5, -1.5), Vector3.UP * 2.0, 1.4, 5.0, 1.2, Color(0.30, 0.20, 0.16), 0.5); if human(c): told.emit("slag" if c == me else "slag2", 0)
				continue
			if h.get("soft", false):
				if c.who != "cop" and not ((hunt or duo) and c == me) and c.flat <= 0.0: c.flat = 3.6; if human(c): told.emit("spiked" if c == me else "spiked2", 0)
				continue
			if c.who == "cop" and h.get("law", false): continue
			if c.wrecked > 0.0: continue
			if absf(h.get("v", 0.0)) > 12.0: c.dent(0.0, -signf(h.v) * Racer.WIDE, Vector2(0.0, signf(h.v)), 24.0); c.tell_(); c.wreck(road.across(c.s, c.d) * h.v * 0.75 + Vector3(0, 2.6, 0), h.why, null, Vector3(0, 0.8, -signf(h.v) * 2.6)); continue
			if h.has("u") and h.u > 1.0 and c.v <= h.u: continue
			var fast: float = c.v - h.get("u", 0.0); if fast > 6.0 and h.has("loose") and drama and drama.struck(h, c, fast): continue
			var ahead: Vector3 = road.along(c.s, c.d); var over_: float = clampf(c.d - (h.d0 + h.d1) * 0.5, -1.0, 1.0); c.dent(Racer.LONG * signf(g + 0.01), clampf((h.d0 + h.d1) * 0.5 - c.d, -0.7, 0.7), Vector2(-signf(g + 0.01), 0.0), minf(fast * 0.75, 30.0)); fx.sparks(road.at(c.s + g * 0.5, c.d, 0.7), ahead * fast * 0.3 + Vector3.UP * 3.0, 20, 8.0); fx.shards(road.at(c.s + g * 0.5, c.d, 0.9), ahead * fast * 0.4, 12)
			if h.has("unit") and not h.has("knocked") and fast > 9.0: knock_unit(h, c)
			if wire and c == wire.other: continue
			if fast > 21.0: c.tell_(); c.wreck(-ahead * fast * (0.55 if not h.get("law", false) else 0.38) + road.across(c.s, c.d) * over_ * fast * 0.10 + Vector3(0, minf(fast * 0.06, 3.0), 0), h.get("why", "Wreckage"), h.get("by"), Vector3(minf(fast * 0.035, 1.8), over_ * fast * -0.05, over_ * 1.2))
			else: c.u = h.get("u", 0.0) - fast * 0.25; c.w *= 0.3; c.r += dt_side(c, h) * 3.0; c.s = road.lap(c.s - signf(g) * 0.25); c.d += 1.2 * dt_side(c, h); c.tell_(); c.say("wall", c.v + 2.0)
# The patrol car you ran into: it is a heavy thing with corners too.
func knock_unit(h: Dictionary, c: RefCounted) -> void:
	h.knocked = true; hazards.erase(h); var u: Dictionary = h.unit; var q := Racer.new(); q.who = "cop"; q.name = "Police"; q.spec = Racer.SPECS["bruiser" if u.heavy else "mako"].duplicate(); q.spec.kg = 1900.0; q.info = u.car.info; q.put(road, h.s, (h.d0 + h.d1) * 0.5, 0.0); q.turned = u.at[2]; q.tell_(); cops.append(q); minds[q] = Mind.new(); minds[q].race = self; adopt(q, u.car); u.car.get_meta("under").visible = false; u.state = "out"; q.wreck(road.along(c.s, c.d) * c.v * 0.38 + Vector3(0, 1.2, 0), "Rammed", c, Vector3(randf_range(-0.5, 0.5), randf_range(-1.5, 1.5), randf_range(-0.8, 0.8)))
func spikes(q: float, d: float) -> void: var n := MeshInstance3D.new(); n.mesh = world.props.spikes; n.material_override = world.shade.mat(Shade.PROP, "", {lift = 0.35}); add_child(n); n.transform = Transform3D(road.frame(q), road.at(q, d, 0.03)); hazards.append({s = q, long = 0.6, d0 = d - 3.7, d1 = d + 3.7, high = 0.4, until = clock + 30.0, node = n, soft = true})
func close_call(head_on: bool, side: float, c: RefCounted = null) -> void:
	if duo: c.nitro = minf(1.0, c.nitro + (0.11 if head_on else 0.07) * (1.3 if side < 2.4 else 1.0)); told.emit("close", [head_on, 0.0, c]); return
	near_miss += 1; me.nitro = minf(1.0, me.nitro + (0.11 if head_on else 0.07) * (1.3 if side < 2.4 else 1.0)); heat += 0.03; var p := 300.0 if head_on else 150.0
	if way: p = way.near(head_on)
	else: score += p
	told.emit("close", [head_on, p])
func dt_side(c: RefCounted, h: Dictionary) -> float: return -0.1 if c.d < (h.d0 + h.d1) * 0.5 else 0.1
static func turn(w: Vector3, dt: float) -> Basis: var l := w.length(); return Basis(Quaternion(w.normalized(), l * dt)) if l > 0.02 else Basis()
# ---- the police: law.gd has them, here is only how much they want you
func law(dt: float) -> void:
	if not police: return
	if chase: heat = clampf(heat + dt * (0.012), 1.0, 3.0);
	law_.step(dt); if hunt: hunt.step(dt)
# ---- the run: no finish line. Every kilometre is a gate, and behind every gate it gets harder.
const GATE := 1000.0
func on_run(dt: float) -> void:
	if me.done: return
	var gone: float = me.total; var at := int(gone / GATE) + 1; score += maxf(0.0, me.v - 20.0) * dt * 0.6; stood = stood + dt if me.v < 3.0 and me.wrecked <= 0.0 else 0.0
	if me.drifting != 0 and me.wrecked <= 0.0: score += minf(absf(me.slip), 0.7) * me.v * dt * 9.0
	if me.hurt >= 1.0 and not me.spent: me.spent = true; told.emit("spent", 0)          # broken is broken: a gate in the same moment does not save it
	if at > stage and not me.spent:
		stage = at; mend(0.12); me.nitro = minf(1.0, me.nitro + 0.4); score += 500.0 * stage; told.emit("gate", stage); harder(); if stage >= 3 and stage % 3 == 0 and sprint == null: challenge()
	if fix: fix.step(dt)
	sprint_step(); if me.hurt >= 1.0 and not me.spent: me.spent = true; told.emit("spent", 0)
func mend(k: float) -> void: me.hurt = maxf(0.0, me.hurt - k); looks[me].car.heal(k)
# The next road of the same run.
func take_up(o: Dictionary) -> void:
	if o.is_empty(): harder(); return
	me.put(road, 30.0, 0.0, o.v); me.total = o.total; run_from = o.total - 30.0; me.nitro = o.nitro; me.hurt = o.hurt; me.ghost = 0.0; for k: String in ["stage", "score", "heat", "clock", "near_miss", "felled", "cop_felled", "best_drift"]: set(k, o[k])
	go = 1.0; law_.calm = 7.0; var n: Node3D = looks[me].car; n.take_state(o.car); harder()
# Now and then somebody else is out here too: first to the next gate. They come up from behind.
# The car is built before the start and waits out of sight: building one takes long enough to be felt.
func invite() -> void:
	var c := Racer.new(); var ids: Array = Car.IDS; var l := {car = ids[randi() % 5], paint = randi() % 12, livery = randi() % 5, mark = randi() % 12}; c.who = "rival"; c.spec = Racer.SPECS[l.car]; c.info = Car.read(l.car).info; c.wet = slick; c.put(road, 0.0, 0.0, 0.0); dress(c, l, false); brain(c, 0.94); rest(c); rival = c
func rest(c: RefCounted) -> void: looks[c].car.visible = false; looks[c].shadow.visible = false
func challenge() -> void:
	var c := rival; c.wrecked = 0.0; c.shell = null; c.crash = {}; c.hurt = 0.0; c.spent = false; c.ghost = 0.0; c.frozen = false; c.burn = 0; c.nitro = 0.6; c.body = Vector3.ZERO; c.bodyv = Vector3.ZERO; c.name = NAMES[randi() % NAMES.size()]; c.put(road, road.lap(me.s - 95.0), clampf(-me.d, -5.0, 5.0) if me.d < 500.0 else 0.0, minf(me.v + 9.0, 70.0)); c.total = me.total - 95.0; looks[c].car.heal(); racers.append(c); order.append(c); sprint = c; sprint_to = stage + 1; told.emit("sprint", c.name)
func sprint_step() -> void:
	if sprint == null: return
	if sprint_to > 0 and (me.total > (sprint_to - 1) * GATE or sprint.total > (sprint_to - 1) * GATE or sprint.wrecked > 0.0 or me.wrecked > 0.0 and me.crash.t > 1.0):
		var won: bool = sprint.wrecked > 0.0 or me.total >= sprint.total and me.wrecked <= 0.0; sprint_to = 0; if won: score += 3000.0; me.nitro = 1.0; mend(0.20)
		told.emit("sprint_won", won)
	if sprint_to == 0 and absf(road.gap(me.s, sprint.s)) > 170.0: racers.erase(sprint); order.erase(sprint); rest(sprint); sprint = null
func harder() -> void:
	var n := mini(6 + stage, 18); while others.all.size() < n and busy: others.more(640.0 + randf() * 200.0)
	others.oncoming = 0.0; others.brisk = 1.0 + minf(stage * 0.012, 0.16); events.odds = minf(0.80, 0.45 + stage * 0.04); law_.most = clampi(stage / 2, 1, 4); law_.keen = clampf((stage - 1) / 13.0, 0.0, 1.0);          # everything here stops growing: from the fourteenth on it stays as hard as it is
	if stage >= 2: heat = maxf(heat, minf(2.4, 0.6 + stage * 0.09))
# ---- showing it
func draw(dt: float) -> void:
	show_t += dt; var blink := int(show_t * 5.0) % 2; var pools: Array = []; pass
	for h: Dictionary in hazards: if h.has("glow") and pools.size() < 4 and near_to(h.s) < 220.0: pools.append(Vector4(h.glow.x, h.glow.y, h.glow.z, 1.1 if (blink + pools.size()) % 2 else -1.1))
	for c: RefCounted in looks.keys():
		if hunt and hunt.riding(c): continue          # still at the pumps: the hunt drives it
		if c == rival and c != sprint: continue
		var l: Dictionary = looks[c]; var n: Node3D = l.car; var t: Transform3D = c.where(); n.global_transform = t; var far: float = near_to(c.s); if far > 600.0: n.visible = false; l.shadow.visible = false; continue
		n.visible = c.ghost <= 0.0 or fmod(show_t, 0.16) < 0.10; n.pitch = c.body.x if c.wrecked <= 0.0 else 0.0; n.roll = c.body.z if c.wrecked <= 0.0 else 0.0; n.heave = clampf(c.body.y, -0.07, 0.12) if c.wrecked <= 0.0 else 0.0; for q: String in n.shaking(dt, c.v, c.ay if c.wrecked <= 0.0 else 0.0, c.bodyv.y): fx.q_s = c.s; fx.q_d = c.d; fx.throw(n, q, t * n.body.transform, (c.shell.v if c.shell else road.along(c.s, c.d) * c.v) * 0.8 + Vector3(randf_range(-1.5, 1.5), randf_range(2.0, 5.0) if q in ["bonnet", "boot", "spoiler"] else 1.0, 0.0), Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-3, 3))); told.emit("torn", [c, q])
		if far < 150.0: for q: Vector3 in n.drags: if randf() < dt * 38.0: fx.sparks(t * n.body.transform * q, road.along(c.s, c.d) * c.v * 0.55, 2, 2.2)
		n.spin = fposmod(n.spin + c.u * (1.0 + (c.kr if c.kr > 0.0 else c.kf)) * dt / 0.34, TAU); n.steer = -c.delta if c.wrecked <= 0.0 else 0.25; n.pose()
		var li: Color = road.light(c.s, clampf(c.d, -road.half, road.half) if c.d < 500.0 else c.d); var q: float = lerpf(n.get_meta("sh", li.r), li.r, 1.0 - exp(-dt * 16.0)); n.set_meta("sh", q); n.light("shade", q * world.look.shade); var tun := 1.0 if c.d < 500.0 and road.inside(c.s) else 0.0; n.light("tunnel", tun); n.stands(road, c.s, c.d); if tun > 0.0: n.light("along", c.s)
		n.light("near_col", Vector3(li.r, li.g, li.b) * world.look.night * 0.55 + Vector3(0.6, 0.45, 0.25) * tun * 0.5 + (Vector3(0.9, 0.02, 0.05) if blink else Vector3(0.02, 0.1, 1.0)) * (0.6 * tinted if c == me else 0.0)); n.light("brake", 1.0 if c.stop > 0.04 and c.gear > 0 else 0.0); if n.damage > 0.42 and far < 140.0: fx.steam(t * Vector3(0, 0.75, n.info.size[5] - 0.7), (c.shell.v if c.shell else road.along(c.s, c.d) * c.v), n.damage, dt)
		if c.shell: for x: Vector3 in c.shell.rubs: if randf() < dt * 34.0: fx.sparks(x, c.shell.v * 0.75, 3, 3.0)
		var gp: Vector3 = road.at(c.s, c.d, 0.035); var hi: float = maxf(0.0, t.origin.y - gp.y); l.shadow.visible = hi < 7.0; l.shadow.global_transform = Transform3D(road.frame(c.s, c.d) * Basis(Vector3.UP, -c.psi - c.slip + c.spin if c.wrecked <= 0.0 else -lies(c)) * Basis.from_scale(Vector3(1.25 + hi * 0.1, 1, 2.55 + hi * 0.15)), gp)
		if l.has("bar"): var on: bool = not c.frozen and c.wrecked <= 0.0 and not c.get_meta("tired", false); l.bar.set_shader_parameter("bright", (7.0 if blink else 2.0) if on else 0.0); if on and pools.size() < 4 and far < 160.0: pools.append(Vector4(t.origin.x, t.origin.y + 1.3, t.origin.z, 1.0 if blink else -1.0))
		fx.follow(c, l, t, dt, far)
	pools.resize(4); for i in 4: if pools[i] == null: pools[i] = Vector4.ZERO
	world.road_mat.set_shader_parameter("cops", pools); var close := 0.0; for c: RefCounted in cops: if not c.frozen: close = maxf(close, 1.0 - absf(road.gap(c.s, me.s)) / 22.0)
	tinted = lerpf(tinted, clampf(close, 0.0, 1.0), 1.0 - exp(-dt * 6.0)); fx.step(dt); world.tick(dt)
func let_go() -> void:
	if way: way.let_go()
	if duo: duo.let_go(); duo = null
	if wire: wire.let_go(); wire = null
	ear = null
	if drama: drama.let_go()
	if fix: fix.let_go()
	if play: play.race = null; play.me = null; play = null
	trail.clear(); if law_: law_.let_go(); law_.race = null
	if contact: contact.race = null; contact = null
	if others: others.race = null; others.all.clear()
	traffic = []
	for c: RefCounted in racers + cops: c.shover = null; c.crash = {}; c.shell = null; c.remove_meta("unit")
	for m: RefCounted in minds.values(): m.race = null; m.prey = null
	if helper: helper.race = null
	helper = null; if judge: judge.tell = Callable()
	if judge2: judge2.tell = Callable()
	guest = null; racers.clear(); cops.clear(); minds.clear(); looks.clear(); order.clear(); hazards.clear(); me = null; them = null
