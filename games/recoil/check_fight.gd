extends SceneTree
# A fight without anybody watching: do they find each other, shoot fairly, come back, stay inside the walls, and does
# the whole thing count right. PART=bots|you|menus   SECS, LEVEL, MANY for the first one.
const Pads := preload("pads.gd")
const DT := 1.0 / 60.0
var bad := 0
var g: Node3D
func ok(b: bool, what: String) -> void: if not b: bad += 1; print("WRONG  ", what)
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func _initialize() -> void: go()
func go() -> void:
	g = load("res://Ring.tscn").instantiate(); root.add_child(g); await process_frame; g.set_process(false); g.sounds.loud = 0.0; var part := env("PART", "")
	if part in ["", "bots"]: await bots()
	if part in ["", "you"]: await you()
	if part in ["", "menus"]: await menus()
	print("FIGHT ", part, " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(1 if bad else 0)
func one(o := {}) -> void: var w := Pads.blank(); w.merge(o, true); g.sounds.later.clear(); g.play(DT, w); await process_frame
func bots() -> void:
	var war: Node3D = g.war; var secs := env("SECS", "90").to_float(); var lv := env("LEVEL", "1").to_int(); war.open({teams = true, bots = env("MANY", "4").to_int(), level = lv, limit = 9999, minutes = 99.0}, true); var spent := 0; var worst := 0; var n := 0; var plans := {}; var out := 0; var under := 0; var walked := 0.0; var was := {}; var still := {}; var longest := 0.0; var fars: Array = []; var alive := {}; var lives: Array = []; var kills0 := 0; var shots := 0; var close := 0
	for i in int(secs / DT):
		var t := Time.get_ticks_usec(); war.step(DT); g.fx.step(DT); t = Time.get_ticks_usec() - t; spent += t; worst = maxi(worst, t); n += 1; await process_frame
		for b: Node3D in war.bots:
			if not b.live: if alive.get(b, 0.0) > 0.0: lives.append(alive[b])
			if not b.live: alive[b] = 0.0; was.erase(b); still[b] = 0.0; continue
			alive[b] = alive.get(b, 0.0) + DT; plans[b.plan] = plans.get(b.plan, 0) + 1; var p: Vector3 = b.position; if absf(p.x) > 33.0 or absf(p.z) > 24.0: out += 1
			if p.y < -0.3 or p.y > 7.0: under += 1
			if was.has(b): var d: float = p.distance_to(was[b]); walked += d; still[b] = 0.0 if d > 0.002 else still.get(b, 0.0) + DT; longest = maxf(longest, still[b])
			was[b] = p; if b.last_shot > 0.0 and absf(b.last_shot - war.clock) < 0.0001: shots += 1
			for y: Node3D in war.bots: if y != b and y.live and y.position.distance_to(p) < 0.35: close += 1
	var total := 0; for b: Node3D in war.bots: total += b.deaths
	lives.sort(); print("%d down in %.0f s with %d, %.1f a minute each; %d shots; lived %.1f s in the middle; score %s" % [total, secs, war.bots.size(), total * 60.0 / secs / war.bots.size(), shots, lives[lives.size() / 2] if lives.size() else 0.0, war.score]); print("plans ", plans, "  walked %.1f m/s each  longest stand %.1f s  too close %d" % [walked / secs / war.bots.size(), longest, close]); print("cost %.2f ms on average, %.1f at worst" % [spent / 1000.0 / n, worst / 1000.0])
	ok(total > secs / 60.0 * war.bots.size() * 0.6, "nobody finds anybody"); ok(out == 0 and under == 0, "%d outside, %d below or above" % [out, under]); ok(longest < 16.0, "somebody stood for %.0f s" % longest); ok(war.score[0] + war.score[1] == total, "the count is off")
	war.close()
func you() -> void:            # somebody at the controls, as good as SKILL says, against LEVEL
	var war: Node3D = g.war; var man: Node3D = g.man; var solo := env("SOLO", "") != ""; g.set_.teams = not solo; g.set_.level = env("LEVEL", "1").to_int(); g.set_.many = 4; g.set_.goal = 0; g.set_.minutes = 6; g.set_.seen = true; g.to_fight(); ok(g.mode == "game" and g.fight and war.all.size() == 8, "the fight did not start: %d in it" % war.all.size()); ok(man.cam.current, "the wrong camera")
	var from: Vector3 = man.position; for i in 100: await one({move = Vector2(0, 1), fire = true, fired = true})
	ok(man.position.distance_to(from) < 0.1 and man.shots == 0, "somebody can move or shoot before it begins"); var pi := preload("check_pilot.gd").new(); pi.g = g; pi.skill = env("SKILL", "0.6").to_float(); var t := 0.0; var end := env("SECS", "100").to_float(); var low := 0; var dead := 0.0; var most := 0.0; var hurt := false; var healed := false; var seen_marks := false; var alive := 0.0
	while t < end and g.mode == "game":
		await one(pi.wish(DT)); t += DT
		if man.position.y < -0.4: low += 1
		if war.me.live: dead = 0.0; alive += DT
		else: dead += DT; most = maxf(most, dead); ok(g.eye.current, "the wrong camera while down")
		if war.me.live and war.me.hp < 60.0: hurt = true
		elif hurt and war.me.live and war.me.hp == 100.0 and war.me.streak >= 0: healed = true
		if not war.marks.is_empty(): seen_marks = true
	print("you: %d down, fell %d times in %.0f s; %d of %d shots; score %s, place %d; points %d; %s" % [war.me.kills, war.me.deaths, t, man.hits, man.shots, war.score, war.place_(), war.me.points, war.medals]); ok(low == 0, "fell through the floor"); ok(most < 4.3, "down for %.1f s" % most); ok(seen_marks and hurt, "nobody ever hit you"); ok(war.me.kills > 0, "you never hit anybody");
	print("the others: ", war.all.filter(func (x: Object) -> bool: return x != war.me).map(func (x: Object) -> String: return "%s%s %d/%d" % ["b" if x.team == 0 else "o", x.gun, x.kills, x.deaths]))
	if g.mode == "game": war.left = 0.01; for i in 260: if g.mode == "game": await one(pi.wish(DT))
	var sum := 0; for x: Object in war.all: sum += x.kills
	ok(g.mode == "over" and g.menu.name() == "over", "no result page"); ok(war.score[0] + war.score[1] == sum or solo, "the count is off"); g.menu.press(); ok(g.mode == "game" and war.me.kills == 0 and war.on, "it does not start again"); await one(); g.pause(); ok(g.mode == "pause", "no pause"); g.menu.back(); ok(g.mode == "game", "no way back from the pause"); g.to_menu(); ok(war.show_ and g.mode == "menu", "no fight behind the menu")
func menus() -> void:
	g.to_menu(); g.menu.go("set"); for k: String in ["teams", "many", "level", "goal", "minutes"]:
		for i in g.menu.rows.size(): if g.menu.rows[i].key == k: g.menu.at = i
		var was: Variant = g.set_[k]; g.menu.turn(1); ok(g.set_[k] != was, k + " does not turn"); g.menu.turn(-1); ok(g.set_[k] == was, k + " does not turn back")
	for tm: bool in [true, false]: for n in range(2, 7): g.set_.teams = tm; g.set_.many = n; g.to_fight(); var a: int = g.war.all.filter(func (x: Object) -> bool: return x.team == 0).size(); ok(g.war.all.size() == n * 2 and (a == n or not tm), "%d a side gave %d and %d" % [n, a, g.war.all.size() - a]); await one()
	# there and back between the town and the yard
	g.to_line(); ok(g.yard == g.plot and not g.war.on and not g.fight and not g.lane.is_inside_tree(), "the range is not the range"); for i in 20: await one()
	g.to_fight(); ok(g.yard == g.lane and g.man.yard == g.lane and g.fx.yard == g.lane and not g.plot.is_inside_tree(), "the town is not the town"); for i in 200: await one()
	# a shot into a soldier, a friend, and one that comes back
	var b: Node3D = g.war.against(g.war.me)[0]; var c: Object = g.war.all.filter(func (x: Object) -> bool: return x != g.war.me and x.team == 0)[0] if g.set_.teams else null; b.safe = 0.0; var r: Dictionary = b.ray(b.chest() + Vector3(0, 0, 3), Vector3(0, 0, -1), 9.0); r.target = b; ok(not r.is_empty() and r.kind == "flesh", "a soldier cannot be hit"); g.man.land(r, Vector3(0, 0, -1), {range = [50, 90], damage = [200, 200, 200], head = 1.0}); ok(not b.live and g.war.me.kills == 1 and g.war.score[0] == 1, "nobody went down"); for i in 300: await one()
	ok(b.live, "nobody comes back"); if c: ok(c.ray(c.chest() + Vector3(0, 0, 3), Vector3(0, 0, -1), 9.0).is_empty(), "friends stop bullets")
	g.to_menu(); g.leave()
