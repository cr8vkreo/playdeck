extends SceneTree
# PART=race:TRACK computer drivers to the line · hand:TRACK a clumsy person · chase · pages · keep
var bad := 0; var r: Node
func ok(v: bool, what: String) -> void: if not v: bad += 1; print("WRONG: ", what)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var p := OS.get_environment("PART").split(":"); seed(7)
	match p[0]:
		"race": race(p[1])
		"hand": hand(p[1])
		"chase": chase()
		"pages": pages()
		"keep": keep()
	if r and is_instance_valid(r): r.free()
	print("REDLINE ", OS.get_environment("PART"), " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(bad)
func fresh() -> void: r = load("res://Ring.tscn").instantiate(); root.add_child(r); r.set_process(false)
func sane(c: RefCounted, race_: Node3D) -> bool: return is_finite(c.s) and is_finite(c.d) and is_finite(c.v) and is_finite(c.y) and c.v < 135.0 and c.v >= 0.0 and (c.wrecked > 0.0 or absf(c.d) < race_.road.half + 0.8) and (c.wrecked > 0.0 or c.y > race_.road.at(c.s, c.d).y - 0.1)
func race(track: String) -> void:
	fresh(); r.track = track; r.begin("race"); var g: Node3D = r.race; g.brain(g.me, 0.95); g.auto = true; var t := 0.0; var insane := 0; var falls := {n = 0}; g.told.connect(func(w: String, _m: Variant) -> void: if w == "felled": falls.n += 1)
	while t < 190.0 and not g.racers.all(func(c: RefCounted) -> bool: return c.done): t += 1.0 / 60.0; g.step(1.0 / 60.0, {x = 0.0, gas = 0.0, brake = false, boost = 0}); for c: RefCounted in g.racers + g.cops: if not sane(c, g): insane += 1
	ok(insane == 0, "%d times a car was somewhere it cannot be" % insane); ok(g.racers.all(func(c: RefCounted) -> bool: return c.done), "not everybody got home"); var times: Array = g.order.map(func(c: RefCounted) -> float: return c.time); for i in 7: ok(times[i] <= times[i + 1] + 0.001, "the order does not match the times"); ok(g.order[i].place == i + 1, "places are muddled")
	for c: RefCounted in g.racers: ok(c.laps_t.size() == 2, "%s has %d lap times" % [c.name, c.laps_t.size()]); for q: float in c.laps_t: ok(q > 45.0 and q < 90.0, "a lap of %.1f s" % q)
	ok(times[7] - times[0] < 25.0, "the last one is %.1f s behind" % (times[7] - times[0])); ok(falls.n < 60, "%d wrecks" % falls.n); print("race ", track, " %.1f to %.1f s, %d wrecks" % [times[0], times[7], falls.n])
func person(g: Node3D, x: float, slides: bool) -> Dictionary:
	var c: RefCounted = g.me; var road: RefCounted = g.road; var k: float = road.num(road.k, c.s + c.v * 0.35); var to: float = clampf(road.num(road.best, c.s + 12.0 + c.v * 0.5) * 0.8, -6.0, 6.0); var want := atan2(to - c.d, 14.0 + c.v * 0.4); x = lerpf(x, clampf((want - c.psi) * 2.2 + road.num(road.k, c.s + c.v * 0.08) * c.v * c.v / 40.0 * 0.8, -1.0, 1.0), 0.18); var tight := absf(k) > 0.0085; var brake := false
	if slides: brake = tight and absf(x) > 0.3 and c.v > 30.0 if c.drifting == 0 else c.v > road.num(road.v, c.s + 20.0) + 14.0
	else: brake = c.v > road.num(road.v, c.s + c.v * 0.45) + 3.0
	return {x = x, gas = 1.0, brake = brake, boost = 1 if c.nitro > 0.25 and not tight and c.drifting == 0 else 0}
func hand(track: String) -> void:
	fresh(); var took := {}
	for slides: bool in [false, true]:
		seed(3); r.track = track; r.set_.traffic = false; r.begin("time"); var g: Node3D = r.race; ok(g.racers.size() == 1 and g.traffic.is_empty(), "somebody else is on the road in a time trial"); var t := 0.0; var x := 0.0; var slid := 0.0; while t < 260.0 and not g.me.done: t += 1.0 / 60.0; var w := person(g, x, slides); x = w.x; g.step(1.0 / 60.0, w); slid += 1.0 / 60.0 if g.me.drifting != 0 else 0.0; ok(sane(g.me, g), "the car is lost at %.1f" % t)
		ok(g.me.done, "three laps were not finished"); took[slides] = g.me.time; print("hand ", track, " sliding %s: %.1f s, %.1f s of it sideways" % [slides, g.me.time, slid])
	ok(took[true] < took[false] + 1.0, "sliding does not pay"); ok(r.best.has("time_" + track) and r.best["time_" + track] > 40.0, "the best lap was not kept")
	# a full turn over on the ramps
	var got := {}; r.track = "canyon"; r.begin("time"); var g: Node3D = r.race; g.go = 1.0; g.told.connect(func(w: String, m: Variant) -> void: got[w] = m); var q: Dictionary = g.events.ramps[0]; g.me.s = r.road.lap(q.s - 60.0); g.me.total = 5000.0; g.me.d = q.d; g.me.v = 78.0; var up := 0.0
	for i in 300: var there: bool = g.me.air and g.me.airtime > 0.10 and g.me.airtime < 0.14; g.step(1.0 / 60.0, {x = 1.0 if there else 0.0, gas = 1.0, brake = there, boost = 0}); up = maxf(up, g.me.airtime)
	ok(got.has("stunt") and got.stunt[1][0] == 1, "no barrel roll off the ramp (%.2f s in the air, %s)" % [up, got.keys()])
func chase() -> void:
	fresh(); r.track = "coast"; r.begin("chase"); var g: Node3D = r.race; var t := 0.0; var x := 0.0; var near := 0.0; var on := 0.0; var seen := {}; g.told.connect(func(w: String, _m: Variant) -> void: seen[w] = seen.get(w, 0) + 1)
	while t < 130.0:
		t += 1.0 / 60.0; var w := person(g, x, true); x = w.x; g.step(1.0 / 60.0, w); if g.me.frozen: g.me.frozen = false; g.me.v = 20.0; g.me.ghost = 2.5
		if g.chase: on += 1.0 / 60.0; for c: RefCounted in g.cops: if absf(r.road.gap(c.s, g.me.s)) < 25.0: near += 1.0 / 60.0; break
	ok(on > 80.0, "chased for %.0f s only" % on); ok(near > on * 0.35, "they keep up for %.0f of %.0f s only" % [near, on]); ok(seen.get("block", 0) > 0, "no roadblock"); print("chase %.0f s, close for %.0f s, %s" % [on, near, seen])
	# standing still with a patrol car beside you
	r.begin("chase"); g = r.race; t = 0.0; seen.clear(); g.told.connect(func(w: String, _m: Variant) -> void: seen[w] = seen.get(w, 0) + 1); while t < 40.0 and not seen.has("busted"): t += 1.0 / 60.0; g.step(1.0 / 60.0, {x = 0.0, gas = 0.0, brake = true, boost = 0})
	ok(seen.has("busted"), "you can stand still and they drive by")
	r.set_.police = false; r.begin("race"); g = r.race; g.heat = 3.0; g.calm = 0.0; for i in 900: g.step(1.0 / 60.0, {x = 0.0, gas = 1.0, brake = false, boost = 0})
	ok(g.cops.is_empty() and not g.chase, "police although they are switched off")
func pages() -> void:
	fresh(); var m: RefCounted = r.menu
	for p: String in ["main", "tracks", "levels", "garage", "keys", "options", "leave", "pause", "over"]:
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
	for k: String in ["race", "chase", "time"]:
		for t: Array in m.TRACKS:
			r.back_now(); m.open("main"); for i in m.rows.size(): if m.rows[i].key == k: m.at = i; m.press(); break
			for i in m.rows.size(): if m.rows[i].get("id") == t[0]: m.at = i; m.press(); break
			if k == "race": ok(m.name() == "levels", "no difficulty page"); m.press()
			ok(r.mode == "race" and r.kind == k and r.track == t[0] and r.road.id == t[0], "%s on %s did not start" % [k, t[0]]); for i in 40: r._process(0.033)
			r.pause(); m.press(); ok(r.mode == "race", "pause does not end"); r.pause(); for i in m.rows.size(): if m.rows[i].key == "quit": m.at = i; m.press(); break
			ok(r.mode == "menu" and r.race == null, "back to the menu failed")
	r.track = "neon"; r.begin("race"); r.race.brain(r.race.me, 1.0); r.race.auto = true; r.race.laps = 1; var n := 0; while r.mode == "race" and n < 9000: n += 1; r._process(1.0 / 60.0)
	ok(r.mode == "over", "no results after the finish"); r.since = 2.0; m.at = 1; m.press(); ok(r.track == "coast" and r.mode == "race", "next track"); r.over(); r.since = 2.0; m.at = 2; m.press(); ok(r.mode == "menu", "menu after the results")
	r.begin("chase"); r.race.busts = 2; r.race.busted = 9.0; r.race.chase = true; r.race.go = 1.0; r.race.unit(-5.0); for i in 400: r.race.me.v = 0.0; r._process(0.02)
	ok(r.mode == "over", "three stops do not end a pursuit")
	r.back_now(); var gone := {n = 0}; r.launcher = {home = func() -> void: gone.n += 1}; m.open("main"); m.back(); ok(m.name() == "leave", "no question before leaving"); m.at = 1; m.press(); ok(gone.n == 1, "leaving does not go home")
	for f: String in DirAccess.get_files_at("res://"): if f.ends_with(".gd") and not f.begins_with("check"): var s := FileAccess.get_file_as_string("res://" + f); ok(not "_STICK\n" in s and not "JOY_BUTTON_LEFT_STICK" in s and not "JOY_BUTTON_RIGHT_STICK" in s, f + " uses a stick press")
func keep() -> void:
	var f := FileAccess.open("user://redline.cfg", FileAccess.WRITE); f.store_string("[set]\nsound=9000\nline=77\npolice=\"yes\"\n[car]\ncar=\"../../x\"\npaint=-4\nmark=400\n[play]\ntrack=\"moon\"\nlevel=9\nwins=-3\n[best]\nrace_coast=nan\ntime_neon=\"a\"\n"); f.close(); fresh()
	ok(r.set_.sound == 100 and r.set_.line == 2 and r.set_.police is bool, "settings taken as they were"); ok(r.look.car == "vesper" and r.look.paint == 0 and r.look.mark == 11, "car taken as it was"); ok(r.track == "coast" and r.level == 2 and r.wins == 0 and r.best.is_empty(), "play taken as it was")
	r.look = {car = "wasp", paint = 3, livery = 4, mark = 2}; r.best["time_neon"] = 52.5; r.wins = 2; r.set_.view = 1; r.keep_save(); r.free(); fresh(); ok(r.look == {car = "wasp", paint = 3, livery = 4, mark = 2} and r.best == {"time_neon": 52.5} and r.wins == 2 and r.set_.view == 1, "not everything came back: %s %s" % [r.look, r.best])
