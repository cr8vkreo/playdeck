extends SceneTree
# A room with both sides in one process: the fighter select inside the game,
# two matches in a row, a stopped one, and leaving and coming back.
# Run: bash tests/duel.sh
class Wire extends Node:
	signal status_changed
	signal connected
	signal packet(data)
	signal failed(reason)
	var open := true
	var creator := false
	var signaled := true
	var status := ""
	var rtt := 60.0
	var setup_ms := 100
	var samples := [60.0, 60.0, 60.0, 60.0, 60.0, 60.0, 60.0, 60.0, 60.0]
	var other
	var late := []
	var code := ""
	func begin(host, _lan, _code): creator = host
	func stop(): open = false
	func loss() -> int: return 0
	func drain(): pass
	func send(data): other.late.append([Engine.get_physics_frames() + 3, JSON.stringify(data)])
	func send_fast(data): send(data)
	func _physics_process(_dt):
		while not late.is_empty() and late[0][0] <= Engine.get_physics_frames():
			packet.emit(JSON.parse_string(late.pop_front()[1]))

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

func run():
	var id := OS.get_environment("WHAT")
	var lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	var vault = lib.vault
	check(vault.installed.has(id), id + " installed")
	check(lib.online_games().has(id), "can be played together")
	var a = side()
	var b = side()
	a.link.other = b.link
	b.link.other = a.link
	for d in [a, b]: d.offer(lib.online_games())
	a.begin(true, "", "one")
	b.begin(false, "", "two")
	a.on_connect()
	b.on_connect()
	check(await until(func (): return a.together() and b.together()), "both in the room")
	check(a.peer_name == "two" and b.peer_name == "one" and a.shared(id), "they know each other and the game")
	# One opens a game, the other is told.
	var asked := []
	b.launch_match.connect(func (which): asked.append(which))
	var games := []
	for d in [a, b]:
		var g = vault.open_game(id)
		var room := SubViewport.new()      # its own world, like its own console
		room.own_world_3d = true
		root.add_child(room)
		room.add_child(g)
		games.append(g)
	var one = games[0]
	var two = games[1]
	a.enter(id, one, root)
	await wait(8)
	check(asked == [id], "the other side is asked to follow")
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
	# Fighters: a made one against Darius, and nobody gets the champion.
	var R = one.Roster
	var look: Array = R.custom(R.CUSTOM + 1).look.duplicate()
	look[2] = (look[2] + 1) % R.W.choices(2)
	R.made[1] = R.W.fighter("MAC", look)
	x.choose(6)
	check(x.pick != 6, "not the champion")
	x.choose(19)
	y.choose(15)
	two.menu.move(Vector2i.RIGHT)
	await wait(8)
	check(y.pick == 16 and x.their_pick == 16 and y.their_pick == 19, "each sees the other choose")
	check(two.names == ["MAC", "DARIUS"] and one.names == ["MAC", "DARIUS"], "names %s" % [two.names])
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
	check(R.made[2].look == look, "the look arrived whole")
	same_start(a, b, "both start from the same state")
	for g in games:     # start in range, before the first tick
		g.a.position.x = -0.42
		g.b.position.x = 0.42
	await fight(a, b, games, 300)
	check(one.circuit.thrown[0] > 2 and one.circuit.thrown[1] > 1, "punches thrown %s" % [one.circuit.thrown])
	# Chat goes on during the fight.
	var words := []
	b.said.connect(func (t): words.append(t))
	a.say("hey")
	await wait(6)
	check(words == ["hey"], "chat during the fight")
	# Stopped halfway.
	a.stop_match("You stopped the fight.", "one stopped the fight.")
	await wait(8)
	check(a.phase == "room" and b.phase == "room" and a.link.open and b.link.open, "a stopped fight keeps the room")
	check(one.menu.visible and two.menu.visible and one.menu.page == "roster" and two.menu.page == "roster" and "one stopped" in two.menu.notice, "both back at the fighter select")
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
	for g in games:
		g.a.position.x = -0.42
		g.b.position.x = 0.42
	for i in 1500:
		if i % 34 == 0: one.punches[0] = [1, 3, 2][i / 34 % 3]
		await physics_frame
		if a.phase == "room" and b.phase == "room": break
	check(a.wins[0] + a.wins[1] == 1 and a.wins == [b.wins[1], b.wins[0]], "a winner, the same on both sides %s %s %s" % [a.wins, b.wins, a.info])
	await wait(12)
	check(one.menu.page == "result" and two.menu.page == "result", "scorecards stay up")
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
	await wait(8)
	check(a.phase == "idle" and one.menu.page == "" and not x.inside and x.room == null and one.circuit.path != "", "a closed room leaves the game running")
	print("Duel failures ", bad)
	quit(1 if bad else 0)
