extends SceneTree
# A match with both sides and somebody who watches in one process: the fighter
# select inside the game, two matches in a row, a stopped one, leaving and
# coming back, and the same fight seen from outside.
# Run: bash tests/duel.sh
class Wire extends Node:
	signal status_changed
	signal connected
	signal packet(data)
	signal failed(reason)
	signal introduce(note)
	var open := true
	var creator := false
	var signaled := true
	var status := ""
	var rtt := 60.0
	var setup_ms := 100
	var samples := [60.0, 60.0, 60.0, 60.0, 60.0, 60.0, 60.0, 60.0, 60.0]
	var other
	var late := []
	func begin(host): creator = host
	func stop(): open = false
	func loss() -> int: return 0
	func drain(): pass
	func send(data): other.late.append([Engine.get_physics_frames() + 3, JSON.stringify(data)])
	func send_fast(data): send(data)
	func _physics_process(_dt):
		while not late.is_empty() and late[0][0] <= Engine.get_physics_frames():
			packet.emit(JSON.parse_string(late.pop_front()[1]))

# As much of a party as watching needs, with the notes delayed as well.
class Crew extends Node:
	var me := ""
	var table := {}
	var members := {}
	var halls := {}          # peer -> gallery
	var late := []
	var lose := false        # drop what comes in, like a long hiccup
	func live() -> bool: return true
	func name_of(p) -> String: return p
	func tell(peer, note): halls[peer].party.late.append([Engine.get_physics_frames() + 4, me, JSON.stringify(note)])
	func _physics_process(_dt):
		while not late.is_empty() and late[0][0] <= Engine.get_physics_frames():
			var n = late.pop_front()
			if not lose: halls[me].hear(n[1], JSON.parse_string(n[2]))

func hall(me, duel, table, halls):
	var crew = Crew.new()
	crew.me = me
	crew.table = table
	crew.halls = halls
	for who in ["one", "two", "tay", "rell"]:
		if who != me: crew.members[who] = {}
	root.add_child(crew)
	var g = load("res://gallery.gd").new()
	halls[me] = g
	root.add_child(g)
	g.setup_with(crew, duel)
	return g

# The same up to the last digit, where a zero may have the other sign.
func near(a, b) -> bool:
	if a is Array: return a.size() == b.size() and range(a.size()).all(func (i): return near(a[i], b[i]))
	if a is float or a is Vector3 or a is Transform3D: return typeof(a) == typeof(b) and (is_equal_approx(a, b) if a is float else a.is_equal_approx(b))
	return a == b

# The watcher works out the same fight as the two who play it.
func same_fight(a, g, what):
	var kept := {}
	for i in 400:
		# What the first player's side has settled on, tick by tick.
		var s = a.sim
		if s and s.dirty < 0:
			if s.history.has(s.received + 1): kept[s.received + 1] = s.history[s.received + 1].duplicate(true)
			elif s.tick <= s.received + 1: kept[s.tick] = s.save()
		if g.sim and kept.has(g.sim.tick):
			var odd := []
			var p = kept[g.sim.tick]
			var q = g.sim.save()
			for k in p.size():
				if not near(p[k], q[k]): odd.append("%d %s %s" % [k, p[k], q[k]])
			return check(odd.is_empty(), "%s: tick %d is the same %s" % [what, g.sim.tick, odd])
		await physics_frame
	check(false, what + ": never at the same tick")

var bad := 0

func _initialize(): run.call_deferred()

func check(ok, what):
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: bad += 1

func wait(ticks):
	for i in ticks: await physics_frame

func until(ok: Callable, ms := 6000):
	var stop := Time.get_ticks_msec() + ms
	while not ok.call() and Time.get_ticks_msec() < stop: await physics_frame
	return ok.call()

func side():
	var d = load("res://duel.gd").new()
	d.link = Wire.new()
	root.add_child(d)
	return d

# Everything the fight is worked out from, named when it differs.
func same_start(a, b, what):
	var p = a.sim.save()
	var q = b.sim.save()
	var odd := []
	var keys := [a.sim.RING, a.sim.SCORE, a.sim.fighters, a.sim.fighters, null, null, null, null, a.sim.moves, a.sim.moves]
	for i in p.size():
		if var_to_str(p[i]) == var_to_str(q[i]): continue
		if i >= keys.size() or keys[i] == null: odd.append("%d %s %s" % [i, p[i], q[i]])
		else:
			for n in keys[i].size():
				if var_to_str(p[i][n]) != var_to_str(q[i][n]): odd.append("%d.%s %s %s" % [i, keys[i][n], p[i][n], q[i][n]])
	check(odd.is_empty(), what + " " + str(odd))

func fight(a, b, games, ticks):
	check(await until(func (): return a.live and b.live), "fight on")
	for i in ticks:
		if i % 40 == 0: games[0].punches[0] = [0, 1, 3, 2][i / 40 % 4]
		if i % 55 == 20: games[1].punches[0] = [1, 0, 2][i / 55 % 3]
		await physics_frame
		if not a.live or not b.live: break
	check(a.live and b.live, "in step for %d ticks  %s  %s" % [ticks, a.info, b.info])
	if a.sim and b.sim: check(absi(a.sim.tick - b.sim.tick) < 12 and a.sim.tick > ticks * 0.6, "neither side waits")

# Cross on a controller, the way the launcher gets it. Without a real one the
# game does not count it as a punch, so the key for the same punch follows.
func cross(d):
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		d._input(e)
		var k := InputEventKey.new()
		k.keycode = KEY_J
		k.pressed = down
		d._input(k)

# The break between rounds. Cross asks to go on, and both have to ask: neither
# side may move its own clock alone, or the two fights fall out of step.
func breather(a, b, games, stand):
	var from: int = games[0].round_no
	check(await until(func (): return games.all(func (g): return g.rest_ticks > 0 and g.rest_ticks < g.REST - 80), 20000), "the round is over on both sides")
	cross(a)
	await wait(40)
	check(a.live and b.live and games.all(func (g): return g.rest_ticks > g.scenes.GIRL + 20), "one press asks, it does not skip %s %s" % [a.info, b.info])
	check(games.all(func (g): return g.keen[0] and not g.keen[1]), "and both see who asked")
	cross(b)
	await wait(30)
	check(games.all(func (g): return g.rest_ticks > 0 and g.rest_ticks <= g.scenes.GIRL), "both pressed: on to the round card")
	await wait(40)
	cross(b)
	cross(a)
	await wait(50)
	check(a.live and b.live and games.all(func (g): return g.rest_ticks == 0 and g.round_no == from + 1), "both pressed again: next round %s" % [a.info])
	if stand: check(await until(func (): return stand[1].round_no == from + 1 and stand[1].rest_ticks == 0), "whoever watches is there too")
	await wait(200)
	check(a.live and b.live, "still in step after the break %s %s" % [a.info, b.info])

func run():
	var id := OS.get_environment("WHAT")
	var lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	lib.friends.wanted = false
	await process_frame
	var vault = lib.vault
	check(vault.installed.has(id), id + " installed")
	check(lib.party_games().has(id), "can be played together")
	var a = side()
	var b = side()
	a.link.other = b.link
	b.link.other = a.link
	var info = lib.party_games()[id]
	for d in [a, b]: d.offer({id: info.build})
	a.begin(true, "p2", "two", "one")
	b.begin(false, "p1", "one", "two")
	a.on_connect()
	b.on_connect()
	check(await until(func (): return a.together() and b.together()), "both in the room")
	check(a.peer_name == "two" and b.peer_name == "one" and a.shared(id), "they know each other and the game")
	# Two who watch: one from the start, one who comes in halfway.
	var halls := {}
	var table := {n = 1, game = id, seats = ["one", "two"], watch = info.watch}
	hall("one", a, table, halls)
	var tay = hall("tay", side(), table, halls)
	var rell = hall("rell", side(), table, halls)
	var games := []
	var stands := []
	for d in ([a, b, null, null] if info.watch else [a, b]):
		var g = vault.open_game(id)
		var room := SubViewport.new()      # its own world, like its own console
		room.own_world_3d = true
		root.add_child(room)
		room.add_child(g)
		(games if d else stands).append(g)
	var one = games[0]
	var two = games[1]
	a.enter(id, one, root)
	await wait(8)
	# The second player had a different evening before joining.
	two.start_match(1, false)
	await wait(40)
	two.main_menu()
	b.enter(id, two, root)
	await wait(8)
	var x = one.menu.net
	var y = two.menu.net
	check(one.menu.rows()[0][0] == "online" and not x.inside, "the main menu offers it")
	var own = two.circuit.path
	one.lobby()
	two.lobby()
	await wait(8)
	check(x.inside and y.inside and x.their_here and y.their_here and one.menu.page == "roster", "both at the fighter select")
	var three
	if info.watch:
		three = stands[0]
		tay.begin(1, table)
		tay.enter(id, three, root)
		await wait(12)
		check(three.menu.rows()[0][1] == "WATCH", "a watcher finds it in the main menu")
		three.lobby()
		await wait(12)
		check(three.menu.page == "roster" and three.menu.net.here(0) and three.menu.net.here(1), "a watcher sees the fighter select")
	# Fighters: a made one against Darius, and nobody gets the champion.
	var R = one.Roster
	var first_slot: int = R.CUSTOM
	var look: Array = R.custom(R.CUSTOM + 1).look.duplicate()
	look[2] = (look[2] + 1) % R.W.choices(2)
	R.made[first_slot + 1] = R.W.fighter("MAC", look)
	x.choose(6)
	check(x.pick != 6, "not the champion")
	x.choose(19)
	y.choose(15)
	two.menu.move(Vector2i.RIGHT)
	await wait(8)
	check(y.pick == 16 and x.their_pick == 16 and y.their_pick == 19, "each sees the other choose")
	check(two.names == ["MAC", "DARIUS"] and one.names == ["MAC", "DARIUS"], "names %s" % [two.names])
	if info.watch:
		await wait(8)
		check(three.names == ["MAC", "DARIUS"] and three.menu.net.shown(0) == 20, "and who they take %s" % [three.names])
		for way in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]: three.menu.move(way)
		three.menu.advance_page()
		check(three.names == ["MAC", "DARIUS"] and not three.menu.net.lock, "but has nothing to choose")
	two.menu.advance_page()
	await wait(8)
	check(x.their_lock and one.menu.page == "roster", "one ready is not enough")
	one.menu.advance_page()
	await wait(10)
	check(one.menu.page == "arena" and two.menu.page == "arena", "then the arena")
	two.menu.move(Vector2i.RIGHT)
	check(y.arena == x.arena, "only the creator chooses")
	two.menu.back()
	await wait(10)
	check(one.menu.page == "roster" and two.menu.page == "roster" and x.lock and not y.lock, "the other can still go back")
	two.menu.advance_page()
	await wait(10)
	x.arena = 5
	one.menu.move(Vector2i.RIGHT)
	await wait(8)
	check(y.arena == 6 and two.venue.id == 6 and one.circuit.arena == 6 and two.circuit.arena == 6, "both see arena 6")
	two.menu.advance_page()
	await wait(4)
	check(a.phase == "room", "the other cannot ring the bell")
	one.menu.advance_page()
	check(await until(func (): return a.phase == "loading" and b.phase == "loading"), "loading")
	for g in games:
		check(g.names == ["MAC", "DARIUS"] and g.who == [20, 16] and g.b.tireless and g.venue.id == 6 and g.circuit.path == "", "corners %s in arena %d" % [g.names, g.venue.id])
	check(R.made[first_slot + 2].look == look, "the look arrived whole")
	same_start(a, b, "both start from the same state")
	for g in games + ([three] if info.watch else []):     # start in range, before the first tick
		g.a.position.x = -0.42
		g.b.position.x = 0.42
		g.frame = g.E.ROUND - (900 if info.watch else 500)      # late in round one
	await fight(a, b, games, 200 if info.watch else 300)
	check(one.circuit.thrown[0] > 1 and one.circuit.thrown[1] > 1, "punches thrown %s" % [one.circuit.thrown])
	if info.watch:
		check(tay.in_fight() and three.names == ["MAC", "DARIUS"] and three.venue.id == 6 and not three.menu.visible, "the watcher is at the fight")
		await same_fight(a, tay, "watched from the bell")
		check(a.sim.tick - tay.sim.tick < 60, "a blink behind: %d ticks" % (a.sim.tick - tay.sim.tick))
		var four = stands[1]
		rell.begin(1, table)
		rell.enter(id, four, root)
		four.lobby()
		check(await until(func (): return rell.in_fight()), "somebody comes in halfway")
		await wait(90)
		await same_fight(a, rell, "watched from halfway")
		# A hiccup of a few notes: it notices and picks the fight up again.
		rell.party.lose = true
		await wait(20)
		rell.party.lose = false
		await wait(240)
		await same_fight(a, rell, "after a hiccup")
		rell.leave_game()
	await breather(a, b, games, [tay, three] if info.watch else [])
	# Stopped halfway.
	a.stop_match("You stopped the fight.", "one stopped the fight.")
	await wait(8)
	check(a.phase == "room" and b.phase == "room" and a.link.open and b.link.open, "a stopped fight keeps the room")
	check(one.menu.visible and two.menu.visible and one.menu.page == "roster" and two.menu.page == "roster" and "one stopped" in two.menu.notice, "both back at the fighter select")
	if info.watch:
		await wait(60)
		check(not tay.in_fight() and three.menu.visible and three.menu.page == "roster" and three.is_physics_processing(), "the watcher is back there too")
	check(one.is_physics_processing() and two.is_processing_input(), "the game has its controls back")
	# Second match, bare knuckle, fought to a finish.
	x.choose(1)
	y.choose(0)
	x.confirm()
	y.confirm()
	await wait(12)
	check(one.menu.page == "arena", "arena again")
	x.rules = 0
	one.menu.move(Vector2i.DOWN)
	await wait(8)
	check(y.rules == 1 and two.bare and two.menu.rules == 1, "bare knuckle on both")
	one.menu.advance_page()
	check(await until(func (): return a.sim != null and b.sim != null), "second match")
	same_start(a, b, "and again the same state")
	check(await until(func (): return a.live and b.live), "second fight on")
	for g in games + ([three] if info.watch else []):
		g.a.position.x = -0.42
		g.b.position.x = 0.42
	for i in 1500:
		if i % 34 == 0: one.punches[0] = [1, 3, 2][i / 34 % 3]
		await physics_frame
		if a.phase == "room" and b.phase == "room": break
	check(a.wins[0] + a.wins[1] == 1 and a.wins == [b.wins[1], b.wins[0]], "a winner, the same on both sides %s %s %s" % [a.wins, b.wins, a.info])
	await wait(12)
	check(one.menu.page == "result" and two.menu.page == "result", "scorecards stay up")
	if info.watch:
		check(await until(func (): return not tay.in_fight() and three.menu.page == "result", 9000), "and for whoever watched")
		check(tay.wins == a.wins and "SAME" not in three.menu.net.tally(), "score %s %s" % [tay.wins, three.menu.net.tally()])
	one.menu.advance_page()
	two.menu.back()
	await wait(8)
	check(one.menu.page == "roster" and two.menu.page == "roster" and x.pick == 1 and x.their_here, "next fight is one button away")
	# Away for a story bout and back.
	two.menu.back()
	await wait(8)
	check(two.menu.page == "" and not x.their_here and two.circuit.path == own and two.circuit.path != "", "main menu, own save back")
	two.lobby()
	await wait(8)
	check(x.their_here, "and back in")
	b.leave_game()
	await wait(8)
	check(a.there == "" and a.phase == "room" and not x.their_here, "leaving the game keeps the room")
	b.enter(id, two, root)
	two.lobby()
	await wait(8)
	check(x.their_here and y.their_here, "coming back works")
	# Nonsense from the other side.
	b.link.send({t = "game", id = id, d = {here = true, lock = true, pick = 19, made = null}})
	b.link.send({t = "game", id = id, d = {here = true, lock = "x", pick = 3}})
	b.link.send({t = "game", id = id, d = {here = true, lock = true, pick = 6}})
	b.link.send({t = "game", id = id, d = {here = true, lock = true, pick = 400}})
	await wait(8)
	check(not x.their_lock and x.their_pick == 0 and a.phase == "room", "nonsense is ignored")
	b.link.send({t = "go", m = 9, setup = {}})
	await wait(6)
	check(a.phase == "room", "only the creator starts a fight")
	b.close()
	if info.watch:
		tay.close()
		check(three.menu.net.room == null and three.menu.page == "", "a watcher keeps the game when it is over")
	await wait(8)
	check(a.phase == "idle" and one.menu.page == "" and not x.inside and x.room == null and one.circuit.path != "", "a closed match leaves the game running")
	print("Duel failures ", bad)
	quit(1 if bad else 0)
