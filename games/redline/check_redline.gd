extends SceneTree
# PART=race:TRACK, clean:TRACK computer drivers to the line · hand:TRACK a person · hits things that touch · school · chase · pages · keep
var bad := 0; var r: Node
func ok(v: bool, what: String) -> void: if not v: bad += 1; print("WRONG: ", what)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var p := OS.get_environment("PART").split(":"); seed(7)
	match p[0]:
		"race", "clean": race(p[1], p[0])
		"hits": hits()
		"school": school()
		"hand": hand(p[1])
		"chase": chase()
		"pages": pages()
		"keep": keep()
	if r and is_instance_valid(r): r.free()
	print("REDLINE ", OS.get_environment("PART"), " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(bad)
func fresh() -> void: r = load("res://Ring.tscn").instantiate(); root.add_child(r); r.set_process(false)
func sane(c: RefCounted, race_: Node3D) -> bool: return is_finite(c.s) and is_finite(c.d) and is_finite(c.v) and is_finite(c.y) and c.v < 125.0 and c.v >= 0.0 and absf(c.r) < 5.1 and (c.wrecked > 0.0 or absf(c.d) < race_.road.half + 1.4) and (c.wrecked > 0.0 or c.y > race_.road.at(c.s, c.d).y - 0.2)
func race(track: String, how: String) -> void:
	fresh(); r.track = track; r.begin(how); var g: Node3D = r.race; g.brain(g.me, 0.95); g.auto = true; var t := 0.0; var insane := 0; var n := {felled = 0, thump = 0, hard = 0, wall = 0, laps = 0.0}; g.told.connect(func(w: String, m: Variant) -> void: n.felled += int(w == "felled"); n.thump += int(w == "thump"); n.hard += int(w == "thump" and m[2] > 6.0); n.wall += int(w == "wall" or w == "other_wall"))
	var worst := 0; var all := 0; while t < 420.0 and not g.racers.all(func(c: RefCounted) -> bool: return c.done): t += 1.0 / 60.0; var t0 := Time.get_ticks_usec(); g.step(1.0 / 60.0, NONE); var took := Time.get_ticks_usec() - t0; g.me.frozen = false; all += took; worst = maxi(worst, took); for c: RefCounted in g.racers + g.cops: if not sane(c, g): insane += 1; print("  lost: %s s %.0f d %.2f v %.1f r %.2f wrecked %.2f air %s turned %.2f" % [c.name, c.s, c.d, c.v, c.r, c.wrecked, c.air, c.turned])
	ok(insane == 0, "%d times a car was somewhere it cannot be" % insane); ok(g.racers.all(func(c: RefCounted) -> bool: return c.done), "not everybody got home"); var times: Array = g.order.map(func(c: RefCounted) -> float: return c.time); for i in 7: ok(times[i] <= times[i + 1] + 0.001, "the order does not match the times"); ok(g.order[i].place == i + 1, "places are muddled")
	var lap := 999.0; for c: RefCounted in g.racers: ok(c.laps_t.size() == g.laps, "%s has %d lap times" % [c.name, c.laps_t.size()]); for q: float in c.laps_t: lap = minf(lap, q)
	ok(lap > 70.0 and lap < 112.0, "best lap %.1f s" % lap); ok(times[7] - times[0] < (45.0 if how == "clean" else 70.0), "the last one is %.1f s behind" % (times[7] - times[0])); ok(times[7] - times[0] > 1.5, "they all cross the line together")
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
		ok(g.meet(Vector2(0, a.d), a.turned, 2.15, 0.90, Vector2(r.road.gap(a.s, b.s), b.d), b.turned, 2.15, 0.90).is_empty(), q[0] + ": still inside each other")
	# into the wall: bounces a little, loses what went into it, scrapes along, does not stick and does not climb
	for q: Array in [[8.0, 0.10], [40.0, 0.12], [40.0, 0.5], [30.0, 1.4]]:
		a.put(r.road, at, 6.0, q[0]); a.turned = q[1]; a.tell_(); var worst := 0.0; for i in 90: a.step(1.0 / 60.0, {x = 0.0, gas = 0.6, stop = 0.0, brake = false, boost = 0}); var c := cos(a.turned); var n := sin(a.turned); worst = maxf(worst, absf(a.d) + 2.18 * absf(n) + 0.93 * absf(c) - r.road.half - 1.45)
		ok(worst < 0.02, "%.2f m into the wall" % worst); ok(a.wrecked <= 0.0, "wrecked on the circuit"); print("wall at %d m/s, %.2f rad: %.1f m/s left after 1.5 s, turned %.2f, slip %.2f" % [int(q[0]), q[1], a.v, a.turned, a.slip])
	# hand brake turns it, letting go saves it with some help; standing still it backs up
	a.put(r.road, 60.0, 0.0, 24.0); a.assist = 0.76; for i in 40: a.step(1.0 / 60.0, {x = 0.7, gas = 0.0, stop = 0.0, brake = true, hand = true, boost = 0})
	ok(absf(a.slip) > 0.35, "the hand brake does nothing: %.2f" % a.slip); a.put(r.road, 60.0, 0.0, 0.0); for i in 150: a.step(1.0 / 60.0, {x = 0.0, gas = 0.0, stop = 1.0, brake = true, boost = 0})
	ok(a.u < -4.0, "it does not back up: %.1f" % a.u); for i in 120: a.step(1.0 / 60.0, {x = 0.0, gas = 1.0, stop = 0.0, brake = false, boost = 0})
	ok(a.u > 2.0 and a.gear > 0, "it does not go forward again: %.1f" % a.u); a.put(r.road, 60.0, 0.0, 0.0); for i in 200: a.step(1.0 / 60.0, NONE)
	ok(a.v < 0.05 and absf(a.d) < 0.05, "it does not stand still: %.2f" % a.v); a.back(); ok(a.v > 5.0, "not back on the road")
	# off a ramp and over
	r.track = "canyon"; r.begin("race"); g = r.race; g.go = 1.0; var got := {}; g.told.connect(func(w: String, m: Variant) -> void: got[w] = m); var e: Dictionary = g.events.ramps[0]; g.me.put(r.road, r.road.lap(e.s - 40.0), e.d, 62.0); g.me.total = 5000.0; for c: RefCounted in g.racers: if c != g.me: c.ghost = 99.0
	var up := 0.0; for i in 300: var there: bool = g.me.air and g.me.airtime > 0.10 and g.me.airtime < 0.14; g.step(1.0 / 60.0, {x = 1.0 if there else 0.0, gas = 1.0, stop = 1.0 if there else 0.0, brake = there, boost = 0}); up = maxf(up, g.me.airtime)
	ok(got.has("stunt") and got.stunt[1][0] == 1, "no barrel roll off the ramp (%.2f s in the air, %s)" % [up, got.keys()]); print("in the air for %.2f s" % up)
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
func chase() -> void:
	fresh(); r.track = "coast"; r.begin("chase"); var g: Node3D = r.race; var t := 0.0; var x := 0.0; var near := 0.0; var on := 0.0; var seen := {}; g.told.connect(func(w: String, _m: Variant) -> void: seen[w] = seen.get(w, 0) + 1)
	while t < 130.0:
		t += 1.0 / 60.0; var w := person(g, x); x = w.x; g.step(1.0 / 60.0, w); if g.me.frozen: g.me.frozen = false; g.me.ghost = 2.5
		if g.chase: on += 1.0 / 60.0; for c: RefCounted in g.cops: if absf(r.road.gap(c.s, g.me.s)) < 25.0: near += 1.0 / 60.0; break
	ok(on > 80.0, "chased for %.0f s only" % on); ok(seen.get("busted", 0) < 5, "stopped %d times" % seen.get("busted", 0)); ok(near > on * 0.35, "they keep up for %.0f of %.0f s only" % [near, on]); ok(seen.get("block", 0) > 0, "no roadblock"); print("chase %.0f s, close for %.0f s, %s" % [on, near, seen])
	# standing still with a patrol car beside you
	r.begin("chase"); g = r.race; t = 0.0; seen.clear(); g.told.connect(func(w: String, _m: Variant) -> void: seen[w] = seen.get(w, 0) + 1); while t < 40.0 and not seen.has("busted"): t += 1.0 / 60.0; g.step(1.0 / 60.0, NONE)
	ok(seen.has("busted"), "you can stand still and they drive by")
	r.set_.police = false; r.begin("race"); g = r.race; g.heat = 3.0; g.calm = 0.0; for i in 900: g.step(1.0 / 60.0, {x = 0.0, gas = 1.0, brake = false, boost = 0})
	ok(g.cops.is_empty() and not g.chase, "police although they are switched off")
func pages() -> void:
	fresh(); var m: RefCounted = r.menu
	for p: String in ["main", "tracks", "levels", "school", "garage", "keys", "options", "leave", "pause", "over"]:
		m.open(p); for w: float in [1660.0, 1728.0, 1920.0, 2560.0]:
			var a: Array = m.rects(w); ok(a.size() == m.rows.size(), p + ": rows and places differ"); for i in a.size(): ok(Rect2(0, 0, w, 1080).encloses(a[i]), "%s: row %d is off the screen at %d" % [p, i, int(w)]); for j in range(i + 1, a.size()): ok(not a[i].grow(-1.0).intersects(a[j].grow(-1.0)), "%s: rows %d and %d touch" % [p, i, j])
			var seen := {0: true}; var open_: Array = [0]
			while not open_.is_empty(): var i: int = open_.pop_back(); for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: var n: int = m.near(i, d, w); if not seen.has(n): seen[n] = true; open_.append(n)
			ok(seen.size() == a.size(), "%s: %d of %d can be reached" % [p, seen.size(), a.size()])
	for id: String in ["vesper", "mako", "bruiser", "wasp", "halo"]:
		m.open("main"); m.go("garage"); for i in m.rows.size(): if m.rows[i].key == "car" and m.rows[i].id == id: m.at = i; m.press()
		ok(r.look.car == id and r.stand.look.car == id, id + " cannot be chosen")
	for i in m.rows.size(): if m.rows[i].key in ["paint", "livery", "mark"]: m.at = i; m.press(); ok(r.look[m.rows[i].key] == m.rows[i].n, "colour not taken")
	m.open("options"); for i in m.rows.size(): m.at = i; for j in 3: m.press()
	for k: String in ["race", "clean", "chase", "time"]:
		for t: Array in m.TRACKS:
			r.back_now(); m.open("main"); for i in m.rows.size(): if m.rows[i].key == k: m.at = i; m.press(); break
			for i in m.rows.size(): if m.rows[i].get("id") == t[0]: m.at = i; m.press(); break
			if k in ["race", "clean"]: ok(m.name() == "levels", "no difficulty page"); m.press()
			ok(r.mode == "race" and r.key_() == k and r.track == t[0] and r.road.id == t[0], "%s on %s did not start" % [k, t[0]]); for i in 40: r._process(0.033)
			r.pause(); m.press(); ok(r.mode == "race", "pause does not end"); r.pause(); for i in m.rows.size(): if m.rows[i].key == "quit": m.at = i; m.press(); break
			ok(r.mode == "menu" and r.race == null, "back to the menu failed")
	r.track = "neon"; r.begin("race"); r.race.brain(r.race.me, 1.0); r.race.auto = true; r.race.laps = 1; var n := 0; while r.mode == "race" and n < 9000: n += 1; r._process(1.0 / 60.0)
	ok(r.mode == "over", "no results after the finish"); r.since = 2.0; m.at = 1; m.press(); ok(r.track == "coast" and r.mode == "race", "next track"); r.over(); r.since = 2.0; m.at = 2; m.press(); ok(r.mode == "menu", "menu after the results")
	r.begin("chase"); r.race.busts = 2; r.race.busted = 9.0; r.race.chase = true; r.race.go = 1.0; r.race.unit(-5.0); for i in 400: r.race.me.u = 0.0; r.race.me.tell_(); r._process(0.02)
	ok(r.mode == "over", "three stops do not end a pursuit")
	r.back_now(); var gone := {n = 0}; r.launcher = {home = func() -> void: gone.n += 1}; m.open("main"); m.back(); ok(m.name() == "leave", "no question before leaving"); m.at = 1; m.press(); ok(gone.n == 1, "leaving does not go home")
	for f: String in DirAccess.get_files_at("res://"): if f.ends_with(".gd") and not f.begins_with("check"): var s := FileAccess.get_file_as_string("res://" + f); ok(not "_STICK\n" in s and not "JOY_BUTTON_LEFT_STICK" in s and not "JOY_BUTTON_RIGHT_STICK" in s, f + " uses a stick press")
func keep() -> void:
	var f := FileAccess.open("user://redline.cfg", FileAccess.WRITE); f.store_string("[set]\nsound=9000\nline=77\npolice=\"yes\"\n[car]\ncar=\"../../x\"\npaint=-4\nmark=400\n[play]\ntrack=\"moon\"\nlevel=9\nwins=-3\n[best]\nrace_coast=nan\ntime_neon=\"a\"\n"); f.close(); fresh()
	ok(r.set_.sound == 100 and r.set_.line == 2 and r.set_.police is bool, "settings taken as they were"); ok(r.look.car == "vesper" and r.look.paint == 0 and r.look.mark == 11, "car taken as it was"); ok(r.track == "coast" and r.level == 2 and r.wins == 0 and r.best.is_empty(), "play taken as it was")
	r.look = {car = "wasp", paint = 3, livery = 4, mark = 2}; r.best["time_neon"] = 52.5; r.wins = 2; r.set_.view = 1; r.keep_save(); r.free(); fresh(); ok(r.look == {car = "wasp", paint = 3, livery = 4, mark = 2} and r.best == {"time_neon": 52.5} and r.wins == 2 and r.set_.view == 1, "not everything came back: %s %s" % [r.look, r.best])
