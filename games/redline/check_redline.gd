extends SceneTree
# PART=race:TRACK, clean:TRACK computer drivers to the line · hand:TRACK a person · hits things that touch · school · run:TRACK somebody drives until the end · law:TRACK the police · movers:TRACK · cuts:TRACK · cross · pages · keep
var bad := 0; var r: Node
func ok(v: bool, what: String) -> void: if not v: bad += 1; print("WRONG: ", what)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var p := OS.get_environment("PART").split(":"); seed(7)
	match p[0]:
		"race", "clean": race(p[1], p[0])
		"hits": hits()
		"close": close()
		"sprint": sprint()
		"school": school()
		"hand": hand(p[1])
		"run": run_(p[1])
		"law": law(p[1])
		"movers": movers(p[1])
		"cuts": cuts(p[1])
		"cross": cross()
		"roam": roam()
		"pages": pages()
		"keep": keep()
		"garage": garage()
		"hunt": hunt(p[1])
		"drama": await drama(p[1])
		"street": street()
		"slag": slag()
		"mirror": mirror(p[1])
		"service": service()
		"facing": facing()
		"again": again()
		"room": room(p[1])
		"slide": slide()
		"mountain": mountain()
		"tandem": tandem(p[1].to_int())
	if r and is_instance_valid(r): r.free()
	print("REDLINE ", OS.get_environment("PART"), " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(bad)
func fresh() -> void: r = load("res://Ring.tscn").instantiate(); root.add_child(r); r.set_process(false)
func sane(c: RefCounted, race_: Node3D) -> bool: return is_finite(c.s) and is_finite(c.d) and is_finite(c.v) and is_finite(c.y) and c.v < 125.0 and c.v >= 0.0 and absf(c.r) < 6.5 and (c.wrecked > 0.0 or inside(c, race_.road)) and (c.wrecked > 0.0 or c.y > race_.road.at(c.s, c.d).y - 0.35)
func inside(c: RefCounted, road: RefCounted) -> bool: var w: Vector2 = road.room(c.s, c.d); return c.d > w.x - 1.6 and c.d < w.y + 1.6
func race(track: String, how: String) -> void:
	fresh(); seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 3); var still := {}; var stuck := 0.0; r.track = track; r.begin(how); var g: Node3D = r.race; g.brain(g.me, 0.95); g.auto = true; var t := 0.0; var insane := 0; var n := {felled = 0, thump = 0, hard = 0, wall = 0, laps = 0.0}; g.told.connect(func(w: String, m: Variant) -> void: n.felled += int(w == "felled"); n.thump += int(w == "thump"); n.hard += int(w == "thump" and m[2] > 6.0); n.wall += int(w == "wall" or w == "other_wall"))
	var worst := 0; var all := 0
	while t < 420.0 and not g.racers.all(func(c: RefCounted) -> bool: return c.done):
		t += 1.0 / 60.0; var t0 := Time.get_ticks_usec(); g.step(1.0 / 60.0, NONE); var took := Time.get_ticks_usec() - t0; g.me.frozen = false; all += took; worst = maxi(worst, took); for c: RefCounted in g.racers: still[c] = still.get(c, 0.0) + 1.0 / 60.0 if g.go <= 0.0 and not c.done and c.wrecked <= 0.0 and c.v < 8.0 else 0.0; stuck = maxf(stuck, still[c])
		for c: RefCounted in g.racers + g.cops: if not sane(c, g): insane += 1; print("  lost: %s s %.0f d %.2f v %.1f r %.2f wrecked %.2f air %s turned %.2f y %.2f road %.2f room %s vy %s" % [c.name, c.s, c.d, c.v, c.r, c.wrecked, c.air, c.turned, c.y, r.road.at(c.s, c.d).y, r.road.room(c.s, c.d), c.get("vy")])
	ok(stuck < 7.0, "somebody stood on the road for %.1f s" % stuck); ok(insane == 0, "%d times a car was somewhere it cannot be" % insane); ok(g.racers.all(func(c: RefCounted) -> bool: return c.done), "not everybody got home"); var times: Array = g.order.map(func(c: RefCounted) -> float: return c.time); for i in 7: ok(times[i] <= times[i + 1] + 0.001, "the order does not match the times"); ok(g.order[i].place == i + 1, "places are muddled")
	var lap := 999.0; for c: RefCounted in g.racers: ok(c.laps_t.size() == g.laps, "%s has %d lap times" % [c.name, c.laps_t.size()]); for q: float in c.laps_t: lap = minf(lap, q)
	ok(lap > 70.0 and lap < 115.0, "best lap %.1f s" % lap); ok(times[7] - times[0] < (45.0 if how == "clean" else 80.0), "the last one is %.1f s behind" % (times[7] - times[0])); ok(times[7] - times[0] > 1.5, "they all cross the line together")
	if how == "clean": ok(n.felled == 0, "somebody was wrecked on the circuit"); ok(n.hard < 14, "%d hard knocks" % n.hard)
	ok(all / (t * 60.0) < 4000.0, "one step costs %.1f ms" % (all / (t * 60000.0))); print("%s %s %.1f to %.1f s, best lap %.1f, %s, %.2f ms a step, worst %.1f" % [how, track, times[0], times[7], lap, n, all / (t * 60000.0), worst / 1000.0])
const NONE := {x = 0.0, gas = 0.0, stop = 0.0, brake = false, boost = 0}
# Somebody who has the road in view and a slow hand: looks ahead, brakes a bit late, never quite on the line.
func person(g: Node3D, x: float, dt := 1.0 / 60.0) -> Dictionary:
	var c: RefCounted = g.me; var road: RefCounted = g.road; var to: float = clampf(road.num(road.best, c.s + 14.0 + c.v * 0.55) * 0.75 + sin(g.show_t * 0.9) * 0.8, -6.5, 6.5); var want := atan2(to - c.d, 15.0 + c.v * 0.5); var k: float = road.num(road.k, c.s + c.v * 0.20); x = lerpf(x, clampf(((want - c.psi) * 2.4 - (c.r - road.num(road.k, c.s) * c.u) * 0.25) * c.v / 13.0 + k * c.v * c.v / 13.0 + sin(g.show_t * 2.3) * 0.05, -1.0, 1.0), 1.0 - exp(-dt * 8.0)); var go_: float = minf(road.num(road.plan, c.s + c.v * 0.25), road.num(road.plan, c.s + 5.0) + 2.0) * 0.90; var over: float = c.v - go_
	return {x = x, gas = 0.0 if over > 0.5 else (1.0 if c.tcs > 0 else clampf(1.15 - absf(x) * 0.7 - absf(c.slip) * 3.0, 0.0, 1.0)), stop = clampf(over * 0.35, 0.0, 1.0), brake = over > 0.5, boost = 1 if c.nitro > 0.25 and absf(k) < 0.002 and over < -8.0 else 0}
func hand(track: String) -> void:
	fresh(); var got := []
	for how: Dictionary in [{steer = 1, tcs = 1, esc = 1}, {steer = 0, tcs = 0, esc = 0}, {steer = 2, tcs = 2, esc = 1, brakes = true}]:
		seed(3); r.track = track; r.begin("time"); var g: Node3D = r.race; g.aid(how); ok(g.racers.size() == 1 and g.traffic.is_empty(), "somebody else is on the road in a time trial"); var t := 0.0; var x := 0.0; var walls := {n = 0}; g.told.connect(func(w: String, m: Variant) -> void: walls.n += int(w == "wall" and m[1] > 2.0); if w == "wall" and OS.has_environment("SHOW"): print("  wall %.1f at %.0f, slip %.2f, %d m/s, x %.2f, plan %.0f" % [m[1], g.me.s, g.me.slip, int(g.me.v), g.me.x, r.road.num(r.road.plan, g.me.s)])); var slid := 0.0; while t < 200.0 and g.me.lap < 1:
			t += 1.0 / 60.0; var w := person(g, x); x = w.x; if how.has("brakes"): w.stop = 0.0; w.brake = false; w.gas = 1.0
			g.step(1.0 / 60.0, w); r.laptime(1.0 / 60.0, g.me); slid = maxf(slid, absf(g.me.slip)); ok(sane(g.me, g), "the car is lost at %.1f" % t); if bad > 20: return
		ok(g.me.lap >= 1, "a lap was not finished"); ok(walls.n <= 2, "%d times into the wall with %s" % [walls.n, how]); got.append("%.1f s, slip %.2f, walls %d" % [g.me.laps_t[0] if g.me.laps_t.size() else 0.0, slid, walls.n])
	print("hand ", track, " ", got); ok(r.best.has("time_" + track) and r.best["time_" + track] > 60.0, "the best lap was not kept"); ok(r.old.size() > 600 and r.old.size() < 1500, "the ghost has %d places" % r.old.size())
	r.begin("time"); ok(r.old.size() > 600, "the ghost did not come back"); var x := 0.0; for i in 900: var w := person(r.race, x); x = w.x; r.race.step(1.0 / 60.0, w); r.laptime(1.0 / 60.0, r.race.me)
	ok(r.shade_car != null and r.shade_car.visible, "no ghost to be seen"); ok(absf(r.gap_) < 6.0, "%.1f s from the ghost after ten seconds" % r.gap_)
# Cars that touch: nothing gets lost, nobody is inside anybody, a push at the back turns you round.
func hits() -> void:
	fresh(); r.track = "neon"; r.set_.traffic = false; r.begin("clean"); var g: Node3D = r.race; g.go = 1.0; var a: RefCounted = g.racers[0]; var b: RefCounted = g.racers[1]; var at := 120.0
	for q: Array in [["side", 0.0, -1.7, 40.0, 0.06, 0.4, 1.0, 38.0, 0.0], ["behind", 0.0, 0.0, 45.0, 0.0, 4.2, 0.3, 30.0, 0.0], ["corner", 0.0, -1.2, 42.0, 0.05, 3.9, 0.4, 38.0, 0.0], ["head on", 0.0, 0.0, 30.0, 0.0, 4.2, 0.2, -10.0, 0.0]]:
		a.put(r.road, at + q[1], q[2], q[3]); a.turned = q[4]; a.tell_(); b.put(r.road, at + q[5], q[6], q[7]); b.tell_(); var pa: Vector2 = g.speed_of(a) * a.spec.kg + g.speed_of(b) * b.spec.kg; var ea := energy(a) + energy(b); g.touch(a, b); var pb: Vector2 = g.speed_of(a) * a.spec.kg + g.speed_of(b) * b.spec.kg
		ok(pa.distance_to(pb) < pa.length() * 0.001 + 20.0, q[0] + ": momentum out of nowhere"); ok(energy(a) + energy(b) <= ea + 1.0, q[0] + ": energy out of nowhere"); print("%-8s  a %.1f m/s turning %.2f   b %.1f m/s turning %.2f" % [q[0], a.u, a.r, b.u, b.r])
		for i in 12: g.touch(a, b)
		ok(g.contact.between(g.contact.thing(0, a), g.contact.thing(0, b)).is_empty(), q[0] + ": still inside each other")
	# into the wall: bounces a little, loses what went into it, scrapes along, does not stick and does not climb
	for q: Array in [[8.0, 0.10], [40.0, 0.12], [40.0, 0.5], [30.0, 1.4]]:
		a.put(r.road, at, 6.0, q[0]); a.turned = q[1]; a.tell_(); var worst := 0.0; for i in 90: a.step(1.0 / 60.0, {x = 0.0, gas = 0.6, stop = 0.0, brake = false, boost = 0}); var c := cos(a.turned); var n := sin(a.turned); worst = maxf(worst, absf(a.d) + 2.18 * absf(n) + 0.93 * absf(c) - r.road.half - 1.45)
		ok(worst < 0.02, "%.2f m into the wall" % worst); ok(a.wrecked <= 0.0, "wrecked on the circuit"); print("wall at %d m/s, %.2f rad: %.1f m/s left after 1.5 s, turned %.2f, slip %.2f" % [int(q[0]), q[1], a.v, a.turned, a.slip])
	# along the wall and the stick away from it: it comes off, also half a stick, also on the outside of a bend
	for track: String in ["neon", "canyon"]:
		r.track = track; r.begin("time"); g = r.race; g.go = 1.0; var me: RefCounted = g.me; var road: RefCounted = r.road; var slowest := 0.0; var bends := 0; var i := 20
		while i < road.n and bends < 6:
			if absf(road.k[i]) < 0.006: i += 4; continue
			for half: float in [0.5, 1.0]:
				var out := -signf(road.k[i]); var s0: float = road.lap((i - 6) * road.len / road.n); me.put(road, s0, 0.0, minf(30.0, road.num(road.plan, s0))); var room: Vector2 = road.room(s0, 0.0); me.d = room.y + 0.5 if out > 0.0 else room.x - 0.5; me.touched = 0.0; me.wrecked = 0.0
				for j in 40: g.step(1.0 / 60.0, {x = out * 0.6, gas = 0.6, stop = 0.0, brake = false, boost = 0}); me.hurt = 0.0
				var t := 0.0; var clear := 0.0
				while t < 5.0 and clear < 1.5: t += 1.0 / 60.0; g.step(1.0 / 60.0, {x = -out * half, gas = 0.6, stop = 0.0, brake = false, boost = 0}); me.hurt = 0.0; var f: Vector2 = road.room(me.s, me.d); clear = f.y - me.d if out > 0.0 else me.d - f.x
				slowest = maxf(slowest, t); ok(t < 2.0, "%s at %d m, stick %.1f: it stays on the wall, %.1f s" % [track, int(s0), half, t])
			bends += 1; i += 40
		print("off the wall on %s: %d bends, never more than %.2f s" % [track, bends, slowest]); ok(bends > 2, "too few bends tried")
	r.track = "neon"; r.set_.traffic = false; r.begin("clean"); g = r.race; g.go = 1.0; a = g.racers[0]
	# hand brake turns it, letting go saves it with some help; standing still it backs up
	a.put(r.road, 60.0, 0.0, 24.0); a.assist = 0.76; for i in 40: a.step(1.0 / 60.0, {x = 0.7, gas = 0.0, stop = 0.0, brake = true, hand = true, boost = 0})
	ok(absf(a.slip) > 0.35, "the hand brake does nothing: %.2f" % a.slip); a.put(r.road, 60.0, 0.0, 0.0); for i in 150: a.step(1.0 / 60.0, {x = 0.0, gas = 0.0, stop = 1.0, brake = true, boost = 0})
	ok(a.u < -4.0, "it does not back up: %.1f" % a.u); for i in 120: a.step(1.0 / 60.0, {x = 0.0, gas = 1.0, stop = 0.0, brake = false, boost = 0})
	ok(a.u > 2.0 and a.gear > 0, "it does not go forward again: %.1f" % a.u); a.put(r.road, 60.0, 0.0, 0.0); for i in 200: a.step(1.0 / 60.0, NONE)
	ok(a.v < 0.05 and absf(a.d) < 0.05, "it does not stand still: %.2f" % a.v); a.back(); ok(a.v > 5.0, "not back on the road")
	# flat roads: nothing to jump from, on any of them
	for t: String in ["coast", "canyon", "neon", "hollow", "works"]:
		r.track = t; r.begin("race"); g = r.race; g.go = 1.0; for c: RefCounted in g.racers: if c != g.me: c.ghost = 99.0
		g.brain(g.me, 1.0); g.auto = true; var up := 0.0; for i in 5400: g.step(1.0 / 60.0, NONE); up = maxf(up, g.me.airtime if g.me.air else 0.0)
		ok(up < 0.5, "%s: %.2f s in the air" % [t, up]); print("race %s: longest in the air %.2f s, %.0f m" % [t, up, g.me.total])
func energy(c: RefCounted) -> float: return 0.5 * c.spec.kg * (c.u * c.u + c.w * c.w + 1.62 * c.r * c.r)
func school() -> void:
	fresh(); var o := []
	for i in 6:
		for skill: float in [0.98, 0.84]:
			r.test = i; r.begin("test"); var g: Node3D = r.race; ok(r.test_on() and g.racers.size() == 1 and not r.street, "test %d did not start" % i); g.brain(g.me, skill); var m: RefCounted = g.minds[g.me]; g.minds.erase(g.me); var t := 0.0; var e: Dictionary = g.test
			while t < 60.0 and r.gone <= 0.0:
				t += 1.0 / 60.0; var w: Dictionary = m.rival(g.me, 1.0 / 60.0); w.boost = 0; if e.box > 0.0: var left: float = e.run + 8.0 - g.me.total; if g.me.v * g.me.v / 2.0 / (10.5 * skill) > left: w.gas = 0.0; w.stop = 1.0; w.brake = true
				g.step(1.0 / 60.0, w); r.laptime(1.0 / 60.0, g.me)
			o.append("%s %.2f %s%s" % [e.id, g.me.time, r.School.MEDALS[r.School.medal(i, g.me.time)], " (" + r.why_lost + ")" if r.why_lost != "" else ""]); ok(r.why_lost == "", e.id + ": " + r.why_lost)
			ok(r.School.medal(i, g.me.time) == (3 if skill > 0.9 else 1) or skill < 0.9 and r.School.medal(i, g.me.time) in [1, 2], "%s: %.2f s is worth %s" % [e.id, g.me.time, r.School.MEDALS[r.School.medal(i, g.me.time)]])
	print("\n".join(o)); ok(r.cups.has("licence") and r.cups.has("all_gold"), "no trophies for the school")
	r.test = 0; r.begin("test"); r.race.go = 1.0; for i in 1200:
		if r.gone <= 0.0: var w := person(r.race, 0.0, 1.0); w.gas = 1.0; w.stop = 0.0; w.brake = false; r.race.step(1.0 / 60.0, w); r.laptime(1.0 / 60.0, r.race.me)
	ok(r.why_lost.contains("box"), "you can drive through the box: " + r.why_lost)
# Runs until the car is done: how far, how hard it gets, what happens on the way.
func run_(track: String) -> void:
	fresh(); r.track = track; r.begin("run"); r.set_process(false); var far := []; var seen := {}; var steps := 0; var all := 0; var worst := 0; var why := ""; var before := {}
	for life in 3:
		r.begin("run"); var t := 0.0; var insane := 0
		while r.mode == "race" and t < 420.0:
			var g: Node3D = r.race
			if not g.has_meta("heard"): g.set_meta("heard", true); g.told.connect(func(w: String, _m: Variant) -> void: seen[w] = seen.get(w, 0) + 1)
			t += 1.0 / 60.0; if not g.minds.has(g.me): g.brain(g.me, 0.80 + life * 0.08); g.auto = true
			before = seen.duplicate(); var t0 := Time.get_ticks_usec(); g.step(1.0 / 60.0, NONE); var took := Time.get_ticks_usec() - t0; all += took; steps += 1
			if took > worst:
				worst = took; why = "life %d at %.1f s, stage %d:" % [life, t, g.stage]
				for w: String in seen: if seen[w] != before.get(w, 0): why += " " + w
			if g.me.total - g.run_from > r.road.len * 1.6 and g.me.wrecked <= 0.0 and g.me.d < 500.0: r.cross_over()
			if is_instance_valid(g) and (g.me.hurt >= 1.0 or g.busts > 0): r.over()
			if not is_instance_valid(g): continue
			for c: RefCounted in g.racers + g.cops: if not sane(c, g): insane += 1; if insane < 4: print("  lost: %s s %.0f d %.2f v %.1f r %.2f wrecked %.2f air %s" % [c.name, c.s, c.d, c.v, c.r, c.wrecked, c.air])
		ok(insane == 0, "%d times a car was somewhere it cannot be" % insane); far.append("%.1f km in %d s, stage %d, %s, near %d, wrecks %d" % [r.race.me.total / 1000.0, int(t), r.race.stage, r.race.road.id, r.race.near_miss, r.wrecks]); ok(r.race.me.total > 1000.0, "a run that ends after %d m" % int(r.race.me.total)); r.back_now()
	print("run ", track, " ", far); print("run ", seen); ok(all / float(steps) < 4000.0, "one step costs %.1f ms" % (all / 1000.0 / steps)); print("run %.2f ms a step, worst %.1f (%s)" % [all / 1000.0 / steps, worst / 1000.0, why])
# The police: they stand at their places, they come out of them, nobody appears anywhere else, they keep up, they can stop you, they can be lost.
func law(track: String) -> void:
	if OS.get_environment("SEED") != "": seed(int(OS.get_environment("SEED")))
	fresh(); r.track = track; r.begin("run"); var g: Node3D = r.race; g.go = 1.0; var t := 0.0; var near := 0.0; var on := 0.0; var seen := {}; var old := []; g.told.connect(func(w: String, _m: Variant) -> void: seen[w] = seen.get(w, 0) + 1); ok(g.law_.posts.size() == 6, "%d places" % g.law_.posts.size()); g.stage = 5; g.harder(); g.heat = 2.0; g.law_.calm = 0.0; g.events.odds = 0.0; g.way.front = 1e9; g.brain(g.me, 0.86); g.auto = true; var jump := 0.0; var was := {}
	while t < 150.0:
		t += 1.0 / 60.0; g.me.hurt = 0.0; g.stage = 5; g.step(1.0 / 60.0, NONE); if g.me.frozen: g.me.frozen = false; g.me.ghost = 2.5
		for c: RefCounted in g.cops:
			if old.has(c): continue
			old.append(c); var home := 999.0; for o: Dictionary in g.law_.posts: home = minf(home, absf(r.road.gap(o.s, c.s)))
			ok(home < 60.0, "a patrol car %d m from the nearest place" % int(home))
		for o: Dictionary in g.law_.posts: for u: Dictionary in o.units:
			if not is_instance_valid(u.car) or not u.state in ["rolling", "there"]: was.erase(u.car); continue          # put back in its yard, far away
			var p: Vector3 = u.car.global_position; if was.has(u.car): jump = maxf(jump, p.distance_to(was[u.car]))
			was[u.car] = p
		if g.chase: on += 1.0 / 60.0; for c: RefCounted in g.cops: if absf(r.road.gap(c.s, g.me.s)) < 25.0: near += 1.0 / 60.0; break
	ok(on > 60.0, "chased for %.0f s only" % on); ok(near > on * 0.30, "they keep up for %.0f of %.0f s only" % [near, on]); ok(jump < 1.2, "a patrol car jumps %.1f m" % jump); print("law %s chase %.0f s, close for %.0f s, %d cars, step %.2f, %s" % [track, on, near, old.size(), jump, seen])
	var got := []          # several different chases, because one alone can be luck
	for turn in 6:
		seed(turn * 77 + 5); r.begin("run"); g = r.race; g.go = 1.0; g.law_.calm = 0.0; g.heat = 2.0; g.me.put(r.road, g.law_.posts[0].s - 60.0, 0.0, 30.0); t = 0.0; var hit := {}; g.told.connect(func(w: String, _m: Variant) -> void: hit[w] = true)
		while t < 40.0 and not hit.has("busted"): t += 1.0 / 60.0; g.step(1.0 / 60.0, {x = 0.0, gas = 0.0, stop = 1.0 if g.me.u > 1.0 and t > 1.4 else 0.0, brake = t > 1.4, boost = 0})
		got.append(int(t) if hit.has("busted") else -1)
	ok(got.count(-1) <= 1, "you can stand still and they drive by: %s" % [got]); print("law caught after ", got, " s")
	r.set_.police = false; r.begin("race"); g = r.race; g.heat = 3.0; for i in 900: g.step(1.0 / 60.0, {x = 0.0, gas = 1.0, brake = false, boost = 0})
	ok(g.cops.is_empty() and not g.chase and g.law_.posts.is_empty(), "police although they are switched off")
# You are the police: suspects come from out of sight, can be caught, can get away, and the call for a roadblock works.
class Officer extends "mind.gd":
	func rival(c: RefCounted, dt: float) -> Dictionary: return cop(c, dt) if race.hunt.state == "chase" else aim(c, dt, 3.5, 20.0, 24.0, 3.0)
func hunt(track: String) -> void:
	fresh(); r.track = track; r.begin("hunt"); var g: Node3D = r.race; var h: RefCounted = g.hunt; var m := Officer.new(); m.race = g; g.minds[g.me] = m; g.auto = true; g.me.assist = 0.94; var t := 0.0; var seen := {}; var lost := 0.0; var long_ := 0.0; var park := []; var far := 999.0; var acts := {blocks = 0}
	ok(g.me.v < 1.0 and absf(g.me.d) < r.road.half and g.cops.size() == 1, "you do not start beside the road with one partner"); g.told.connect(func(w: String, more: Variant) -> void: seen[w] = seen.get(w, 0) + 1; if w in ["h_call", "h_rob"]: acts.at = h.gang.reduce(func(a: float, c: RefCounted) -> float: return minf(a, h.gap(c)), 999.0); acts.crews = acts.get("crews", []) + [h.crew]; acts.low = minf(acts.get("low", 999.0), acts.at))
	while t < 280.0 and not h.over and (t < 140.0 or h.got.size() < 4):          # a chase takes as long as it takes: until two are caught or the shift is lost
		t += 1.0 / 60.0; var w := NONE.duplicate(); w.call = h.state == "chase" and h.t > 16.0 and int(h.t * 60.0) % 300 == 0; g.step(1.0 / 60.0, w); ok(sane(g.me, g), "you are nowhere"); ok(not g.me.frozen or h.over, "the police arrest you"); g.me.frozen = false
		for c: RefCounted in h.gang: if not h.riding(c) and (not sane(c, g) or c.wrecked <= 0.0 and not c.air and not inside(c, r.road)): lost += 1.0 / 60.0
		if h.state == "coming": long_ = maxf(long_, h.t)
		acts.most = maxi(acts.get("most", 0), g.law_.live().size()); if h.mate() and absf(h.gap(h.mate())) < 70.0: acts.with = acts.get("with", 0.0) + 1.0 / 60.0
		if h.gang.any(func(c: RefCounted) -> bool: return h.showing(c)): acts.show = acts.get("show", 0.0) + 1.0 / 60.0
		for c: RefCounted in h.pool: if c.spent and c.wrecked <= 0.0 and c.get_meta("parked", 0.0) > 9.0 and not c.has_meta("seen"): c.set_meta("seen", 1); park.append(snappedf(absf(c.d) / r.road.half, 0.01))
		for c: RefCounted in h.pool: if not c.spent: c.remove_meta("seen")
		acts.blocks = maxi(acts.blocks, g.law_.posts.reduce(func(a: int, o: Dictionary) -> int: return a + o.units.filter(func(u: Dictionary) -> bool: return u.state in ["there", "rolling"]).size(), 0))
	ok(park.filter(func(q: float) -> bool: return q < 0.6).size() <= park.size() / 2, "arrested cars stay in the middle: %s" % [park]); print("arrested cars stand at ", park)
	print("hunt %s %.0f s: %d arrests, %d away, nearest start %.0f m, waited %.0f s, off the road %.1f s, %d units in roadblocks, car %.2f, %s" % [track, t, h.got.size(), h.gone, acts.get("low", 0.0), long_, lost, acts.blocks, g.me.hurt, seen])
	ok(h.got.size() >= 2, "an officer who does his job gets only %d in %.0f s, %d away" % [h.got.size(), t, h.gone]); ok(acts.crews.size() < 2 or acts.crews[1] == 2, "crews do not grow: %s" % [acts.crews]); print("crews ", acts.crews, ", ", h.got.map(func(q: Dictionary) -> String: return q.why + " / " + q.by)); ok(acts.get("low", 200.0) > 110.0, "they appear %.0f m away" % acts.get("low", 0.0)); ok(lost < 1.0, "a suspect is beside the road"); ok(acts.blocks >= 2, "nobody comes to block the road"); ok(not seen.has("busted"), "the police arrest you")
	ok(acts.most == 1, "%d patrol cars help you" % acts.most); ok(acts.get("with", 0.0) > t * 0.3, "your partner is with you for %.0f of %.0f s only" % [acts.get("with", 0.0), t]); print("hunt partner near for %.0f s, suspects showing off for %.0f s" % [acts.get("with", 0.0), acts.get("show", 0.0)])
	# a partner that is gone comes back at the next post, and somebody far ahead waits for you, sliding
	r.begin("hunt"); g = r.race; h = g.hunt; g.minds[g.me] = m; m.race = g; g.auto = true; t = 0.0; while t < 90.0 and h.state != "chase": t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE)
	ok(h.state == "chase", "nobody runs"); if h.mate(): h.mate().wreck(Vector3(0, 2, 0), "Test", null, Vector3.ZERO)
	var gone_ := 0.0; while t < 200.0 and (h.mate() == null or gone_ < 0.5): t += 1.0 / 60.0; gone_ += 1.0 / 60.0; h.left = 90.0; g.step(1.0 / 60.0, NONE); if h.over: break
	ok(h.mate() != null, "no new partner after %.0f s" % gone_); print("hunt a new partner after %.0f s" % gone_)
	if h.state == "chase" and h.sus:
		var c: RefCounted = h.sus; h.of[c].on = 10.0; g.auto = false; var w0: float = 0.0; var slow := 0.0; var slid := 0.0; var worth := 0.0; c.s = r.road.lap(g.me.s + 260.0); c.d = 0.0; for i in 40: if not h.clear_way(c, 140.0): c.s = r.road.lap(c.s + 12.0)
		for i in 1500: h.left = 90.0; g.me.frozen = true; g.step(1.0 / 60.0, NONE); if h.showing(c): slow += 1.0 / 60.0; w0 += c.v / 60.0; slid = maxf(slid, absf(c.slip)); worth = h.of[c].get("flair", 0.0)
		ok(slow > 3.0 and slid > 0.35 and worth > 100.0, "far ahead they do not slide: %.1f s, %.2f, %.0f points" % [slow, slid, worth]); print("hunt shows off for %.0f s at %.0f km/h, %.0f degrees, %.0f points" % [slow, w0 / maxf(0.1, slow) * 3.6, rad_to_deg(slid), worth])
	g.auto = true; h.got.append({})
	var purse: int = r.shop.cash; r.over(); h.got.clear(); ok(r.shop.cash > purse and r.best.get("hunt", 0.0) >= h.got.size(), "a shift pays nothing")
	r.begin("hunt"); g = r.race; h = g.hunt; t = 0.0; while t < 150.0 and not h.over: t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE.merged({gas = 0.0}, true))
	ok(h.over and h.gone == 3 and h.got.size() <= 1, "standing still: %d away, %d arrests" % [h.gone, h.got.size()]); print("hunt standing still: shift over after %.0f s" % t)
	r.begin("run"); ok(r.race.hunt == null, "the shift goes on in the next drive")
# The other way round: the same road seen in a mirror, nothing left behind on the old side; and slag, which spins you but does not wreck you.
func mirror(track: String) -> void:
	fresh(); r.track = track; r.fixed = 0; r.begin("run"); var a: RefCounted = r.road; var keep := []; for i in 60: var s: float = i * a.len / 60.0; keep.append([a.at(s, 4.0), a.bend(s, 0.0), a.room(s, 0.0), a.inside(s)])
	var posts: Array = a.info.posts.map(func(p: Dictionary) -> float: return p.side)
	r.fixed = 1; r.begin("run"); var b: RefCounted = r.road; ok(b.flip, "not mirrored"); var off := 0.0
	for i in 60: var s: float = i * b.len / 60.0; var p: Vector3 = b.at(s, -4.0); off = maxf(off, p.distance_to(keep[i][0] * Vector3(-1, 1, 1))); ok(absf(b.bend(s, 0.0) + keep[i][1]) < 0.001 and b.inside(s) == keep[i][3], "bend at %.0f" % s); var q: Vector2 = b.room(s, 0.0); ok(absf(q.x + keep[i][2].y) < 0.2 and absf(q.y + keep[i][2].x) < 0.2, "room at %.0f" % s); ok(b.frame(s).determinant() > 0.9, "frame at %.0f" % s)
	ok(off < 0.05, "off by %.2f m" % off); for i in posts.size(): ok(b.info.posts[i].side == -posts[i], "a police post on the wrong side")
	var g: Node3D = r.race; r.race.brain(g.me, 0.9); g.auto = true; var t := 0.0; var out := 0.0; var gone := 0.0; while t < 45.0: t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE); ok(sane(g.me, g), "nowhere"); if g.me.wrecked <= 0.0 and g.me.d < 500.0 and not inside(g.me, b): out += 1.0 / 60.0
	gone = g.me.total; ok(out < 0.5 and gone > 700.0, "%.0f m in 45 s, %.1f s beside the road" % [gone, out]); var lens := {}
	for i in 8: r.fixed = i; r.begin("run"); lens["%d %s" % [int(r.race.me.s), r.road.flip]] = true
	ok(lens.size() >= 6, "only %d different starts" % lens.size()); print("mirror %s: %d different starts, off by %.3f m, %.0f m driven" % [track, lens.size(), off, gone]); r.fixed = -1
# After a crash into anything at all: back on the road with nothing in front, and able to drive straight off.
func again() -> void:
	var n := 0; var shut := 0; var least := 99.0
	for tr: String in ["neon", "works"]:
		for i in 12:
			fresh(); r.track = tr; r.begin("run"); var g: Node3D = r.race; g.go = 1.0; g.law_.calm = 1e9; var s := 0.0; var d := 0.0
			if i % 3 == 0: d = [-4.0, 4.0, 0.0][i / 3 % 3]; s = g.me.s + 150.0; g.hazards.append({s = r.road.lap(s + 5.0), long = 5.0, d0 = [-12.0, -4.0, -12.0][i / 3 % 3], d1 = [3.0, 12.0, 12.0][i / 3 % 3], high = 2.0, v = 0.0, why = "rocks"})
			elif i % 3 == 1: var p: Dictionary = g.law_.posts[i % g.law_.posts.size()]; g.heat = 3.0; g.me.put(r.road, r.road.lap(p.s - 90.0), 0.0, 1.0); g.law_.block(p); s = p.s - 6.0
			for k in 200: g.step(1.0 / 60.0, NONE.merged({gas = 0.0, stop = 1.0}, true))
			if i % 3 == 2: var o: Dictionary = g.others.all[i % g.others.all.size()]; o.v = 0.0; s = o.s - 6.0; d = o.d
			g.me.put(r.road, r.road.lap(s), d, 30.0); g.me.wreck(Vector3(0, 2, 0), "test", null); var t := 0.0
			while g.me.wrecked > 0.0 and t < 9.0: t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE.merged({gas = 0.0}, true)); g.me.hurt = 0.0
			ok(g.me.wrecked <= 0.0, "never back on the road"); var from: float = g.me.total; for k in 45: g.step(1.0 / 60.0, NONE.merged({gas = 1.0}, true))
			n += 1; least = minf(least, g.me.total - from); shut += int(g.me.wrecked > 0.0 or g.me.total - from < 8.0)
	ok(shut <= 1, "%d times of %d something stands in front of you after a crash" % [shut, n]); print("again: back %d times, blocked %d, least %.0f m in 0.75 s" % [n, shut, least])
func slag() -> void:
	fresh(); r.track = "works"; r.begin("run"); var g: Node3D = r.race; g.go = 1.0; var worst := 0.0; var spun := 0; var slowest := 99.0
	for v: float in [16.0, 28.0, 40.0, 55.0, 68.0]:
		for d: float in [-5.0, 0.0, 5.0]:
			g.hazards.clear(); g.others.all.clear(); g.cops.clear(); g.events.odds = 0.0; g.law_.calm = 1e9; g.me.wrecked = 0.0; g.me.hurt = 0.0; g.me.ghost = 0.0; g.me.whirl = 0.0; g.me.set_meta("slag", 0.0); g.me.put(r.road, 100.0, d, v); g.hazards.append({s = 130.0, long = 10.0, d0 = d - 3.0, d1 = d + 3.0, high = 1.0, v = 0.0, soft = true, slag = true, mover = true, why = ""}); var most_ := 0.0; var harm := 0.0; var t := 0.0
			while t < 4.0: t += 1.0 / 60.0; g.step(1.0 / 60.0, {x = 0.0, gas = 0.3, stop = 0.0, brake = false, boost = 0}); most_ = maxf(most_, absf(g.me.turned)); harm = maxf(harm, g.me.hurt); if g.me.wrecked > 0.0: break
			ok(g.me.wrecked <= 0.0, "slag wrecks you at %.0f" % v); ok(most_ > 2.8, "no spin at %.0f: %.1f" % [v, most_]); ok(absf(g.me.turned) < 0.7, "left facing %.1f at %.0f" % [g.me.turned, v]); ok(harm > 0.02 and harm < 0.35, "damage %.2f at %.0f" % [harm, v]); spun += 1; worst = maxf(worst, harm); slowest = minf(slowest, g.me.v)
	print("slag: %d spins, most damage %.2f, slowest afterwards %.0f m/s" % [spun, worst, slowest])
# The big scenes of an endless run, each one three times: it finds a place, there is always a way past it, a driver gets through, and nothing of it stays behind.
func gap_at(g: Node3D, s: float, wrecks := true) -> float:
	var rd: RefCounted = g.road; var H: float = rd.half; var on: Array = []
	for h: Dictionary in g.drama.o.get("hz", []): if absf(rd.gap(s, h.s)) < h.long * 0.5 + 2.4: on.append([h.d0, h.d1])
	if wrecks: for t: Dictionary in g.others.all: if t.gone > 0.0 and not t.has("ride") and t.shell and absf(rd.gap(s, t.s)) < 4.6: on.append([t.d - 1.5, t.d + 1.5])
	on.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var at := -H; var best := 0.0
	for q: Array in on: best = maxf(best, q[0] - at); at = maxf(at, q[1])
	return maxf(best, H - at)
func drama(track: String) -> void:
	fresh(); r.track = track; r.begin("run"); var kinds: Array = load("res://drama.gd").WHERE[r.road.info.theme]
	for k: String in kinds:
		var got := 0; var past := 0; var tight := 99.0; var own := 99.0; var longest := 0.0; var ev := {}; var wait := 0.0; var hit := 0
		for go: int in 3:
			fresh(); r.track = track; r.begin("run"); r.set_process(false); var g: Node3D = r.race; var d: Node3D = g.drama; d.luck.seed = go + 1; g.go = 1.0; g.brain(g.me, 0.93); g.auto = true; g.me.put(r.road, r.road.len * (0.1 + 0.3 * go), 0.0, 45.0); g.me.total = 1200.0; g.way.front = 1400.0; g.events.odds = 0.0; d.due = 1e9; g.law_.calm = 1e9; var t := 0.0; var on := false; var n: int = g.hazards.size()
			g.told.connect(func(w: String, _m: Variant) -> void: ev[w] = ev.get(w, 0) + 1)
			while t < 75.0 and not on: t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE); g.me.frozen = false; g.me.hurt = 0.0; on = int(t * 60) % 20 == 0 and g.me.wrecked <= 0.0 and g.me.d < 500.0 and d.begin(k)
			if not on: continue
			got += 1; wait = maxf(wait, t); t = 0.0; var gone := false; var before: int = ev.get("wreck", 0); var play := 0.0
			while t < 125.0 and not d.o.is_empty():
				t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE); g.me.frozen = false; g.me.hurt = 0.0; ok(sane(g.me, g), "you are nowhere"); if d.o.is_empty(): break
				if d.ahead_() < -6.0: gone = true          # also when it never fell over
				if d.o.state != "go": continue
				play += 1.0 / 60.0
				if int(t * 60) % 30 == 0:
					for h: Dictionary in d.o.hz: if h.u < 3.0 and absf(h.v) < 0.6 and absf(h.d0) < 20.0: tight = minf(tight, gap_at(g, h.s)); own = minf(own, gap_at(g, h.s, false))
					for c: Dictionary in d.o.get("cars", []): if c.gone > 0.0 and not c.has("ride") and c.shell and c.shell.v.length() < 1.5: tight = minf(tight, gap_at(g, c.s))
			ok(d.o.is_empty(), k + " never ends"); past += int(gone); longest = maxf(longest, play); hit += ev.get("wreck", 0) - before
			for i: int in 5: g.step(1.0 / 60.0, NONE)
			ok(g.hazards.filter(func(h: Dictionary) -> bool: return not h.has("works")).size() <= n + 4 and not g.others.all.any(func(c: Dictionary) -> bool: return c.has("ride")), k + " leaves something behind")
		print("drama %s %s: found %d of 3 (after %.0f s at most), past it %d, narrowest way %.1f m (%.1f m with wrecks), %.0f s at most, %d wrecks, %s" % [track, k, got, wait, past, own, tight, longest, hit, ev.keys().filter(func(w: String) -> bool: return w in ["drama", "log", "fell", "boomed", "creak", "blown", "skid"])])
		ok(got >= 2, k + " hardly ever finds a place"); ok(past >= got - 1, "nobody gets past " + k); ok(own > 4.4, k + " closes the road"); ok(tight > 2.8, "the wrecks round %s close the road" % k)
# What moves beside the road: it always comes with a warning, and somebody who watches gets past it.
func movers(track: String) -> void:
	fresh(); r.track = track; var got := {}
	for i in 8:
		for v: float in [30.0, 48.0, 62.0]:
			r.begin("run"); var g: Node3D = r.race; if i >= g.events.spots.size(): break
			var o: Dictionary = g.events.spots[i]; g.go = 1.0; g.events.odds = 1.0; for t_: Dictionary in g.others.all: t_.gone = 99.0
			g.me.put(r.road, r.road.lap(o.s - v * 11.0), 0.0, v); g.brain(g.me, 0.9); g.auto = true; g.minds[g.me].use = 0.0; var warned := -1.0; var began := -1.0; var hit := false; var t := 0.0
			while t < 26.0 and not (r.road.gap(o.s, g.me.s) > 20.0 and r.road.gap(o.s, g.me.s) < 200.0):
				t += 1.0 / 60.0; g.me.nitro = 0.0; g.others.all.clear(); g.step(1.0 / 60.0, NONE); g.me.frozen = false; if o.state == "warn" and warned < 0.0: warned = t
				if o.state == "go" and began < 0.0: began = t
				hit = hit or g.me.wrecked > 0.0 and g.me.crash.why in g.events.WHY.values()
			var k: String = o.kind; if not got.has(k): got[k] = [0, 0, 0, 0.0]
			got[k][0] += 1; got[k][1] += int(warned >= 0.0 or began < 0.0); got[k][2] += int(hit); got[k][3] = maxf(got[k][3], t - warned if warned >= 0.0 else 0.0)
	for k: String in got: ok(got[k][1] == got[k][0], "%s: %d of %d warned" % [k, got[k][1], got[k][0]]); ok(got[k][2] * 4 <= got[k][0], "%s: %d of %d crashed" % [k, got[k][2], got[k][0]])
	print("movers ", track, " ", got)
# Both short cuts, there and out again, at three speeds, by hand and by a rival.
func cuts(track: String) -> void:
	fresh(); r.track = track; r.begin("run"); ok(r.road.lanes.size() == 2, "%d short cuts" % r.road.lanes.size()); var o := []
	for i in r.road.lanes.size():
		for skill: float in [0.86, 0.93, 1.0]:
			r.begin("run"); var g: Node3D = r.race; g.go = 1.0; g.events.odds = 0.0; var l: Dictionary = r.road.lanes[i]; g.me.put(r.road, r.road.lap(l.sg - 120.0), 0.0, minf(40.0, r.road.num(r.road.plan, l.sg - 120.0) * 0.9)); g.brain(g.me, skill); g.auto = true; var m: RefCounted = g.minds[g.me]; var t := 0.0; var in_ := 0.0; var walls := {n = 0}; g.told.connect(func(w: String, q: Variant) -> void: walls.n += int(w == "wall" and q[1] > 4.0)); m.asked = i; m.takes = i
			while t < 45.0 and not (in_ > 0.0 and g.me.d < 500.0): t += 1.0 / 60.0; g.others.all.clear(); g.step(1.0 / 60.0, NONE); in_ += 1.0 / 60.0 if g.me.d > 500.0 else 0.0; ok(sane(g.me, g), "lost in the short cut at %.0f, %.2f" % [g.me.s, g.me.d]); if bad > 12: return
			ok(in_ > 1.0, "short cut %d was not taken" % i); ok(t < 44.0, "did not come out of short cut %d: s %.0f d %.1f v %.1f" % [i, g.me.s, g.me.d, g.me.v]); ok(walls.n <= 3 and g.me.wrecked <= 0.0, "%d hard walls in short cut %d" % [walls.n, i]); o.append("%d: %.1f s inside, %d walls, %d m/s" % [i, in_, walls.n, int(g.me.v)])
	print("cuts ", track, " ", o)
# From one road to the next, with everything that belongs to the run.
func cross() -> void:
	fresh(); r.track = "coast"; r.begin("run"); for i in 3:
		var g: Node3D = r.race; var id: String = r.road.id; g.go = 1.0; g.me.total = g.run_from + r.road.len * 1.61; g.me.v = 40.0; g.me.nitro = 0.5; g.me.hurt = 0.4; g.score = 1234.0; g.stage = 4 + i * 4; g.looks[g.me].car.dents.append([Vector3(0.5, 0.5, 2.0), Vector3(0, 0, -1), 0.4, 0.2]); var was: float = g.me.total; var n := 0; while r.race == g and n < 200: n += 1; g.me.hurt = 0.4; r._process(1.0 / 60.0)
		ok(r.race != g and r.road.id != id, "the road after %s does not begin" % id); g = r.race; ok(g.me.total >= was and g.me.total < was + 200.0, "the distance jumps from %.0f to %.0f" % [was, g.me.total]); ok(g.score >= 1234.0 and absf(g.me.hurt - 0.4) < 0.06, "score %.0f, hurt %.2f" % [g.score, g.me.hurt]); ok(g.looks[g.me].car.dents.size() > 0, "the dents are gone"); ok(g.go > 0.0, "it counts down again"); print("cross ", id, " to ", r.road.id, " after ", n, " pictures")
	r.race.me.hurt = 1.0; for i in 400: r._process(1.0 / 60.0)
	ok(r.mode == "over" and r.best.has("run"), "a car that is done does not end the run"); r.since = 2.0; r.menu.at = 0; r.menu.press(); ok(r.mode == "race" and r.key_() == "run" and r.race.me.total < 1.0 and r.race.score == 0.0, "once more does not start afresh")
# The island: every place on it is driven, every car goes, and what you hold is kept.
func roam() -> void:
	fresh(); r.set_process(false); var P: GDScript = load("res://play.gd"); r.ride = "rogue"; r.begin("roam"); var g: Node3D = r.race; var me: RefCounted = g.me; var heard := {}; var ear := func(a: String, _b: Variant) -> void: heard[a] = heard.get(a, 0) + 1
	g.told.connect(ear); ok(g.play != null, "no island"); ok(g.racers.size() == 1 and g.others.all.is_empty(), "you are not alone there")
	var go := func(sec: float, f: Callable) -> void:
		for i in int(sec * 60.0): g.step(1.0 / 60.0, f.call()); ok(sane(me, g), "lost at %.0f, %.0f, height %.1f" % [me.s, me.d, me.y]); if bad > 12: return
	var w := func(x: float, gas: float, stop: float) -> Dictionary: return {x = clampf(x, -1.0, 1.0), gas = gas, stop = stop, brake = stop > 0.04, hand = false, boost = 0, shift = 0}
	# follows a road by its points; how long it took, or 0 when it never got there
	var follow := func(name_: String, back: bool, fast: float, limit: float) -> float:
		var q: Array = g.play.way[name_][3].duplicate(); if back: q.reverse()
		var a: Array = q[0]; var b: Array = q[1]; me.put(r.road, a[1], a[0], 5.0); me.turned = atan2(b[0] - a[0], b[1] - a[1]); me.tell_(); var i := 1; var t := 0.0
		while t < limit and i < q.size():
			while i < q.size() and Vector2(q[i][0] - me.d, q[i][1] - me.s).length() < 7.0 + me.v * 0.25: i += 1
			if i >= q.size(): return t
			var to := Vector2(q[i][0] - me.d, q[i][1] - me.s); var off := wrapf(atan2(to.x, to.y) - me.turned, -PI, PI); var o: Array = q[mini(i + 2, q.size() - 1)]; var on := Vector2(o[0] - me.d, o[1] - me.s); var bend := absf(wrapf(atan2(on.x, on.y) - me.turned, -PI, PI)); var v := clampf(fast * (1.0 - bend * 1.1), 5.5, fast); t += 1.0 / 60.0
			g.step(1.0 / 60.0, w.call(off * 2.6, 0.75 if me.v < v else 0.0, 0.5 if me.v > v + 3.0 else 0.0)); ok(sane(me, g), "lost on %s at %.0f, %.0f" % [name_, me.s, me.d]); if bad > 12: return 0.0
		return 0.0
	for i: int in P.SPOTS.size():
		r.go_to(i); go.call(1.0, func() -> Dictionary: return w.call(0.0, 0.6, 0.0)); ok(me.wrecked <= 0.0 and me.v > 2.0 and not me.air, "%s: the car does not drive off, %.1f m/s" % [P.SPOTS[i][0], me.v])
	r.go_to(0); go.call(24.0, func() -> Dictionary: return w.call(-me.turned * 3.0, 1.0, 0.0)); ok(r.best.get("speed", 0.0) > 55.0 and r.best.get("dash_100", 0.0) > 2.0, "the runway tells no speed: %s" % [r.best]); var speed: float = r.best.get("speed", 0.0)
	for lane in 3:
		var d: float = P.LANES[lane]
		var row: Array = r.road.cones.filter(func(q: Array) -> bool: return int(q[2]) == lane).map(func(q: Array) -> float: return q[1]); row.sort(); r.go_to(1); me.put(r.road, P.START - 16.0, d + 2.2, 8.0); me.turned = 0.0; me.tell_(); var t := 0.0
		while me.s < P.END + 6.0 and t < 90.0: t += 1.0 / 60.0; var n := row.filter(func(s: float) -> bool: return s < me.s + 5.0).size(); var x: float = d + (2.6 if n % 2 == 0 else -2.6); g.step(1.0 / 60.0, w.call((clampf((x - me.d) * 0.17, -0.75, 0.75) - me.turned) * 4.0, 0.6 if me.v < 10.5 else 0.0, 0.0))
		ok(r.best.get("slalom_%d" % lane, 0.0) > 5.0, "row %d of the slalom has no time after %.0f s" % [lane, t])
	r.go_to(6); go.call(8.0, func() -> Dictionary: return w.call((clampf((252.0 - me.d) * 0.03, -0.3, 0.3) - me.turned) * 3.0, 1.0, 0.0)); ok(r.best.get("jump", 0.0) > 22.0 and me.s > 1540.0 and me.y > 2.0, "the bridge: %.0f m far, at %.0f" % [r.best.get("jump", 0.0), me.s])
	r.go_to(6); go.call(20.0, func() -> Dictionary: return w.call((clampf((252.0 - me.d) * 0.03, -0.3, 0.3) - me.turned) * 3.0, 0.25 if me.v < 12.0 else 0.0, 0.0)); ok(heard.has("dive"), "too slow over the gap is not wet"); go.call(3.0, func() -> Dictionary: return w.call(0.0, 0.0, 0.0)); ok(me.y > 1.0 and me.wrecked <= 0.0, "it stays in the water, height %.1f" % me.y)
	var up: float = follow.call("pass", false, 17.0, 150.0); ok(up > 30.0, "nobody gets up the pass, stuck at %.0f, %.0f" % [me.s, me.d]); go.call(1.0, func() -> Dictionary: return w.call(0.0, 0.3, 0.0)); ok(r.best.get("climb", 0.0) > 20.0, "the pass has no time")
	for q: Array in [["north side", false, 17.0], ["rally", false, 13.0], ["snake", false, 16.0], ["bowl road", false, 18.0]]:
		if not g.play.way.has(q[0]): continue
		ok(follow.call(q[0], q[1], q[2], 240.0) > 5.0, "%s cannot be driven, stuck at %.0f, %.0f, height %.1f" % [q[0], me.s, me.d, me.y])
	# the pause: another place, the other set-up, another car on the same spot
	r.go_to(4); go.call(0.5, func() -> Dictionary: return w.call(0.0, 0.3, 0.0)); r.set_process(true); r.pause(); ok(r.menu.name() == "pause" and r.menu.rows.any(func(q: Dictionary) -> bool: return q.key == "spots"), "the pause does not know the island"); var was: bool = r.set_.loose; r.menu.at = 3; r.menu.press(); ok(r.set_.loose != was, "the set-up does not change"); r.menu.press(); ok(r.set_.loose == was, "the set-up does not change back")
	r.menu.at = 1; r.menu.press(); ok(r.menu.name() == "spots" and r.menu.rows.size() == P.SPOTS.size(), "no places"); r.menu.at = 8; r.menu.press(); ok(r.mode == "race" and absf(me.s - P.SPOTS[8][2]) < 5.0, "it does not go there, but to %.0f" % me.s)
	for id: String in r.shop.ALL:
		r.pause(); r.menu.at = 2; r.menu.press(); ok(r.menu.name() == "rides", "no cars to choose from"); r.menu.at = r.shop.ALL.find(id); var s0: float = r.race.me.s; r.menu.press(); g = r.race; me = g.me; ok(r.mode == "race" and r.ride == id and absf(me.s - s0) < 3.0 and g.play != null, "%s does not stand where you were" % id); for i in 90: g.step(1.0 / 60.0, w.call(0.0, 1.0, 0.0))
		ok(sane(me, g) and me.v > 4.0, "%s does not move: %.1f" % [id, me.v]); r.go_to(0)
	r.keep_save(); var f := ConfigFile.new(); f.load(r.SAVE); ok(f.get_value("best", "speed", 0.0) >= speed and f.get_value("play", "ride", "") == r.shop.ALL[-1], "what you hold there is not kept"); var sh: RefCounted = load("res://shop.gd").new(); sh.cash = 20000; ok(sh.buy_car("kaito") and sh.cash == 2000 and not sh.buy_car("lumen") and not sh.buy_car("onyx"), "the car trade is wrong"); var f2 := ConfigFile.new(); sh.keep(f2); var sh2: RefCounted = load("res://shop.gd").new(); sh2.read(f2); ok(sh2.has("kaito") and not sh2.has("lumen"), "a car you bought is not kept"); ok(not r.shop.has("onyx") if not "onyx" in r.shop.YOURS else true, "a car from the island is yours at home")
	print("roam ", r.best, ", up the pass in %.0f s" % up)
func pages() -> void:
	var Sg := load("res://signs.gd"); for q: Array in [["DualSense Wireless Controller", 0, "sony"], ["PS4 Controller", 0, "sony"], ["Wireless Controller", 1356, "sony"], ["Nintendo Switch Pro Controller", 0, "nintendo"], ["Joy-Con (L/R)", 0, "nintendo"], ["Xbox Series X Controller", 0, "xbox"], ["USB Gamepad", 0, "xbox"], ["", 0, "xbox"]]: ok(Sg.of(q[0], q[1]) == q[2], "%s is taken for %s" % [q[0], Sg.of(q[0], q[1])])
	Sg.maker = "sony"; ok(Sg.say("A or R1") == "\u2715 or R1" and Sg.say("Back, held") == "SHARE, held", "wrong names: %s, %s" % [Sg.say("A or R1"), Sg.say("Back, held")]); Sg.maker = "nintendo"; ok(Sg.say("B or X") == "A or Y", "wrong names: " + Sg.say("B or X")); Sg.maker = "xbox"; ok(Sg.say("R1 and L1") == "RB and LB", "wrong names"); ok(load("res://kit.gd").plain().has_char(0x2715) or load("res://kit.gd").plain().fallbacks.size() > 0, "no shapes")
	fresh(); var m: RefCounted = r.menu
	for p: String in ["main", "drives", "tracks", "levels", "school", "garage", "cars", "parts", "colours", "rivals", "beats", "guide", "options", "leave", "pause", "over", "spots", "rides", "police", "pair", "net", "stranger"]:
		m.open(p); for w: float in [1660.0, 1728.0, 1920.0, 2560.0]:
			var a: Array = m.rects(w); ok(a.size() == m.rows.size(), p + ": rows and places differ"); for i in a.size(): ok(Rect2(0, 0, w, 1080).encloses(a[i]), "%s: row %d is off the screen at %d" % [p, i, int(w)]); for j in range(i + 1, a.size()): ok(not a[i].grow(-1.0).intersects(a[j].grow(-1.0)), "%s: rows %d and %d touch" % [p, i, j])
			var seen := {0: true}; var open_: Array = [0]
			while not open_.is_empty(): var i: int = open_.pop_back(); for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: var n: int = m.near(i, d, w); if not seen.has(n): seen[n] = true; open_.append(n)
			ok(seen.size() == a.size(), "%s: %d of %d can be reached" % [p, seen.size(), a.size()])
	var purse: Array = [r.shop.cash, r.shop.cars.duplicate()]; r.shop.cash = 0; m.open("main"); m.go("garage"); m.go("cars"); m.at = r.shop.ALL.find("lumen"); m.press(); ok(not r.shop.has("lumen") and m.name() == "cars", "a car sold for nothing"); r.shop.cash = 200000
	m.at = r.shop.ALL.find("onyx"); m.press(); ok(m.name() == "rivals" and not r.shop.has("onyx"), "a car you must win does not lead to its driver"); for e: Dictionary in r.shop.RIVALS: r.shop.cars.append(e.car)
	for id: String in r.shop.ALL:
		m.open("main"); m.go("garage"); m.go("cars"); r.showroom(0.02); m.at = r.shop.ALL.find(id); m.press()
		for i in 12: r.showroom(0.02)
		ok(r.look.car == id and r.den.car.look.car == id, id + " cannot be chosen")
	r.shop.cash = purse[0]; r.shop.cars = purse[1]; m.open("main"); m.go("garage"); m.go("colours")
	for i in m.rows.size(): if m.rows[i].key in ["paint", "livery", "mark"]: m.at = i; m.press(); ok(r.look[m.rows[i].key] == m.rows[i].n, "colour not taken")
	m.open("main"); r.showroom(0.02); ok(r.den == null and r.world.visible and r.stand.look.mark == r.look.mark, "the road does not come back after the garage")
	# The car in the menu has its own colour on every line, the police too, and before as after a new coat: a strong light laid over it makes the paint pale and the tyres grey.
	r.back_now(); var tint: Variant = null
	for coat in 2:
		if coat == 1: r.redress()
		for page: String in ["main", "police"]:
			m.open(page); for i in m.rows.size():
				m.at = i; for j in 40:
					r.showroom(0.05); var c: Vector3 = r.stand.mat.get_shader_parameter("near_col"); if tint == null: tint = c
					ok(c.is_equal_approx(tint) and c[c.max_axis_index()] < 0.5 and c[c.max_axis_index()] - c[c.min_axis_index()] < 0.1, "the menu colours the car %s on %s" % [c, m.rows[i].key])
		ok(is_equal_approx(r.stand.mat.get_shader_parameter("gain"), r.world.look.gain), "the car in the menu shines more than on the road")
	m.open("options"); for i in m.rows.size(): m.at = i; for j in 3: m.press()
	for k: String in ["race", "clean", "run", "time"]:
		for t: Array in m.TRACKS:
			r.back_now(); m.open("main"); if k != "run": m.go("drives")
			for i in m.rows.size(): if m.rows[i].key == k: m.at = i; m.press(); break
			for i in m.rows.size(): if m.rows[i].get("id") == t[0]: m.at = i; m.press(); break
			if k in ["race", "clean"]: ok(m.name() == "levels", "no difficulty page"); m.press()
			ok(r.mode == "race" and r.key_() == k and r.track == t[0] and r.road.id == t[0], "%s on %s did not start" % [k, t[0]]); for i in 40: r._process(0.033)
			r.pause(); m.press(); ok(r.mode == "race", "pause does not end"); r.pause(); for i in m.rows.size(): if m.rows[i].key == "quit": m.at = i; m.press(); break
			ok(r.mode == "menu" and r.race == null, "back to the menu failed")
	r.track = "neon"; r.begin("race"); r.race.brain(r.race.me, 1.0); r.race.auto = true; r.race.laps = 1; var n := 0; while r.mode == "race" and n < 9000: n += 1; r._process(1.0 / 60.0)
	ok(r.mode == "over", "no results after the finish"); r.since = 2.0; m.at = 1; m.press(); ok(r.track == "hollow" and r.mode == "race", "next track"); r.over(); r.since = 2.0; m.at = 2; m.press(); ok(r.mode == "menu", "menu after the results")
	r.back_now(); var gone := {n = 0}; r.launcher = {home = func() -> void: gone.n += 1}; m.open("main"); m.back(); ok(m.name() == "leave", "no question before leaving"); m.at = 1; m.press(); ok(gone.n == 1, "leaving does not go home")
	for f: String in DirAccess.get_files_at("res://"): if f.ends_with(".gd") and not f.begins_with("check"): var s := FileAccess.get_file_as_string("res://" + f); ok(not "_STICK\n" in s and not "JOY_BUTTON_LEFT_STICK" in s and not "JOY_BUTTON_RIGHT_STICK" in s, f + " uses a stick press")
# Money, parts, rivals: what costs what, what it does, who gives up their car, and that none of it is lost.
func garage() -> void:
	fresh(); var s: RefCounted = r.shop; var m: RefCounted = r.menu; ok(s.cars.size() == s.YOURS.size() and not s.has("lumen") and not s.has("onyx"), "a new player has %s" % [s.cars]); s.cash = 100000
	for id: String in s.ALL:
		var a: Dictionary = s.spec(id); ok(FileAccess.file_exists("res://cars/%s.txt" % id) and m.NAMES.has(id), id + " is not there")
		for p: Array in s.PARTS:
			var b: Dictionary = s.tuned(id, {p[0]: 3}); var n := 0; for k: String in b: n += int(not is_equal_approx(b[k], a[k]) if b[k] is float else b[k] != a[k])
			ok(n >= 1, "%s does nothing for %s" % [p[0], id]); ok(b.kg <= a.kg and b.hp >= a.hp and b.grip >= a.grip and b.top >= a.top, p[0] + " makes the car worse")
	r.look.car = "wasp"; m.open("main"); m.go("garage"); m.go("parts"); r.showroom(0.02); var was: int = s.cash; m.at = 0; for i in 4: m.press()
	ok(s.step("wasp", "engine") == 3 and s.cash == was - 24000, "three engines cost %d" % (was - s.cash)); s.cash = 10; m.at = 1; m.press(); ok(s.step("wasp", "gears") == 0 and s.cash == 10, "bought without money")
	m.open("main"); m.go("garage"); m.go("cars"); m.at = s.ALL.find("rogue"); m.press()
	ok(r.look.car == "wasp" and m.name() == "rivals" and m.at == 2, "somebody else's car leads to its owner"); m.press(); ok(r.mode == "menu", "Kira races before her turn"); m.at = 0; m.press(); var g: Node3D = r.race
	ok(r.mode == "race" and g.racers.size() == 2 and g.racers[0].name == "JUNO" and g.looks[g.racers[0]].car.look.car == "comet" and r.den == null and r.world.visible, "Juno does not come"); ok(g.me.spec.hp > 290.0, "the engine that was paid for is not in the car: %.0f hp" % g.me.spec.hp)
	g.me.done = true; g.me.place = 2; r.over(); ok(not s.has("comet") and s.cash == 610, "a lost race: %d" % s.cash); r.since = 2.0; m.at = 0; m.press(); ok(r.foe == 0 and r.race.racers.size() == 2, "once more is a different race")
	r.race.me.done = true; r.race.me.place = 1; r.over(); ok(s.has("comet") and s.cash == 5610 and r.prize_car == "comet" and s.open_(1) and not s.open_(2), "a won race: %d %s" % [s.cash, s.cars]); r.since = 2.0; m.at = 1; m.press(); ok(m.name() == "garage" and r.foe == 0, "from the race to the garage")
	r.begin("run"); ok(r.foe == -1 and r.race.racers.size() == 1, "a rival in the run"); r.race.me.total = 10000.0; r.race.score = 3000.0; r.race.felled = 2; r.over(); ok(s.paid() == 3400 + 100 + 400, "the run paid %d" % s.paid()); var c: int = s.cash
	r.keep_save(); r.free(); fresh(); s = r.shop; ok(s.cash == c and s.has("comet") and s.step("wasp", "engine") == 3 and s.beaten == ["juno"], "the garage was not kept: %d %s %s" % [s.cash, s.cars, s.fitted])
	var f := FileAccess.open("user://redline.cfg", FileAccess.WRITE); f.store_string("[car]\ncar=\"onyx\"\n[garage]\ncash=-40\nbeaten=[3, \"me\"]\nfitted={\"onyx\": {\"engine\": 3}, \"mako\": {\"engine\": 99, \"wings\": 3}, 4: 4}\n"); f.close(); fresh(); s = r.shop; ok(s.cash == 0 and s.beaten.is_empty() and r.look.car == "vesper" and s.step("mako", "engine") == 3 and s.fitted.keys() == ["mako"], "a garage that cannot be: %d %s %s" % [s.cash, s.beaten, s.fitted]); print("garage, a run pays ", c)
func keep() -> void:
	var f := FileAccess.open("user://redline.cfg", FileAccess.WRITE); f.store_string("[set]\nsound=9000\nline=77\npolice=\"yes\"\n[car]\ncar=\"../../x\"\npaint=-4\nmark=400\n[play]\ntrack=\"moon\"\nlevel=9\nwins=-3\n[best]\nrace_coast=nan\nrun=inf\ntime_neon=\"a\"\n"); f.close(); fresh()
	ok(r.set_.sound == 100 and r.set_.line == 2 and r.set_.police is bool, "settings taken as they were"); ok(r.look.car == "vesper" and r.look.paint == 0 and r.look.mark == 11, "car taken as it was"); ok(r.track == "coast" and r.level == 2 and r.wins == 0 and r.best.is_empty(), "play taken as it was")
	r.look = {car = "wasp", paint = 3, livery = 4, mark = 2}; r.best["time_neon"] = 52.5; r.best["run"] = 8120.0; r.wins = 2; r.set_.view = 1; r.keep_save(); r.free(); fresh(); ok(r.look == {car = "wasp", paint = 3, livery = 4, mark = 2} and r.best == {"time_neon": 52.5, "run": 8120.0} and r.wins == 2 and r.set_.view == 1, "not everything came back: %s %s" % [r.look, r.best])
	var b: RefCounted = r.Box.new(); b.begin("run on coast"); b.beat(3.5); b.note("wreck"); var c: RefCounted = r.Box.new(); ok(c.wake() and c.found.begins_with("run on coast, wreck, 3 s"), "the black box says: " + c.found); ok(not r.Box.new().wake(), "the black box tells it twice"); b.begin("race on neon"); b.close(); ok(not r.Box.new().wake(), "a race that ended well is told as a crash")
	ok(JSON.parse_string(FileAccess.get_file_as_string("res://game.json")).build == float(r.Box.BUILD), "the black box does not know its build")
	f = FileAccess.open(r.Box.FILE, FileAccess.WRITE); f.store_string("race on coast, driving, 4 s, picture 1, build 8"); f.close(); ok(not r.Box.new().wake(), "an old build's crash is held against this one")
	r.set_.safe = 2; r.keep_save(); r.free(); fresh(); ok(r.set_.safe == 2, "the simpler picture is not kept"); f = FileAccess.open("user://redline.cfg", FileAccess.READ); var t := f.get_as_text().replace("build=%d" % r.Box.BUILD, "build=8"); f.close(); f = FileAccess.open("user://redline.cfg", FileAccess.WRITE); f.store_string(t); f.close(); fresh(); ok(r.set_.safe == 0, "the simpler picture of an old build stays"); r.keep_save()
# Passing close by counts, whichever way the other one drives; passing with room to spare does not.
func close() -> void:
	fresh(); r.track = "coast"
	for q: Array in [[2.2, 1.0, 1], [2.2, -1.0, 1], [2.8, 1.0, 1], [2.8, -1.0, 1], [3.6, 1.0, 0], [3.6, -1.0, 0]]:
		r.begin("run"); r.set_process(false); var g: Node3D = r.race; g.go = 1.0; g.events.odds = 0.0; g.me.put(r.road, 60.0, -3.0, 45.0); var o: Dictionary = g.others.all.filter(func(x: Dictionary) -> bool: return not g.others.big(x.kind))[0]; g.others.all.assign([o]); o.dir = q[1]; o.s = r.road.lap(g.me.s + (70.0 if q[1] > 0.0 else 220.0)); o.v = 20.0; o.want = 20.0; o.seen = false; var said := []; g.told.connect(func(w: String, m: Variant) -> void: if w == "close": said.append(m))
		o.home = -3.0 + q[0]; o.to = o.home
		for i in 240: o.d = o.home; g.me.d = -3.0; g.step(1.0 / 60.0, {x = 0.0, gas = 0.6, stop = 0.0, brake = false, boost = 0})
		ok(g.near_miss == q[2], "%.1f m beside a car that %s: %d near misses" % [q[0], "drives ahead" if q[1] > 0.0 else "comes towards you", g.near_miss]); ok(said.size() == q[2] and (said.is_empty() or said[0][0] == (q[1] < 0.0)), "told %s" % [said])
# What the street puts in the way of a run: cones pay, concrete stops you, there is always a way past, and the others drive round it.
# The service lane: found on every road, mends who is slow, not who is fast, is gone afterwards, and nobody of the traffic drives through it.
func service() -> void:
	for t: String in ["coast", "canyon", "neon", "hollow", "works"]:
		for fast: float in [14.0, 45.0]:
			fresh(); r.track = t; r.begin("run"); r.set_process(false); var g: Node3D = r.race; var f: Node3D = g.fix; g.go = 1.0; g.events.odds = 0.0; g.law_.calm = 1e9; g.drama.due = 1e9; g.way.front = 1e9; var at := 0.0; var found := 0; var where := -1.0
			while at < r.road.len: found += int(f.fits(at)); where = at if where < 0.0 and f.fits(at) else where; at += 25.0
			ok(found > 3, "%s: only %d places for a service lane" % [t, found]); if where < 0.0: continue
			f.open(where); g.me.hurt = 0.7; g.me.put(r.road, r.road.lap(where - 130.0), f.d, fast); var c := 0.0; var inside_ := 0
			while c < 40.0 and f.ahead() > -60.0:
				c += 1.0 / 60.0; g.step(1.0 / 60.0, {x = clampf((f.d - g.me.d) * 0.25 - g.me.turned * 2.0, -1.0, 1.0), gas = 0.6 if g.me.v < fast else 0.0, stop = 0.2 if g.me.v > fast + 1.0 else 0.0, brake = false, boost = 0})
				for q: Dictionary in g.others.all: if q.gone <= 0.0 and absf(q.d - f.d) < 1.6 and r.road.gap(f.s, q.s) > 5.0 and r.road.gap(f.s, q.s) < f.LONG: inside_ += 1
			print("service on %s at %d m/s: %d places, damage 0.70 to %.2f, others in the lane %d" % [t, int(fast), found, g.me.hurt, inside_]); ok(g.me.hurt < 0.35 if fast < 20.0 else g.me.hurt > 0.6, "%s at %d m/s: damage left %.2f" % [t, int(fast), g.me.hurt]); ok(inside_ < 40, "%s: traffic in the service lane" % t)
			for i in 900: g.step(1.0 / 60.0, NONE.merged({gas = 1.0}, true)); g.me.hurt = 0.0
			ok(not f.on or f.ahead() > 0.0, "%s: the service lane stays" % t)
# However it ended up: a moment later it stands or drives the right way round.
func facing() -> void:
	for t: String in ["neon", "works", "hollow"]:
		fresh(); r.track = t; r.begin("run"); r.set_process(false); var g: Node3D = r.race; g.go = 1.0; g.events.odds = 0.0; g.law_.calm = 1e9; g.drama.due = 1e9; for q: Dictionary in g.others.all: q.node.visible = true
		var late := 0.0; var wrong := 0
		for i in 24:
			var a: float = -PI + i * TAU / 24.0; var me: RefCounted = g.me; me.put(r.road, 200.0 + i * 70.0, 0.0, 9.0); me.turned = a; me.tell_(); me.hurt = 0.0; var c := 0.0; var bad_ := 0.0
			while c < 4.0:
				c += 1.0 / 60.0; g.step(1.0 / 60.0, NONE.merged({gas = 0.8, x = -signf(me.turned) if absf(me.turned) > 0.7 else clampf(-me.turned * 2.0 - me.r * 0.3, -1.0, 1.0), hand = absf(me.turned) > 0.7 and me.v < 11.0, stop = 1.0 if me.v >= 11.0 and absf(me.turned) > 0.7 else 0.0}, true)); me.hurt = 0.0;          # nobody puts it back: whoever drives turns it round
				bad_ = c if me.wrecked <= 0.0 and absf(me.turned) > 1.6 else bad_
			late = maxf(late, bad_)
			me.put(r.road, 200.0 + i * 70.0, 0.0, 22.0 + i); me.ghost = 0.0; me.wreck(Vector3(0, 1.5 + i % 4, 0), "check", null, Vector3(randf_range(-1, 1), randf_range(-5, 5), randf_range(-5, 5))); c = 0.0
			while c < 8.0 and me.wrecked > 0.0: c += 1.0 / 60.0; g.step(1.0 / 60.0, NONE); me.hurt = 0.0
			wrong += int(me.wrecked > 0.0 or absf(me.turned) > 0.95)
		print("%s: turned round by hand it takes %.1f s at most; after 24 wrecks %d times not the right way round" % [t, late, wrong]); ok(late < 3.0 and wrong == 0, "%s: left standing the wrong way round (%.1f s, %d)" % [t, late, wrong])
# A drive in the fifth kilometre: is there always a line through what lies and drives there?
const ROWS := 16; const STEP := 5.5
# Everything where it will be when you get there, at the speed you have (never more than 34 m/s). Can you steer through it? Gives back how far you get.
func line_(g: Node3D, own: Array) -> float:
	var road: RefCounted = g.road; var me: RefCounted = g.me; var H: float = road.half + 0.35; var fast := clampf(me.v, 14.0, 34.0); var slope := clampf(5.0 / fast, 0.15, 0.36); var n := int(H * 2.0 / 0.4) + 1; var on := PackedByteArray(); on.resize(n)
	for i in n: on[i] = int(absf(-H + i * 0.4 - clampf(me.d, 0.9 - H, H - 0.9)) < 1.3)
	for row in range(1, ROWS):
		var ahead := row * STEP; var when := ahead / fast; var at: float = road.lap(me.s + ahead); var bits: Array = []
		for h: Dictionary in g.hazards:
			if h.get("soft", false): continue
			var hs: float = road.gap(at, h.s) + h.get("u", 0.0) * when; if absf(hs) > h.long * 0.5 + 2.6: continue
			var mv: float = h.get("v", 0.0) * minf(when, 0.6); bits.append([minf(h.d0, h.d0 + mv), maxf(h.d1, h.d1 + mv), h.get("why", "?")])
		for t: Dictionary in g.others.all:
			if t.has("ride"): continue
			var big_: bool = g.others.big(t.kind); var q: float = road.gap(at, t.s) + (t.v * t.dir * when if t.gone <= 0.0 else 0.0); if absf(q) > (4.8 if not big_ else 7.6): continue
			var w: float = (1.0 if not big_ else 1.3) if t.gone <= 0.0 else 1.6; bits.append([t.d - w, t.d + w, "wreck" if t.gone > 0.0 else "stalled" if t.has("stalled") else ("bus" if big_ else "car") + (" coming" if t.dir < 0.0 else " slow" if t.v < 10.0 else "")])
		for c: RefCounted in g.cops: if absf(road.gap(at, c.s) + c.v * when) < 4.6 and c.v < me.v - 5.0: bits.append([c.d - 1.1, c.d + 1.1, "police"])
		var next := PackedByteArray(); next.resize(n); var any := false; var reach := int(ceil(slope * STEP / 0.4))
		for i in n:
			var d := -H + i * 0.4; var shut := false
			for b: Array in bits: if d > b[0] - 1.05 and d < b[1] + 1.05: shut = true; break
			if shut: continue
			for k in range(maxi(0, i - reach), mini(n, i + reach + 1)): if on[k]: next[i] = 1; any = true; break
		for b: Array in bits: if not own.has(b[2]): own.append(b[2])
		if not any: return ahead
		on = next
	own.clear(); return 999.0
func room(track: String) -> void:
	var n := 0; var worst := 0.0; var what := []; var km := 0.0
	for k in 2:
		fresh(); r.track = track; r.begin("run"); r.set_process(false); var g: Node3D = r.race; g.go = 1.0; g.brain(g.me, 0.88); g.auto = true; g.me.total = 4030.0; g.way.front = 4300.0; g.stage = 5; g.harder(); var t := 0.0; var jam := 0.0; var last_ := []
		while t < 70.0:
			t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE); g.me.frozen = false; g.me.hurt = 0.0; g.me.spent = false; if int(t * 60.0) % 12 or g.me.d > 500.0 or g.me.wrecked > 0.0: continue
			var own := []
			if line_(g, own) < 900.0: jam += 0.2; last_ = own; continue
			worst = maxf(worst, jam)
			if jam >= 0.6: n += int(not last_ in [["Hit by a train"], ["Hit by a tram"]]); what.append(last_)          # a crossing with its lights on closes the road for a moment, that is what it is for
			jam = 0.0
		km += (g.me.total - 4030.0) / 1000.0
	print("%s: %.1f km, %d times no line through, %.1f s at worst %s" % [track, km, n, worst, what]); ok(n <= 1 and worst < 2.1, "no way through: %d times, %.1f s" % [n, worst])
func street() -> void:
	fresh(); var heard := {}; var still := {x = 0.0, gas = 0.6, stop = 0.0, brake = false, boost = 0}
	for track: String in ["coast", "canyon", "neon", "hollow", "works"]:
		r.track = track; r.begin("run"); r.set_process(false); var g: Node3D = r.race; var w: Node3D = g.way; g.go = 1.0; g.events.odds = 0.0; g.told.connect(func(k: String, _m: Variant) -> void: heard[k] = heard.get(k, 0) + 1); w.load_wait = 1e9; w.front = 1e9; w.next_eye = 1e9; g.me.total = 100.0; g.me.put(r.road, 100.0, 0.0, 44.0)
		for t: Dictionary in g.others.all: t.s = r.road.lap(1600.0 + t.s * 0.2)
		heard.clear(); w.lines = 1; for i in 9: w.put_cone(160.0 + i * 8.0, 2.0, 1, 9)
		w.camera(300.0, 1.0); var was: float = g.score; var t := 0.0
		while t < 6.0 and g.me.total < 320.0: t += 1.0 / 60.0; g.me.d = 2.0; g.me.turned = 0.0; g.step(1.0 / 60.0, still)
		ok(heard.get("cone", 0) == 9 and heard.get("all_cones", 0) == 1, "%s: %d cones of 9, all of them %d times" % [track, heard.get("cone", 0), heard.get("all_cones", 0)]); ok(heard.get("caught", 0) == 1, "%s: the camera flashed %d times" % [track, heard.get("caught", 0)]); ok(g.score - was > 900.0, "%s: only %d points" % [track, g.score - was]); ok(g.me.v > 38.0, "%s: cones slow you to %.1f" % [track, g.me.v]); ok(g.me.hurt < 0.05, "%s: cones hurt the car" % track)
		# concrete
		g.me.s = r.road.lap(g.me.s); w.works(g.me.total + 60.0, 3.8, 4); w.chain = 4; w.chain_t = 6.0; t = 0.0
		while t < 6.0 and g.me.wrecked <= 0.0: t += 1.0 / 60.0; g.me.d = 3.8; g.me.turned = 0.0; g.step(1.0 / 60.0, still)
		ok(g.me.wrecked > 0.0 and g.me.crash.why == "Into the roadworks", "%s: through the concrete" % track); g.step(1.0 / 60.0, still); ok(w.chain == 0, "a crash leaves the chain")
		# a long way of it, at the hardest: two that close opposite sides leave room to change over
		r.begin("run"); g = r.race; w = g.way; g.stage = 12; g.go = 1.0; var shut := []; var kinds := {}; var lost := 0
		for i in 120:
			w.lay(); for o: Dictionary in w.things: kinds[o.kind] = true; if o.kind in ["works", "stall"]: if not shut.any(func(q: Array) -> bool: return absf(q[0] - o.m) < 0.5): shut.append([o.m, o.d, 1.72 if o.kind == "works" else 1.23])
			if w.things.size() > 160: for o: Dictionary in w.things.duplicate(): w.gone(o); for q: Dictionary in g.others.all: q.erase("stalled")
			for o: Dictionary in w.things: if absf(o.d) > r.road.half + 4.0 or not is_finite(o.d): lost += 1
		shut.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); ok(lost == 0, "%d things beside the road" % lost); ok(shut.size() > 1, "only %d things in the way" % shut.size())
		for i in shut.size():
			var q: Array = shut[i]; var room: float = maxf(r.road.half - (q[1] + q[2]), q[1] - q[2] + r.road.half); ok(room > 5.0, "%s: only %.1f m to go past" % [track, room])
			if i > 0 and signf(shut[i - 1][1]) != signf(q[1]): ok(q[0] - shut[i - 1][0] > 45.0, "%s: %.0f m to change sides" % [track, q[0] - shut[i - 1][0]])
		# the others go round
		r.begin("run"); g = r.race; w = g.way; g.go = 1.0; g.events.odds = 0.0; w.front = 1e9; w.next_eye = 1e9; w.load_wait = 1e9; g.me.total = 100.0; g.me.put(r.road, 100.0, 0.0, 0.0); g.me.frozen = true
		for o: Dictionary in g.others.all: o.s = r.road.lap(900.0 + g.others.all.find(o) * 60.0); o.dir = 1.0
		w.works(330.0, 4.0, 4); w.stall(520.0, 4.0); var a: Dictionary = g.others.all.filter(func(o: Dictionary) -> bool: return not o.has("stalled"))[0]; a.s = 230.0; a.d = 4.0; a.home = 4.0; a.to = 4.0; a.v = 22.0; a.want = 22.0; t = 0.0
		while t < 30.0 and r.road.gap(100.0, a.s) < 480.0: t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE); if a.gone > 0.0: break
		ok(a.gone <= 0.0 and t < 28.0, "%s: a van is stuck behind the roadworks (%.0f s, at %.0f m)" % [track, t, a.s])
		print("street ", track, " ", kinds.keys(), " ", shut.size(), " in the way")
# Whoever races you to the next gate: built before the start, never drawn before his time, whole again the second time, and no hitch when he turns up.
func sprint() -> void:
	fresh(); r.track = "canyon"; r.begin("run"); r.set_process(false); var g: Node3D = r.race; g.go = 1.0; g.brain(g.me, 0.9); g.auto = true; g.events.odds = 0.0; var node: Node3D = g.looks[g.rival].car
	for i in 60: g.step(1.0 / 60.0, NONE); g.draw(1.0 / 60.0)
	ok(not node.visible and not g.racers.has(g.rival), "he is there before his time")
	for turn in 2:
		var t0 := Time.get_ticks_usec(); g.challenge(); var took := (Time.get_ticks_usec() - t0) / 1000.0; ok(took < 6.0, "turning up costs %.1f ms" % took); print("sprint turning up costs %.2f ms" % took)
		g.step(1.0 / 60.0, NONE); g.draw(1.0 / 60.0); ok(node.visible, "he is not drawn"); ok(node.dents.is_empty() and node.lost == 0 and g.rival.wrecked <= 0.0 and g.rival.hurt == 0.0, "he turns up with last time's damage"); var gap: float = r.road.gap(g.me.s, g.rival.s); ok(gap < -60.0 and gap > -130.0, "he turns up %d m away" % int(gap))
		for i in 120: g.step(1.0 / 60.0, NONE); g.draw(1.0 / 60.0)
		node.lost = 3; g.rival.wreck(Vector3(0, 2, 0), "Into the wall", null, Vector3.ZERO); for i in 30: g.step(1.0 / 60.0, NONE); g.draw(1.0 / 60.0)
		ok(g.sprint_to == 0, "the sprint goes on although he has crashed"); var t := 0.0
		while g.sprint != null and t < 60.0: t += 1.0 / 60.0; g.me.hurt = 0.0; g.step(1.0 / 60.0, NONE); g.draw(1.0 / 60.0); if g.sprint != null and t > 5.0: g.rival.s = r.road.lap(g.me.s - 200.0)
		g.step(1.0 / 60.0, NONE); g.draw(1.0 / 60.0); ok(g.sprint == null and not node.visible and not g.racers.has(g.rival), "he never leaves")
# ---- sliding: somebody with a slow hand drives the pass
var turn := 0.0; var hist: Array = []
func slider(road: RefCounted, c: RefCounted) -> Dictionary:
	var w = {x = 0.0, gas = 1.0, stop = 0.0, brake = false, hand = false, boost = 0}; var v = maxf(c.v, 6.0)
	# the next bend worth sliding through, and how fast everything up to there can be taken
	var side := 0.0; var at := 999.0; var q := 0.0; var vt := 99.0
	while q < v * 2.2 + 12.0:
		var k: float = road.num(road.k, c.s + q); if at > 900.0 and absf(k) > 1.0 / 95.0: at = q; side = signf(k)
		vt = minf(vt, sqrt(9.4 / maxf(absf(k), 0.003) + 2.0 * 5.0 * maxf(0.0, q - 4.0))); q += 3.0
	var sl: float = c.slip; var to: float = road.num(road.best, c.s + 4.0 + v * 0.5) * 0.45; var e: float = to - c.d; var path: float = atan2(e, 6.0 + v * 0.55) - c.psi; var bent: float = road.num(road.k, c.s + v * 0.22)
	var kd: float = bent + path * 1.6 / v          # how bent my way should be
	if side != 0.0 and at < v * 0.95: turn = side
	elif side == 0.0 or at > v * 1.3: turn = 0.0
	if turn == 0.0:
		w.x = clampf(kd * v * v / 12.0, -1, 1) if absf(sl) < 0.2 else clampf(-sl * 1.6, -1, 1); w.gas = clampf((vt - c.v) * 0.4, 0, 1); w.stop = clampf((c.v - vt) * 0.25, 0, 0.8)
	elif sl * turn < 0.22 and (absf(c.d) > 4.6 or c.d * turn > 2.6):
		w.x = clampf(kd * v * v / 12.0, -1, 1); w.gas = clampf((vt - c.v) * 0.4, 0, 1); w.stop = clampf((c.v - vt) * 0.25, 0, 0.8)
	elif sl * turn < 0.22:
		w.x = turn if c.v > 11.0 else clampf(kd * v * v / 12.0, -1, 1); w.gas = 1.0 if c.v < vt + 1.0 else 0.3; w.hand = c.v > 11.0 and sl * turn < 0.10 and at < v * 0.7; w.stop = clampf((c.v - vt - 1.0) * 0.2, 0, 0.5) if not w.hand else 0.0
	else:
		var over: float = c.v - vt; var wide: float = (kd - bent) * turn * 40.0; w.x = clampf(turn * ((0.35 if bent * turn > 0.008 else -0.5) + clampf(wide, -0.6, 0.6) + clampf(over, 0.0, 5.0) * 0.08), -1.0, 1.0); w.gas = clampf(0.75 - over * 0.16, 0.1, 1.0); w.stop = clampf((over - 2.0) * 0.16, 0.0, 0.5)
	w.brake = w.stop > 0.05 or w.hand; return w
func one(late: int) -> void:          # what they do is what they saw a few frames ago
	var g: Node3D = r.race; var c: RefCounted = g.me; hist.append(slider(g.road, c)); var w: Dictionary = hist[maxi(0, hist.size() - 1 - late)].duplicate()
	if g.guest and g.tandem.leads: var gap: float = g.road.gap(c.s, g.guest.s); if gap < 9.0 and gap > 0.0: w.gas = minf(w.gas, clampf((gap - 6.0) * 0.4, 0.0, 1.0)); w.stop = maxf(w.stop, clampf((7.5 - gap) * 0.4 + (c.v - g.guest.v) * 0.2, 0.0, 0.6))
	g.step(1.0 / 60.0, w); if not sane(c, g) or g.guest and not sane(g.guest, g): lost_ += 1
var lost_ := 0
# Nothing of the mountain may stand on the road, and its opening pictures come once and can be left.
func mountain() -> void:
	fresh(); r.shown = false; r.begin("drift"); var ro: RefCounted = r.road; var in_way := {}; var kinds := {}
	for o: Array in ro.objects:
		kinds[o[0]] = kinds.get(o[0], 0) + 1; if o[0] in ["gantry", "gallery", "gallerylit"]: continue
		var spots: Array = [Vector2(o[1], o[3])]; if o[0] == "bigtorii": spots = [-8.4, 8.4].map(func(x: float) -> Vector2: var q: Vector3 = Vector3(o[1], 0, o[3]) + Basis(Vector3.UP, o[4]) * Vector3(x, 0, 0); return Vector2(q.x, q.z))
		for p: Vector2 in spots:
			var near := 999.0; for i in range(0, ro.n, 1): near = minf(near, Vector2(ro.P[i].x, ro.P[i].z).distance_squared_to(p))
			if sqrt(near) < ro.half + 1.9: in_way[o[0]] = in_way.get(o[0], 0) + 1
	print("mountain ", kinds); ok(in_way.is_empty(), "on the road: %s" % in_way); for k: String in ["bigtorii", "pagoda", "cliff", "gallery", "cherry", "weeping", "bamboo", "torii", "lamp"]: ok(kinds.has(k), "no " + k)
	ok(ro.info.halos.size() > 400 and ro.info.fire.size() == 2 and ro.info.falls.size() == 2, "lights, fireworks or water missing")
	ok(r.race.go < -12.0, "the pictures do not start: %.1f" % r.race.go); var before := INF; for i in 40: r._process(1.0 / 30.0)
	ok(r.cam.global_position.distance_to(Vector3(ro.info.pagoda[0], ro.info.pagoda[1], ro.info.pagoda[2])) < 80.0, "the first picture is not of the pagoda"); for i in 300: r._process(1.0 / 30.0); before = minf(before, r.race.go)
	ok(r.race.go > -2.6, "the pictures do not end: %.1f" % r.race.go); r.begin("drift"); ok(r.race.go > -3.7, "the pictures come twice")
	r.shown = false; r.begin("drift"); for i in 30: r._process(1.0 / 30.0)
	var k := InputEventKey.new(); k.physical_keycode = KEY_W; k.keycode = KEY_W; k.pressed = true; Input.parse_input_event(k); Input.flush_buffered_events(); for i in 12: r._process(1.0 / 30.0)
	ok(r.race.go >= -3.7, "gas does not skip them: %.1f" % r.race.go); k = k.duplicate(); k.pressed = false; Input.parse_input_event(k); Input.flush_buffered_events(); r.shown = true
func slide() -> void:
	fresh(); r.slid = {}; r.shown = true
	for help: int in [1, 0]:
		r.set_.assist = help; r.begin("drift"); var g: Node3D = r.race; g.go = 1.0; hist.clear(); turn = 0.0; var said := {}; g.told.connect(func(w: String, _m: Variant) -> void: said[w] = said.get(w, 0) + 1); var t := 0.0
		while t < 75.0: t += 1.0 / 60.0; one(4)
		var j: RefCounted = g.judge; print("slide, help %d: %.0f m, %d points, best chain %d, a bend is worth %d, walls %d" % [help, g.me.total, j.points, j.top, j.mean(), said.get("wall", 0)])
		ok(lost_ == 0, "lost from the road %d times" % lost_); ok(j.points > (1500 if help else 300), "hardly any points: %d" % j.points); ok(j.mean() > (60.0 if help else 25.0), "bends judged %.0f" % j.mean()); ok(said.get("wall", 0) < (12 if help else 30), "%d walls" % said.get("wall", 0)); ok(j.top <= j.points, "the best chain is more than all of them together")
	ok(r.slid.size() > 10, "bends are not kept: %d" % r.slid.size()); var p: float = r.race.judge.points; for i in 200: r.race.step(1.0 / 60.0, NONE)
	r.race.me.put(r.road, 500.0, 0.0, 0.0); r.race.judge.chain = 0.0; p = r.race.judge.points; for i in 200: r.race.step(1.0 / 60.0, NONE)
	ok(r.race.judge.points == p, "points for rolling straight on: %d, now %.1f m/s, slip %.2f" % [r.race.judge.points - p, r.race.me.v, r.race.me.slip]); var was: float = r.race.me.s; r.race.once_more(); ok(r.race.me.s != was and absf(r.race.me.d) < 3.0, "back to the bend does nothing"); r.over(); ok(r.mode == "over", "practice has no end")
func tandem(from: int) -> void:
	fresh(); var them := []
	for i in range(from, mini(from + 2, 5)):
		r.new_duel(i)
		for run in 2:
			r.begin("tandem"); var g: Node3D = r.race; hist.clear(); turn = 0.0; g.go = 1.0; var t := 0.0; var out := 0.0; var walls := 0
			while not g.me.done and t < 110.0: t += 1.0 / 60.0; one(4); out = maxf(out, absf(g.guest.d)); walls += int(g.guest.scrape > 0.3)
			var sc: Array = g.scores_(); print("tandem %s, you %s: %.1f to %.1f, their bends %.0f, %.0f s" % [g.guest.name, "follow" if run == 0 else "lead", sc[0], sc[1], g.judge2.mean(), t])
			ok(g.me.done, "the run does not end"); ok(walls < 20, "they touch the wall for %d frames" % walls); ok(out < g.road.half + 0.6, "they leave the road: %.1f" % out); ok(sc[0] >= 0.0 and sc[0] <= 100.0 and sc[1] >= 0.0 and sc[1] <= 100.0, "scores %s" % [sc]); ok(g.judge2.mean() > 60.0, "they do not slide"); them.append(sc[1]); r.duel.run = run + 1
	ok(lost_ == 0, "lost from the road")
	# touching: whoever follows and pushes is to blame, and nobody ends up in the hill
	r.new_duel(from); r.begin("tandem"); var g: Node3D = r.race; g.go = 1.0; for i in 200: one(4)
	g.me.put(g.road, g.road.lap(g.guest.s - 5.0), g.guest.d, g.guest.v + 6.0); for i in 90: g.step(1.0 / 60.0, {x = 0.0, gas = 1.0, stop = 0.0, brake = false, hand = false, boost = 0})
	ok(g.tandem.faults.me > 0.0, "no fault for running into the back"); ok(sane(g.guest, g), "a push throws them off the mountain")
	# the whole evening through the menu: two runs, a result, once more
	r.back_now(); var m: RefCounted = r.menu; m.open("main"); for k: String in ["slide", "tandem"]: for i in m.rows.size(): if m.rows[i].key == k: m.at = i; m.press(); break
	ok(m.name() == "locals", "no page of locals"); m.at = from; m.press(); ok(r.mode == "race" and r.kind == "tandem", "the tandem does not start"); var t := 0.0
	for run in 2: while r.mode == "race" and r.duel.run == run and t < 400.0: t += 1.0 / 30.0; r.race.go = maxf(r.race.go, 0.5); r.race.me.s = r.road.lap(r.race.me.s + (3.0 if r.race.me.s < 1580.0 else 0.2)); r._process(1.0 / 30.0)
	var n := 0; while r.mode == "race" and n < 400: n += 1; r._process(1.0 / 30.0)
	ok(r.mode == "over" and r.duel.runs.size() == 2, "no result after two runs (%s %s)" % [r.mode, r.duel.runs]); r.since = 2.0; m.at = 0; m.press(); ok(r.mode == "race" and r.duel.run == 0 and r.duel.runs.is_empty(), "once more does not start again")
