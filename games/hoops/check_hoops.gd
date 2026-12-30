extends SceneTree
# Does the stick do what the pages say, does a green always drop, do the menus lead where they say. PART=rules|menus|soak
const World = preload("world.gd")
const Brain = preload("brain.gd")
const H = preload("handles.gd")
const C = preload("court.gd")
const People = preload("people.gd")
var bad := 0
func ok(b: bool, what: String): if not b: bad += 1; print("WRONG  ", what)
func blank() -> Dictionary: return {m = Vector2.ZERO, s = Vector2.ZERO, turbo = false, guard = false, shoot = false, pass_ = false, steal = false, jump = false, pick = false, lights = false}
func alone(who := "vale", at := Vector2(0, 7.8), foe := Vector2(5, 0), per := 1):
	var w := World.new(); var p := [[who], ["osei"]]; if per == 2: p = [[who, "crowe"], ["osei", "booker"]]
	w.setup(p, 7); w.practice = true; w.phase = "live"; w.men[0].pos = at; w.men[per].pos = foe; w.men[0].face = atan2(-at.x, -at.y); for b in w.men: b.pad = blank()
	w.men[0].triple = false; return w      # already bouncing it
func _initialize(): go()
func go():
	var part := OS.get_environment("PART")
	if part in ["", "rules"]: rules()
	if part in ["", "menus"]: await menus()
	if part in ["", "soak"]: await soak()
	if part in ["", "solid"]: solid()
	print("HOOPS ", part, " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(1 if bad else 0)

func flick(w, dir: Vector2, turbo := false, guard := false, turn := 0.0) -> String:
	var b = w.men[0]; var got := ""
	for i in 34:
		var h: Vector2 = b.to_hoop(); var side: Vector2 = Vector2(-h.y, h.x) * -b.hand; var d := dir.rotated(0.0) if turn == 0.0 else Vector2(1, 0).rotated(turn * clampf((i - 2) / 6.0, 0, 1)); b.pad = blank(); b.pad.turbo = turbo; b.pad.guard = guard; b.pad.m = h * (0.8 if turbo else 0.0)
		if i >= 2 and i < (7 if turn == 0.0 else 10): b.pad.s = h * d.x + side * d.y
		w.step()
		for e in w.events: if e.kind == "handle" and got == "": got = e.move
		w.events.clear()
	return got

func rules():
	for hand in [1, -1]:
		for q in [["cross", Vector2(0, 1), false, false], ["power", Vector2(0, 1), true, false], ["hesi", Vector2(0, -1), false, false], ["hang", Vector2(0, -1), true, false], ["back", Vector2(-1, 0), false, false], ["retreat", Vector2(-1, 0), true, false], ["wrap", Vector2(-0.7, 0.7), true, false], ["size", Vector2(1, 0), false, false], ["legs", Vector2(-0.7, 0.7), false, false], ["inout", Vector2(0.7, 0.7), false, false], ["retreat", Vector2(-0.7, -0.7), false, false], ["shamm", Vector2(1, 0), false, true], ["yoyo", Vector2(0, 1), false, true], ["around", Vector2(-1, 0), false, true]]:
			var w = alone("vale", Vector2(0, 11.5 if q[2] else 7.8)); w.men[0].hand = hand; for i in (30 if q[2] else 6): w.men[0].pad.m = w.men[0].to_hoop() * 0.8 if q[2] else Vector2.ZERO; w.step()
			w.men[0].hand = hand; w.events.clear(); var got := flick(w, q[1], q[2], q[3]); ok(got == q[0], "flick for %s with hand %d gave '%s'" % [q[0], hand, got])
		for q in [["half", 2.3], ["spin", 4.4], ["half", -2.3], ["spin", -4.4]]:
			var w = alone(); w.men[0].hand = hand; for i in 6: w.step()
			w.events.clear(); var got := flick(w, Vector2.ZERO, false, false, q[1]); ok(got == q[0], "turning the stick %s gave '%s'" % [q[1], got])
	# letting go at the top, from everywhere, by button and by stick
	var made := 0; var all := 0; var green := 0; var how := {}
	for who in ["cruz", "monroe", "reyes", "duarte"]:
		for k in 14:
			for stick in [false, true]:
				var t := -1.2 + k * 0.185; var far := 4.6 + (k % 3) * 1.45; var w = alone(who, Vector2(sin(t), cos(t)) * far, Vector2(-sin(t), 0.2) * 7.0); var b = w.men[0]; var scored := false; var gr := false; for i in 6: w.step()
				for i in 260:
					b.pad = blank(); var hold: bool = b.state != "shot" or not b.shot.has("at") or b.t < b.shot.at - 0
					if not gr and hold and i < 80:
						if stick: b.pad.s = b.to_hoop() * -0.98
						else: b.pad.shoot = true
					w.step()
					for e in w.events:
						if e.kind == "release": gr = true; how[e.kind_] = how.get(e.kind_, 0) + 1; if e.green: green += 1
						if e.kind == "score": scored = true
					w.events.clear(); if scored: break
				all += 1; made += 1 if scored else 0
	print("greens %d of %d, made %d, by kind %s" % [green, all, made, how]); ok(green > all * 0.9, "timed shots are green: %d of %d" % [green, all]); ok(made >= green, "greens drop: %d of %d" % [made, green])
	# a tap is a fake
	var w = alone(); var b = w.men[0]; for i in 4: w.step()
	b.pad.shoot = true; for i in 4: w.step()
	b.pad.shoot = false; for i in 6: w.step()
	ok(w.events.any(func (e): return e.kind == "fake") and w.ball.mode == "held", "a tap is a pump fake")
	# sprint at the rim and shoot
	for who in People.ORDER:
		w = alone(who, Vector2(1.0, 7.0), Vector2(-6, 3)); b = w.men[0]; var slam := false
		for i in 260:
			b.pad = blank(); b.pad.m = b.to_hoop(); b.pad.turbo = true; b.pad.shoot = b.dist() < 3.2 and b.state != "land"; w.step(); slam = slam or w.events.any(func (e): return e.kind == "slam"); w.events.clear(); if slam: break
		ok(slam, who + " dunks")
	# the ball goes where the left stick leans, from a stand, on a jog and at a sprint
	for turbo in [false, true]:
		for ahead in [0.0, 0.6]:
			w = alone("vale", Vector2(0, 11), Vector2(6, -3)); b = w.men[0]; var slowest := 0
			for n in 6:
				var way := 1 if n % 2 == 0 else -1; var took := -1
				for i in 46:
					var h: Vector2 = b.to_hoop(); b.pad = blank(); b.pad.turbo = turbo; b.pad.m = (Vector2(-h.y, h.x) * way + h * ahead * (1 if n < 3 else -1)).normalized(); w.step()
					if took < 0 and b.crossing <= 0 and C.flat(b.ball_at() - Vector3(b.pos.x, 0, b.pos.y)).dot(Vector2(-h.y, h.x)) * way > 0.10: took = i
				ok(took >= 0, "the ball goes to the %s hand (sprint %s, ahead %s)" % ["right" if way > 0 else "left", turbo, ahead]); slowest = maxi(slowest, took)
			ok(slowest < 40, "within half a second or so: %d steps" % slowest); print("hand to hand, sprint ", turbo, " ahead ", ahead, ": at most ", slowest, " steps")
	# R2 and away from the hoop is a step back, to a side a hop, pulled down on the run a pull-up, on the drive a floater
	for q in [["stepback", 8.0, 1.0], ["hop", 8.0, 1.0], ["pullup", 8.0, 1.0], ["floater", 2.6, 1.0]]:
		w = alone("reyes", Vector2(0, q[1] + q[2] * 1.6), Vector2(6, 3)); b = w.men[0]; var kind := ""
		for i in 90:
			b.pad = blank(); if q[2] > 0: b.pad.m = b.to_hoop()
			if i > (14 if q[0] != "floater" else 24): b.pad.s = -b.to_hoop()
			if i > 10 and q[0] in ["stepback", "hop"]: b.pad.turbo = true; b.pad.m = -b.to_hoop() if q[0] == "stepback" else Vector2(-b.to_hoop().y, b.to_hoop().x)
			w.step(); for e in w.events: if e.kind == "windup" and kind == "": kind = e.kind
			if b.state == "shot" and kind == "windup": kind = b.shot.kind
			w.events.clear()
		ok(kind == q[0], "stick held away: %s, got %s" % [q[0], kind])
	# held at the hoop he sizes him up until the stick is pulled down, held to a side he gets away to that side
	for hand in [1, -1]:
		w = alone("vale", Vector2(0, 8.4), Vector2(0, 6.8)); b = w.men[0]; b.hand = hand; var moves := []; var shot_ := ""
		for i in 190:
			b.pad = blank(); b.pad.s = b.to_hoop() * (1.0 if i < 130 else -1.0); w.step()
			for e in w.events: if e.kind == "handle": moves.append(e.move)
			w.events.clear(); if b.state == "shot" and shot_ == "": shot_ = b.shot.kind
		ok(moves.size() >= 4 and shot_ == "jumper", "size-up while held, then the shot: %s, %s" % [moves, shot_])
		for way in [1.0, -1.0]:
			w = alone("vale", Vector2(0, 8.4), Vector2(0, 6.0)); b = w.men[0]; b.hand = hand; var from: Vector2 = b.pos; var h: Vector2 = b.to_hoop(); var sd: Vector2 = Vector2(-h.y, h.x) * way
			for i in 70: b.pad = blank(); b.pad.s = sd if i < 30 else Vector2.ZERO; w.step()
			ok((b.pos - from).dot(sd) > 0.9 and b.move.begins_with("escape"), "escape to %s with hand %d went %.2f m (%s)" % [way, hand, (b.pos - from).dot(sd), b.move])
	# at speed a sharp turn plants a foot, costs speed, and he is quickly away again
	w = alone("vale", Vector2(-3, 10), Vector2(7, -1)); b = w.men[0]; var least := 9.0; var after_ := 0.0; var foot := false
	for i in 95:
		b.pad = blank(); b.pad.turbo = true; b.pad.m = Vector2(1, 0) if i < 50 else Vector2(0, -1); w.step(); foot = foot or b.planted > 0
		if i > 50: least = minf(least, b.vel.length())
		if i == 80: after_ = b.vel.dot(Vector2(0, -1))
	ok(foot and least < 4.6 and after_ > 4.0, "a cut: planted %s, slowest %.1f, then %.1f" % [foot, least, after_])
	# into a set defender: stopped chest to chest, slowed with a shoulder past him, free past one who is beaten
	for q in [["stopped", 0.0, true, 0], ["ride", 0.52, true, 0], ["past", 0.40, true, 60]]:
		w = alone("vale", Vector2(0, 9.5), Vector2(q[1], 6.4)); b = w.men[0]; var way := ""; var slow_ := 9.0
		for i in 70:
			b.pad = blank(); b.pad.m = Vector2(0, -1); b.pad.turbo = true; w.men[1].pad = blank(); w.men[1].pad.guard = q[2]; w.men[1].advantage = q[3]; w.step()
			for e in w.events: if e.kind == "body" and way == "": way = e.way
			w.events.clear(); if way != "" and i < 70: slow_ = minf(slow_, b.vel.length())
		ok(way == q[0], "run into a defender %.2f off: %s, wanted %s" % [q[1], way, q[0]]); print("body: ", q[0], " slowest ", snappedf(slow_, 0.1)); if q[0] == "past": ok(slow_ > 3.0, "a beaten man does not hold him up")
	# pulled to the right it comes down on the right
	for s in [-1.0, 1.0]:
		w = alone("cruz", Vector2(0, 5.0), Vector2(7, 0)); b = w.men[0]; w.rules.aim = true; b.start_shot(-b.to_hoop(), true); b.shot.pull = 0.04 * s; var x := 0.0
		for i in 160: b.pad = blank(); b.pad.s = -b.to_hoop(); w.step(); if w.ball.mode == "shot" and w.ball.p.y > 3.0: x = w.ball.p.x
		ok(signf(x) == s, "pulled %s it goes %s" % ["right" if s > 0 else "left", x])
	# aimed with the stick: left alone it drifts off, held in the middle it is green
	for steady in [false, true]:
		var hits := 0
		for k in 12:
			w = alone("cruz", Vector2(0, 5.0), Vector2(7, 0)); w.luck.seed = k; w.rules.aim = true; b = w.men[0]
			for i in 90:
				var h: Vector2 = b.to_hoop(); var sd := Vector2(-h.y, h.x); b.pad = blank(); b.pad.s = -h; if steady and b.shot.has("needle"): b.pad.s = (-h - sd * signf(b.shot.needle) * minf(1.0, absf(b.shot.needle) * 9.0 + 0.3)).normalized()
				w.step(); for e in w.events: if e.kind == "release" and e.green: hits += 1
				w.events.clear()
		ok(hits >= 9 if steady else hits <= 5, "aimed %s: %d of 12 green" % ["steady" if steady else "not at all", hits]); print("aim, steady ", steady, ": ", hits, " of 12 green")
	# the side the stick is held is the hand that lays it in, and the other finishes answer to theirs
	for q in [["layup", 0.7, 0.7, false, 1], ["layup", 0.7, -0.7, false, -1], ["euro", -0.7, 0.7, false, 0], ["euro", -0.7, -0.7, false, 0], ["prohop", 0.0, 1.0, true, 0], ["prohop", 0.0, -1.0, true, 0]]:
		for hand in [1, -1]:
			w = alone("vale", Vector2(0.4, 8.6), Vector2(-6, 0)); b = w.men[0]; b.hand = hand; var got := ""; var by := 0
			for i in 150:
				var h: Vector2 = b.to_hoop(); b.pad = blank(); b.pad.m = h; b.pad.turbo = q[3]
				if b.dist() < 3.9 or b.state == "shot": b.pad.s = h * q[1] + Vector2(-h.y, h.x) * q[2]
				w.step(); if b.state == "shot" and got == "": got = b.shot.kind
				if b.state == "shot": by = signi(roundi(b.shot.get("fs", 0.0)))
			ok(got == q[0] and (q[4] == 0 or by == q[4]), "stick %s: wanted %s hand %d, got %s hand %d" % [Vector2(q[1], q[2]), q[0], q[4], got, by])
	# with the ball just caught he can look and jab, and the first step puts it on the floor
	w = alone("vale", Vector2(0, 8.4), Vector2(0, 7.0)); b = w.men[0]; w.give(b); for i in 20: b.pad = blank(); w.step()
	ok(b.triple, "a caught ball is held"); var saw := ""; for i in 24: b.pad = blank(); var h: Vector2 = b.to_hoop(); b.pad.s = Vector2(-h.y, h.x) if i > 1 and i < 6 else Vector2.ZERO; w.step(); if b.move == "jab": saw = "jab"
	ok(saw == "jab", "a flick with the ball held is a jab step"); for i in 40: b.pad = blank(); b.pad.m = b.to_hoop(); w.step()
	ok(not b.triple, "a step puts it on the floor")
	# pass, lob, pick
	w = alone("vale", Vector2(0, 8), Vector2(6, 0), 2); w.men[1].pos = Vector2(4, 5); w.men[3].pos = Vector2(-6, 0); b = w.men[0]; for i in 4: w.step()
	b.pad.m = (w.men[1].pos - b.pos).normalized(); b.pad.pass_ = true; for i in 80: w.step(); b.pad.pass_ = false; b.pad.m = Vector2.ZERO
	ok(w.ball.mode == "held" and w.ball.by == 1, "a pass arrives (%s by %d)" % [w.ball.mode, w.ball.by])
	# lights out
	w = alone(); w.practice = false; b = w.men[0]; w.meter[0] = 100.0; for i in 3: w.step()
	b.pad.lights = true; w.step(); ok(w.lights.team == 0 and w.meter[0] < 1, "a full bar puts the lights out"); w.meter[1] = 100.0; w.men[1].pad.lights = true; w.step(); ok(w.lights.team == -1, "the other side can pay to turn them on"); w.step()
	# steal, shot clock, out of bounds
	w = alone(); w.practice = false; w.clock = 30; w.events.clear(); for i in 60: w.step()
	ok(w.events.any(func (e): return e.kind == "dead" and e.word == "SHOT CLOCK"), "the shot clock runs out")
	w = alone("vale", Vector2(5, 6)); w.practice = false; for i in 300: w.men[0].pad = blank(); w.men[0].pad.m = Vector2(1, 0); w.step()
	ok(C.inside_lines(w.men[0].pos), "he keeps inside the lines")

func key(k: Key):
	for down in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); await process_frame; await process_frame
func menus():
	var r = load("res://Ring.tscn").instantiate(); root.add_child(r); for i in 5: await process_frame
	ok(r.mode == "menu" and r.menu.name() == "main", "opens on the menu")
	for q in r.menu.rows.duplicate():
		if q.key == "leave": continue
		r.menu.open("main"); r.menu.at = r.menu.rows.find(r.menu.rows.filter(func (z): return z.key == q.key)[0]); r.menu.press(); ok(r.menu.name() == q.key and not r.menu.rows.is_empty(), "page " + q.key)
		for i in r.menu.rows.size():
			if r.menu.rows[i].get("turns", false): r.menu.at = i; for n in 3: r.menu.turn(1)
			if i < r.menu.rows.size() and r.menu.rows[i].get("turns", false): r.menu.at = i; for n in 3: r.menu.turn(-1)
		await process_frame
	# every tab, every row inside the screen, and a click on an answer is that answer
	for page in ["guide", "settings", "play", "practice"]:
		r.menu.open(page)
		for t in r.menu.TABS.get(page, [0]).size():
			r.menu.at = 0; r.hud.queue_redraw(); await process_frame; await process_frame; var l: Array = r.menu.places(1920.0); ok(l.size() == r.menu.rows.size() and l.all(func (b): return b.end.y < 1035), "%s, page %d fits" % [page, t])
			for i in r.menu.rows.size():
				var q: Dictionary = r.menu.rows[i]; if q.key in ["tab", ""] or not q.has("opts"): continue
				for j in q.opts.size(): r.menu.touch(i, (j + 0.5) / q.opts.size()); if r.menu.rows[i].on != j and not (q.key in ["mine", "theirs"]): ok(false, "%s: a click on %s" % [q.key, q.opts[j]])
			if r.menu.TABS.has(page): r.menu.leaf(1)
	r.eye.choose("PARK"); r.set_.to = 11
	for per in [1, 2, 3]:
		r.to_menu(); r.set_.second = 0; r.set_.per = per; r.menu.go("play"); await key(KEY_ENTER); ok(r.mode == "select", "to the roster")
		for n in per * 2: await key(KEY_ENTER)
		ok(r.mode == "game" and r.world.men.size() == per * 2, "%d on %d starts (%s)" % [per, per, r.mode]); for i in 60: await process_frame
		await key(KEY_ESCAPE); ok(r.mode == "pause", "pauses"); await key(KEY_ESCAPE); ok(r.mode == "game", "goes on"); r.world.score = [10, 0]; r.world.rules.winners = true
		r.world.ball.merge({outside = false, green = false, kind = "layup"}, true); r.world.count(r.world.men[0]); for i in 260: await process_frame
		ok(r.mode == "over", "ends (%s %s)" % [r.mode, r.world.score]); r.menu.at = 0; r.menu.press(); ok(r.mode == "game" and r.world.score == [0, 0], "run it back")
	r.to_menu(); r.menu.go("practice"); await key(KEY_ENTER); await key(KEY_X); ok(r.mode == "game" and r.world.practice, "shootaround")
	for d in 3: r.set_.dummy = d; r.dummy_changed(); for i in 90: await process_frame
	await key(KEY_LEFT); for i in 40: await process_frame
	ok(r.done.size() == 1, "an arrow key is a dribble move %s" % [r.done]); r.set_.court = "night"; r.dress_court(); await process_frame; r.keep_save()
	var f := FileAccess.open(r.SAVE, FileAccess.WRITE); f.store_string("[set]\nper=9\ncourt=\"moon\"\nmine=2\ntheirs=2\nlevel=\"x\"\n[eye]\nzoom=99\npreset=\"no\"\n"); f.close(); r.keep_load(); ok(r.set_.per == 3 and r.set_.court == "golden" and r.set_.mine != r.set_.theirs and r.eye.o.zoom <= 10 and r.eye.o.preset == "PARK", "a broken save is put right"); DirAccess.remove_absolute(ProjectSettings.globalize_path(r.SAVE)); r.queue_free(); await process_frame

func soak():
	var r = load("res://Ring.tscn").instantiate(); root.add_child(r); await process_frame; var luck := RandomNumberGenerator.new(); luck.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 3; var keys := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_J, KEY_K, KEY_L, KEY_U, KEY_I, KEY_SHIFT, KEY_SPACE]; var down := {}; var seen := {}; var until := Time.get_ticks_msec() + 42000; var games := 0; var n := 0; var still := 0; var last := Vector3.ZERO
	while Time.get_ticks_msec() < until:
		if r.mode != "game": games += 1; r.set_.per = 1 + games % 3; r.set_.second = [0, 1, 2, 0][games % 4] if r.set_.per > 1 else games % 2; r.set_.lock = games % 5 == 0; r.set_.level = games % 4; r.to_select(false); r.random_rest(); r.world.rules.to = 5; still = 0
		if n % 7 == 0:
			var k: Key = keys[luck.randi() % keys.size()]; down[k] = not down.get(k, false); var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down[k]; Input.parse_input_event(e)
		if n % 400 == 0: r.world.meter = [120.0, 120.0]
		await process_frame; n += 1; seen[r.world.phase] = true; var idle: bool = r.world.ball.mode == "held" and r.mine.values().has(r.world.ball.by) or r.mine.size() == r.world.men.size()      # people may stand still, the computer may not
		still = still + 1 if r.world.ball.p.distance_to(last) < 0.0002 and not idle else 0; last = r.world.ball.p
		if still > 900: ok(false, "ball stands still: %s %s" % [r.world.phase, r.world.ball]); break
		for b in r.world.men: if not is_finite(b.pos.x) or b.pos.length() > 25: ok(false, "lost " + b.id); return
		for bo in r.bodies: if not is_finite(bo.hip.x + bo.hands[0].x + bo.hands[1].x): ok(false, "a body came apart in " + bo.state); return
	print("soak: %d frames, %d games, %s" % [n, games, seen.keys()])

# Every finish from everywhere: does the ball, a hand or an elbow ever stand inside the board, the ring or the net?
func deep(p: Vector3, r: float) -> float: return maxf(C.in_iron(p, r), C.in_net(p, r))
func solid():
	var Body = load("res://body.gd"); var worst := {}; var made := {}; var apart := {}; var tried := {}; var cases := []
	for q in [["layup", 1.0, 0.7, false], ["layup", -1.0, 0.7, false], ["reverse", 0.0, 0.0, false], ["euro", 0.7, -0.7, false], ["prohop", 1.0, 0.0, true], ["floater", 0.0, -1.0, false], ["dunk", 0.0, 1.0, true], ["dunk", 0.3, 0.9, true], ["dunk", 0.0, -1.0, true], ["stand", 0.0, 1.0, false]]:
		for a in ([-1.9, -1.6, -1.0, -0.4, 0.2, 0.8, 1.45, 1.75, 2.2] if q[0] != "stand" else [-3.1, -2.6, -2.0, -1.7, -1.4, 1.5, 1.8, 2.4, 2.9]): cases.append([q, a, 3.4 if q[0] != "stand" else 1.35])
	for hand in [1, -1]:
		for c in cases:
			var q: Array = c[0]; var at := Vector2(sin(c[1]), cos(c[1])) * float(c[2]); at.y = maxf(at.y, C.BASE_Z + 0.1); var w = alone(["vale", "osei", "crowe"][int(absf(c[1]) * 10) % 3], at, Vector2(7, 11)); var b = w.men[0]; b.hand = hand; var bo = Body.new(); root.add_child(bo); bo.build(b, w, load("res://menu.gd").CREWS[0], 0); var kind := ""; var done := false; var seen := {}
			for i in 170:
				b.pad = blank(); var h: Vector2 = b.to_hoop(); var side := Vector2(-h.y, h.x); b.pad.m = h if q[0] != "stand" and q[0] != "reverse" else Vector2(-signf(at.x), -0.05) if q[0] == "reverse" else Vector2.ZERO; b.pad.turbo = q[3]
				if (b.state != "shot" and not done and i > 10 and (b.dist() < 2.9 or q[0] == "stand")) or (b.state == "shot" and b.t < (int(b.shot.get("at", 40)))): b.pad.s = (side * q[1] + h * q[2]).normalized() if q[0] != "reverse" else Vector2(-signf(at.x) * 0.5, -1.0).normalized()
				w.step(); bo.shown_ball = w.ball.p; bo.show_(1.0, 1.0 / 60.0, {pos = b.pos, air = b.air, face = b.face})
				if b.state == "shot": kind = b.shot.get("kind", kind); done = true
				for e in w.events: if e.kind == "score": made[kind] = made.get(kind, 0) + 1
				w.events.clear()
				if not done: continue
				var ball_d := C.in_iron(w.ball.p, C.BALL_R) if w.ball.get("through", false) or w.ball.get("lip", false) else deep(w.ball.p, C.BALL_R)
				if ball_d > seen.get("ball", 0.0): seen.ball = ball_d; seen.ball_when = [b.state, b.t, w.ball.mode, w.ball.p.snapped(Vector3.ONE * 0.01)]
				if b.state == "shot" and w.ball.mode == "held" and b.t > 20: var hk: int = bo.ix["handR" if b.hand > 0 else "handL"]; seen.off = maxf(seen.get("off", 0.0), (bo.globe(bo.P[hk]) + Vector3(0, bo.shown_air, 0)).distance_to(w.ball.p))
				for s: String in ["handL", "handR", "foreL", "foreR", "head", "tipL", "tipR"]:
					var k: int = bo.ix.get(s if not s.begins_with("tip") else "fingt" + s[3], -1); var p: Vector3 = bo.globe(bo.P[k]) + Vector3(0, bo.shown_air, 0); var d: float = deep(p, 0.045 if s != "head" else 0.10)
					if kind == "dunk" and s != "head" and b.t > int(b.shot.get("at", 0)) - 8: d = C.in_iron(p, 0.0)
					if d > seen.get(s, 0.0): seen[s] = d; seen[s + "_when"] = [b.state, b.t, b.air, p.snapped(Vector3.ONE * 0.01)]
			tried[kind] = tried.get(kind, 0) + 1; if seen.has("off"): apart[kind] = maxf(apart.get(kind, 0.0), seen.off); bo.free()
			for s in seen: if not s.ends_with("_when") and s != "off" and seen[s] > worst.get(kind + " " + s, [0.0])[0]: worst[kind + " " + s] = [snappedf(seen[s], 0.001), snappedf(c[1], 0.1), hand, seen[s + "_when"]]
	print("solid: tried ", tried, " made ", made, " hand to ball ", apart); var keys_ := worst.keys(); keys_.sort_custom(func(a, b): return worst[a][0] > worst[b][0])
	for k in keys_: if worst[k][0] > 0.02: print("  ", k, " ", worst[k])
	ok(keys_.is_empty() or worst[keys_[0]][0] < 0.035, "something stands in the iron: %s %s" % [keys_[0] if keys_.size() else "", worst.get(keys_[0]) if keys_.size() else ""])
