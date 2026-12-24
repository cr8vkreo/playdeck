extends SceneTree
# Joins movements at random and looks for anything a body cannot do or an eye
# would catch: a bone that jumps, a standing foot that slides, hips that leap.
const Moves := preload("../play/moves.gd")
const Actor := preload("../play/actor.gd")
const Hits := preload("../play/hits.gd")
var bad := 0
func say(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print(("PASS " if ok else "FAIL ") + what)
func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var many := 0
	for f in DirAccess.get_files_at("res://moves"): many += Moves.open("res://moves/" + f)
	say(many > 300, "%d movements read in %d ms" % [many, Time.get_ticks_msec() - t0])
	joins()
	stands()
	bridges()
	roams()
	blows()
	print("ALL GOOD" if bad == 0 else "FAILURES %d" % bad)
	quit(bad)
# How fast each movement itself ever turns a bone, to compare the joins with.
func joins() -> void:
	seed(4)
	var names := Moves.all.keys().filter(func (k): return Moves.info(k).start in ["stand", "low"] and Moves.info(k).end in ["stand", "low"])
	var a := Actor.new()
	a.play("idle")
	a.step(1.0 / 60.0)
	var worst := 0.0
	var where := ""
	var jumps := 0
	var tall := 0.0
	var time := 0
	var steps := 0
	for n in 400:
		var k: String = names[randi() % names.size()]
		var was := a.clip
		a.play(k, {flip = randf() < 0.3})
		var last: Array[Quaternion] = a.turn.duplicate()
		var own := fastest(k)
		var hip := a.at[0]
		for i in 20 + randi() % 40:
			var t := Time.get_ticks_usec()
			a.step(1.0 / 60.0)
			time += Time.get_ticks_usec() - t
			steps += 1
			var fast := 0.0
			for b in 22: if b != 9 and b != 13: fast = maxf(fast, last[b].angle_to(a.turn[b]) * 60.0)
			if fast > worst and i < 25:
				worst = fast
				where = was + " > " + k + " step %d, itself %.0f" % [i, own]
			if fast > maxf(45.0, own * 1.25): jumps += 1
			tall = maxf(tall, (a.at[0] - hip).length() * 60.0)
			last = a.turn.duplicate()
			hip = a.at[0]
	say(jumps <= 40, "400 random joins: the fastest bone turns %.0f a second (%s), %d too fast" % [worst, where, jumps])
	say(tall < 9.0, "the hips never jump: at most %.1f m/s" % tall)
	say(time / float(steps) < 1200.0, "a step costs %.0f millionths of a second" % (time / float(steps)))
var known := {}
func fastest(k: String) -> float:
	if known.has(k): return known[k]
	var a := Actor.new()
	a.firm = false
	a.play(k)
	a.step(1.0 / 60.0)
	var most := 0.0
	var last: Array[Quaternion] = a.turn.duplicate()
	while not a.ended and a.time < Moves.length(k) - 0.02:
		a.step(1.0 / 60.0)
		for b in 22: if b != 9 and b != 13: most = maxf(most, last[b].angle_to(a.turn[b]) * 60.0)
		last = a.turn.duplicate()
	known[k] = most
	return most
# A foot that stands stays where it is, also while the game moves the body
# faster or slower than the movement was made for.
func stands() -> void:
	for c: Array in [["walk", 1.0], ["walk", 1.25], ["jog", 0.85], ["run", 1.1], ["walk_left", 1.0], ["walk_back", 1.1], ["crouch_walk", 1.0], ["sword_heavy_combo", 1.0], ["great_diag", 1.0], ["box_step_in", 1.0]]:
		if not Moves.has(c[0]): continue
		var a := Actor.new()
		a.play(c[0], {rate = c[1]})
		var pos := Vector3.ZERO
		var yaw := 0.0
		var slid := 0.0
		var still := 0
		var was := [null, null]
		for i in 180:
			a.place = Transform3D(Basis(Vector3.UP, yaw), pos)
			a.step(1.0 / 60.0)
			var feet := [a.spot(16), a.spot(20)]
			for s in 2:
				if a._pin[s] != null and was[s] != null:
					still += 1
					slid += Vector2(feet[s].x - was[s].x, feet[s].z - was[s].z).length()
				was[s] = feet[s] if a._pin[s] != null else null
			# the game's body follows after the step, a little faster or slower
			pos += a.moved.rotated(Vector3.UP, yaw) * (1.0 if c[1] == 1.0 else 1.06)
			yaw += a.turned
		var v := slid / maxf(1, still) * 60.0
		say(v < 0.15 and still > 20, "%s at %.2f: a standing foot moves %.3f m/s (%d frames)" % [c[0], c[1], v, still])
func bridges() -> void:
	for c: Array in [["back", "stand"], ["face", "stand"], ["horse", "chair"], ["stand", "horse"], ["ledge", "stand"], ["slide", "bike"]]:
		var w := Moves.bridge(c[0], c[1])
		say(not w.is_empty(), "%s to %s: %s" % [c[0], c[1], w])
	var a := Actor.new()
	a.play("horse_sit")
	a.step(0.02)
	a.go("walk")
	var seen := []
	for i in 600:
		a.step(1.0 / 60.0)
		if not a.clip in seen: seen.append(a.clip)
	say(seen.size() == 2 and seen[1] == "walk", "told to walk while on a horse: %s" % [seen])
func roams() -> void:
	var steps := ["walk", "walk_back", "jog", "run", "sprint"]
	var a := Actor.new()
	a.play("idle")
	var got := []
	for v: Vector3 in [Vector3(0, 0, 1.3), Vector3(0, 0, 3.2), Vector3(0, 0, 6.2), Vector3(0, 0, -1.2), Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(4, 0, 2), Vector3.ZERO]:
		var far := Vector3.ZERO
		for i in 60:
			a.roam(v, "idle", steps)
			a.step(1.0 / 60.0)
			if i >= 30: far += a.moved
		got.append("%s %.1f/%.1f" % [a.clip, far.length() * 2.0, v.length()])
	say(got[0].begins_with("walk ") and got[3].begins_with("walk_back") and got[7].begins_with("idle") and got.all(func (s): return absf(float(s.get_slice(" ", 1).get_slice("/", 0)) - float(s.get_slice("/", 1))) < 0.25), "moves as the game does: %s" % [got])
func blows() -> void:
	var tried := 0
	var land := 0
	var miss := []
	for k: String in Moves.all:
		var e := Moves.info(k)
		if not e.has("live") or not e.has("limb") or e.family == "pair" or e.get("prop", "") in ["ball", "club"]: continue
		tried += 1
		for hz: float in [60.0, 20.0]:
			var a := Actor.new()
			a.play(k)
			var blow := Hits.new()
			a.step(0.0001)
			blow.start(a, {hold = "l" if e.limb.ends_with("_l") else "r", low = 0.12, high = 1.0} if e.has("prop") and e.prop != "shield" else {limb = e.limb})
			# somebody of the same size stands where the blow is meant to go
			var pos := Vector3.ZERO
			var foe := Actor.new()
			foe.play("idle")
			var p := Moves.path_at(k, float(e.hit) / 30.0, false) * 0.9
			var tip := Actor.new()
			tip.play(k, {from = float(e.hit) / 30.0})
			tip.step(0.0001)
			var t := tip.spot(Moves.NAMES.find(e.limb))
			if e.has("prop") and e.prop != "shield": t = tip.held("l" if e.limb.ends_with("_l") else "r", 0.0, 0.75)[1]
			t = t + Vector3(p.x, 0, p.y)
			var dir := Vector3(t.x, 0, t.z)
			var reach := dir.length() + (0.0 if e.has("prop") and e.prop != "shield" else 0.10)
			foe.place = Transform3D(Basis(Vector3.UP, PI + atan2(dir.x, dir.z)), dir.normalized() * maxf(reach, 0.45))
			foe.step(0.0001)
			var got := []
			for i in int(e.sec * hz):
				a.place = Transform3D(Basis(), pos)
				a.step(1.0 / hz)
				pos += a.moved
				got += blow.test([foe])
			if OS.has_environment("WHY") and got.is_empty():
				var c := Actor.new()
				c.play(k, {from = float(e.hit) / 30.0})
				c.step(0.0001)
				print(k, " hand ", c.at[Moves.NAMES.find(e.limb)], " edge ", c.held("l" if e.limb.ends_with("_l") else "r", .12, 1.0), " foe ", foe.place.origin - Vector3(p.x, 0, p.y))
			if got.size() == 1: land += 1
			else: miss.append("%s@%d" % [k, int(hz)])
	say(land >= tried * 2 * 0.9, "%d of %d blows land, at 60 and at 20 pictures a second; not: %s" % [land, tried * 2, miss])
