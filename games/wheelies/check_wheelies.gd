extends SceneTree
# Plays the game through its own front door. PART says which bit.
var g: Node
var bad := 0
func ok(v: bool, what: String) -> void:
	if not v:
		bad += 1
		print("WRONG ", what)
func _initialize() -> void: go.call_deferred()
func open_() -> void:
	g = load("res://Ring.tscn").instantiate()
	root.add_child(g)
	await process_frame
func key(code: int, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
func tap(code: int) -> void:
	key(code)
	await process_frame
	await process_frame
	key(code, false)
	await process_frame
	await process_frame
func pick(k: String, n := -1) -> void:
	for i in g.menu.rows.size(): if g.menu.rows[i].key == k and (n < 0 or g.menu.rows[i].get("n", -1) == n or g.menu.rows[i].get("id", "") == str(n)): g.menu.at = i
	ok(g.menu.rows[g.menu.at].key == k, "row %s is there" % k)
	g.menu.press()
# The computer takes the wheel of the people, so that races end by themselves.
func hands() -> void: for c: RefCounted in g.show_.race.racers: if c.seat >= 0: g.show_.race.brain(c)
func run(most := 400.0) -> void:
	var t := 0.0
	while g.mode == "race" and t < most:
		g.since += 0.05
		g.play(0.05)
		t += 0.05
		if int(t * 20.0) % 200 == 0: await process_frame
	ok(g.mode == "over", "the race on %s ended" % g.track)
func go() -> void:
	seed(5)
	var part := OS.get_environment("PART")
	await open_()
	g.set_process(false)
	match part:
		"cup": await cup()
		"shared": await shared()
		"trial": await trial()
		"rules": await rules()
		"pages": await pages()
		"feel": await feel()
	print("WHEELIES %s ALL GOOD" % part if bad == 0 else "WHEELIES %s HAS %d WRONG" % [part, bad])
	quit()
func cup() -> void:
	pick("cup")
	pick("pace_", 2)
	ok(g.mode == "race" and g.field.size() == 8, "eight on the grid")
	for i in 4:
		ok(g.track == g.Road.ORDER[i], "track %d" % i)
		hands()
		await run()
		var s: Array = g.show_.race.standing()
		print("race ", g.track, " winner ", s[0].name, " ", snappedf(s[0].done, 0.1), " you ", g.show_.seen[0].place, " last lap music ", g.sounds.quick)
		ok(s.filter(func (c: RefCounted) -> bool: return c.done > 0.0).size() >= 1, "somebody finished")
		pick("next")
	ok(g.mode == "podium" and g.final.size() == 8, "podium")
	var all := 0
	for q: Array in g.final: all += q[0]
	ok(all == 4 * 58, "all points given out: %d" % all)
	ok(g.cups.has("cup_done") and g.cups.has("first_race"), "trophies of a cup")
	pick("quit")
	ok(g.mode == "menu" and g.job == "demo", "back in the menu")
	for i in 40: g.demo(0.05)
func shared() -> void:
	for n: int in [2, 3, 4]:
		g.seats.clear()
		for i in n: g.seats.append({dev = -1 if i == 0 else i, look = {kind = i, tone = i}, kart = i})
		g.set_.beside = n == 2
		g.job = "race"
		g.track = "lantern" if n == 3 else "canyon"
		g.start_race()
		ok(g.show_.boxes.size() == n and g.show_.seen.size() == n, "%d pictures" % n)
		ok(g.get_viewport().disable_3d, "the big picture rests")
		hands()
		await run()
		ok(g.show_.seen.all(func (c: RefCounted) -> bool: return c.done > 0.0), "all %d came in" % n)
		await process_frame
	ok(g.cups.has("together"), "shared sofa")
	pick("quit")
	ok(not g.get_viewport().disable_3d and g.show_.boxes.is_empty(), "one picture again")
func trial() -> void:
	var got := []
	for id: String in g.Road.ORDER:
		g.job = "trial"
		g.track = id
		g.start_trial()
		ok(g.show_.race.racers.size() == 1 and g.show_.race.boxes.is_empty(), "alone")
		hands()
		for m: Variant in g.show_.race.minds.values(): m.skill = 1.0
		await run()
		var c: RefCounted = g.show_.seen[0]
		got.append("%s %.1f laps %s medal %d ghost %d" % [id, c.done, str(c.laps.map(func (v: float) -> float: return snappedf(v, 0.1))), g.medal_of(id, c.done), g.show_.tape.size() / 4])
		ok(g.record and g.best[id].time == c.done and c.laps.size() == 3, "kept")
	print("trial ", "\ntrial ".join(got))
	# Again, now with a ghost, and slower.
	g.once_more()
	ok(g.show_.ghost != null, "a ghost")
	for i in 400: g.play(0.05)
	ok(g.show_.ghost_c.p.distance_to(g.show_.race.road.at(g.show_.ghost_c.s, g.show_.ghost_c.d)) < 6.0, "the ghost drives on the road")
	var was: Dictionary = g.best.duplicate(true)
	g.queue_free()
	await process_frame
	await open_()
	ok(g.best.size() == 4 and absf(g.best.park.time - was.park.time) < 0.001 and g.ghosts.size() == 4, "times and ghosts are still there after starting again")
	# A broken save does no harm.
	g.queue_free()
	await process_frame
	var f := FileAccess.open("user://wheelies.cfg", FileAccess.WRITE)
	f.store_string("[set]\nsound=\"loud\"\npace=99\n[who]\nseats=[{\"look\":{\"kind\":77,\"tone\":\"x\",\"hat\":-4},\"kart\":[]},5]\n[best]\npark=\"fast\"\nkitchen=nan\n[cups]\nbest=[9,\"a\",1]\n")
	f.close()
	await open_()
	ok(g.set_.sound == 90 and g.set_.pace == 2 and g.seats[0].look.kind == 0 and g.seats[0].look.tone == 5 and g.best.is_empty() and g.cup_best == [3, 0, 1], "a broken save")
func rules() -> void:
	g.job = "race"
	g.track = "park"
	g.start_race()
	var r: Node = g.show_.race
	var me: RefCounted = g.show_.seen[0]
	var none := {steer = 0.0, gas = 0.0, brake = 0.0, hop = false, hopped = false, use = false, behind = false}
	var gas := none.duplicate()
	gas.gas = 1.0
	# The start: gas on the second beep.
	while r.time < 0.1: g.show_.step(1.0 / 60, {0: gas if r.time > -1.4 else none})
	ok(me.boost > 0.5 and g.cups.has("start"), "a perfect start")
	for i in 60: g.show_.step(1.0 / 60, {0: gas})
	ok(me.v > 15.0, "it drives: %.1f" % me.v)
	# Drift: hop, turn, hold, let go.
	var hold := gas.duplicate()
	hold.steer = 0.8
	me.put(20.0, -4.0)
	me.v = 22.0
	hold.hop = true
	hold.hopped = true
	g.show_.step(1.0 / 60, {0: hold})
	hold.hopped = false
	var best := 0
	for i in 90:
		g.show_.step(1.0 / 60, {0: hold})
		best = maxi(best, me.tier())
	ok(best >= 1, "a drift fills up: %d" % best)
	me.charge = 4.0
	me.drift = 1
	me.v = 20.0
	me.spin = 0.0
	g.show_.step(1.0 / 60, {0: gas})
	ok(me.boost > 1.5, "a pink boost: %.2f" % me.boost)
	# Every item, used by us.
	var press := gas.duplicate()
	press.use = true
	for it: String in g.Items.ORDER:
		me.item = it
		me.left = 3 if it == "fizz3" else 1
		me.spin = 0.0
		me.boost = 0.0
		me.rescue = 0.0
		var had: int = r.things.size()
		var c0: int = me.coins
		g.show_.step(1.0 / 60, {0: press})
		var done := true
		match it:
			"fizz", "fizz3": done = me.boost > 1.0
			"yarn", "plane", "marbles", "needle": done = r.things.size() == had + 1
			"wrap": done = me.wrap > 5.0
			"gold": done = me.gold > 5.0
			"buttons": done = me.coins == mini(10, c0 + 2)
			"wash": done = me.place == 1 or r.racers.any(func (c: RefCounted) -> bool: return c.small > 0.0)
		ok(done, "item " + it)
		me.gold = 0.0
		for i in 20:
			g.show_.step(1.0 / 60, {0: gas})
			g.show_.draw(1.0 / 60)
	me.wrap = 5.0
	me.safe = 0.0
	ok(not me.hurt("yarn") and me.wrap == 0.0, "wrap takes the hit")
	me.safe = 0.0
	me.coins = 5
	ok(me.hurt("yarn") and me.coins == 2 and me.spin > 0.5, "a hit costs buttons")
	# Pause and go on.
	g.pause()
	ok(g.mode == "pause", "pause")
	pick("resume")
	ok(g.mode == "race", "go on")
	g.pause()
	pick("again")
	ok(g.mode == "race" and g.show_.race.time < -3.0, "again from the start")
	# With real keys: gas, a drift, an item.
	key(KEY_W)
	await process_frame
	while g.show_.race.time < 2.0: g.play(1.0 / 60)
	me = g.show_.seen[0]
	ok(me.v > 14.0, "W is the gas: %.1f" % me.v)
	for c: RefCounted in g.show_.race.racers: if c != me: c.put(120.0 + 4.0 * c.who, 0.0)      # nobody to bump into
	me.put(20.0, -4.0)
	me.v = 22.0
	me.spin = 0.0
	me.item = "marbles"
	me.left = 1
	key(KEY_D)
	key(KEY_SPACE)
	key(KEY_F)
	await process_frame
	for i in 72: g.play(1.0 / 60)
	ok(me.drift == 1 and me.item != "marbles", "space drifts, F throws (drift %d, item %s, spin %.1f, air %s, v %.1f, s %.1f d %.1f, off %s)" % [me.drift, me.item, me.spin, me.air, me.v, me.s, me.d, me.off])
	for k: int in [KEY_W, KEY_D, KEY_SPACE, KEY_F]: key(k, false)
	await process_frame
	g.play(1.0 / 60)
	ok(me.drift == 0 and me.boost > 0.0, "letting go gives a boost")
	g.pause()
	pick("quit")
	ok(g.mode == "menu", "quit")
# How it answers the hands: at once, with weight, and nothing ever jumps.
func feel() -> void:
	g.job = "race"
	g.set_.help = false
	for id: String in g.Road.ORDER:
		g.track = id
		g.start_race()
		if g.then.is_valid():
			var f: Callable = g.then
			g.then = Callable()
			f.call()
		var r: Node = g.show_.race
		var me: RefCounted = g.show_.seen[0]
		r.time = 1.0
		for c: RefCounted in r.racers: if c != me: r.minds.erase(c)
		var free := {steer = 0.0, gas = 1.0, brake = 0.0, hop = false, hopped = false, use = false, behind = false}
		var go_ := func (w: Dictionary) -> float:
			# One picture. Gives back how far the nose jumped in it.
			for c: RefCounted in r.racers: if c != me: c.rescue = 9.0
			var a: float = me.yaw + me.lean
			g.show_.step(1.0 / 60, {0: w})
			g.show_.draw(1.0 / 60)
			return absf(wrapf(me.yaw + me.lean - a, -PI, PI))
		me.put(20.0, 0.0)
		me.v = 22.0
		# The nose leads, the kart follows.
		var w := free.duplicate()
		w.steer = 1.0
		for i in 6: go_.call(w)
		ok(me.lean > 0.045 and me.cr > 0.4 and me.cr < 1.45, "%s: the nose leads: %.2f %.2f" % [id, me.lean, me.cr])
		# Steering a little after the hop still catches the drift.
		me.put(20.0, 0.0)
		me.v = 22.0
		w.hop = true
		for i in 40:
			w.hopped = i == 0
			w.steer = 1.0 if i > 22 else 0.0
			go_.call(w)
		ok(me.drift == 1, id + ": a drift caught late")
		w.hop = false
		w.steer = 0.0
		go_.call(w)
		ok(me.drift == 0, id + ": let go")
		# Half a trigger is not a whole one.
		me.put(20.0, 0.0)
		var half := free.duplicate()
		half.gas = 0.5
		for i in 150: go_.call(half)
		ok(me.v > 8.0 and me.v < 20.0, "%s: half the gas: %.1f" % [id, me.v])
		# Bad hands for half a minute: into the walls, hopping, letting go. Never stuck, never a jump, always numbers.
		var luck := RandomNumberGenerator.new()
		luck.seed = 7
		me.put(20.0, 0.0)
		me.v = 20.0
		var most := 0.0
		var slow := 0.0
		var worst := 0.0
		w = free.duplicate()
		for i in 1800:
			if i % 24 == 0:
				w.steer = clampf(luck.randf_range(-1.4, 1.4), -1.0, 1.0)
				w.hop = luck.randf() < 0.5
				w.hopped = w.hop
			else: w.hopped = false
			if me.back > 0.5 or cos(me.yaw - r.road.heading(me.s)) < 0.2:
				me.yaw = r.road.heading(me.s)
				me.settle()
				go_.call(w)
				continue
			var down: bool = me.rescue > 0.0
			var jump: float = go_.call(w)
			if not down and me.rescue <= 0.0 and me.spin <= 0.0: most = maxf(most, jump)
			slow = slow + 1.0 / 60 if me.v < 5.0 and me.spin <= 0.0 and me.rescue <= 0.0 else 0.0
			worst = maxf(worst, slow)
			if not me.p.is_finite() or not is_finite(me.lean + me.sway + me.cr + me.v): return ok(false, id + ": not a number any more")
		ok(most < 0.14, "%s: the nose jumped %.2f in one picture" % [id, most])
		ok(worst < 2.0, "%s: stuck for %.1f s" % [id, worst])
		print("feel %s: biggest step of the nose %.3f, slowest stretch %.1f s" % [id, most, worst])
	await process_frame
func pages() -> void:
	g.set_process(true)
	await process_frame
	ok(g.menu.name() == "main", "starts on the main page")
	await tap(KEY_RIGHT)
	ok(g.menu.at == 1, "right")
	await tap(KEY_ENTER)
	ok(g.menu.name() == "tracks" and g.menu.rows.size() == 4, "four tracks in a grid")
	await tap(KEY_D)
	ok(g.menu.at == 1, "right in the grid %d" % g.menu.at)
	await tap(KEY_S)
	ok(g.menu.at == 3, "down in the grid %d" % g.menu.at)
	await tap(KEY_SPACE)
	ok(g.menu.name() == "pace" and g.track == "lantern", "a track is picked")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	ok(g.menu.name() == "main", "and back")
	for p: String in ["guide", "options", "leave", "who"]:
		g.menu.go(p)
		await process_frame
		var all: Array = g.menu.rects(g.hud.w)
		ok(all.size() == g.menu.rows.size(), p + " has a place for everything")
		for i in all.size(): for j in i: ok(not all[i].grow(-2).intersects(all[j]), "%s: %d on %d" % [p, i, j])
		for r: Rect2 in all: ok(r.position.x >= 0 and r.end.x <= g.hud.w and r.end.y <= 1078, p + " fits")
		if p != "who": g.menu.back()
	# Who is driving: choose, join a second, a third, leave.
	ok(g.stands.size() == 1, "one doll in the picture")
	await tap(KEY_SPACE)
	g.curs[-1] = 3
	await tap(KEY_SPACE)
	ok(g.seats[0].look.kind == 3 and g.seats[0].look.tone == g.Doll.tone_of(3), "Drip in his own colour")
	g.curs[-1] = 10
	await tap(KEY_SPACE)
	ok(g.seats[0].kart == 2, "in the boombox")
	g.join(0)
	g.join(1)
	g.join(2)
	g.join(3)
	ok(g.seats.size() == 4 and g.stands.size() == 4, "four, and not five")
	var tones := {}
	for s: Dictionary in g.seats: tones[s.look.tone] = true
	ok(tones.size() == 4, "four colours")
	g.chosen(1, 12 + g.seats[0].look.tone)
	tones.clear()
	for s: Dictionary in g.seats: tones[s.look.tone] = true
	ok(tones.size() == 4, "colours change places")
	g.part(3)
	g.part(2)
	g.part(1)
	ok(g.seats.size() == 1, "alone again")
	# The crew: everybody has a face, a story and something to say to somebody else.
	g.menu.back()
	g.menu.go("crew")
	ok(g.menu.rows.size() == 8, "eight of them")
	for i in 8:
		g.meet(i)
		await process_frame
		ok(g.mate != null and g.mate.who == i if "who" in g.mate else g.mate != null, "%d stands there" % i)
		g.cheer(i)
		await process_frame
		var c: Dictionary = g.Crew.of(i)
		for q: String in ["name", "what", "tale", "want", "rivals", "end"]: ok(str(c[q]).length() > 3, "%s has %s" % [c.name, q])
		for q: String in ["hit", "ouch", "win", "lose"]: ok(c[q].size() >= 1, "%s says %s" % [c.name, q])
		ok(c.rival != i and c.rival >= 0 and c.rival < 8, c.name + " has a rival")
	g.menu.back()
	g.menu.go("who")
	await process_frame
	# Two on one keyboard.
	key(KEY_SHIFT)
	await process_frame
	await tap(KEY_ENTER)
	key(KEY_SHIFT, false)
	ok(g.seats.size() == 2 and g.seats[0].dev == -2 and g.seats[1].dev == -3, "two on one keyboard")
	await process_frame
	await tap(KEY_ESCAPE)
	ok(g.menu.name() == "main", "done")
	g.launcher = {home = func () -> void: g.set_meta("left", true)}
	g.leave()
	ok(g.get_meta("left", false), "the way out")
