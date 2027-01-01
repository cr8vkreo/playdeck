extends SceneTree
# Measures the fight with Ithrane against BOSS.md, 7.4. In the plain yard, presses on a tick, like check_feel.gd.
#   godot --headless --path . --fixed-fps 60 -s check_ithrane.gd -- PART [seed=1] [minutes=30]
# PART: times reach hits answers held floor cowards drink flask stance retry fights walk
# reach prints which distances each blow hits (the table 3.1). fights [many=50] [skill=0.8]: the plain player; with skill: one who knows every answer and gives it in so many of ten cases. walk: half an hour against a man who cannot die and goes everywhere.
const TICK := 1.0 / 60; const TIME := 0.0171; const SPOT := Vector3(0, 0, 9)
const FROM := {reap = [1.5, 2.5, 4.0], back = [1.5, 2.5, 4.0], beat = [1.5, 2.5]}          # the others: 2.5 and 4.0
const Moves := preload("res://play/moves.gd")
var ring: Node; var p: Node3D; var f: Node3D; var bad := 0; var ticks := 0; var dice := RandomNumberGenerator.new(); var log_ := []
func _initialize() -> void: run.call_deferred()
func arg(k: String, other: float) -> float:
	for a: String in OS.get_cmdline_user_args(): if a.begins_with(k + "="): return float(a.get_slice("=", 1))
	return other
func run() -> void:
	ring = load("res://Ring.tscn").instantiate(); ring.from = ring.YARD; ring.begin_with = "ithrane"; root.add_child(ring); p = ring.player; f = ring.foes.filter(func(x: Node) -> bool: return x.sort == "ithrane")[0]; ring.hands.orders = null
	dice.seed = int(arg("seed", 1)); f.mind.dice.seed = dice.seed * 7 + 3; seed(dice.seed); physics_frame.connect(func() -> void: ticks += 1)
	for e: String in ["cut", "waved", "sign", "sipped", "marked"]: ring.events.connect(e, note.bind(e))
	await wait(10); var part: String = OS.get_cmdline_user_args()[0]; await call(part); print("BAD %d  (%s)" % [bad, part]); quit(1 if bad else 0)
func note(a: Variant = null, b: Variant = null, c: Variant = null, d: Variant = null, e: Variant = null, g: Variant = null) -> void: var all := [a, b, c, d, e, g].filter(func(x: Variant) -> bool: return x != null); log_.append({what = all.back(), args = all, tick = ticks})
func wait(n: int) -> void: for i in n: await physics_frame
func until(test: Callable, limit := 240) -> int:
	for i in limit: if test.call(): return i
	else: await physics_frame
	return limit
func tell(what: String, got: float, want: float, within: float, unit := "s") -> void:
	var ok := absf(got - want) <= within + 0.00001; if not ok: bad += 1
	print("%s %-52s %7.3f  wanted %7.3f %s" % ["  " if ok else "X ", what, got, want, unit])
func most(what: String, got: float, limit: float, unit := "m") -> void:
	var ok := got <= limit; if not ok: bad += 1
	print("%s %-52s %7.3f  at most %6.3f %s" % ["  " if ok else "X ", what, got, limit, unit])
func least(what: String, got: float, limit: float, unit := "m") -> void:
	var ok := got >= limit; if not ok: bad += 1
	print("%s %-52s %7.3f  at least %6.3f %s" % ["  " if ok else "X ", what, got, limit, unit])
func flat(v: Vector3) -> Vector3: return v * Vector3(1, 0, 1)
func hurt() -> bool: return p.health < p.health_all
# Both stand there, he so far before the player, nothing is going on.
func stage(far: float, side := 0.0, at := SPOT) -> void:
	ring.circles.forget(); p.orders.way = Vector3.ZERO; p.orders.sprint = false; p.orders.guard = false; p.orders.forget(); p.fresh(at, PI); p.orders.foe = null; f.fresh(at + Vector3(side, 0, -far), 0.0); f.mind.target = null; f.orders.foe = p; await wait(12); log_.clear()
func strike(id: String, far: float, side := 0.0) -> void: await stage(far, side); f.orders.press(id); await until(func() -> bool: return f.state == "blow", 10)
func over() -> void: await until(func() -> bool: return f.state != "blow" and ring.circles.running.is_empty(), 400)
func far_of(id: String) -> float: return 9.0 if id == "descent" else 2.5
func blows() -> Array: return f.table().blows.keys()

func times() -> void:
	for id: String in blows():
		var m: Dictionary = f.table().blows[id]; await strike(id, far_of(id)); p.collision_layer = 0; var t0 := ticks - 1; var turned := 0.0; var still := 0
		for i in 400:          # he walks round it all the time
			if f.state != "blow": break
			p.position = f.position + Vector3(0, 0, 6).rotated(Vector3.UP, f.yaw + 1.2); p.health = 100.0; var last: float = f.yaw; await physics_frame; still += int(f.stop > 0); if absf(angle_difference(last, f.yaw)) > 0.0001 and f.t < m.windup: turned = f.t
		var cuts := log_.filter(func(e: Dictionary) -> bool: return e.what == "cut" and e.args[0] == f); tell(id + ", wind-up", (cuts[0].tick - t0) * TICK, m.windup, TIME); tell("   active", (cuts[1].tick - cuts[0].tick - still) * TICK, m.active, TIME); tell("   whole", (ticks - t0 - still) * TICK, m.windup + m.active + m.recovery, TIME * 2); if id != "beat": most("   last turning", turned, m.windup - (0.30 if id == "descent" else 0.20) + TIME, "s")
		if m.has("sign"): var s := log_.filter(func(e: Dictionary) -> bool: return e.what == "sign" and e.args[1]); tell("   the eyes open before the cut", (cuts[0].tick - s[0].tick) * TICK, 0.40, TIME)
		if m.has("flight"): var s := log_.filter(func(e: Dictionary) -> bool: return e.what == "marked"); tell("   marks on the floor", s.size(), 1, 0, ""); if s: tell("   the mark before the cut", (cuts[0].tick - s[0].tick) * TICK, m.fixed, TIME)
	await strike("reap", 2.5); f.mind.follow = ["back"]; f.mind.target = null; await wait(50); f.orders.press("back"); await until(func() -> bool: return log_.filter(func(e: Dictionary) -> bool: return e.what == "cut").size() >= 3, 200); var c := log_.filter(func(e: Dictionary) -> bool: return e.what == "cut" and e.args[2]); tell("Back cuts after Reap", (c[1].tick - c[0].tick) * TICK, 0.76 + f.table().blows.reap.stop, TIME)          # with the standing still after the hit
func reach() -> void:
	var way_off := "still" in OS.get_cmdline_user_args()
	for id: String in blows():
		if id in ["beat", "fall_end", "fall_held"]: continue
		var old: float = f.table().blows[id].way; if way_off: f.table().blows[id].way = 0.0
		var line := ""
		for i in 27: var far := 0.75 + 0.25 * i; await strike(id, far); await until(func() -> bool: return hurt() or f.state != "blow" or f.since() > f.blow.windup + f.blow.active, 200); line += "#" if hurt() else "."
		f.table().blows[id].way = old; print("   %-10s 0.75 %s 7.25" % [id, line])
func hits() -> void:
	for id: String in blows():
		for far: float in [7.0, 9.0, 11.0] if id == "descent" else FROM.get(id, [2.5, 4.0]):
			var n := 0; for i in 20: await strike(id, far + 0.02 * (i - 10), 0.03 * (i % 5 - 2)); await until(func() -> bool: return f.state != "blow" or hurt(), 300); n += int(hurt())
			tell("%s hits a man who stands still at %.1f" % [id, far], n, 20, 0, "of 20")
# The answer of the table, 0.10 to 0.28 before the blade lands.
func answers() -> void:
	for id: String in blows():
		var far := far_of(id); await strike(id, far); var t0 := ticks; await until(hurt, 300); var lands := ticks - t0; var n := 0; var ring_ := 0
		for i in 20:
			await strike(id, far); var b := 7 + i % 11; await wait(lands - b)
			match id:
				"mow": p.orders.press("jump")
				"reap": p.orders.way = Vector3(-1, 0, -0.3).normalized(); p.orders.press("roll")          # towards the blade, which comes from its right
				"back": p.orders.way = Vector3(1, 0, -0.3).normalized(); p.orders.press("roll")
				"descent": p.orders.way = Vector3(0, 0, -1); p.orders.press("roll")
				"beat": p.orders.way = Vector3(0, 0, -1); p.orders.press("roll")
				_: p.orders.way = Vector3(1, 0, 0); p.orders.press("roll")
			await wait(2); if id == "quake": await until(func() -> bool: return p.state != "roll", 60); ring_ += int(hurt())
			p.orders.way = Vector3.ZERO; await over(); n += int(hurt()); if id == "quake" and ring_ == 0 and hurt(): n -= 1
		tell("%s, lands after %.2f: its answer is hit" % [id, lands * TICK], n, 0, 0, "of 20")
	var m := 0; var stood := 0          # the ring alone: from 6 m, jumped 0.12 to 0.40 before it is there
	await strike("quake", 7.5); var s := ticks; await until(hurt, 400); var there := ticks - s; print("   the ring is at 7.5 m after %.2f" % (there * TICK))
	for i in 20:
		await strike("quake", 7.5); await wait(there - 7 - i % 18); p.orders.press("jump"); await over(); m += int(hurt())
		await strike("quake", 6.0 + 0.1 * i); await over(); stood += int(hurt())
	tell("the ring hits who jumps 0.12-0.40 before", m, 0, 0, "of 20"); tell("the ring hits who stands", stood, 20, 0, "of 20")
	m = 0; await strike("mow", 2.5); s = ticks; await until(hurt, 400); there = ticks - s
	for i in 20: await strike("mow", 2.5); await wait(there - 7 - i % 18); p.orders.press("jump"); await over(); m += int(hurt())
	tell("Mow hits who jumps 0.12-0.40 before", m, 0, 0, "of 20")
func held() -> void:
	var early := 0; var right := 0; var blind := 0
	for i in 20:
		await strike("fall_held", 2.5 + 0.05 * (i % 5)); await wait(15 - 1); p.orders.way = Vector3(1, 0, 0) if i % 2 else Vector3(-1, 0, 0); p.orders.press("roll"); await wait(2); p.orders.way = Vector3.ZERO; await over(); early += int(hurt())
		await strike("fall_held", 2.5 + 0.05 * (i % 5)); await until(func() -> bool: return log_.any(func(e: Dictionary) -> bool: return e.what == "sign" and e.args[1]), 200); await wait(15); p.orders.way = Vector3(1, 0, 0) if i % 2 else Vector3(-1, 0, 0); p.orders.press("roll"); await wait(2); p.orders.way = Vector3.ZERO; await over(); right += int(hurt())
	tell("Held Fall hits who rolls 0.25 after its start", early, 20, 0, "of 20"); tell("... who rolls 0.25 after the eyes open", right, 0, 0, "of 20")
# The blade that is seen against the one that hits, and how deep it goes into the floor before the cut lands.
func floor() -> void:
	var wrong := 0; var n := 0; var deep := 0.0
	for id: String in blows():
		if id == "beat": continue
		var low := 9.0; var after := 9.0; var when := 0.0
		for i in 7:
			await strike(id, far_of(id) + 0.25 * (i - 3)); var near := 9.0; n += 1
			while f.state == "blow" and f.since() < f.blow.windup + f.blow.active + 0.02:
				await physics_frame; if f.state != "blow": break
				var b: Array = f.figure.blade(); var y: float = (b[2] as Vector3).y - f.position.y
				if f.cutting: for c: Array in p.figure.capsules(): var q := Geometry3D.get_closest_points_between_segments(b[1], b[2], c[0], c[1]); near = minf(near, q[0].distance_to(q[1]) - c[2])
				if hurt(): after = minf(after, y)
				elif y < low: low = y; when = f.since()
			if near < 0.0 and not hurt() or near > 0.5 and hurt() and ring.circles.running.all(func(c: Dictionary) -> bool: return not c.sent): wrong += 1; print("X  %s from %.2f: nearest %.2f, hurt %s" % [id, far_of(id) + 0.25 * (i - 3), near, hurt()])
		print("   %-10s lowest point of the glaive before it lands %.2f (at %.2f), after %.2f" % [id, low, when, after]); deep = maxf(deep, -low)
	tell("seen and hit do not agree", wrong, 0, 0, "of %d" % n); most("in the floor before it lands", deep, 0.15)

func begins(at: Vector3, near: Vector3) -> void:          # the fight runs, both stand there
	p.fresh(at, PI); p.orders.foe = null; f.fresh(near, 0.0); f.mind.begin(f, f.who_he_is.mind); f.mind.target = p; f.mind.awake = true; f.mind.wait = 0.6; await wait(5); log_.clear()
func cowards() -> void:
	var n := 0; ring.eye.turn = 0.0
	for i in 20:
		await begins(Vector3(-4 + (i % 5) * 2, 0, 8), Vector3(0, 0, -1)); f.mind.wait = 0.1 * (i % 8); p.health = 60.0; var was := [0]; var ear := func(_b: Node3D, w: Node3D, _d: float, _s: float) -> void: was[0] += int(w == p)
		ring.events.struck.connect(ear); p.orders.press("drink"); await wait(160); ring.events.struck.disconnect(ear); n += int(was[0] > 0)
	least("drinks at 9 m without rolling: hit", n, 18, "of 20")
	for m: Array in [["on the ledge of 1 m", Vector3(14.5, 1, 4)], ["on the ledge of 2 m", Vector3(5, 2, -14.5)], ["on the western ledge of 2 m", Vector3(-8.5, 2, -14.5)], ["on the block of 3 m", Vector3(-16, 3, -14.5)], ["behind the block of 3 m, in the corner", Vector3(-16, 0, -12.4)], ["behind a pillar", Vector3(-8, 0, 9.2)]]:
		n = 0
		for i in 20:
			await begins(m[1] + Vector3(0.1 * (i % 5 - 2), 0, 0.05 * (i % 3)), Vector3(-4 + i % 7, 0, -2 + i % 4)); p.health_all = 1000.0; p.health = 1000.0
			for k in 600: await physics_frame; if p.health < 1000.0: n += 1; break
			p.health_all = 100.0
		least("stands %s for 10 s: hit" % m[0], n, 18, "of 20")
	# arrows while it walks, and while it rests after a blow
	for m: Array in [["while it walks", false, 0.3], ["while it rests after a blow", true, 1.0]]:
		p.bag = ["great", "axe", "bow"]; await stage(10.0, 0.0, Vector3(0, 0, 10)); p.orders.press("bow"); await wait(50); p.orders.foe = f; var had: float = f.health; if m[1]: f.orders.press("fall"); await wait(85)
		else: f.orders.way = Vector3(0, 0, 0.3)
		var s: float = f.stance; p.orders.press("light"); await until(func() -> bool: return f.health < had, 120); tell("a quick shot %s: part of its damage" % m[0], (had - f.health) / (p.table().damage * p.table().shots.quick.damage), m[2] * (1.8 if (had - f.health) / (p.table().damage * p.table().shots.quick.damage) > 1.5 else 1.0), 0.02, ""); print("      stance %+.1f" % (f.stance - s)); f.orders.way = Vector3.ZERO; await wait(60)
	p.orders.press("great"); await wait(40)
# A drink at the beginning of a breather is not answered before it has healed.
func drink() -> void:
	var n := 0; var answered := 0
	for i in 20:
		await begins(Vector3(0, 0, 6), Vector3(0, 0, 0)); f.mind.rows = 3; f.mind.fighting = true; await until(func() -> bool: return f.mind.rest > 0.0, 10); await wait(i); p.health = 40.0; p.orders.press("drink"); await until(func() -> bool: return p.health != 40.0, 90); n += int(p.health < 40.0 or p.flask.left != 2)
		var h: float = p.health; await until(func() -> bool: return f.mind.rest <= 0.0 or p.health < h, 200); answered += int(p.health < h)
	tell("hit before it has healed", n, 0, 0, "of 20"); tell("hit at all before the breather is over", answered, 0, 0, "of 20")
func flask() -> void:
	var k: Dictionary = p.feel.flask; await stage(12.0); tell("full", p.flask.left, k.sips, 0, ""); p.health = 30.0; p.orders.press("drink"); var n := await until(func() -> bool: return p.health > 30.0); tell("heals after", n * TICK, k.healed, TIME * 1.5); tell("health", p.health, 75, 0.001, ""); n += await until(func() -> bool: return not p.flask.on); tell("whole", n * TICK, k.all, TIME * 1.5); tell("left", p.flask.left, 2, 0, "")
	await stage(12.0); p.orders.press("drink"); p.orders.way = Vector3(0, 0, 1); await wait(40); var from := p.position; await wait(20); tell("walks meanwhile", flat(p.position - from).length() * 3, k.walk, 0.05, "m/s"); p.orders.press("roll"); n = 60 + await until(func() -> bool: return p.state == "roll"); tell("can roll from", (n - 1) * TICK, k.roll, TIME * 1.5)
	await stage(12.0); p.health = 30.0; p.orders.press("drink"); await wait(40); p.receive({by = f, damage = 5.0, stance = 5.0, strength = "small", place = p.position + Vector3.UP, direction = Vector3.RIGHT, seconds = 0.06}); await wait(40); tell("hit at 0.65: no healing", p.health, 25, 0.001, ""); tell("   and the sip is kept", p.flask.left, 3, 0, "")
	await stage(12.0); for i in 3: p.orders.press("drink"); await wait(85)
	log_.clear(); p.orders.press("drink"); await wait(4); tell("empty: says so", float(log_.any(func(e: Dictionary) -> bool: return e.what == "sipped" and e.args[0] == 0)), 1, 0, ""); tell("   and does nothing", float(p.flask.on), 0, 0, "")
	p.orders.press("light"); await wait(2); p.orders.press("drink"); ring.stone.call_up("ithrane"); tell("full again when somebody is called", p.flask.left, 3, 0, "")
	for w: String in ["axe", "bow", "great"]: await stage(12.0); p.orders.press(w); await wait(40); p.orders.guard = w == "bow"; await wait(20); p.orders.press("drink"); await wait(50); tell("with the %s: healed, left" % w, p.flask.left, 2, 0, ""); p.orders.guard = false; await wait(40)
func stance() -> void:
	for w: String in ["great", "axe"]:
		p.orders.press(w); await wait(40); await stage(2.2); f.health = f.health_all; var t0 := ticks; var n := 0
		while f.state != "open" and ticks < t0 + 3000:
			if p.state == "ground" or p.state == "blow" and p.t > p.blow.next - 0.1: p.orders.press("light"); p.breath = 100.0
			await physics_frame; f.orders.forget(); if p.state == "ground" and p.position.distance_to(f.position) > 2.3: p.position = f.position + Vector3(0, 0, 2.1)
		n = roundi((f.health_all - f.health) / p.table().damage); print("   %s: about %d light blows, %.1f s" % [w, n, (ticks - t0) * TICK]); tell("   kneels", float(f.state == "open"), 1, 0, ""); await until(func() -> bool: return p.state == "ground"); p.position = f.position + Vector3(0, 0, 2.0); p.yaw = PI; var h: float = f.health; p.orders.press("light"); await wait(2); tell("   the deep blow", float(p.blow_id == "deep"), 1, 0, ""); await until(func() -> bool: return f.health < h, 120); tell("   its damage", h - f.health, p.table().damage * 3.2, 0.01, ""); await wait(3); await until(func() -> bool: return f.stop == 0); tell("   it gets up, never lies", float(f.state == "rise"), 1, 0, ""); var k := await until(func() -> bool: return f.state == "ground"); tell("   in", k * TICK, 1.2, 0.06)
	await stage(2.2); for i in 3: f.receive({by = p, damage = 10.0, stance = 30.0, strength = "down", place = f.position + Vector3.UP, direction = Vector3.BACK, seconds = 0.06}); await wait(8); if f.state != "ground": bad += 1; print("X  it gave way to a blow")
	tell("its stance after 4.9 s", f.stance if await calm(294) else 0.0, 90, 1.0, ""); await calm(60); tell("after another second", f.stance, 84.6, 1.0, "")
func calm(n: int) -> bool:
	for i in n: await physics_frame; f.orders.forget()
	return true
func retry() -> void:
	ring.stone.call_up("nobody"); p.fresh(ring.start, PI); ring.stone.call_up("ithrane"); var t0 := ticks; await until(func() -> bool: return f.position.y < 0.01, 300); tell("comes down after", (ticks - t0) * TICK, 1.7, 0.05); var first := await until(func() -> bool: return f.mind.awake); var b := 99999; p.health_all = 9999.0; p.health = 9999.0; await until(func() -> bool: return f.state == "blow", 900); b = ticks - t0; least("does nothing before", b * TICK, 3.5, "s")
	p.health_all = 100.0; p.health = 0.5; f.health = 900.0; await until(func() -> bool: return not p.alive(), 1200); t0 = ticks; tell("dead", float(p.alive()), 0, 0, ""); await until(func() -> bool: return p.alive(), 300); tell("back after", (ticks - t0) * TICK, 2.1, 0.1); tell("it kneels in the middle", float(f.state == "kneel"), 1, 0, ""); tell("its health", f.health, f.health_all, 0, ""); tell("sips", p.flask.left, 3, 0, "")
	p.orders.way = Vector3(0, 0, -1); await until(func() -> bool: return f.state == "ground", 400); most("from death to fighting", (ticks - t0) * TICK, 6.0, "s"); p.orders.way = Vector3.ZERO
	p.receive({by = f, damage = 9999.0, stance = 5.0, strength = "large", place = p.position + Vector3.UP, direction = Vector3.BACK, seconds = 0.06}); await wait(3); await until(func() -> bool: return p.alive(), 300); await wait(30); tell("kneels while he keeps away", float(f.state == "kneel"), 1, 0, ""); f.receive({by = p, damage = 10.0, stance = 0.0, strength = "small", place = f.position + Vector3.UP, direction = Vector3.BACK, seconds = 0.04, arrow = true}); await wait(20); tell("shot at, it gets up", float(f.state == "rise"), 1, 0, "")
# The plain player of check_feel.gd, who does not know Ithrane: always rolls aside, jumps every second Mow, never jumps the ring; here he drinks as well.
func plain(react: Dictionary) -> void:
	var o: RefCounted = p.orders; o.foe = f; o.way = Vector3.ZERO; var to := flat(f.position - p.position); var coming: bool = f.state == "blow" and f.since() < f.blow.windup; var left: float = f.blow.windup - f.since() if coming else 9.0
	if f.state != "blow": react.clear()
	elif react.get("id") != f.blow_id: react.id = f.blow_id; react.at = dice.randf_range(0.10, 0.34) if dice.randf() < 0.8 else -1.0
	if coming and left < react.at and to.length() < 5.0 and p.state in ["ground", "blow"]: o.way = to.normalized().cross(Vector3.UP); o.press("jump" if f.blow.get("low", false) and dice.randf() < 0.5 else "roll")
	elif p.health < 50.0 and p.flask.left > 0 and not p.flask.on and not coming: o.press("drink")
	elif coming: o.way = -to.normalized() * 0.4 if to.length() < 3.0 else Vector3.ZERO
	elif to.length() > 2.0: o.way = to.normalized()
	elif p.breath > 25.0 and o.pressed == "" and (p.state == "ground" or p.state == "blow" and p.t > p.blow.next - 0.1): o.press("heavy" if dice.randf() < 0.25 else "light")
# One who knows it: steps in, strikes in the rests, rolls or jumps most of the time, drinks in the rests.
func player(react: Dictionary, skill: float) -> void:
	var o: RefCounted = p.orders; o.foe = f; o.way = Vector3.ZERO; var to := flat(f.position - p.position); var threat := 9.0
	if f.state == "blow":
		if react.get("id") != f.blow_id or react.get("t", 9.0) > f.t: react.id = f.blow_id; react.at = dice.randf_range(0.14, 0.34) if dice.randf() < skill else -1.0
		react.t = f.t; threat = f.blow.windup - f.since()
		if threat > -0.05 and threat < react.at and p.state in ["ground", "blow"]: o.way = (to.normalized().cross(Vector3.UP) + to.normalized() * (0.7 if to.length() > 2.0 else 0.0)).normalized(); o.press("jump" if f.blow_id == "mow" else "roll"); return
	for c: Dictionary in ring.circles.running: if c.w.speed > 0.0 and c.t > 0.0: var gap: float = flat(p.position - c.place).length() - ring.circles.radius(c); if gap > 0.0 and gap < 2.2 and p.state in ["ground", "blow"] and react.get("ring") != c: react.ring = c; if dice.randf() < skill: o.press("jump"); return
	var rests: bool = f.state == "blow" and threat < -0.2 or f.state in ["open", "rise"] or f.state == "ground" and f.mind.rest > 0.5
	if p.health < 50.0 and p.flask.left > 0 and rests and not p.flask.on: o.press("drink"); return
	if f.state == "blow" and threat > 0.0: o.way = to.normalized() * (0.5 if to.length() > 2.6 else 0.0)
	elif to.length() > 2.2: o.way = to.normalized()
	elif p.breath > 25.0 and o.pressed == "" and (p.state == "ground" or p.state == "blow" and p.t > p.blow.next - 0.1) and (rests or dice.randf() < 0.02): o.press("heavy" if dice.randf() < 0.3 else "light")
func fights() -> void:
	var many := int(arg("many", 50)); var skill := arg("skill", 0.0); var won := 0; var long := []; var used := {}; var by := {}; var odd := 0.0; var dps := 0.0; ring.events.broken.connect(func(w: Node3D, _s: String) -> void: if w == f: used["(stance)"] = used.get("(stance)", 0) + 1)
	ring.events.struck.connect(func(b: Node3D, w: Node3D, d: float, _s: float) -> void: if w == p: by[f.blow_id] = by.get(f.blow_id, 0) + 1)
	for k in many:
		ring.stone.call_up("ithrane", true); p.fresh(Vector3(0, 0, 5), PI); p.flask.fill(); var w: String = ["great", "axe"][k % 2]; if p.weapon != w: p.orders.press(w)
		var react := {}; var t0 := ticks; var last := ""
		while p.alive() and f.alive() and ticks < t0 + 60 * 600:
			if skill > 0.0: player(react, skill)
			else: plain(react)
			await physics_frame; if f.blow_id != "" and f.t <= TICK * 1.5: used[f.blow_id] = used.get(f.blow_id, 0) + 1
		for who: Node3D in [p, f]: for b in who.figure.bones.get_bone_count(): odd = maxf(odd, (who.figure.bones.get_bone_pose_scale(b) - who.figure.bones.get_bone_rest(b).basis.get_scale()).length())
		won += int(p.alive()); long.append((ticks - t0) * TICK); dps += (f.health_all - f.health) / long.back(); if arg("say", 0) > 0: print("   %s, %d sips left: %s after %.0f s, it has %.0f left" % [w, p.flask.left, "won" if p.alive() else "lost", long.back(), f.health]); p.health_all = 100.0
		if p.alive(): p.health = 0.0
	most("no bone has grown", odd, 0.01, ""); long.sort(); print("   %d fights, skill %.2f: won %d; middle length %.0f s (%.0f to %.0f); he does %.1f a second; begun %s; what hit him %s" % [many, skill, won, long[many / 2], long[0], long[-1], dps / many, used, by]); if skill == 0.0: most("won", won, many / 10.0, "")
# It is never stuck: half an hour against a man who cannot die and walks everywhere.
func walk() -> void:
	await begins(Vector3(0, 0, 8), Vector3(0, 0, 0)); var places := [Vector3(0, 0, 8), Vector3(14.5, 1, 4), Vector3(5, 2, -14.5), Vector3(-8.5, 2, -14.5), Vector3(-16, 3, -14.5), Vector3(-16, 0, 15), Vector3(16, 0, 16), Vector3(-8, 0, 9.3), Vector3(16.5, 0, -16.5), Vector3(8.0, 0, 13)]; var quiet := 0; var worst := 0; var t0 := ticks; var seen := {}; var out := 0; var nodes: Array = []; var at_ := 0; var where := Vector3.ZERO
	while ticks < t0 + roundi(arg("minutes", 30) * 3600):
		if (ticks - t0) % 900 == 0: at_ = dice.randi() % places.size(); p.position = places[at_]; p.velocity = Vector3.ZERO; p.apex = p.position.y; if not p.state in ["ground", "air"]: p.go("ground")
		p.health = 100.0; p.stance = 0.0; p.orders.way = Vector3(sin(ticks * 0.01), 0, cos(ticks * 0.013)) if (ticks - t0) % 900 > 450 else Vector3.ZERO; ring.eye.turn = rad_to_deg(atan2(p.position.x - f.position.x, p.position.z - f.position.z))
		await physics_frame; quiet = 0 if f.state != "ground" else quiet + 1; if quiet > worst: worst = quiet; where = f.position
		if f.blow_id != "" and f.t <= TICK * 1.5: seen[f.blow_id] = seen.get(f.blow_id, 0) + 1
		if absf(f.position.x) > 18 or absf(f.position.z) > 18 or f.position.y < -0.5 or f.position.y > 9.0: out += 1
		if (ticks - t0) % 18000 == 60: log_.clear(); nodes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("   begun ", seen, "; nodes ", nodes, "; longest quiet at ", where.snappedf(0.1)); most("longest without a blow", worst * TICK, 9.0, "s"); tell("outside the yard", out, 0, 0, "ticks"); tell("blows never used", blows().size() - seen.size(), 0, 0, "")
