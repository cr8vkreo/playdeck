extends SceneTree
# Whole jobs, played by a robot through the game itself. PART=three | caught | perfect | solid
const Robot := preload("robot.gd")
const Tape := preload("tape.gd")
const Cass := preload("cass.gd")
# three takes, nothing more than the tape
const THREE := [[["go",0,10.6],["go",-1.0,8.8],["until",130],["go",-3.0,6.2],["tap"],["go",-3.6,4.5,true],["go",-4.0,6.3,true],["go",-11.0,6.3,true],["use"],["until",2500],["use"]],
[["go",0,10.6],["go",-0.4,9.0],["until",330],["go",-3.0,6.4],["go",-3.6,4.0,true],["go",-3.6,1.2,true],["go",-1.0,1.2],["go",0,-0.8],["go",-5.0,-1.2,true],["go",-9.5,-3.0,true],["until",1120],["use"],["back"]],
[["go",0,10.6],["go",0.4,9.0],["until",330],["go",3.4,6.4],["go",3.6,4.0,true],["go",3.6,1.2,true],["go",1.0,1.2],["go",0,-0.8],["go",5.0,-1.2,true],["go",9.5,-3.0,true],["until",1120],["use"],["go",5.0,-2.4,true],["go",0,-3.0,true],["go",0,-8.0,true],["use"],["go",0,-3.0,true],["go",0,1.2,true],["go",3.6,1.4,true],["go",3.6,6.4,true],["go",0,9,true],["go",0,11,true],["go",-1.6,13.4,true],["until",1900],["back"]]]
# Three gold records with three takes: the first track is laid down once more when the other two are there
const FIRST := [["go",0,10.6],["go",-1.0,8.8],["until",130],["go",-3.0,6.2],["tap"],["go",-3.6,4.5,true],["go",-4.0,6.3,true],["go",-11.0,6.3,true],["use"],["until",970],["use"]]
const PERFECT := [FIRST + [["back"]],
[["go",0,10.6],["go",0.4,9.0],["until",330],["go",3.4,6.4],["go",3.6,4.0,true],["go",3.6,1.2,true],["go",1.0,1.2],["until",590],["go",0,-0.8],["go",5.0,-1.2,true],["go",9.5,-3.0,true],["until",840],["use"],["go",5.0,-2.4,true],["go",0,-1.0,true],["go",1.0,1.2,true],["go",3.6,1.4,true],["go",3.4,6.4,true],["go",6.0,6.3,true],["go",10.6,6.0,true],["go",10.85,4.0,true],["go",11.2,2.3,true],["go",10.6,1.5,true],["go",6.6,1.5,true],["beat"],["use"],["go",10.6,1.5,true],["go",11.2,2.3,true],["go",10.85,4.0,true],["go",10.6,6.0,true],["go",6.0,6.3,true],["go",3.4,6.4,true],["go",0,9,true],["go",0,11,true],["go",-1.6,13.4,true],["back"]],
[["go",0,10.6],["go",-0.4,9.0],["until",330],["go",-3.0,6.4],["go",-3.6,4.0,true],["go",-3.6,1.2,true],["go",-1.0,1.2],["until",590],["go",0,-0.8],["go",-5.0,-1.2,true],["go",-9.5,-3.0,true],["until",840],["use"],["go",-5.0,-2.4,true],["go",0,-3.0,true],["go",0,-8.0,true],["use"],["go",0,-3.0,true],["go",0,1.2,true],["go",3.6,1.4,true],["go",3.6,6.4,true],["go",0,9,true],["go",0,11,true],["go",-1.6,13.4,true],["back"]]]
const AGAIN := FIRST + [["go",-5.4,6.2,true],["go",-3.6,4.0,true],["go",-3.6,1.2,true],["go",-1.0,1.2,true],["go",0,-1.0,true],["go",-0.4,-5.4,true],["go",-3.1,-7.5,true],["beat"],["use"],["go",-0.6,-5.0,true],["go",0,-3.0,true],["go",0,1.2,true],["go",3.6,1.4,true],["go",3.6,6.4,true],["go",0,9,true],["go",0,11,true],["go",-1.6,13.4,true],["go",0,11,true],["go",0,9,true],["go",-3.6,6.4,true],["go",-3.8,3.6,true],["go",-3.8,1.5],["go",-6.0,1.45],["go",-10.7,1.5,true],["beat"],["use"],["go",-6.0,1.45,true],["go",-3.6,1.5,true],["go",-3.7,6.3,true],["go",0,9,true],["go",0,11,true],["go",-1.6,13.4,true],["back"]]
var TALK := OS.has_environment("TALK")
var g: Node
var bad := 0
var robot := Robot.new()
var skips: Array = []
var watch_ := {}
func ok(v: bool, what: String) -> void:
	if not v: bad += 1
	print("PASS  " if v else "WRONG ", what)
func _initialize() -> void: go.call_deferred()
func wait(n: int) -> void: for i in n: await process_frame
func until(m: Array, most := 4000) -> void:
	for i in most:
		if g.mode in m: return
		await process_frame
	print("still in ", g.mode)
func take(list: Array) -> void:                 # one take, from the count to the page with the tracks
	robot.start(g.job, list)
	g.pads.hands = func (_d: float) -> Dictionary: return _hands()
	await until(["arm"], 6000)
	for i in 600: if g.checking >= 0: await process_frame
	g.pads.hands = Callable()
func _hands() -> Dictionary:
	if g.mode != "rec": return {move = Vector2.ZERO, look = Vector2.ZERO, mouse = Vector2.ZERO, use = false, sneak = false, dance = false, back = false, run = false, spool = false}
	var at_ := robot.at
	var w := robot.wish()
	if TALK and robot.at != at_: print("        ", g.job.tick, " after ", robot.list[at_])
	for k: String in ["use", "sneak", "dance", "back", "run", "spool"]: if not w.has(k): w[k] = false
	w.move = Vector2.ZERO
	w.look = Vector2.ZERO
	w.mouse = Vector2.ZERO
	if not w.has("way"): w.way = Vector3.ZERO
	w.back = robot.done
	return w
func pick(key: String) -> void:
	if key != "track": for i in g.menu.rows.size(): if g.menu.rows[i].key == key: g.menu.at = i
	g.menu.press()
func go() -> void:
	g = load("res://Runback.tscn").instantiate()
	root.add_child(g)
	await wait(5)
	g.job.told.connect(func (w: String, m: Variant) -> void:
		if w == "skip" and m[1] != "" and g.checking < 0: skips.append([g.job.tick, m[0].take, m[1]])
		if w == "cut": watch_ = {guard = g.job.guard.position.snapped(Vector3.ONE * 0.1), state = g.job.guard.state, lasers = g.job.lasers, dark = g.job.dark, eye = g.job.eye_yaw}
		if w in ["woke", "thud", "lasers", "vault_open"]: print("      ", g.job.tick, " ", w, " ", m))
	g.seen_open = true
	var part := OS.get_environment("PART")
	pick("new")
	await wait(3)
	ok(g.mode == "count", "a job starts with the count (%s)" % g.mode)
	match part:
		"caught": await _caught()
		"solid": await _solid()
		"perfect": await _job(PERFECT, 3)
		_: await _job(THREE, 1)
	print("FAILURES %d" % bad)
	quit(1 if bad else 0)
func _job(l: Array, rank: int) -> void:
	for i in l.size():
		if i > 0: pick("track")
		await take(l[i])
		print("   take ", i + 1, ": ", g.final, " stuck ", robot.stuck, " ends at ", g.job.takes[i].n, " ", g.job.takes[i].why, " ", g.job.takes[i].at(9999).snapped(Vector3.ONE * 0.1), " watch ", watch_)
		ok(robot.stuck < 40, "take %d is never stuck" % (i + 1))
		if i + 1 < l.size(): ok(g.menu.at == i + 1, "the next free track is offered (%d)" % g.menu.at)
	if l == PERFECT:
		g.menu.at = 0
		pick("track")
		await take(AGAIN)
		print("   once more: ", g.final, " ends at ", g.job.takes[0].n, " ", g.job.takes[0].why, " ", watch_)
		await wait(60)
	ok(skips.is_empty(), "no take skips %s" % [skips])
	ok(g.won, "the tape is in the van")
	ok(not g.menu.rows[4].off and g.menu.at == 4, "Master it is offered")
	var was: Dictionary = g.final.duplicate()
	pick("master")
	await until(["result"], 4000)
	ok(g.mode == "result", "the record plays to its end")
	ok(g.job.score.home_at == was.home_at or l == PERFECT, "it ends on the same tick as it was recorded (%d, %d)" % [g.job.score.home_at, was.home_at])
	print("   ", g.result)
	ok(g.result.rank >= rank, "certified: %d" % g.result.rank)
	ok(skips.is_empty(), "and nothing skipped in the playback %s" % [skips])
	print("   trophies ", g.cups.got)
	pick("tracks")
	await wait(4)
	ok(g.mode == "arm" and g.won, "back to the tracks")
	g.menu.at = 1
	g.menu.other()                              # empty a track: it is played through and no longer works
	await wait(5)
	for i in 600: if g.checking >= 0: await process_frame
	ok(g.checking < 0 and not g.won and g.job.takes[1] == null, "without a wheel there is no tape (%s %s %s)" % [g.checking, g.won, g.job.takes[1]])
	g.menu.at = 1
	g.menu.other()
	await wait(5)
	for i in 600: if g.checking >= 0: await process_frame
	ok(g.won and g.job.takes[1] != null, "the take comes back, and so does the tape")
func _caught() -> void:
	await take([["go",0,10.6],["go",0,9.0],["go",-3.4,5.2,true],["until",2400]])
	ok(g.job.takes[0].cut > 0 and g.final.home == false, "running at the guard gets you caught at %d (%s)" % [g.job.takes[0].cut, g.job.takes[0].why])
	ok(g.menu.at == 0, "the same track is offered again")
	pick("track")
	await wait(3)
	await take([["go",0,10.6],["go",-0.4,9.0],["until",60],["go",-1.0,8.8],["until",130],["go",-3.0,6.2],["tap"],["go",-3.6,4.0,true],["go",-3.6,1.2,true],["go",-1.0,1.2],["until",900],["go",0,-0.8],["go",-5.0,-2.0,true],["until",2400]])
	ok(g.job.takes[0].why in ["laser", "eye"], "without power there is no way through the corridor (%s)" % g.job.takes[0].why)
	# a pause in the middle, both ways out of it
	pick("track")
	g.menu.at = 0
	g.pads.hands = func (_d: float) -> Dictionary: return {move = Vector2(0, 1), look = Vector2.ZERO, mouse = Vector2.ZERO, use = false, sneak = false, dance = false, back = false, run = false, spool = false}
	await until(["rec"])
	await wait(20)
	var t: int = g.job.tick
	g.pause()
	await wait(20)
	ok(g.mode == "pause" and g.job.tick == t, "a pause stops the tape")
	g.menu.back()
	await wait(5)
	ok(g.mode == "rec" and g.job.tick > t, "and it goes on")
	g.pause()
	pick("top")
	await wait(3)
	ok(g.mode == "count" and g.job.tick == 0, "the take starts from the top")
	g.pads.hands = Callable()
	await until(["rec"])
	g.pause()
	pick("over")
	ok(g.menu.name() == "over", "wiping asks first")
	pick("back")
	pick("quit")
	await wait(5)
	ok(g.mode == "menu" and g.menu.name() == "main", "to the title")
	ok(g.menu.rows[0].key == "on", "the job waits there")
	pick("on")
	await wait(60)
	ok(g.mode == "arm" and g.checking < 0, "and goes on")
	# the guard goes to the studio when the big machine plays
	pick("track")
	await wait(2)
	await take([["go",0,10.6],["go",2.0,9.0],["until",200],["go",3.4,6.4],["go",6.0,6.3,true],["go",10.9,6.2,true],["use"],["wait",40],["go",10.85,4.0,true],["go",11.2,2.0,true],["sneak"],["until",900],["back"]])
	ok(g.cups.has("lure"), "the guard goes to look at the machine (%s)" % g.job.guard.state)
	print("   ", g.final, g.job.takes.map(func (q: Variant) -> Variant: return [q.n, q.cut, q.why] if q else null))
# Every way of walking, everywhere: never inside a wall, never inside somebody.
func _solid() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var j: Node = g.job
	g.set_process(false)
	var in_wall := 0.0
	var in_body := 0.0
	var all := 0
	for round_ in 10:
		j.takes = [null, null, null, null]
		j.reset(0)
		j.guard.enter("down", 99999)
		j.guard.position = Vector3(0, 0, 40)
		var way := Vector3.ZERO
		var spots := [[0, 12], [-3.5, 6], [3.4, 2], [-8, 6], [-7, 1.5], [8, 7.4], [11, 1.5], [0, -2], [-8, -2], [0, -6]]
		j.you.position = Vector3(spots[round_][0], 0, spots[round_][1])
		for i in 1500:
			if i % 24 == 0: way = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
			for c: Node3D in j.crew: c.seen = 0.0
			j.dark = 0
			j.step({way = way, run = rng.randf() < 0.5, sneak = i % 200 == 0})
			var p: Vector3 = j.you.position
			for q: Array in j.stage.boxes():
				if q[4] < 0.05: continue
				var d := Vector2(p.x - clampf(p.x, q[0], q[2]), p.z - clampf(p.z, q[1], q[3])).length()
				in_wall = maxf(in_wall, Cass.WIDE - d)
			all += 1
			if j.you.state == "cut": j.you.state = "free"
	ok(in_wall < 0.06, "never into a wall: at most %.3f m in %d ticks" % [in_wall, all])
	# two of her and the guard at the same spot
	j.takes = [null, null, null, null]
	j.reset(0)
	for i in 300: j.step({way = Vector3(0, 0, -1) if i < 60 else Vector3.ZERO})
	j.reset(1)
	var near := 9.0
	for i in 300:
		var to: Vector3 = j.crew[0].position - j.you.position
		j.step({way = to.normalized()})
		if i > 80: near = minf(near, Vector2(to.x, to.z).length())
	ok(near > 0.36, "you do not stand in yourself: %.2f m" % near)
