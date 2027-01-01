extends SceneTree
# Measures the running game and holds it against its own tables (PLAN 2.2 to 2.4). Presses are given on a tick, places are read from the skeleton after all modifiers.
#   godot --headless --path . --fixed-fps 60 -s check_feel.gd -- PART [axe] [seed=1]
# PART: move jump roll blows answer routes feet touch guard camera hands press change late cover bow stance death rate speed; foes: windups dodge low stone ledges minds soldier knight both endless [minutes=30] half_hour (of the game, about 5 minutes)
# axe: the same with the axe (blows answer routes feet touch). soldier, knight, both: whole fights, a plain player who rolls and strikes in the rests, seed= other dice.
# rate prints a line for each tick that matters: run it with --fixed-fps 30, 60 and 144 and compare. touch wants --fixed-fps 240. speed needs a window: no --headless, no --fixed-fps.
# Ends with "BAD n" and exit code 1 when something is outside its limit.
const TICK := 1.0 / 60; const TIME := 0.0171; const WAY := 0.05          # allowed: seconds, part of a distance
const FIELD := Vector3(4, 0, 12); const ROOM := Vector3(0, 0, 17)
const ROUTES := {"L L L" = ["light", "light", "light"], "L H" = ["light", "heavy"], "L L H" = ["light", "light", "heavy"], "H H" = ["heavy", "heavy"], "H L L" = ["heavy", "light", "light"],
	"sprint L L H" = ["sprint", "light", "light", "heavy"], "roll L H" = ["roll", "light", "heavy"], "jump L L" = ["jump", "light", "light"], "jump H L" = ["jump", "heavy", "light"], "counter L" = ["counter", "heavy", "light"]}
const Pain := preload("res://play/pain.gd")
const Moves := preload("res://play/moves.gd")
var ring: Node; var p: Node3D; var foe: Node3D; var bad := 0; var ticks := 0; var log_ := []; var marks := {}; var dice_ := 1
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var part: String = OS.get_cmdline_user_args()[0]; ring = load("res://Ring.tscn").instantiate(); ring.from = ring.YARD; ring.begin_with = "nobody"; root.add_child(ring); p = ring.player; foe = ring.foes[0]
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("seed="): dice_ = int(a.substr(5))
	seed(dice_); for f: Node in ring.foes: if f.mind: f.mind.dice.seed = dice_ * 7 + ring.foes.find(f)
	if part != "hands": ring.hands.orders = null
	for m: Array in [["LeftToes", "l"], ["RightToes", "r"], ["LeftHand", "hand"], ["Hips", "hips"], ["Head", "head"], ["RightHand", "right"], ["LeftFoot", "lf"], ["RightFoot", "rf"]]:
		var a := BoneAttachment3D.new(); p.figure.bones.add_child(a); a.bone_name = m[0]; marks[m[1]] = a
	physics_frame.connect(func() -> void: ticks += 1)
	for e: String in ["swung", "cut", "hit", "struck", "landed", "blocked"]: ring.events.connect(e, note.bind(e) if e != "landed" else func(h: float) -> void: log_.append({what = "landed", tick = ticks, height = h}))
	await wait(20); if "axe" in OS.get_cmdline_user_args(): p.orders.press("axe"); await wait(40); tell("holds the axe", float(p.weapon == "axe"), 1.0, 0.0, "")
	await call(part); print("BAD %d  (%s)" % [bad, part]); quit(1 if bad else 0)
func note(a: Variant = null, b: Variant = null, c: Variant = null, d: Variant = null, e: Variant = null) -> void:
	var all := [a, b, c, d, e].filter(func(x: Variant) -> bool: return x != null); log_.append({what = all.back(), args = all, tick = ticks})
func wait(n: int) -> void: for i in n: await physics_frame
func place(at: Vector3, yaw := PI) -> void:          # stands there, everything forgotten; -Z is the way ahead
	ring.again(); p.position = at; p.yaw = yaw; p.apex = at.y; p.orders.way = Vector3.ZERO; p.orders.sprint = false; p.orders.guard = false; p.orders.heavy = false; p.orders.foe = null; p.blow = {}; p.counter = 0.0; p.rolled_ago = 9.0; await wait(45); log_.clear()
func tell(what: String, got: float, want: float, within: float, unit := "s") -> void:
	var ok := absf(got - want) <= within + 0.00001; if not ok: bad += 1
	print("%s %-44s %7.3f  wanted %7.3f %s" % ["  " if ok else "X ", what, got, want, unit])
func most(what: String, got: float, limit: float, unit := "m") -> void:
	var ok := got <= limit; if not ok: bad += 1
	print("%s %-44s %7.3f  at most %6.3f %s" % ["  " if ok else "X ", what, got, limit, unit])
func until(test: Callable, limit := 240) -> int:          # ticks until it is so
	for i in limit: if test.call(): return i
	else: await physics_frame
	return limit
func flat(v: Vector3) -> Vector3: return v * Vector3(1, 0, 1)

func move() -> void:
	var w: Dictionary = p.feel.walk
	for m: Array in [["walk", 0.5, false, w.walk], ["run", 1.0, false, w.run], ["sprint", 1.0, true, w.sprint]]:
		await place(ROOM); p.orders.way = Vector3(0, 0, -m[1]); p.orders.sprint = m[2]; await wait(60); var from := p.position; await wait(60); tell(m[0], flat(p.position - from).length(), m[3], m[3] * WAY, "m/s")
	await place(ROOM); p.orders.way = Vector3(0, 0, -1); await physics_frame; var n := await until(func() -> bool: return p.pace >= w.run - 0.01); tell("start, to a run", (n + 1) * TICK, w.start, TIME)
	await wait(20); p.orders.way = Vector3.ZERO; await physics_frame; n = await until(func() -> bool: return p.pace <= 0.01); tell("stop from a run", (n + 1) * TICK, w.stop, TIME)
	await place(ROOM); p.orders.way = Vector3(0, 0, -1); p.orders.sprint = true; await wait(50); p.orders.way = Vector3.ZERO; p.orders.sprint = false; await physics_frame; n = await until(func() -> bool: return p.pace <= 0.01); tell("stop from a sprint", (n + 1) * TICK, w.sprint_stop, TIME)
	await place(FIELD); p.orders.way = Vector3(0, 0, -1); await wait(40); p.orders.way = Vector3(0, 0, 1); await physics_frame; n = await until(func() -> bool: return p.pivot <= 0.0); tell("turning round at a run", n * TICK, w.pivot, TIME)
	await place(FIELD); p.orders.way = Vector3(0, 0, 1); await physics_frame; n = await until(func() -> bool: return absf(angle_difference(p.yaw, 0.0)) < 0.05); most("turning round when standing", (n + 1) * TICK, 0.1, "s")
	p.orders.way = Vector3.ZERO; await place(Vector3(4, 0, 6)); p.orders.foe = foe; await wait(20)
	for m: Array in [["locked, to the side", 1.0, w.side], ["locked, back", -1.0, w.back]]:
		var far := 0.0; var last := p.position
		for i in 60:
			var to := flat(foe.position - p.position).normalized(); p.orders.way = to.cross(Vector3.UP) if m[0] == "locked, to the side" else -to; await physics_frame
			if i >= 30: far += flat(p.position - last).length()
			last = p.position
		tell(m[0], far * 2, m[2], m[2] * WAY, "m/s")
	await place(Vector3(14.5, 0, -4)); p.orders.way = Vector3(0, 0, 1); var held := true; for i in 90: await physics_frame; held = held and p.state == "ground"
	tell("stairs up to 1.0 m, height", p.position.y, 1.0, 0.02, "m"); tell("on the stairs he never left the ground", float(held), 1.0, 0.0, "")
	p.orders.way = Vector3(0, 0, -1); held = true; for i in 110: await physics_frame; held = held and p.state == "ground"
	tell("stairs down again, height", p.position.y, 0.0, 0.02, "m"); tell("on the stairs down he never left the ground", float(held), 1.0, 0.0, "")

func leap(sprint: bool, way: float) -> Dictionary:
	await place(ROOM); p.orders.way = Vector3(0, 0, -way); p.orders.sprint = sprint; await wait(60 if way else 1); var start := p.position; p.orders.press("jump"); await physics_frame; var n := 0; var left := -1; var top := 0.0; var top_n := 0; var from := start
	while n < 90:
		await physics_frame; n += 1
		if left < 0 and p.position.y <= 0.02: start = p.position
		if left < 0 and p.position.y > 0.02: left = n; from = start
		if p.position.y > top + 0.0001: top = p.position.y; top_n = n
		if left >= 0 and p.landed_ago < 0.001: break
	return {left = left * TICK, top = top, up = (top_n - left + 1) * TICK, down = (n - top_n) * TICK, way = flat(p.position - from).length()}
func jump() -> void:
	var a: Dictionary = await leap(false, 0.0); var j: Dictionary = p.feel.jump; tell("leaves the ground", a.left, j.squat, TIME); tell("highest", a.top, 1.25, 1.25 * WAY, "m"); tell("up", a.up, 0.35, TIME); tell("down", a.down, 0.31, TIME); most("standing jump, way", a.way, 0.05)
	a = await leap(false, 1.0); tell("jump at a run", a.way, 2.9, 2.9 * WAY, "m"); a = await leap(true, 1.0); tell("jump at a sprint", a.way, 4.2, 4.2 * WAY, "m")
	# the gap of 3.0 m between the two high ledges, at a sprint
	await place(Vector3(8, 2, -15.5), -PI / 2); p.orders.way = Vector3(-1, 0, 0); p.orders.sprint = true; await until(func() -> bool: return p.position.x < 0.35); p.orders.press("jump"); await wait(60); tell("across the gap of 3.0 m at a sprint, height", p.position.y, 2.0, 0.02, "m"); most("he stands beyond it, x", p.position.x, -3.0)
	await place(Vector3(14.5, 0, 14), PI); p.orders.way = Vector3(0, 0, -1); await until(func() -> bool: return p.position.z < 9.7); p.orders.press("jump"); await wait(50); p.orders.way = Vector3.ZERO; await wait(20); tell("up the ledge of 1.0 m by a jump, height", p.position.y, 1.0, 0.02, "m")
	# off the edge of the 2.0 m ledge: free at once; off 3.0 m: 0.35
	for m: Array in [["fall of 2.0 m", Vector3(5, 2, -14.5), 0.0], ["fall of 3.0 m", Vector3(-16, 3, -14.5), j.land]]:
		await place(m[1], 0.0); p.orders.way = Vector3(0, 0, 1); await until(func() -> bool: return p.state == "air"); p.orders.way = Vector3.ZERO; await until(func() -> bool: return p.state != "air"); var n := await until(func() -> bool: return p.state == "ground"); tell(m[0] + ", stands still for", n * TICK, m[2], TIME)
	# a jump 0.10 after the edge still counts, one after 0.15 does not; one pressed 0.10 before landing counts
	for m: Array in [[4, 1.0], [8, 0.0]]:
		await place(Vector3(5, 2, -14.5), 0.0); p.orders.way = Vector3(0, 0, 1); await until(func() -> bool: return p.state == "air"); await wait(m[0]); p.orders.press("jump"); await wait(2); tell("jump %.2f after the edge" % ((m[0] + 1) * TICK), float(p.jumped), m[1], 0.0, "")
	await place(ROOM); p.orders.press("jump"); await wait(37); p.orders.press("jump"); await wait(14); tell("jump pressed just before landing", float(p.position.y > 0.1), 1.0, 0.0, "")
func roll() -> void:
	for m: Array in [["roll", Vector3(0, 0, -1), p.feel.roll], ["backstep", Vector3.ZERO, p.feel.backstep]]:
		var r: Dictionary = m[2]; await place(FIELD); var from := p.position; p.orders.way = m[1]; p.orders.press("roll"); await physics_frame; var n := 0; var safe := 0; var way := 0.0
		while n < 90 and (p.state == "roll" or n == 0): await physics_frame; n += 1; safe += int(p.safe()); if p.state == "roll": way = flat(p.position - from).length()
		p.orders.way = Vector3.ZERO; tell(m[0] + ", way", way, absf(r.way), absf(r.way) * WAY, "m"); tell(m[0] + ", safe for", safe * TICK, r.safe, TIME); tell(m[0] + ", walks after", n * TICK, r.all, TIME)
		await place(FIELD); p.orders.way = m[1]; p.orders.press("roll"); await wait(3); p.orders.way = Vector3.ZERO; await wait(roundi(r.out / TICK) - 14); p.orders.press("light"); var k := await until(func() -> bool: return p.state == "blow"); tell(m[0] + ", next from", (3 + roundi(r.out / TICK) - 14 + k - 1) * TICK, r.out, TIME)

# Brings him to the first blow of a kind; returns when it has just begun.
func open(kind: String) -> void:
	match kind:
		"sprint": p.orders.way = Vector3(0, 0, -1); p.orders.sprint = true; await wait(50); p.orders.press("light"); await wait(1); p.orders.way = Vector3.ZERO; p.orders.sprint = false
		"roll": p.orders.way = Vector3(0, 0, -1); p.orders.press("roll"); await wait(30); p.orders.way = Vector3.ZERO; p.orders.press("light")
		"jump_light", "jump_heavy": p.orders.press("jump"); await wait(6); p.orders.press(kind.trim_prefix("jump_"))
		"counter": p.counter = 0.5; p.orders.press("heavy")
		"light1", "light2", "light3", "light1_heavy", "light2_heavy": p.orders.press("light")
		"heavy_heavy", "heavy": p.orders.press("heavy")
		"deep": foe.fresh(p.position + p.forward() * 1.5, p.yaw + PI); p.mates = [p, foe]; Pain.give_way(foe, {by = p, direction = p.forward()}, "open"); await wait(20); p.orders.press("light")
		"heavy_full": p.orders.heavy = true; p.orders.press("heavy")
	var then: Array = {light2 = ["light"], light3 = ["light", "light"], light1_heavy = ["heavy"], light2_heavy = ["light", "heavy"], heavy_heavy = ["heavy"]}.get(kind, [])
	await until(func() -> bool: return p.state == "blow")
	for t: String in then: var was: String = p.blow_id; await until(func() -> bool: return p.t >= p.blow.next - 0.1); p.orders.press(t); await until(func() -> bool: return p.blow_id != was)
func blows() -> void:
	foe.position = Vector3(-15, 0, 15); ring.foes[1].position = Vector3(-15, 0, 12); foe.home = foe.position; ring.foes[1].home = ring.foes[1].position
	for id: String in p.table().blows:
		var m: Dictionary = p.table().blows[id]; var air: bool = m.get("air", false); var falls: bool = m.get("falls", false); await place(ROOM); await open(id); var full := id == "heavy_full"
		if not full and p.blow_id != id: print("X  came to ", p.blow_id, " instead of ", id); bad += 1; continue
		var t0 := ticks; var still := 0; var from := p.position; var far := 0.0; var on := 0.0; var off := 0.0; var touched := 0; log_.clear()
		while p.state == "blow" and ticks < t0 + 200:
			await physics_frame; still += int(p.stop > 0)          # standing still after a hit does not count
			if p.state == "blow": far = maxf(far, (p.position - from).dot(p.forward()))
			if touched == 0 and p.fall_t >= 0.0: touched = ticks
			if p.cutting: var b: Array = p.figure.blade(); on = maxf(on, (b[2] - p.position).dot(p.forward()))
		var all := (ticks - t0 - still) * TICK; p.orders.heavy = false; var cuts := log_.filter(func(e: Dictionary) -> bool: return e.what == "cut")
		if cuts.size() < 2: print("X  ", id, " has no cut"); bad += 1; continue
		off = (cuts[1].tick - cuts[0].tick - still) * TICK; print("   %s: reach %.2f m" % [id, on])
		if falls: most(id + ", wind-up at least 0.28", m.windup, (cuts[0].tick - t0 + 1) * TICK, "s")
		else: tell(id + ", wind-up", (cuts[0].tick - t0 + 1) * TICK, m.windup, TIME)
		tell(id + ", active", off, m.active, TIME)
		if air: tell(id + ", after landing", (ticks - touched) * TICK, m.recovery, TIME * 1.5)
		else: tell(id + ", whole", all, m.windup + m.active + m.recovery, TIME * 1.5); if not id in ["sprint", "deep"]: tell(id + ", way", far, m.way, maxf(m.way * WAY, 0.03), "m")
		for what: Array in [["next", "light"], ["out", "roll"]]:
			await place(ROOM); await open(id); t0 = ticks; still = 0; var began: String = p.blow_id; touched = 0; var done := 0
			while ticks < t0 + 200 and done == 0:
				if p.blow_id != began and not (full and p.blow_id == "heavy_full") or p.state != "blow": done = ticks
				if full and p.blow_id == "heavy_full": began = "heavy_full"
				if touched == 0 and p.fall_t >= 0.0: touched = ticks
				if done == 0 and (p.cutting or p.since() > m.windup if not air else p.fall_t >= 0.0): p.orders.press(what[1])
				if done == 0: await physics_frame; still += int(p.stop > 0)
			p.orders.heavy = false; tell("%s, %s" % [id, what[0]], (done - still - (touched if air else t0)) * TICK, m[what[0]], TIME * 1.5)

# Three presses half a second apart are three swings; and nothing happens long after the last press.
func press() -> void:
	foe.position = Vector3(-15, 0, 15); foe.home = foe.position; var few := 0; var late := 0.0
	for gap_: int in [18, 24, 27, 30, 33]:
		for off: int in 4:
			await place(ROOM); await wait(off); var came := {}; var last := 0; var n := 0
			for i in 260:
				if i % gap_ == 0 and n < 3: p.orders.press("light"); n += 1; last = i
				var was: String = p.blow_id; await physics_frame
				if p.blow_id != "" and p.blow_id != was: came[p.blow_id] = true; late = maxf(late, (i - last) * TICK)
			if gap_ >= 27 and came.size() < 3: few += 1; print("X  presses %.2f apart gave %s" % [gap_ * TICK, came.keys()])
	bad += few; tell("rows of three presses 0.45-0.55 apart with a swing missing", few, 0, 0, "of 12"); most("a swing begins after the last press at most", late, p.feel.press.kept_blow + TIME, "s")
# Weapons: how long it takes, in every situation, and that nothing jumps.
func change() -> void:
	for m: Array in [["next", "axe"], ["next", "bow"], ["next", "great"], ["bow", "bow"], ["axe", "axe"], ["great", "great"]]:
		await place(FIELD); p.orders.press(m[0]); await physics_frame; await physics_frame; var n := await until(func() -> bool: return p.swap.is_empty()); tell("change to " + m[1], (n + 1) * TICK, p.feel.change.all, TIME * 1.5); tell("holds it", float(p.weapon == m[1]), 1, 0, ""); await wait(24); most("arm back from the shoulder 0.4 s later", p.figure.over, 0.0, "")
	await place(FIELD); p.orders.press("light"); await wait(30); p.orders.press("axe"); await until(func() -> bool: return p.weapon == "axe", 90); tell("after a blow", float(p.weapon == "axe" and p.state == "ground"), 1, 0, ""); p.orders.press("great"); await wait(40)
	await place(FIELD); p.orders.press("axe"); await wait(6); p.orders.press("light"); await wait(30); tell("a light pressed meanwhile comes after it", float(p.blow_id == "light1" and p.weapon == "axe"), 1, 0, "")
	await place(FIELD); p.orders.press("great"); await wait(4); p.orders.way = Vector3(0, 0, -1); p.orders.press("roll"); await wait(60); p.orders.way = Vector3.ZERO; tell("rolling meanwhile", float(p.weapon == "great"), 1, 0, "")
	var worst := 0.0
	for w: String in ["axe", "bow", "great"]:
		await place(FIELD); p.orders.press(w); var was: Vector3 = marks.lf.global_position
		for i in 40: await process_frame; worst = maxf(worst, marks.lf.global_position.distance_to(was) * 60.0); was = marks.lf.global_position
	most("fastest foot while changing", worst, 4.0, "m/s")
# A press for another weapon early in a blow waits for its end; a blow pressed while the weapons change waits for that (also with the bow in the hand).
func late() -> void:
	foe.position = Vector3(-15, 0, 15); foe.home = foe.position
	for w: String in ["great", "axe"]:
		if p.weapon != w: p.orders.press(w); await wait(40)
		for id: String in ["light1", "light3", "heavy", "heavy_full"]:
			for after: int in [1, 12]:
				if p.weapon != w: p.orders.press(w); await wait(40)
				await place(ROOM); await open(id); p.orders.heavy = id == "heavy_full"; await wait(after); p.orders.press("axe" if w == "great" else "great"); await until(func() -> bool: return p.state != "blow", 300); p.orders.heavy = false; await wait(45); tell("%s %s, change pressed %.2f after: has it" % [w, id, after * TICK], float(p.weapon != w), 1, 0, "")
	var hands_: Array = [0, 0]
	for i in range(1, 31, 2):
		p.orders.press("bow"); await wait(45); await place(ROOM); p.orders.press("great"); await wait(i); p.orders.press("light"); var drawn := [0]; var ear := func(_w: Node3D, _x: float) -> void: drawn[0] += 1
		ring.events.drew.connect(ear); await wait(1); await until(func() -> bool: return p.state == "blow", 40); ring.events.drew.disconnect(ear); hands_[0] += int(p.blow_id == "light1" and p.weapon == "great"); hands_[1] += drawn[0]; await until(func() -> bool: return p.state == "ground", 200)
	tell("from the bow to the sword and light 0.02-0.48 later: struck", hands_[0], 15, 0, "of 15"); tell("   shots begun", hands_[1], 0, 0, "")
# Locked on and nearer than 3 m, while the foe winds up: how much of his chest, head, arms and weapon the player's own body hides from the camera.
func cover() -> void:
	ring.eye.set_process(true); var sorts := ["soldier", "knight"]; if Moves.foes.has("ithrane"): sorts.append("ithrane")
	for m: Array in sorts.map(func(s: String) -> Array: return [s, true]) + sorts.map(func(s: String) -> Array: return [s, false]):
		var sort: String = m[0]; p.fresh(Vector3(0, 0, 4), PI); ring.stone.call_up(sort); var f := his(sort); f.mind.target = p; f.mind.awake = true; var near := 4.2 if f.tall > 2.5 else 3.0; var n := 0; var hid := {"any of him" = 0, chest = 0, head = 0, hand = 0, elbow = 0, weapon = 0}; var out := 0; var all := 0; var low := 9.0; var react := {}; var used := {}; var dice := RandomNumberGenerator.new(); dice.seed = dice_
		for i in 60 * 90:
			p.health = 100.0; p.stance = 0.0; f.health = f.health_all; f.stance = 0.0; if m[1]: plain([f], react, dice, used)
			else: p.orders.foe = f; p.orders.way = Vector3.ZERO; p.react = {}; if p.state != "ground": p.go("ground")
			if ring.eye.foe != f: ring.eye.take(f)
			await physics_frame
			if p.position.distance_to(f.position) > near or f.state != "blow" or f.t > f.blow.windup or p.state in ["down", "rise"]: continue
			n += 1; low = minf(low, ring.eye.position.y - p.position.y); var b: Array = f.figure.blade(); var spots := {chest = f.figure.capsules()[1][1], head = f.figure.bone("Head").origin, hand = b[0], elbow = f.figure.bone("RightLowerArm").origin, weapon = (b[1] + b[2]) / 2}
			spots["any of him"] = f.figure.bone("Hips").origin.lerp(spots.chest, 0.5)
			for k: String in spots: hid[k] += int(hidden_by(spots[k]))
			if not hidden_by(spots["any of him"]) and ["chest", "head", "elbow", "hand"].any(func(k: String) -> bool: return hidden_by(spots[k])): hid["any of him"] += 1
			all += 1; if not Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(ring.eye.unproject_position(b[0])) or ring.eye.is_position_behind(b[0]): out += 1
		print("   %s, the player %s: %d ticks of wind-ups nearer than %.1f m; hidden: %s; hand outside the picture %.0f%%; camera at least %.2f above his feet" % [sort, "fights" if m[1] else "stands still", n, near, ", ".join(hid.keys().map(func(k: String) -> String: return "%s %.0f%%" % [k, 100.0 * hid[k] / maxi(1, n)])), 100.0 * out / maxi(1, n), low])
		for k: String in ["chest", "hand", "weapon"]: most("%s: %s hidden" % [sort, k], 100.0 * hid[k] / maxi(1, n), 25.0, "%")
func hidden_by(at_: Vector3) -> bool:          # by his body, or by his arms
	var c: Vector3 = ring.eye.global_position; var parts: Array = p.figure.capsules(); for s: String in ["Left", "Right"]: parts.append([p.figure.bone(s + "UpperArm").origin, p.figure.bone(s + "LowerArm").origin, 0.07]); parts.append([p.figure.bone(s + "LowerArm").origin, p.figure.bone(s + "Hand").origin, 0.06])
	return parts.any(func(q: Array) -> bool: var two := Geometry3D.get_closest_points_between_segments(c, at_, q[0], q[1]); return two[0].distance_to(two[1]) < q[2])
# He stands where no stairs lead: on the 3 m block and the western ledge. They do not stand below and wait to be shot; they go out of his sight, and come when he comes down.
func ledges() -> void:
	for sort: String in ["soldier", "knight"]:
		for at_: Vector3 in [Vector3(-16, 3, -13.2), Vector3(-8.5, 2, -13.2)]:
			ring.stone.call_up(sort); await place(at_, 0.0); var f := his(sort); f.fresh(Vector3(-6, 0, -6), PI); f.mind.target = p; f.mind.awake = true; var seen := 0; var moved := 0.0
			for i in 900:
				p.position = at_; p.velocity = Vector3.ZERO; p.health = 100.0; var was := f.position; await physics_frame
				if i >= 420: seen += int(f.mind.sees()); moved += f.position.distance_to(was)
			print("   %s, he at %s: waits at %s, in sight %.0f%% of 8 s, walks %.1f m" % [sort, at_, f.position.snappedf(0.1), seen / 4.8, moved]); most("%s in sight of a man up there" % sort, seen / 4.8, 10.0, "%")
			await place(Vector3(0, 0, 6)); f.mind.awake = true; var n := await until(func() -> bool: p.health = 100.0; p.stance = 0.0; return f.position.distance_to(p.position) < 3.0, 1200); most("   comes again when he is down", n * TICK, 15.0, "s")
# Stance of foes: how much opens them, how long, and the deep blow.
func stance() -> void:
	for sort: String in ["soldier", "knight"]:
		ring.stone.call_up(sort); var f: Node3D = ring.foes.filter(func(x: Node) -> bool: return x.sort == sort)[0]; f.mind.target = null; f.position = Vector3(4, 0, 10.4); f.home = f.position; f.home_yaw = 0.0
		for w: String in ["great", "axe"]:
			p.orders.press(w); await wait(40); await place(FIELD); f.fresh(Vector3(4, 0, 10.4), 0.0); f.mind.target = null; f.health_all = 9999.0; f.health = 9999.0; var n := 0; var t0 := ticks
			while f.state != "open" and ticks < t0 + 1500:
				if p.state == "ground": p.position = f.position + Vector3(0, 0, 1.6); p.yaw = PI; f.yaw = 0.0
				if p.state == "ground" or p.state == "blow" and p.t > p.blow.next - 0.1: p.orders.press("light"); p.breath = 100.0
				await physics_frame
			n = log_.filter(func(e: Dictionary) -> bool: return e.what == "struck").size(); print("   %s opens after %d light blows of the %s, %.1f s" % [sort, n, w, (ticks - t0) * TICK]); most("%s: opens at all" % sort, float(f.state != "open"), 0, "")
			await until(func() -> bool: return p.state == "ground"); p.position = f.position + Vector3(0, 0, 1.6); p.yaw = PI; p.orders.press("light"); await wait(2); tell("then a light is the deep blow", float(p.blow_id == "deep"), 1, 0, ""); var h: float = f.health; await until(func() -> bool: return f.health < h or p.state == "ground", 120); tell("its damage", h - f.health, p.table().damage * 3.2, 0.01, ""); await wait(20); tell("he lies on the ground", float(f.state == "down"), 1, 0, ""); await wait(200)
		await place(FIELD); f.fresh(Vector3(4, 0, 10.4), 0.0); Pain.give_way(f, {by = p, direction = Vector3(0, 0, -1)}, "open"); var k := await until(func() -> bool: return f.state != "open", 300); tell(sort + ": open for", k * TICK, p.feel.stance.open, TIME * 1.5)
# The player dies and is back in two seconds, with the same foes.
func death() -> void:
	ring.stone.call_up("soldier"); var f: Node3D = ring.foes.filter(func(x: Node) -> bool: return x.sort == "soldier")[0]; await wait(30); f.suffer(50); p.health = 5.0; log_.clear(); Pain.receive(p, {by = f, damage = 20.0, stance = 5.0, strength = "small", place = p.position + Vector3.UP, direction = Vector3.RIGHT, seconds = 0.06})
	tell("dead", float(p.state == "dead"), 1, 0, ""); var n := await until(func() -> bool: return p.alive()); tell("back after", n * TICK, p.feel.react.again, 0.1); tell("health", p.health, 100, 0, ""); tell("the soldier too", f.health, 130, 0, "");
	var foot := 0.0; for i in 12: await process_frame; foot = maxf(foot, marks.lf.global_position.y - p.position.y)
	most("his foot stands on the ground at once", foot, 0.2); tell("stands", float(p.state == "ground" and p.position.distance_to(Vector3(0, 0, 9)) < 0.1), 1, 0, "")
	f.health = 5.0; Pain.receive(f, {by = p, damage = 20.0, stance = 5.0, strength = "large", place = f.position + Vector3.UP, direction = Vector3.RIGHT, seconds = 0.06}); await wait(120); tell("a dead foe stays down", float(f.state == "dead"), 1, 0, ""); ring.stone.call_up("soldier"); await wait(3); tell("and is called back", float(f.alive() and f.health == 130.0), 1, 0, "")

func his(sort: String) -> Node3D: return ring.foes.filter(func(x: Node) -> bool: return x.sort == sort)[0]
# One blow of a foe on order, the player where it hurts. Returns when the wind-up begins.
func strike(f: Node3D, id: String, far: float) -> void:
	await place(FIELD); f.fresh(p.position + Vector3(0, 0, -far), 0.0); f.mind.target = null; f.orders.foe = p; p.yaw = PI; await wait(30); log_.clear(); f.orders.press(id); await until(func() -> bool: return f.state == "blow", 10)
# Every blow of the foes: its times, that turning ends 0.20 before the cut, that it reaches, and that it hits exactly when the blade is seen to touch.
func windups() -> void:
	for sort: String in ["soldier", "knight"]:
		ring.stone.call_up(sort); var f := his(sort)
		for id: String in f.table().blows:
			var m: Dictionary = f.table().blows[id]; var far: float = 4.0 if id == "leap" else 1.6 if id in ["pair2", "back"] else 1.9
			await strike(f, id, far); var t0 := ticks - 1; var turned := 0.0; var last := 0.0
			for i in 200:          # he steps round him all the time
				if f.state != "blow": break
				p.position = f.position + Vector3(0, 0, 3).rotated(Vector3.UP, f.yaw + 1.2); last = f.yaw; await physics_frame; if absf(angle_difference(last, f.yaw)) > 0.0001 and f.t < m.windup: turned = f.t
			var cuts := log_.filter(func(e: Dictionary) -> bool: return e.what == "cut" and e.args[0] == f)
			if cuts.size() < 2: print("X  ", id, " has no cut"); bad += 1; continue
			tell("%s %s, wind-up" % [sort, id], (cuts[0].tick - t0) * TICK, m.windup, TIME); most("%s %s, wind-up at least %.2f" % [sort, id, 0.4 if id in ["pair2", "back"] else 0.55], 0.4 if id in ["pair2", "back"] else 0.55, m.windup, "s"); most("   last turning before the cut", turned, m.windup - 0.2 + TIME, "s"); tell("   active", (cuts[1].tick - cuts[0].tick) * TICK, m.active, TIME); tell("   whole", (ticks - t0) * TICK, m.windup + m.active + m.recovery, TIME * 2)
			var hits := 0; for k in 10: await strike(f, id, far + 0.04 * k - 0.2); await until(func() -> bool: return f.state != "blow" or p.health < 100.0, 200); hits += int(p.health < 100.0)
			tell("   hits a man who stands still at %.1f m" % far, hits, 10, 0, "of 10")
# 100 rolls started 0.05 to 0.25 before the soldier's cut lands, rolling on the spot: only the safe time counts.
func dodge() -> void:
	ring.stone.call_up("soldier"); var f := his("soldier"); var way: float = p.feel.roll.way; p.feel.roll.way = 0.0001; await strike(f, "cut", 1.9); var n := await until(func() -> bool: return p.health < 100.0, 90); print("   it lands %.3f after the wind-up began" % (n * TICK)); var hit := 0; var early := 0
	for i in 100: hit += int(await rolled(f, n - 3 - i % 13))
	for i in 10: early += int(await rolled(f, n - 33))
	p.feel.roll.way = way; tell("100 rolls 0.05-0.25 before it lands: hit", hit, 0, 0, "times"); tell("10 rolls 0.55 before: hit", early, 10, 0, "times")
func rolled(f: Node3D, after: int) -> bool:
	await strike(f, "cut", 1.9); await wait(maxi(0, after)); p.orders.way = Vector3(0, 0, -1); p.orders.press("roll"); await wait(1); p.orders.way = Vector3.ZERO; await until(func() -> bool: return f.state != "blow", 200); return p.health < 100.0
# The low sweep: 20 jumps 0.12 to 0.40 before it lands miss, 20 standing are hit.
func low() -> void:
	ring.stone.call_up("knight"); var f := his("knight"); await strike(f, "sweep", 1.9); var n := await until(func() -> bool: return p.health < 100.0, 120); print("   it lands %.3f after the wind-up began" % (n * TICK)); var jumped := 0; var stood := 0
	for i in 20:
		await strike(f, "sweep", 1.9); await wait(n - 7 - i % 18); p.orders.press("jump"); await until(func() -> bool: return f.state != "blow", 200); jumped += int(p.health < 100.0)
		await strike(f, "sweep", 1.6 + 0.03 * i); await until(func() -> bool: return f.state != "blow", 200); stood += int(p.health < 100.0)
	tell("20 jumps 0.12-0.40 before it: hit", jumped, 0, 0, "times"); tell("20 times standing: hit", stood, 20, 0, "times")
func stone() -> void:
	for m: Node3D in ring.stone.marks:
		await place(m.global_position); ring.stone.use(); await wait(150 if ring.stone.name_of(m) == "endless" else 5); var there: Array = ring.foes.filter(func(x: Node) -> bool: return x.alive()).map(func(x: Node) -> String: return x.sort); print("   ", m.name, " -> ", there); var want: Array = ["soldier"] if ring.stone.name_of(m) == "endless" else ring.stone.CALLS[ring.stone.name_of(m)]; if there.any(func(s: String) -> bool: return not s in want) or there.is_empty(): bad += 1; print("X  wrong")
	ring.stone.call_up("knight"); var f := his("knight"); f.mind.target = p; await place(Vector3(3, 2, -15.5)); f.fresh(Vector3(3, 0, -9), 0.0); f.mind.awake = true; var n := await until(func() -> bool: p.health = 100.0; p.stance = 0.0; return f.position.y > 1.9, 1500); most("he finds the stairs to a man on the 2 m ledge", n * TICK, 24.0, "s")

# Does each foe use everything he can? A man who cannot die stands before him, then stays behind him.
func minds() -> void:
	for sort: String in ["soldier", "knight"]:
		p.fresh(Vector3(0, 0, 0), PI); ring.stone.call_up(sort); var f := his(sort); f.mind.target = p; var seen := {}
		for i in 7200:
			p.health = 100.0; p.stance = 0.0; p.stop = 0; if p.state in ["hurt", "down", "rise"]: p.go("ground")
			if i % 900 == 0: p.position = f.position + f.forward() * 4.5
			if i > 5400: p.position = f.position - f.forward() * 1.6          # behind him
			await physics_frame; if f.blow_id != "": seen[f.blow_id] = seen.get(f.blow_id, 0) + int(f.t <= TICK * 1.5)
		print("   ", sort, " ", seen); tell(sort + ": blows never used", f.table().blows.size() - seen.size(), 0, 0, "")
func soldier() -> void: await fights("soldier", 6)
func knight() -> void: await fights("knight", 3)
func both() -> void: await fights("both", 3)
func half_hour() -> void: var t0 := ticks; while ticks < t0 + 108000: await fights("both", 4); await fights("knight", 2); await fights("soldier", 2)
# A plain player: locked on, walks up, strikes in the rests, rolls aside most of the time when a cut comes, sometimes too late.
func fights(sort: String, many: int) -> void:
	p.fresh(Vector3(0, 0, 4), PI); ring.stone.call_up(sort); for f: Node in ring.foes: if f.mind: f.mind.target = p
	var alone := await until(func() -> bool: return not p.alive(), 3600); most("who stands still is dead after", alone * TICK, 40.0, "s"); await until(func() -> bool: return p.alive(), 200)
	var won := 0; var dice := RandomNumberGenerator.new(); dice.seed = dice_; var used := {}; var gaps: Array = []; var together := 0; var stuck := 0.0; var long := []
	for k in many:
		p.fresh(Vector3(0, 0, 6), PI); ring.stone.call_up(sort); var those: Array = ring.foes.filter(func(x: Node) -> bool: return x.alive()); for f: Node in those: f.mind.target = p
		if p.weapon != ["great", "axe"][k % 2]: p.orders.press(["great", "axe"][k % 2])
		log_.clear(); var t0 := ticks; var react := {}; var quiet := 0; var hurt := 0.0; var before := 100.0
		while ticks < t0 + 60 * 150 and p.alive() and those.any(func(x: Node) -> bool: return x.alive()):
			var got := plain(those, react, dice, used); var near: Node3D = got[0]; var busy: int = got[1]; together = maxi(together, busy)
			quiet = quiet + 1 if busy == 0 and near.state == "ground" else 0; stuck = maxf(stuck, quiet * TICK); hurt += maxf(0.0, before - p.health); before = p.health; await physics_frame
		p.orders.way = Vector3.ZERO; var win: bool = p.alive(); won += int(win); long.append((ticks - t0) * TICK); var bp: int = log_.filter(func(e: Dictionary) -> bool: return e.what == "struck" and e.args[0] == p).size(); print("   %s, %s: %s after %.0f s, struck %d times, lost %.0f of 100" % [sort, p.weapon, "won" if win else "lost", long.back(), bp, hurt])
		if (ticks - t0) >= 60 * 150: bad += 1; print("X  no end")
		if not win: await until(func() -> bool: return p.alive(), 200)
	print("   won %d of %d; blows seen: %s" % [won, many, ", ".join(used.keys())]); most("most at once", together, 2, ""); most("longest time without a blow of his", stuck, 9.0, "s")

func plain(those: Array, react: Dictionary, dice: RandomNumberGenerator, used: Dictionary) -> Array:          # one tick of him; gives [the nearest foe, how many strike]
	var near: Node3D = null; for f: Node3D in those: if f.alive() and (near == null or f.position.distance_to(p.position) < near.position.distance_to(p.position)): near = f
	var o: RefCounted = p.orders; o.foe = near; o.way = Vector3.ZERO; o.guard = false; var to := flat(near.position - p.position); var danger: Node3D = null; var busy := 0
	for f: Node3D in those:
		if f.alive() and f.state == "blow":
			used[f.blow_id] = true; busy += 1; var id: int = f.get_instance_id(); if not react.has(id) or react[id][0] != f.blow_id: react[id] = [f.blow_id, dice.randf_range(0.10, 0.34) if dice.randf() < 0.8 else -1.0]
			if f.t < f.blow.windup and f.blow.windup - f.t < react[id][1] and f.position.distance_to(p.position) < 4.0: danger = f
		else: react.erase(f.get_instance_id())
	if danger and p.state in ["ground", "blow"]: o.way = to.normalized().cross(Vector3.UP); o.press("jump" if danger.blow.get("low", false) and dice.randf() < 0.5 else "roll")
	elif busy > 0 and near.state == "blow" and near.t < near.blow.windup: o.way = -to.normalized() * 0.4 if to.length() < 3.0 else Vector3.ZERO
	elif to.length() > 2.0: o.way = to.normalized()
	elif p.breath > 25.0 and o.pressed == "" and (p.state == "ground" or p.state == "blow" and p.t > p.blow.next - 0.1): o.press("heavy" if dice.randf() < 0.25 else "light")
	return [near, busy]
# Foes without end (waves.gd), half an hour of the game or minutes=N: never more than three, nobody stuck, nobody appears near, nothing grows. Every second life he bears four times as much, to see the later groups.
func endless() -> void:
	var minutes := 30.0; for a: String in OS.get_cmdline_user_args(): if a.begins_with("minutes="): minutes = float(a.substr(8))
	var seen := {most = 0, near = 99.0, sight = 99.0, count = 0, best = 0, busy = 0, groups = 0, gifts = 0}; var react := {}; var used := {}; var dice := RandomNumberGenerator.new(); dice.seed = dice_; var since := {}; var worst := 0.0; var lives := 0; var numbers := []; var sorts := {}; var slow: Array = []
	ring.events.came.connect(func(f: Node3D) -> void:
		var far: float = f.position.distance_to(p.position); seen.count += 1; seen.near = minf(seen.near, far); if not ring.waves.hidden(f.position): seen.sight = minf(seen.sight, far)
		since[f] = [f.position, 0]; seen.groups = maxi(seen.groups, ring.waves.step); sorts[f.sort] = sorts.get(f.sort, 0) + 1)
	ring.events.healed.connect(func(_w: Node3D, _m: float) -> void: seen.gifts += 1); ring.events.beaten.connect(func(n: int) -> void: seen.best = maxi(seen.best, n))
	ring.stone.call_up("endless"); var t0 := ticks; var empty := 0; var longest := 0
	while ticks < t0 + roundi(minutes * 3600.0):
		var those: Array = ring.foes.filter(func(x: Node) -> bool: return x.mind != null and x.alive()); seen.most = maxi(seen.most, those.size())
		empty = empty + 1 if those.is_empty() and p.alive() else 0; longest = maxi(longest, empty)
		if those.is_empty() or not p.alive(): p.orders.way = Vector3.ZERO; p.orders.foe = null
		else:
			var w: String = ["great", "bow", "axe"][ring.waves.beaten / 3 % 3]; if p.weapon != w and p.state == "ground" and p.swap.is_empty(): p.orders.press(w)
			seen.busy = maxi(seen.busy, plain(those, react, dice, used)[1])
		for f: Node3D in those:          # stuck: wants to get to him and does not come nearer
			if not since.has(f): continue
			if f.position.distance_to(p.position) < 6.0 or f.position.distance_to(since[f][0]) > 1.0: since[f] = [f.position, ticks]
			elif since[f][1] == 0: since[f][1] = ticks
			worst = maxf(worst, (ticks - since[f][1]) * TICK)
		var was: bool = p.alive(); await physics_frame
		if was and not p.alive(): lives += 1; p.health_all = 400.0 if lives % 2 else 100.0
		if (ticks - t0) % 3600 == 0: log_.clear(); numbers.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	p.health_all = 100.0; print("   %d came %s, he fell %d times, most beaten in one life %d, group reached %d, gifts %d; blows seen: %s" % [seen.count, sorts, lives, seen.best, seen.groups, seen.gifts, ", ".join(used.keys())])
	for i in numbers.size(): if i % 5 == 0 or i == numbers.size() - 1: print("      minute %2d: %d nodes, %d objects, %.1f MB, %d without a parent" % [i + 1, numbers[i][0], numbers[i][1], numbers[i][2], numbers[i][3]])
	most("alive at once", seen.most, 3, ""); most("striking at once", seen.busy, 2, ""); tell("nobody appeared nearer than", minf(seen.near, 10.0), 10.0, 0.01, "m"); tell("nobody appeared in sight nearer than", minf(seen.sight, 14.0), 14.0, 0.01, "m"); most("longest without coming nearer", worst, 6.0, "s"); most("longest without any foe", longest * TICK, 6.0, "s")
	if numbers.size() > 3: var a: Array = numbers[2]; var z: Array = numbers.back(); most("nodes more than after 3 minutes", z[0] - a[0], 60, ""); most("memory more than after 3 minutes", z[2] - a[2], 4.0, "MB")

# From the press to the first picture in which something moved by 1 cm more than it does without a press.
func answer() -> void:
	for m: String in ["light", "heavy", "roll", "jump", "walk", "guard"]:
		var runs := []
		for pressed: bool in [false, true]:
			await place(FIELD)
			if pressed and m == "walk": p.orders.way = Vector3(1, 0, 0)
			elif pressed and m == "guard": p.orders.guard = true
			elif pressed: p.orders.press(m)
			runs.append(await watch(12))
		var first := 99
		for i in 12:
			for k: String in marks:
				if first == 99 and (runs[1][i][k] as Vector3).distance_to(runs[1][0][k]) > 0.01 + (runs[0][i][k] as Vector3).distance_to(runs[0][0][k]): first = i
		most("press of %s to the first change" % m, first * TICK, 0.05, "s")
func watch(n: int) -> Array:          # the first one is still the picture before the press
	var out := []
	for i in n:
		await process_frame; var at := {}
		for k: String in marks: at[k] = marks[k].global_position
		out.append(at)
	return out

# Plays a route of presses, calling each once a picture. Gives the blows that came.
func play(route: Array, each: Callable) -> Array:
	var came := []; var i := 1; var first: String = route[0]; var skip := 0 if not first in ["jump", "sprint", "roll", "counter"] else 1
	if first == "jump": p.orders.press("jump"); await wait(6); first = "jump_" + route[1]; i = 2; p.orders.press(first.trim_prefix("jump_")); await wait(1)
	elif first == "sprint" or first == "roll" or first == "counter": await open(first); i = 2
	else: p.orders.press(first); await wait(1)
	await until(func() -> bool: return p.state == "blow"); came.append(p.blow_id); var end := ticks + 420
	while p.state == "blow" and ticks < end:
		if i < route.size() and came.size() == i - skip and not p.cutting and (p.fall_t >= 0.0 and p.t > p.fall_t + p.blow.next - 0.1 if p.blow.get("air", false) else p.t > p.blow.next - 0.1): p.orders.press(route[i]); i += 1
		var was: String = p.blow_id; await process_frame; each.call()
		if p.state == "blow" and p.blow_id != was: came.append(p.blow_id)
	return came
# No clip twice in a route, neighbours from different sides. The side is measured: where the tip goes while the blade cuts, seen by him.
func routes() -> void:
	foe.position = Vector3(-15, 0, 15); foe.home = foe.position; var sides := {}
	for name_: String in ROUTES:
		await place(ROOM); var at := []; var spot := func() -> void:
			if p.cutting: at.append([p.blow_id, (p.figure.arm.to_global(p.figure.grip[1]) - p.figure.global_position).rotated(Vector3.UP, -p.yaw)])
		var route: Array = ROUTES[name_].duplicate(); if route[0] == "sprint": route = ["sprint", ""] + route.slice(2)
		elif route[0] == "roll": route = ["roll", ""] + route.slice(2)
		var came := await play(route, spot); var clips := came.map(func(b: String) -> String: return p.table().blows[b].anim); var text := ""; var last := ""
		for b: String in came:
			var mine := at.filter(func(e: Array) -> bool: return e[0] == b); if mine.size() < 2: text += b + " (no cut) "; bad += 1; continue
			var a: Vector3 = mine[0][1]; var z: Vector3 = mine.back()[1]; var high := 0.0; for e: Array in mine: high = maxf(high, e[1].y)
			var side := "overhead" if a.y - z.y > 1.0 and absf(a.x - z.x) < 0.8 else "R>L" if z.x > a.x else "L>R"; var full := side + (" down" if a.y - z.y > 0.5 else " up" if z.y - a.y > 0.5 else " level"); text += "%s %s, " % [b, full]
			if full == last: bad += 1; text += "(SAME SIDE) "
			last = full; sides[b] = full
		var wanted: int = ROUTES[name_].size() - (1 if route[0] in ["sprint", "roll", "jump", "counter"] and ROUTES[name_].size() > 1 else 0); var twice := false
		for c: String in clips: twice = twice or clips.count(c) > 1
		if twice or came.size() != wanted: bad += 1
		print("%s %-14s %s %s" % ["X " if twice or came.size() != wanted else "  ", name_, text, "A CLIP TWICE" if twice else ""])
# Standing feet: the way a foot makes while it is low, from picture to picture; and the left hand against the second grip.
func feet() -> void:
	foe.position = Vector3(-15, 0, 15); foe.home = foe.position; ring.foes[1].position = Vector3(-15, 0, 12); ring.foes[1].home = ring.foes[1].position; var s := {}
	var see := func() -> void:
		var hand: float = marks.hand.global_transform.orthonormalized().translated_local(p.figure.PALM).origin.distance_to(p.figure.arm.to_global(p.figure.grip[2] + Vector3.UP * p.figure.slip))          # it may slide up the grip at a full stretch, never leave it
		if p.figure.hand_much >= 1.0 and hand > s.get("hand", 0.0): s.hand = hand; s.whose = "%s %.2f" % [p.blow_id if p.blow_id else p.state, p.t]
		for k: String in ["l", "r"]:
			var at: Vector3 = marks[k].global_position; var rest: float = p.figure.feet.legs[0].rest; var low: bool = at.y - p.position.y < rest + 0.012 and not p.figure.feet.loose
			if not low: s.erase(k + "at")
			elif not s.has(k + "at"): s[k + "at"] = at
			else:
				var far := flat(at - s[k + "at"]).length(); if far > s.get("slid", 0.0): s.slid = far; s.when = "%s %.2f %s" % [p.blow_id if p.blow_id else p.state, p.t, k]
	for name_: String in ROUTES:
		await place(ROOM); s.clear(); var route: Array = ROUTES[name_].duplicate(); if route[0] in ["sprint", "roll"]: route[1] = ""
		await play(route, see); most("%s: standing foot slides (%s)" % [name_, s.get("when", "")], s.get("slid", 0.0), 0.04); most("%s: left hand from the grip (%s)" % [name_, s.get("whose", "")], s.get("hand", 0.0), 0.02)
	for m: Array in [["walk", 0.5, false], ["run", 1.0, false], ["sprint", 1.0, true]]:
		await place(ROOM); s.clear(); p.orders.way = Vector3(0, 0, -m[1]); p.orders.sprint = m[2]; await wait(20)
		for i in 100: await process_frame; see.call()
		most("%s: standing foot slides (%s)" % [m[0], s.get("when", "")], s.get("slid", 0.0), 0.04); most(m[0] + ": left hand from the grip", s.get("hand", 0.0), 0.02)

	# wrung: thigh, shin and arm turned about their own length against the clip, by the solvers
	var before := Tap.new(); var after := Tap.new(); var sk: Skeleton3D = p.figure.bones; sk.add_child(before); sk.move_child(before, p.figure.hand_ik.get_index()); sk.add_child(after); var worst := {}
	for m: Array in [["way", Vector3.ZERO, false], ["way", Vector3(0, 0, -0.5), false], ["way", Vector3(0, 0, -1), false], ["way", Vector3(0, 0, -1), true], ["light", Vector3.ZERO, false], ["heavy", Vector3.ZERO, false]]:
		await place(ROOM); p.orders.way = m[1]; p.orders.sprint = m[2]; if m[0] != "way": p.orders.press(m[0])
		await wait(20)
		for i in 70:
			await process_frame
			for k: String in before.out: if not "Arm" in k or p.figure.hand_much >= 1.0: worst[k] = maxf(worst.get(k, 0.0), rad_to_deg(absf(wrapf(2.0 * atan2((before.out[k].inverse() * after.out[k]).get_rotation_quaternion().y, (before.out[k].inverse() * after.out[k]).get_rotation_quaternion().w), -PI, PI))))
	for k: String in worst: most(k + ": wrung", worst[k], 60.0, "degrees")          # turned the wrong way it is 175
class Tap extends SkeletonModifier3D:          # reads the bones where it stands among the modifiers
	var out := {}
	func _process_modification_with_delta(_d: float) -> void:
		for b: String in ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftUpperArm", "LeftLowerArm"]: out[b] = get_skeleton().get_bone_global_pose(get_skeleton().find_bone(b)).basis.orthonormalized()

# 60 swings around the target: is a blade seen in him, and only then, a hit? The picture is measured, not the rule: blade and body as drawn, 240 a second.
func touch() -> void:
	var ids := ["light", "heavy", "light2", "light3", "light1_heavy", "light2_heavy"]; var wrong := 0; var hits := 0; var n := 0; ring.foes[1].position = Vector3(15, 0, 15); ring.foes[1].home = Vector3(15, 0, 15)
	for i in 60:
		var id: String = ids[i % 6]; var dist := (1.6 + 1.7 * fposmod(i * 0.618, 1.0)) * (1.0 if p.weapon == "great" else 0.72); var off := deg_to_rad(-50 + 100 * fposmod(i * 0.382, 1.0)); foe.position = Vector3(0, 0, 0); foe.home = foe.position; foe.yaw = i; foe.go("ground"); foe.velocity = Vector3.ZERO
		await place(foe.position + Vector3(sin(off), 0, cos(off)) * dist); await open("light1" if id == "light" else id); log_.clear(); var s := {near = 9.0, hit = false}; var last: String = p.blow_id
		while p.state == "blow" and p.blow_id == last:
			await process_frame
			if log_.any(func(e: Dictionary) -> bool: return e.what == "struck"): s.hit = true
			if p.cutting and not s.hit or p.cutting and p.stop > 0: s.near = minf(s.near, gap())
		n += 1; hits += int(s.hit); var limit := 0.05
		if s.hit and s.near > limit + 0.03 or not s.hit and s.near < 0.0: wrong += 1; print("X  %s at %.2f m, %3.0f degrees: %s, closest %.3f" % [id, dist, rad_to_deg(off), "hit" if s.hit else "no hit", s.near])
	bad += wrong; print("   %d swings, %d hits, %d wrong" % [n, hits, wrong])
	if hits < 20 or hits > 55: bad += 1; print("X  a check with only hits or only misses says nothing")
func gap() -> float:          # from the drawn blade to the drawn body, below 0 = inside
	var a: Vector3 = p.figure.arm.to_global(p.figure.grip[0]); var b: Vector3 = p.figure.arm.to_global(p.figure.grip[1]); var out := 9.0; var there: Transform3D = foe.figure.now.affine_inverse(); var here: Transform3D = foe.figure.global_transform
	for c: Array in foe.figure.capsules(): var q := Geometry3D.get_closest_points_between_segments(a, b, here * (there * c[0]), here * (there * c[1])); out = minf(out, q[0].distance_to(q[1]) - c[2])
	return out

# Blows that arrive: guarded, countered, rolled through, and taken.
func arrive(strength := "small") -> float: return p.receive({by = foe, damage = 20.0, stance = 10.0, strength = strength, place = p.position + Vector3.UP, direction = Vector3.RIGHT, seconds = 0.07})
func guard() -> void:
	var g: Dictionary = p.feel.guard; foe.position = Vector3(4, 0, 10); foe.home = foe.position
	await place(FIELD); p.orders.guard = true; await wait(12); arrive(); tell("guarded, damage of 20", 100.0 - p.health, 20 * (1 - g.takes), 0.01, ""); tell("guarded, breath", 100.0 - p.breath, 20 * g.breath, 0.01, "")
	await wait(20); p.orders.press("heavy"); await wait(3); tell("heavy 0.33 after it: guard counter", float(p.blow_id == "counter"), 1.0, 0.0, "")
	await place(FIELD); p.orders.guard = true; await wait(12); arrive(); await wait(45); p.orders.press("heavy"); await wait(3); tell("heavy 0.75 after it: a plain heavy", float(p.blow_id == "heavy"), 1.0, 0.0, "")
	await place(FIELD); p.orders.guard = true; await wait(12); p.breath = 5.0; arrive(); await wait(6); tell("no breath left: guard open", float(p.guard_open > 0.5), 1.0, 0.0, "")
	var safe := 0
	for i in 40: await place(FIELD); p.orders.way = Vector3(0, 0, 1); p.orders.press("roll"); await wait(2 + i % 24); p.orders.way = Vector3.ZERO; safe += int(arrive() < 0.0)
	tell("blows during the safe part of a roll that miss", safe, 40, 0, "of 40")
	await place(FIELD); p.orders.way = Vector3(0, 0, 1); p.orders.press("roll"); await wait(32); tell("a blow 0.52 into the roll hits", float(arrive() >= 0.0), 1.0, 0.0, "")
	for m: Array in [["small", "hurt", p.feel.react.small], ["large", "hurt", p.feel.react.large], ["down", "down", p.feel.react.down + p.feel.react.rise]]:
		await place(FIELD); p.orders.way = Vector3.ZERO; arrive(m[0]); await until(func() -> bool: return p.stop == 0); var was: String = p.state; var n := await until(func() -> bool: return p.state == "ground"); tell("%s blow, %s for" % [m[0], was], n * TICK, m[2], TIME * 2)
	await place(FIELD); p.orders.press("heavy"); await wait(26); arrive("small"); await wait(10); tell("a small hit does not stop a heavy", float(p.state == "blow"), 1.0, 0.0, "")
# The camera stays inside the yard, wherever he stands and looks.
func camera() -> void:
	var out := 0; var close := 9.0
	for at: Vector3 in [Vector3(0, 0, 17.4), Vector3(17.4, 0, 17.4), Vector3(-17.4, 0, 0), Vector3(8, 0, 10.6), Vector3(11, 0, -12.6), Vector3(-1.5, 0, -15.5), Vector3(-16, 3, -15.5)]:
		await place(at)
		for i in 16:
			ring.eye.turn = i * 22.5; for k in 8: await process_frame
			var c: Vector3 = ring.eye.global_position; close = minf(close, ring.eye.dist); var q := PhysicsPointQueryParameters3D.new(); q.position = c; q.collision_mask = 1
			if absf(c.x) > 18.0 or absf(c.z) > 18.0 or c.y < 0.0 or not p.get_world_3d().direct_space_state.intersect_point(q).is_empty(): out += 1
	tell("camera inside a wall, of 112 views", out, 0, 0, "times"); print("   closest to him: %.2f m" % close)

# Every key and button, as if pressed.
func hands() -> void:
	await place(FIELD); ring.hands.orders = p.orders
	for m: Array in [["left button", mouse(1), "blow"], ["RB", pad(10), "blow"], ["F", key(KEY_F), "blow"], ["Space", key(KEY_SPACE), "air"], ["A", pad(0), "air"], ["Shift tapped", key(KEY_SHIFT), "roll"], ["B tapped", pad(1), "roll"]]:
		await wait(100); var e: InputEvent = m[1]; e.pressed = true; Input.parse_input_event(e); await wait(3); var up: InputEvent = e.duplicate(); up.pressed = false; Input.parse_input_event(up); await wait(3); tell(m[0], float(p.state == m[2]), 1.0, 0.0, "")
	await wait(100); axis(5, 1.0); await wait(3); axis(5, 0.0); await wait(2); tell("RT", float(p.state == "blow" and p.blow_id == "heavy"), 1.0, 0.0, "")
	await wait(120); axis(1, -1.0); await wait(30); tell("left stick: runs", p.pace, 4.4, 0.1, "m/s"); var b := pad(1); b.pressed = true; Input.parse_input_event(b); await wait(40); tell("B held: sprints", p.pace, 6.4, 0.1, "m/s"); b = pad(1); Input.parse_input_event(b); axis(1, 0.0); await wait(60); tell("let go: stands", p.pace, 0.0, 0.01, "m/s")
	b = pad(9); b.pressed = true; Input.parse_input_event(b); await wait(10); tell("LB: guards", float(p.guard_t > 0.0), 1.0, 0.0, ""); Input.parse_input_event(pad(9)); await wait(5)
	var turn: float = ring.eye.turn; axis(2, 1.0); await wait(30); axis(2, 0.0); tell("right stick: camera turns", absf(ring.eye.turn - turn), 100.0, 12.0, "degrees")
	p.position = Vector3(0, 0, 5); p.yaw = PI; ring.eye.turn = 0.0; await wait(20); b = pad(8); b.pressed = true; Input.parse_input_event(b); await wait(10); tell("R3: locks on", float(p.orders.foe != null), 1.0, 0.0, ""); var was: Node3D = p.orders.foe
	for s: float in [1.0, -1.0]:
		axis(2, s); await wait(5); axis(2, 0.0); await wait(20); print("      flick to ", p.orders.foe, ", turn %.0f" % ring.eye.turn)
		if p.orders.foe != was: break
	tell("right stick flicked: next foe", float(p.orders.foe != was and p.orders.foe != null), 1.0, 0.0, "")
	p.orders.foe = null; await wait(60)
	for m: Array in [["2: axe", key(KEY_2), "axe"], ["1: great sword", key(KEY_1), "great"], ["cross to the right: the next one", pad(14), "axe"], ["3: bow", key(KEY_3), "bow"]]:
		var e: InputEvent = m[1]; e.pressed = true; Input.parse_input_event(e); await wait(3); var up: InputEvent = e.duplicate(); up.pressed = false; Input.parse_input_event(up); await wait(40); tell(m[0], float(p.weapon == m[2]), 1, 0, "")
	for m: Array in [["right button and left held: draws", [mouse(2), mouse(1)]], ["LB and RB held: draws", [pad(9), pad(10)]]]:
		for x: InputEvent in m[1]: x.pressed = true; Input.parse_input_event(x); await wait(25)
		tell(m[0], float(p.bow.up and p.bow.drawing()), 1, 0, ""); was = null
		for x: InputEvent in m[1].slice(1): var up: InputEvent = x.duplicate(); up.pressed = false; Input.parse_input_event(up); await wait(3)
		tell("   let go: looses", float(p.bow.loosed >= 0.0), 1, 0, ""); var last: InputEvent = m[1][0].duplicate(); last.pressed = false; Input.parse_input_event(last); await wait(50); tell("   lowered", float(p.bow.raised()), 0, 0, "")
	for m: Array in [["E at the stone", key(KEY_E), "Stone_soldier"], ["Y at the stone", pad(3), "Stone_nobody"]]:
		p.position = ring.arena.find_child(m[2], true, false).global_position; await wait(5); var e: InputEvent = m[1]; e.pressed = true; Input.parse_input_event(e); await wait(3); tell(m[0], float(ring.stone.called == String(m[2]).trim_prefix("Stone_")), 1, 0, "")
	b = pad(6); b.pressed = true; Input.parse_input_event(b); await process_frame; await process_frame; tell("Menu: pause", float(paused), 1.0, 0.0, ""); var at := p.position; axis(1, -1.0); for i in 20: await process_frame
	tell("nothing moves in the pause", p.position.distance_to(at), 0.0, 0.0001, "m"); axis(1, 0.0); Input.parse_input_event(pad(6)); b = pad(6); b.pressed = true; Input.parse_input_event(b); await process_frame; await process_frame; tell("Menu again: goes on", float(paused), 0.0, 0.0, "")
func key(k: Key) -> InputEventKey: var e := InputEventKey.new(); e.physical_keycode = k; return e
func pad(b: int) -> InputEventJoypadButton: var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; return e
func mouse(b: int) -> InputEventMouseButton: var e := InputEventMouseButton.new(); e.button_index = b as MouseButton; return e
func axis(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)

# ---- The bow (PLAN 2.4). Run it at 30, 60 and 144 pictures a second.
func shoot(what: String, held: float, wait_for := 60) -> Dictionary:          # quick, roll, aimed or heavy; held: seconds. Gives when it was loosed, how hard and how fast
	var n0 := 0; var aimed := what in ["aimed", "heavy"]; var got := {}
	var ear := func(who: Node3D, power: float, tip: Vector3, dir: Vector3) -> void: if who == p: got.merge({power = power, tip = tip, dir = dir, tick = ticks})
	ring.events.loosed.connect(ear)
	if aimed: p.orders.guard = true; await wait(25)
	n0 = ticks; p.orders.press("heavy" if what == "heavy" else "light"); if what == "heavy": p.orders.heavy = true
	elif aimed: p.orders.light = true
	if aimed: await wait(roundi(held / TICK)); p.orders.heavy = false; p.orders.light = false
	for i in 90:
		if got.has("tick"): break
		await physics_frame
	ring.events.loosed.disconnect(ear); got.at = (got.get("tick", 0) - n0 - 1) * TICK; got.speed = ring.arrows.flying[-1].v.length() if not ring.arrows.flying.is_empty() else 0.0; got.arrow = ring.arrows.flying[-1] if not ring.arrows.flying.is_empty() else {}
	if wait_for: await wait(wait_for); p.orders.guard = false
	return got
func at(v: Vector3) -> void: p.orders.at = v
func still(sort: String, where: Vector3) -> Node3D: ring.stone.call_up(sort); var f := his(sort); f.fresh(where, 0.0); f.mind.target = null; await wait(3); return f
func bow() -> void:
	var b: Dictionary = p.feel.bow; var shots: Dictionary = Moves.weapons.bow.shots; p.orders.press("bow"); await wait(40); tell("holds the bow", float(p.weapon == "bow"), 1, 0, ""); ring.eye.set_physics_process(false); var far := Vector3(0, 1.4, -60)
	# times
	await place(ROOM); at(far); var had: int = p.bow.arrows; var g: Dictionary = await shoot("quick", 0.0, 0); tell("quick shot, loosed", g.at, shots.quick.loose, TIME); tell("quick shot, speed", g.speed, 28.0, 0.2, "m/s"); tell("an arrow less", p.bow.arrows, had - 1, 0, ""); tell("breath of it", p.feel.breath.all - p.breath, shots.quick.breath, 0.8, "")
	await until(func() -> bool: return p.bow.shot.is_empty()); tell("quick shot, next", (ticks - g.tick) * TICK + g.at, shots.quick.next, TIME)
	for m: Array in [["aimed", 0.8, 1.0], ["aimed", 0.25, 0.4], ["aimed", 0.525, 0.7], ["aimed", 1.6, 1.0], ["heavy", 1.35, 1.0], ["heavy", 0.8, 0.7]]:
		await place(ROOM); at(far); p.breath = 100.0; g = await shoot(m[0], m[1] + TICK, 0); var s: Dictionary = shots[m[0]]
		tell("%s, held %.2f, power" % [m[0], m[1]], g.get("power", 0.0), m[2], 0.03, ""); if m[2] == 1.0: tell("   speed", g.speed, 45.0, 0.1, "m/s"); var a: Dictionary = g.arrow; if m[2] == 1.0 and a.has("info"): tell("   damage", a.info.damage, 24.0 * s.damage, 0.01, "")
		await until(func() -> bool: return p.bow.shot.is_empty()); tell("   next after loosing", (ticks - g.get("tick", 0)) * TICK, s.next, TIME); p.orders.guard = false
	# fall
	await place(Vector3(0, 0, 17)); at(p.bow.base() + Vector3(0, 8.0, -50)); g = await shoot("aimed", 0.9, 0); var arrow: Dictionary = g.arrow; var fell := -1.0
	for i in 80:
		await physics_frame
		var gone: Vector3 = arrow.at - g.tip; if flat(gone).length() >= 30.0: fell = flat(gone).length() * 8.0 / 50.0 - gone.y; break          # below the straight line
	p.orders.guard = false; tell("full arrow, lower after 30 m", fell, 0.9, 0.07, "m")
	# head and trunk of a man 12 m away, wall between, nobody passed through
	for m: Array in [["trunk", 0.62, 1.0], ["head", 0.955, b.head]]:
		var f: Node3D = await still("soldier", Vector3(0, 0, 0)); await place(Vector3(0, 0, 12)); f = await still("soldier", Vector3(0, 0, 0)); await wait(10); var c: Array = f.figure.capsules()[0 if m[0] == "head" else 1]; var goal: Vector3 = ((c[0] as Vector3) + c[1]) / 2; var s: float = (p.bow.base().distance_to(goal) - 0.8) / 45.0; at(goal + Vector3.UP * 2.0 * s * s); var full: float = f.health; g = await shoot("aimed", 0.9, 50); tell("%s hit from 12 m" % m[0], full - f.health, 24.0 * m[2], 0.05, "")
		tell("   the arrow stays in him", float(ring.arrows.stuck.size() > 0 and ring.arrows.stuck[-1].whom == f), 1, 0, "")
	var through := 0; var missed := 0          # past the middle of the trunk, near its edge and at the legs, near and far, quick and slow
	for i in 12:
		var way := [2.0, 4.0, 9.0][i % 3] as float; await place(Vector3(0, 0, way)); var f: Node3D = await still("soldier", Vector3(0, 0, 0)); f.health = 400.0; await wait(5); var c: Array = f.figure.capsules()[[1, 2, 0, 3][i % 4]]; var goal: Vector3 = (c[0] as Vector3).lerp(c[1], 0.5) + Vector3.RIGHT * (c[2] as float) * [0.0, 0.8, -0.8][i / 4]; at(goal); g = await shoot("aimed", 0.25 if i % 2 else 0.9, 0)
		await until(func() -> bool: return ring.arrows.flying.is_empty(), 60)
		p.orders.guard = false; if f.health >= 400.0: missed += 1; print("      not hit: ", i, "  ", ring.arrows.stuck[-1].node.global_position if ring.arrows.stuck else "")
		if ring.arrows.stuck and ring.arrows.stuck[-1].whom == null and ring.arrows.stuck[-1].node.global_position.z < -0.5: through += 1
	most("of 12 shots at a man past him", missed, 0, ""); most("of 12 shots through him", through, 0, "")
	var wall := StaticBody3D.new(); var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = Vector3(6, 4, 1.0); shape.position.y = 2.0; wall.add_child(shape); ring.add_child(wall); through = 0
	for i in 8:
		wall.position = Vector3(0, 0, 4.0 + i * 0.13); shape.shape.size.z = 1.0 if i < 5 else 0.05; await place(Vector3(0, 0, [6.0, 5.4, 9.0, 12.0][i % 4])); at(Vector3(0, 1.3, -30)); g = await shoot(["aimed", "quick"][i % 2], 0.9, 22)          # not longer, or he picks it up again
		if ring.arrows.stuck.is_empty() or ring.arrows.stuck[-1].node.global_position.z < wall.position.z - 0.6: through += 1; print("      through: ", i, " ", ring.arrows.stuck.size(), " ", ring.arrows.flying.size())
	most("of 8 shots through a wall of 1.0 and of 0.05 m", through, 0, ""); wall.position.z = 5.0; shape.shape.size.z = 1.0; await place(Vector3(0, 0, 5.9)); at(Vector3(0, 1.3, -30)); await shoot("aimed", 0.9, 22); most("standing at the wall: through", float(ring.arrows.stuck.is_empty() or ring.arrows.stuck[-1].node.global_position.z < 4.0), 0, ""); wall.queue_free()
	# lead: a man who walks across, 10 m away, locked
	var hits := 0
	for i in 6:
		await place(Vector3(0, 0, 9)); var f: Node3D = await still("soldier", Vector3(-3.0 if i % 2 else 3.0, 0, -1.0 - i)); f.health = 400.0; f.orders.way = Vector3(1.0 if i % 2 else -1.0, 0, 0) * (0.4 if i < 2 else 1.0); p.orders.foe = f; await wait(30); await shoot("quick", 0.0, 50); if f.health < 400.0: hits += 1
	tell("of 6 quick shots at a locked man who walks across", hits, 6, 1, "hit")
	# roll, walk, breath, empty
	await place(ROOM); at(far); p.orders.way = Vector3(0, 0, -1); p.orders.press("roll"); await wait(30); g = await shoot("roll", 0.0, 0); var rolled_: float = p.bow.shot.get("loose", 0.0); tell("shot out of a roll is the quick one", rolled_, shots.roll.loose, 0.001); p.orders.way = Vector3.ZERO
	await place(ROOM); at(far); had = p.bow.arrows; p.orders.guard = true; await wait(25); p.orders.light = true; p.orders.press("light"); await wait(30); tell("draws", float(p.bow.drawing()), 1, 0, ""); p.orders.way = Vector3(1, 0, 0); p.orders.press("roll"); await wait(5); tell("a roll ends the drawing", float(p.state == "roll" and not p.bow.drawing()), 1, 0, ""); p.orders.light = false; await wait(40); tell("   and keeps the arrow", p.bow.arrows, had, 0, "")
	for m: Array in [[Vector3(0, 0, -1), "ahead"], [Vector3(0, 0, 1), "back"], [Vector3(1, 0, 0), "to the right"], [Vector3(-1, 0, 0), "to the left"]]:
		await place(Vector3(0, 0, 14)); at(far); p.orders.guard = true; p.orders.sprint = true; p.orders.way = m[0]; await wait(40); var from := p.position; await wait(60); tell("walking while aiming, " + m[1], flat(p.position - from).length(), b.walk, b.walk * WAY, "m/s"); most("   turned from the target", absf(angle_difference(p.yaw, atan2(far.x - p.position.x, far.z - p.position.z))), 0.15, "rad"); p.orders.guard = false
	await place(ROOM); at(far); p.bow.arrows = 0; var dry := [0]; var ear := func(_w: Node3D) -> void: dry[0] += 1
	ring.events.dry.connect(ear); await shoot("quick", 0.0, 0); tell("no arrow: says so and does not shoot", float(dry[0] == 1 and ring.arrows.flying.is_empty()), 1, 0, ""); ring.events.dry.disconnect(ear)
	# picking up: every second one that struck is whole
	await place(Vector3(0, 0, 3)); p.bow.arrows = 20; at(Vector3(3, 0, -3)); for i in 6: p.breath = 100.0; await shoot("aimed", 0.85, 40)
	var left: int = p.bow.arrows; await wait(20); p.position = Vector3(3, 0, -3); await wait(40); tell("shot 6, picked up again", p.bow.arrows - left, 3, 0, ""); await wait(380); tell("broken ones are gone", ring.arrows.stuck.size(), 0, 0, "")
	# the sleeping man far away, shot at and shot past
	for m: Array in [["hit from 30 m", 0.0], ["an arrow past his ear", 1.0]]:
		await place(Vector3(0, 0, 17)); ring.stone.call_up("soldier"); var f := his("soldier"); f.fresh(Vector3(2, 0, -13.0), PI); f.mind.target = p; f.mind.awake = false; await wait(30); tell("sleeps with his back to him", float(f.mind.awake), 0, 0, ""); var goal: Vector3 = f.global_position + Vector3(m[1], 1.3, 0); at(goal + Vector3.UP * 0.9); var was: float = f.position.distance_to(p.position); await shoot("aimed", 0.9, 0); await wait(260); most("   %s: he comes, metres left" % m[0], f.position.distance_to(p.position), was - 6.0, "m")
	# through the camera: what stands under the cross is hit; a foe near the cross slows the stick
	ring.eye.set_physics_process(true); await place(Vector3(0, 0, 9)); var man: Node3D = await still("soldier", Vector3(0, 0, -3)); man.health = 400.0; ring.eye.turn = 0.0; ring.eye.pitch = -2.0; p.orders.foe = man; ring.eye.foe = man; p.orders.guard = true; await wait(40); tell("cross on the locked man: the stick is slowed", ring.hands.slow / ring.hands.fine, ring.eye.e.aim_slow, 0.001, ""); tell("   camera beside him", ring.eye.dist, ring.eye.e.aim_back, 0.02, "m"); tell("   view", ring.eye.fov, 45, 0.1, "degrees")
	await shoot("aimed", 0.9, 40); tell("   and he is hit", float(man.health < 400.0), 1, 0, ""); p.orders.guard = true; ring.eye.turn += 30.0; await wait(6); tell("cross elsewhere: not slowed", ring.hands.slow / ring.hands.fine, 1.0, 0.001, ""); p.orders.guard = false; await wait(30); tell("afterwards the view is as before", ring.eye.fov, 55, 0.01, "degrees"); ring.eye.loose()
	# the hands: string hand and bow hand on the line of flight when he looses
	await place(ROOM); at(far); p.orders.guard = true; await wait(25); p.orders.light = true; p.orders.press("light"); await wait(60); var Aim := preload("res://play/bones/aim.gd"); var sk: Skeleton3D = p.figure.bones; var worst := 0.0
	for up: float in [0.0, 0.7, -0.6]:
		at(p.bow.base() + Vector3(0, up, -1).normalized() * 30.0); for i in 30: await process_frame
		var tip: Vector3 = p.figure.tip; var nock: Vector3 = p.figure.cord.arrow.global_position; worst = maxf(worst, rad_to_deg((tip - nock).angle_to(p.bow.dir))); most("   drawn: tip of the arrow to where the real one begins", tip.distance_to(p.bow.base() + p.bow.dir * float(b.ahead)), 0.30)
	most("arrow on the bow, off the way it will fly", worst, 4.0, "degrees"); p.orders.light = false; p.orders.guard = false; await wait(40)

# The same presses on the same ticks, everything written down: the text has to be the same at 30, 60 and 144 pictures a second.
func rate() -> void:
	ring.eye.set_physics_process(false)
	await place(Vector3(0, 0, 9)); var t0 := ticks
	var plan := {5: "way", 60: "jump", 66: "light", 110: "light", 150: "stop", 190: "heavy", 260: "heavy", 330: "roll", 372: "light", 430: "lock", 440: "side", 500: "stop", 505: "light", 545: "light", 590: "heavy", 700: "roll", 760: "way", 762: "sprint", 800: "jump", 806: "heavy", 830: "stop"}
	for i in 900:
		match plan.get(ticks - t0, ""):
			"": pass
			"way": p.orders.way = Vector3(0, 0, -1)
			"side": p.orders.way = Vector3(1, 0, 0)
			"stop": p.orders.way = Vector3.ZERO; p.orders.sprint = false
			"sprint": p.orders.sprint = true
			"lock": p.orders.foe = foe
			var what: p.orders.press(what)
		await physics_frame
		if i % 15 == 0: print("%d %s %s %.4f %s %.3f" % [i, p.state, p.position.snappedf(0.0001), p.yaw, foe.position.snappedf(0.0001), p.breath])
	p.orders.press("bow"); p.orders.foe = null
	for i in 420:          # quick, aimed, walking, roll
		var k: String = {40: "light", 110: "up", 135: "draw", 170: "go", 200: "loose", 260: "low", 300: "roll", 335: "light"}.get(i, ""); p.orders.at = Vector3(0.4, 1.3, -4.0)
		match k:
			"up": p.orders.guard = true
			"low": p.orders.guard = false; p.orders.way = Vector3.ZERO
			"draw": p.orders.press("light"); p.orders.light = true
			"loose": p.orders.light = false
			"go": p.orders.way = Vector3(1, 0, 0)
			"light", "roll": p.orders.press(k)
		await physics_frame
		if i % 15 == 0: print("%d %s %s %.4f %.3f %d %s" % [i, p.bow.id, p.position.snappedf(0.0001), p.yaw, p.bow.power, p.bow.arrows, ring.arrows.flying.map(func(a: Dictionary) -> Vector3: return a.at.snappedf(0.001))])
	p.orders.press("great"); await wait(40); ring.arrows.forget(); ring.stone.call_up("both"); p.fresh(Vector3(0, 0, 4), PI)          # and both foes with their minds
	for i in 600:
		if i % 100 == 50: p.orders.press("light")
		await physics_frame
		if i % 15 == 0: for f: Node3D in [p, his("soldier"), his("knight")]: print("%d %s %s %s %.4f %.1f" % [i, f.state, f.blow_id, f.position.snappedf(0.0001), f.yaw, f.health])
	for e: Dictionary in log_: print(e.tick - t0, " ", e.what, " ", e.get("args", [e.get("height", 0.0)]).filter(func(x: Variant) -> bool: return not x is Object))

# How long a picture takes, fighting at 1920 x 1080.
func speed() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); root.size = Vector2i(1920, 1080); ring.stone.call_up("both"); await place(Vector3(0, 0, 0)); p.orders.foe = his("knight"); var times := []; var gpu := 0.0; RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true); var last := Time.get_ticks_usec(); var end := last + 20000000; var cpu := 0.0
	while last < end:
		if p.state != "blow" or p.t > 0.5: p.orders.press(["light", "light", "heavy"][ticks % 3])
		if p.breath < 20.0: p.breath = 100.0
		for f: Node3D in [p, his("soldier"), his("knight")]: f.health = f.health_all
		await process_frame; var now := Time.get_ticks_usec(); times.append((now - last) / 1000.0); last = now; gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()); cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	times = times.slice(60); times.sort(); var n := times.size(); print("   %s, %d pictures in 20 s; middle %.2f ms, 99 of 100 below %.2f ms, slowest %.2f ms; graphics card %.2f ms, processor %.2f ms" % [root.size, n, times[n / 2], times[int(n * 0.99)], times[n - 1], gpu / n, cpu / n])
	most("99 of 100 pictures below", times[int(n * 0.99)], 16.7, "ms"); most("slower than 20 ms", times.filter(func(x: float) -> bool: return x > 20.0).size(), 1, "times")
