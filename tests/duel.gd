extends SceneTree
# An online match with fighters made in the game, both sides at once.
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

func side(creator, id):
	var d = load("res://duel.gd").new()
	var wire := Wire.new()
	d.link = wire
	root.add_child(d)
	d.fighters = 20
	return d

func run():
	var id := OS.get_environment("WHAT")
	var lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	var vault = lib.vault
	check(vault.installed.has(id), id + " installed")
	# The launcher reads made fighters from the game's own save.
	var first = vault.open_game(id)
	check(first != null, "game opens")
	root.add_child(first)
	var closet = first.Roster
	var look: Array = closet.custom(closet.CUSTOM).look.duplicate()
	look[2] = (look[2] + 1) % first.Roster.W.choices(2)
	closet.made[1] = first.Roster.W.fighter("MAC", look)
	closet.made[0] = null
	first.circuit.arena = 6
	first.circuit.store_record()
	first.free()
	closet.made[1] = null
	lib.fit_duel(id)
	check(lib.duel.fighters == 20 and lib.duel.own[0] == null and lib.duel.own[1] != null and lib.duel.own[1].name == "MAC" and lib.duel.arena == 6, "launcher finds the fighter and arena")
	lib.duel.phase = "idle"
	lib.duel.pick = 17
	lib.duel.choose(1)
	check(lib.duel.pick == 19 and lib.duel.my_name() == "MAC", "empty slot is skipped, name shown")
	lib.duel.choose(1)
	check(lib.duel.pick == 0, "and round again")
	var a = side(true, id)
	var b = side(false, id)
	a.link.other = b.link
	b.link.other = a.link
	a.own = lib.duel.own.duplicate(true)
	a.arena = 6
	a.pick = 19
	b.pick = 16
	a.begin(true, "", id, "x", "one")
	b.begin(false, "", id, "x", "two")
	a.on_connect()
	b.on_connect()
	for i in 60: await physics_frame
	check(a.phase == "lobby" and b.phase == "lobby", "both in the lobby " + a.phase + " " + b.phase + " " + b.info)
	check(b.their_name() == "MAC" and a.their_name() == "DARIUS", "each sees who they meet")
	check(b.arena == 6, "the creator's arena")
	a.confirm()
	b.confirm()
	for i in 10: await physics_frame
	check(a.phase == "loading" and b.phase == "loading", "loading")
	var games := []
	for d in [a, b]:
		var g = vault.open_game(id)
		var room := SubViewport.new()      # its own world, like its own console
		room.own_world_3d = true
		root.add_child(room)
		room.add_child(g)
		games.append(g)
	a.loaded(games[0], root)
	b.loaded(games[1], root)
	for g in games:     # start in range, before the first tick
		g.a.position.x = -0.42
		g.b.position.x = 0.42
	for g in games:
		check(g.names == ["MAC", "DARIUS"] and g.who == [20, 16] and g.b.tireless and g.venue.id == 6, "corners %s in arena %d" % [g.names, g.venue.id])
	check(closet.made[2].look == look, "the look arrived whole")
	var stop := Time.get_ticks_msec() + 4500
	while a.phase != "fight" or b.phase != "fight":
		await physics_frame
		if Time.get_ticks_msec() > stop: break
	check(a.live and b.live, "fight on")
	for i in 600:
		if i % 40 == 0: games[0].punches[0] = [0, 1, 3, 2][i / 40 % 4]
		if i % 55 == 20: games[1].punches[0] = [1, 0, 2][i / 55 % 3]
		await physics_frame
		if not a.live or not b.live: break
	check(a.live and b.live, "ten seconds in step  " + a.info + " " + b.info)
	print("PASS " if games[0].circuit.thrown[0] > 5 and games[0].circuit.thrown[1] > 3 else "FAIL ", "punches thrown ", games[0].circuit.thrown, " ", games[1].circuit.thrown, " tick ", a.sim.tick, " ", b.sim.tick)
	check(absi(a.sim.tick - b.sim.tick) < 12 and a.sim.tick > 400, "neither side waits")
	# Nonsense from the other side is refused.
	var c = side(true, id)
	c.link.other = c.link
	c.begin(true, "", id, "x", "three")
	c.phase = "testing"
	c.on_packet({t = "hello", v = 5.0, id = id, build = "x", alias = "x", pick = 19.0, rules = 0.0, made = null})
	check(c.phase == "idle", "a made fighter without a look is refused")
	print("Duel failures ", bad)
	quit(1 if bad else 0)
