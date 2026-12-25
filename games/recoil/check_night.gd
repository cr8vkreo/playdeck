extends SceneTree
# The night on the pier, played by somebody who is not there: up from the sea, through every kind of way in, doors, power,
# cards, the claw, the striker, prizes, the trap, the tide, the candle, the ferry, and the end.
var ring: Node; var night: Node3D; var man: Node3D; var pier: Node3D; var war: Node3D; var bad := 0; var stage := 0; var t := 0.0; var part := ""; var wish := {}; var data := {}; var n := 0
func ok(yes: bool, what: String) -> void:
	if yes: print("good   ", what)
	else: bad += 1; print("WRONG  ", what)
func _initialize() -> void:
	part = OS.get_environment("PART"); ring = load("res://Ring.tscn").instantiate(); root.add_child(ring)
func finish() -> void: print("RECOIL ", part, " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(1 if bad else 0)
func w() -> Dictionary: return ring.Pads.blank()
func press(k: Dictionary = {}) -> void: var o := w(); o.merge(k, true); ring.play(1.0 / 60.0, o)
func aim_at(p: Vector3) -> void: var d: Vector3 = p - man.cam.global_position; man.yaw = atan2(-d.x, -d.z); man.pitch = atan2(d.y, Vector2(d.x, d.z).length())
func stand(kind: String, id := "") -> Dictionary: return pier.stands.filter(func (s: Dictionary) -> bool: return s.kind == kind and (id == "" or s.id == id))[0]
func go(s: Dictionary) -> void: man.put(s.at, 0.0); var d: Vector3 = s.aim - s.at; man.yaw = atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.1 else 0.0
func buy(s: Dictionary) -> void: night.next_ = 99.0; war.me.hp = war.me.full; war.me.safe = 5.0; go(s); press(); press({reloaded = true}); press()
func clear_all() -> void: for d: Node3D in night.foes: d.off()
func _process(_dt: float) -> bool:
	if ring.mode == "menu" and stage == 0: ring.to_night(); stage = 1; ring.set_process(false); return false
	if stage == 1: ring._night(); night = ring.night; man = ring.man; pier = ring.pier; war = ring.war; stage = 2; return false
	call(part); return false
# ---- every way in: they come up, get in, reach whoever stands there, and strike
func ways() -> void:
	if not data.has("i"):
		data = {i = 0, l = pier.windows + pier.climbs, d = null, t = 0.0, log = [], quick = [1.0, 2.0, 3.0, 4.0]}; for i in 5: pier.open_gate(i)
		for q: Dictionary in pier.windows: for j in 4: pier.board_off(q)
	for rep in 6:
		if data.d == null:
			if data.i >= data.l.size(): finish(); return
			var q: Dictionary = data.l[data.i]; var d: Node3D = night.foes.filter(func (o: Node3D) -> bool: return o.state == "off")[data.i % 7]; night.to_come = 0; night.phase = "up"; clear_all(); data.home = town_spot(q); man.put(data.home, 0.0); war.me.hp = 100.0; war.me.safe = 0.0; d.come(q, 100.0, data.quick[data.i % 4]); data.d = d; data.t = 0.0; data.log = []; data.top = -9.0; data.was = d.position; data.jump = 0.0; data.out = 0.0
		var d: Node3D = data.d; night.to_come = 1; night.next_ = 9.0; press(); data.t += 1.0 / 60.0; war.me.healed = 0.0
		if data.log.is_empty() or data.log[-1][0] != d.state: data.log.append([d.state, snappedf(data.t, 0.1)])
		var hip: Vector3 = d.fig.global_transform * d.fig.P[0]; if data.has("hip") and data.t > 0.1: var far: float = hip.distance_to(data.hip); if far > data.jump: data.jump = far; data.where = d.state + "/" + d.fig.doing + " %.2f" % d.fig.body.actor.time
		data.hip = hip; var fine: Vector3 = pier.near(d.position); if d.state in ["hunt", "hit"]: data.out = maxf(data.out, Vector2(fine.x - d.position.x, fine.z - d.position.z).length())
		if war.me.hp < 100.0 or data.t > 40.0:
			var q: Dictionary = data.l[data.i]; ok(war.me.hp < 100.0, "%s at %s, %s: %.1f s  jump %.2f m in %s  off the floor's edge %.2f  %s" % ["window" if q.has("boards") else "climb", str(q.at.snapped(Vector3.ONE * 0.1)), d.gait[0], data.t, data.jump, data.get("where", ""), data.out, str(data.log.slice(0, 9))]); ok(data.jump < 0.30, "no jump in the picture"); data.i += 1; data.d = null; data.erase("hip"); data.where = ""; return
func town_spot(q: Dictionary) -> Vector3: var p: Vector3 = q.at - q.n * 5.5 if (q.n as Vector3).length() > 0.1 else q.at + Vector3(-1.0, 0, 5.0); return pier.near(p) * Vector3(1, 0, 1)
# ---- everything that can be bought, taken, broken and mended, and the way out
func things() -> void:
	war.me.safe = 0.0
	var s: Node3D = night; var ids: Array = ring.cups.ids; ok(man.slots == ["pistol", "pistol"] and s.tickets == 500 and man.spare.pistol == 75, "you start with a pistol, 75 rounds and 500 tickets")
	for i in 60: press()
	var k: int = man.ammo.pistol; press({fire = true, fired = true}); for i in 20: press()
	press({reload = true, reloaded = true}); for i in 200: press()
	ok(k == man.ammo.pistol and man.spare.pistol == 74, "a reload takes its rounds out of your pocket (%d, %d)" % [man.ammo.pistol, man.spare.pistol])
	press({swap = true}); for i in 20: press()
	ok(man.view.clip == "" or man.slots[0] == man.slots[1], "one gun, nothing to swap to")
	# money you do not have
	s.tickets = 10; var g0 := stand("gate", "0"); buy(g0); ok(not pier.gates[0].open and s.tickets == 10, "no tickets, no door")
	s.tickets = 99999; for i in 5: var g := stand("gate", str(i)); buy(g); ok(pier.gates[i].open, "gate %d opens for %d" % [i, g.cost])
	ok(pier.reached().size() >= 5, "every part of the pier can be reached (%d)" % pier.reached().size()); ok("night_doors" in ring.cups.got, "and that is a trophy")
	for q: Dictionary in pier.stands.filter(func (x: Dictionary) -> bool: return x.kind == "gun"):
		buy(q); for i in 40: press()
		ok(man.id() == q.id or q.id == "pistol", "the %s off the wall" % q.id); s.tickets = 99999
	var here: Dictionary = pier.stands.filter(func (x: Dictionary) -> bool: return x.kind == "gun" and x.id == man.id())[0]; man.spare[here.id] = 3; var had: int = s.tickets; buy(here); ok(man.spare[here.id] == s.SPARE[here.id] and s.tickets < had, "rounds for it"); had = s.tickets; buy(here); ok(s.tickets == had, "full costs nothing")
	var hare := stand("card", "hare"); buy(hare); ok(s.cards.is_empty(), "no power, no cards"); buy(stand("card", "candle")); ok("candle" in s.cards, "but the candle burns without it")
	buy(stand("switch")); ok(pier.on, "the lights"); for i in 60: press()
	for id: String in ["hare", "oak", "twin", "swallow"]: buy(stand("card", id)); ok(id in s.cards, "the card " + id)
	ok(war.me.full == 200.0 and man.better("load") > 1.7 and "night_cards" in ring.cups.got, "and they do what they say")
	# the striker
	var gun_: String = man.id(); had = s.tickets; buy(stand("striker")); for i in 70: press()
	ok(gun_ in s.gilded and had - s.tickets == s.GILD and man.gun().name == s.GILDED[gun_][0], "the high striker makes the %s the %s" % [gun_, man.gun().name])
	# the claw, until it has moved
	var got := 0; var was: int = pier.claw_at; var tries := 0
	while pier.claw_at == was and tries < 12:
		tries += 1; s.tickets = 99999; buy(stand("claw", str(pier.claw_at))); var n_ := 0; while s.claw.state == "roll" and n_ < 400: press(); n_ += 1
		if s.claw.state == "up": var want: String = s.claw.gun; press({reloaded = true}); got += int(man.id() == want)
		n_ = 0; while s.claw.state != "idle" and n_ < 400: press(); n_ += 1
	ok(got >= 3 and pier.claw_at != was, "the claw: %d guns, then it moved from %d to %d" % [got, was, pier.claw_at])
	# boards
	var q: Dictionary = pier.windows[0]; for i in 6: pier.board_off(q)
	man.put(q.at - q.n * 0.95, atan2(-q.n.x, -q.n.z)); n = 0; while q.left < 6 and n < 900: press({reload = true}); n += 1
	ok(q.left == 6, "six boards back on by hand in %.1f s" % (n / 60.0))
	# prizes
	for what: String in s.PRIZES: man.put(Vector3(0, 0, 12), 0.0); s.prize(Vector3(0, 0, 12), what); press(); ok(s.prizes.is_empty(), "prize " + what)
	ok("night_prizes" in ring.cups.got and s.timers.has("double") and s.timers.has("glass"), "all five"); s.timers.clear()
	# the floor
	s.phase = "up"; s.to_come = 1; s.next_ = 99.0; var d: Node3D = s.foes[0]; d.come(pier.windows[8], 100.0, 1.0); d.state = "hunt"; d.position = Vector3(8.5, 0, -40); man.put(Vector3(-8, 0, -34), 0.0); s.next_ = 99.0; var tr: Dictionary = stand("trap"); buy(tr); man.put(Vector3(-8, 0, -34), 0.0); n = 0; while d.live and n < 200: s.next_ = 99.0; press(); n += 1
	ok(d.state == "dead", "the live floor (%d)" % n); pier.sharp = 0.0
	# the candle, and the end
	d = s.foes[1]; war.me.safe = 0.0; var before: int = s.cards.size(); d.come(pier.windows[1], 100.0, 1.0); d.state = "hunt"; d.position = man.position + Vector3(0, 0, -0.9); war.wound(500.0, d, Vector3.BACK, "body", "claw", 0.0); ok(war.me.live and s.cards.size() == before - 1 and not "candle" in s.cards, "the candle burns down instead of you"); d.off()
	# the ferry
	s.round_ = 9; go(stand("bell")); press(); ok(s.ask.get("cost", 0) == -1, "nobody sails before round ten"); s.round_ = 10; s.tickets = 9999; buy(stand("bell")); ok(s.ferry.state == "called", "the bell"); war.me.safe = 999.0; n = 0
	while s.ferry.state == "called" and n < 6000: war.me.hp = 200.0; s.next_ = 9.0; press(); n += 1
	ok(s.ferry.state == "here", "she comes in after %.0f s" % (n / 60.0)); man.put(Vector3(16.0, 0, -70), 0.0); press(); ok(s.won and ring.mode == "over" and ring.set_.night_sailed, "and you are on board"); ok(ring.menu.rows.size() == 2, "the page after it")
	for id: String in ids: if id.begins_with("night_") and not id in ring.cups.got and not id in ["night_500", "night_5", "night_10", "night_20", "night_diver", "night_claw", "night_freight"]: ok(false, "trophy " + id)
	ring._night(); ok(ring.mode == "game" and s.tickets == 500 and s.cards.is_empty() and s.gilded.is_empty() and not pier.on and not pier.gates.any(func (x: Dictionary) -> bool: return x.open), "one more night starts from nothing"); war.me.safe = 0.0; war.wound(500.0, s._me_shock, Vector3.BACK, "body", "claw", 0.0); ok(not war.me.live, "down"); n = 0; while ring.mode == "game" and n < 600: press(); n += 1
	ok(ring.mode == "over", "and the page comes after %.1f s" % (n / 60.0)); ring.to_menu(); ok(not s.on and man.spare.is_empty() and man.slots == [ring.set_.one, ring.set_.two] and man.gun().name == Arsenal_[ring.set_.one].name, "the guns of the day are back: " + str(man.slots)); finish()
const Arsenal_ := preload("arsenal.gd").ALL
# ---- a player of middling skill: walks, shoots what comes, buys what it can, keeps away. SECS of night at most; TO: the round it should get to
var pp := {}
func way_to(to: Vector3, look_: bool) -> void:
	pp.wt = pp.get("wt", 0.0) - 1.0 / 60.0; if pp.wt <= 0.0: pp.path = pier.way(man.position, pier.near(to)); pp.wt = 0.35
	var next: Vector3 = to; for q: Vector3 in (pp.path as PackedVector3Array).slice(1): if Vector2(q.x - man.position.x, q.z - man.position.z).length() > 0.5: next = q; break
	var d: Vector3 = next - man.position; d.y = 0; if look_ and d.length() > 0.3: turn_to(man.cam.global_position + d.normalized() * 5.0, 4.0)
	d = d.normalized(); wish.move = Vector2(d.dot(man.aside()), d.dot(man.ahead()))
func turn_to(p: Vector3, quick: float) -> float:
	var d: Vector3 = p - man.cam.global_position; var y := atan2(-d.x, -d.z); var a := wrapf(y - man.yaw, -PI, PI); man.yaw = wrapf(man.yaw + clampf(a * 0.2, -quick / 60.0, quick / 60.0), -PI, PI); man.pitch = lerpf(man.pitch, atan2(d.y, Vector2(d.x, d.z).length()), 0.2); return absf(a)
func goal() -> Dictionary:      # what it saves up for
	for g: Array in [["gate", "0"], ["gun", "smg"], ["card", "candle"], ["gate", "1"], ["gate", "3"], ["switch", ""], ["card", "oak"], ["card", "hare"], ["gate", "2"], ["gate", "4"], ["card", "twin"], ["striker", ""], ["card", "swallow"]]:
		if g[0] == "gate" and pier.gates[int(g[1])].open or g[0] == "gun" and (g[1] in man.slots or not pier.reached().has(stand("gun", g[1]).zone)) or g[0] == "card" and (g[1] in night.cards or pp.has("lost_" + g[1])) or g[0] == "switch" and pier.on or g[0] == "striker" and not night.gilded.is_empty(): continue
		return stand(g[0], g[1])
	return {}
func pilot() -> void:
	if not pp.has("on"): pp = {on = true, frames = 0, t0 = Time.get_ticks_msec(), round = 0, clip = 0.0, close = 9.0, slow = 0, path = PackedVector3Array(), log = [], stall = {}, hurt = 0.0, hp = 100.0, wall = 0}; war.me.safe = 0.0
	for rep in 40:
		if ring.mode != "game" or Time.get_ticks_msec() - pp.t0 > int(OS.get_environment("SECS") if OS.has_environment("SECS") else "60") * 1000: summary(); return
		wish = {}; pp.frames += 1; var s: Node3D = night; if s.round_ != pp.round: pp.round = s.round_; pp.log.append("r%d %.0fs %d$ %s" % [s.round_, s.clock, s.tickets, "/".join(s.cards)])
		var best: Node3D = null; var near_ := 99.0; var closest := 99.0
		for d: Node3D in s.foes:
			if not d.live or d.state == "rise" and d.t < 0.4: continue
			var far: float = d.position.distance_to(man.position); if d.state in ["hunt", "hit", "reel"]: closest = minf(closest, far)
			if far < near_ and not war.wall(man.cam.global_position, d.chest()): near_ = far; best = d
			# a body that goes nowhere
			var k_ := d.get_instance_id(); var q: Array = pp.stall.get(k_, [d.position, 0.0, d.state]); if d.position.distance_to(q[0]) > 0.6 or d.state != q[2] or d.state in ["tear", "wait"] or far < 1.8: q = [d.position, 0.0, d.state]
			q[1] += 1.0 / 60.0; pp.stall[k_] = q; if q[1] > 8.0: pp.slow += 1; q[1] = 0.0; print("stands still: ", d.state, " ", d.who, " ", d.position.snapped(Vector3.ONE * 0.1), " ", d.gait[0], " t ", snappedf(d.t, 0.1), " me ", man.position.snapped(Vector3.ONE * 0.1))
		var g := goal(); var room: bool = closest > 5.0
		if best: var tired := 0.10 * sin(pp.frames * 0.021) + 0.07 * sin(pp.frames * 0.047); var off := turn_to((best.eyes() if near_ < 9.0 and pp.frames % 400 < 200 else best.chest()) + Vector3(tired, tired * 0.7, -tired) * clampf(near_ / 9.0, 0.35, 2.2), 5.5); wish.aim = near_ > 7.0; if off < 0.06: wish.fire = true; wish.fired = pp.frames % 14 == 0
		if man.ammo[man.id()] == 0 or best == null and man.ammo[man.id()] < 0.5 * man.gun().mag: wish.reload = true; wish.reloaded = pp.frames % 20 == 0
		if man.spare[man.id()] <= 0 and man.ammo[man.id()] == 0: wish.swap = pp.frames % 60 == 0; pp.clip += 1.0 / 60.0
		var dry: bool = man.spare[man.id()] <= 0 and man.ammo[man.id()] == 0; if best and near_ < 2.0: wish.hit = pp.frames % 24 == 0
		if best and dry and near_ < 6.0 and closest >= 2.0: way_to(best.position, false)
		var buy_: bool = not g.is_empty() and s.tickets >= int(g.get("cost", 4500 if g.kind == "striker" else 0)) + (0 if g.kind == "gate" else 100)
		if man.spare[man.id()] < 40: for x: Dictionary in pier.stands: if x.kind == "gun" and x.id == man.id() and s.tickets >= int(x.cost) / 2: g = x; buy_ = true
		if closest < 2.6 and not dry:
			var a: Vector3 = man.position; for d: Node3D in s.foes: if d.live and d.position.distance_to(man.position) < 5.0: a += (man.position - d.position).normalized() * 3.0
			way_to(pier.near(a.lerp(Vector3(0, 0, -8 if pier.gates[0].open else 14), 0.3)), false)
		elif buy_ and room: way_to(g.at, best == null); if man.position.distance_to(g.at) < 0.7: turn_to(g.aim + Vector3(0, 0.6, 0), 6.0); wish.move = Vector2.ZERO; wish.fire = false; wish.reloaded = pp.frames % 30 == 0
		elif best == null: way_to(Vector3(sin(pp.frames * 0.0021) * 6.0, 0, -9.0 + 8.0 * cos(pp.frames * 0.0017)) if pier.gates[0].open else Vector3(sin(pp.frames * 0.004) * 5.0, 0, 16.0 + 4.0 * cos(pp.frames * 0.003)), true)
		press(wish); if war.me.hp < pp.hp: pp.hurt += pp.hp - war.me.hp
		pp.hp = war.me.hp; var l: Array = s.foes.filter(func (d: Node3D) -> bool: return d.live and d.state in ["hunt", "hit", "reel"]); for i in l.size(): for j in range(i + 1, l.size()): var far: float = Vector2(l[i].position.x - l[j].position.x, l[i].position.z - l[j].position.z).length(); if far < 0.42: pp.wall += 1
		for d: Node3D in l: if war.me.live: pp.close = minf(pp.close, Vector2(d.position.x - man.position.x, d.position.z - man.position.z).length())
func summary() -> void:
	print("night: ", " | ".join(pp.log)); print("round %d after %.0f s of night, %d down (%d heads), %d tickets earned, %.0f taken, dry %.0f s, nearest body %.2f, pairs too close %d frames of %d, %.0f pictures a second" % [night.round_, night.clock, night.kills, night.heads, night.earned, pp.hurt, pp.clip, pp.close, pp.wall, pp.frames, pp.frames * 1000.0 / maxf(1, Time.get_ticks_msec() - pp.t0)]); ok(pp.slow == 0, "nobody stands about"); ok(pp.close > 0.5, "nobody in you"); ok(pp.wall < pp.frames * 0.02, "nobody in anybody"); ok(night.round_ >= int(OS.get_environment("TO") if OS.has_environment("TO") else "3"), "it gets somewhere"); finish()
