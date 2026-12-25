extends SceneTree
# Somebody at the controls plays the real game: the story from one chapter to
# the next, or the endless night. CH, EASE, SEED, SECS, SKILL, SCENES (watch them), WAVES, ALL (go on to the end)
var g: Node
var p: Node
var bad := 0
var hold := {}
var cool := 0.0
var out: Node3D = null
var out_t := 0.0
var flicks := 0
var went := {}
var seen_blow := false
var worst := 9.0
var worst_who := ""
var last := Vector3.ZERO
var idle := 0.0
var aside := 0.0
var way := 1.0
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
func ok(v: bool, what: String) -> void:
	if not v: bad += 1
	print("PASS  " if v else "WRONG ", what)
func _initialize() -> void: go.call_deferred()
var skill := 0.6
func hands(dt: float) -> Dictionary:
	var y: Node3D = p.you
	var w := {move = Vector2.ZERO, look = Vector2.ZERO, mouse = Vector2.ZERO, run = false, light = false, heavy = false, dodge = false, take = false, focus = false, lock = false, use = false, guard = false}
	cool -= dt
	var to := Vector3.ZERO
	var f: Node3D = p.nearest(y, 30.0)
	if f == null or not f.here:
		var next: Array = p.Story.CHAPTERS[p.chapter].fights
		to = Vector3(-y.position.x * 0.5 if absf(y.position.x) > 0.8 else 0.0, 0, -1)
		if p.done >= next.size(): to = Vector3.ZERO
		if not p.thing_near(y).is_empty() and y.held == "" and randf() < 0.05: w.use = true
	else:
		var d: Vector3 = y.to(f)
		var far := d.length()
		var threat: Node3D = null
		for e: Node3D in p.foes: if e.alive() and e.state == "blow" and y.to(e).length() < 2.6 and not e.landed: threat = e
		if threat and not hold.has(threat): hold[threat] = randf()
		for e: Variant in hold.keys(): if not is_instance_valid(e) or e.state != "blow" or e.landed: hold.erase(e)
		if threat and hold[threat] < skill:
			var t: float = threat.wind_left() if threat.blow_name != "grab_" else 0.6 - threat.clock
			if threat.red:
				if t < 0.22:
					w.dodge = true
					to = -y.to(threat).normalized()
			elif t < 0.14 and t > 0.0: w.guard = true
		elif cool <= 0.0 and far < 2.4:
			if p.open_foe:
				w.take = true
				cool = 0.6
			elif y.focus >= 1.0 and randf() < 0.05:
				w.focus = true
				cool = 0.7
			else:
				if OS.has_environment("STICK"):              # flicks at anybody near, not only the nearest
					var near: Array = p.foes.filter(func (e: Node3D) -> bool: return e.alive() and e.here and y.to(e).length() < 3.4 and not e.state in ["down", "pair"])
					if not near.is_empty():
						out = near[randi() % near.size()]
						out_t = 0.1 if randf() < 0.65 else 0.4
						flicks += 1
					cool = out_t + 0.14
				else:
					w["light" if randf() < 0.65 else "heavy"] = true
					cool = 0.22
		if far > 1.6: to = d.normalized()
	# somebody who walks against a table goes round it
	if to.length() > 0.5 and y.state == "stand":
		idle = idle + dt if y.position.distance_to(last) < 0.5 * dt else 0.0
		if idle > 0.5:
			aside = 0.9
			way = -way
			idle = 0.0
	last = y.position
	aside -= dt
	out_t -= dt
	if out and is_instance_valid(out) and out_t > 0.0:
		var s: Vector3 = Basis(Vector3.UP, p.cam.yaw).inverse() * y.to(out).normalized()
		w.look = Vector2(s.x, -s.z)
	if y.state == "blow" and not seen_blow: went[y.blow_name] = went.get(y.blow_name, 0) + 1
	seen_blow = y.state == "blow" and y.clock > 0.02
	if aside > 0.0: to = to.rotated(Vector3.UP, way * 1.4)
	var l: Vector3 = Basis(Vector3.UP, p.cam.yaw).inverse() * to
	w.move = Vector2(l.x, -l.z)
	return w
func go() -> void:
	seed(int(env("SEED", "1")))
	skill = float(env("SKILL", "0.6"))
	g = load("res://Ring.tscn").instantiate()
	root.add_child(g)
	p = g.play
	g.pads.hands = hands
	await process_frame
	g.set_.ease = int(env("EASE", "1"))
	p.luck.seed = int(env("SEED", "1"))
	var c := int(env("CH", "0"))
	var said := {}
	p.told.connect(func (w: String, m: Variant) -> void:
		said[w] = said.get(w, 0) + 1
		if w in ["fight", "cleared", "chapter", "flame", "lost", "beaten", "tide"]: print("  %6.1f %s %s  hp %d" % [p.time, w, m if m is int else "", p.you.hp]))
	if c == 3: g.only(3)
	elif c > 0:
		g.run = {at = c, from = 0, gifts = [], falls = 0}
		g.go_on()
	else: g.start(int(env("EASE", "1")))
	var t := 0.0
	var ends := ""
	while t < float(env("SECS", "300")) and ends == "":
		await process_frame
		t += 1.0 / 60.0
		var y: Node3D = p.you
		match g.mode:
			"scene": if not OS.has_environment("SCENES") and p.scene.get("time", 0.0) > 0.4: g.skip()
			"result":
				print("  chapter %d: %s" % [p.chapter, g.result])
				if not OS.has_environment("ALL"): ends = "result"
				else: g.after_result()
			"gift":
				ok(g.menu.rows.size() == 3, "three gifts to choose from")
				g.menu.at = randi() % 3
				g.menu.press()
			"end": ends = "end"
			"over": ends = "over"
		if g.mode != "game": continue
		if c == 3 and p.tide > int(env("WAVES", "5")): ends = "waves"
		for e: Node3D in p.foes:
			if not e.alive() or not e.solid() or e.riding or e.state == "down" or e.state == "rise" and e.clock < 0.5 or y.state == "rise" and y.clock < 0.5 or y.riding or y.state == "down": continue
			var d: float = y.to(e).length() - y.wide - e.wide
			if d < worst:
				worst = d
				worst_who = "%s in %s, you in %s %s" % [e.kind, e.state, y.state, y.blow_name]
			if not e.position.is_finite(): ends = "lost in space"
		if y.clock > 5.0 and y.state in ["hurt", "dodge", "open", "rise", "pair", "blow", "play"]: ends = "stuck in " + y.state
		if not y.position.is_finite(): ends = "nowhere"
	ok(ends in ["result", "end", "over", "waves"], "ends: %s after %.0f s in chapter %d, %d done of %d, at %s" % [ends, t, p.chapter, p.done, p.Story.CHAPTERS[p.chapter].fights.size(), p.you.position])
	if skill >= 0.6 and int(env("EASE", "1")) < 2: ok(ends != "over", "and it can be won")
	ok(worst > -0.16, "nobody stands in anybody: %.2f m (%s)" % [worst, worst_who])
	if bad: for f: Node3D in p.foes: if f.alive(): print("   still up: %s %s at %s here %s" % [f.kind, f.state, f.position, f.here])
	print("  heard ", said)
	print("  %d flicks, %d hits, blows %s" % [flicks, p.score.hits, went])
	print("won ", g.cups.got)
	print("NIGHT ALL GOOD" if bad == 0 else "NIGHT NOT GOOD")
	quit()
