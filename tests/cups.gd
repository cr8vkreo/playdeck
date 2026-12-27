extends SceneTree
# Plays the moments that earn trophies, one game at a time (GAME).
var g
var bad := 0
var told: Array = []
func _initialize(): go.call_deferred()
func ok(b: bool, what: String):
	if not b:
		bad += 1
		print("WRONG  ", what)
func has(id: String): ok(g.cups.has(id), id)
func none(id: String): ok(not g.cups.has(id), "too early: " + id)

func go():
	var game := OS.get_environment("GAME")
	DirAccess.remove_absolute("user://%s_trophies.cfg" % game)
	g = load("res://Ring.tscn").instantiate()
	g.launcher = {trophies = func (ids): told = ids}
	root.add_child(g)
	for i in 3: await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	ok(g.cups.got.is_empty() and told.is_empty(), "nothing to begin with")
	await call(game)
	ok(told == g.cups.got and not told.is_empty(), "CR8V Station hears of it")
	# What is left, to see that the last one follows.
	for id in g.cups.ids: if id != "everything": g.cups.win(id)
	has("everything")
	g.cups.win("made_up")
	ok(g.cups.got.size() == g.cups.ids.size(), "each of them once")
	var again = load("res://cups.gd").new()
	again.wake(g)
	ok(again.got == g.cups.got and again.sums == g.cups.sums, "they are kept")
	var f := FileAccess.open("user://%s_trophies.cfg" % game, FileAccess.WRITE)
	f.store_string("[trophies]\ngot=[4, \"nope\"]\nsums={\"wins\": \"x\", 3: 4}\nsets=7\n")
	f.close()
	again = load("res://cups.gd").new()
	again.wake(g)
	ok(again.got.is_empty() and again.sums.is_empty(), "a spoiled file does no harm")
	print("CUPS ", game, " GOOD" if bad == 0 else " BAD")
	quit(bad)

func clash():
	g.set_.seats = [{who = "kite", type = 0, coat = 0, level = 4}, {who = "brick", type = 1, coat = 0, level = 9}, {who = "sable", type = 2, coat = 0, level = 4}, {who = "juno", type = 2, coat = 0, level = 4}]
	g.begin(true)
	g.note({kind = "tech", words = "X", seat = 0})
	ok(g.cups.sums.is_empty(), "training counts for nothing")
	g.begin(false)
	for i in 5: g.note({kind = "hit", at = Vector2.ZERO, power = 10.0, seat = 0, on = 1, fx = "hit", kb = 60.0, ang = 40, way = 1, sweet = false})
	has("strung")
	none("long_string")
	for i in 50: g.note({kind = "tech", words = "X", seat = 0})
	has("by_the_book")
	g.world.fighters[1].stocks = 0
	g.world.fighters[0].stocks = 1
	g.honours()
	for id in ["first_win", "top_level", "one_left", "untouched"]: has(id)
	for id in ["couch", "last_one_up", "whole_cast", "ten_wins"]: none(id)
	g.world.fighters[0].stocks = 0
	g.world.fighters[1].stocks = 2
	var n: int = g.cups.sums.wins
	g.honours()
	ok(g.cups.sums.wins == n, "losing is no win")
	for id in ["mako", "pip", "wren", "brick", "pepper", "juno", "sable"]: g.cups.one_of("cast", id)
	g.world.fighters[0].stocks = 3
	g.world.fighters[1].stocks = 0
	for i in 8: g.honours()
	none("ten_wins")
	g.honours()
	has("ten_wins")
	has("whole_cast")

func hoops():
	g.set_.per = 3
	g.set_.level = 3
	g.set_.to = 11
	g.crews = [g.People.ORDER.slice(0, 3), g.People.ORDER.slice(3, 6)]
	g.begin(false)
	await process_frame
	var me: int = g.mine.values()[0]
	var my: int = g.world.men[me].team
	g.earned({kind = "ankles", seat = me, on = 1, big = true})
	g.earned({kind = "slam", seat = me, over = 1, oop = false})
	for i in 3: g.earned({kind = "score", seat = me, green = true})
	for id in ["ankles", "dunk", "poster", "green", "green_machine"]: has(id)
	none("oop")
	g.world.score = [11, 2] if my == 0 else [2, 11]
	g.honours(1 - my)
	none("first_win")
	g.honours(my)
	for id in ["first_win", "full_run", "legend", "lockdown"]: has(id)
	for m in g.world.H.ALL.keys(): g.earned({kind = "handle", seat = me, move = m})
	has("whole_bag")

func recoil():
	g.start_run()
	g.run.state = "on"
	g.run.time = 28.0
	g.run.down = g.foes
	g.man.shots = 20
	g.man.hits = 19
	g.man.heads = 10
	g.end_run()
	for id in ["course", "clean", "no_waste", "heads", "elite"]: has(id)
	none("ghost")
	g.to_line()
	var far: Node3D = g.yard.range_.filter(func (t): return t.kind == "gong")[-1]
	g.struck({kind = "gong", killed = false, live = true, head = false, far = 104.0, points = 0, target = far})
	has("long_steel")
	for id in g.Arsenal.ORDER:
		g.man.slots[0] = id
		g.man.hand = 0
		g.struck({kind = "foe", killed = true, live = true, head = false, far = 9.0, points = 0, target = far})
	has("whole_wall")
	none("up_close")
	g.struck({kind = "foe", killed = true, live = true, head = false, bash = true, far = 1.0, points = 0, target = far})
	has("up_close")
	g.struck({kind = "paper", killed = false, live = true, head = false, far = 9.0, points = 10, sheet = [10], target = far})
	has("bullseye")

func scraps():
	g.play_level(0)
	g.stage.got = [true, true, true]
	g.took = 40.0
	g.finish()
	for id in ["first_level", "three_gold"]: has(id)
	for id in ["together", "every_world", "fifteen", "proven"]: none(id)
	for i in g.levels.size():
		g.best[i] = 9.0
		g.gold[i] = [true, true, true]
	g.stored()
	for id in ["every_world", "fifteen", "all_gold"]: has(id)
	g.start_party(5)
	g.party_cups()
	has("party")
	for m in g.party.men: m.spools = 0
	g.party.men[0].spools = 9
	g.party_cups()
	has("spools")
	g.job = "mini"
	for q in g.Games.LIST:
		g.start_mini(q[0])
		var r = g.stage.rule
		for i in r.score.size(): r.score[i] = 0.0
		r.score[0] = 5.0
		g.end_mini(r)
	has("mini")
	has("every_mini")

func redline():
	g.track = "coast"
	g.level = 2
	g.begin("race")
	var me = g.race.me
	var other = g.race.racers.filter(func (c): return c != me)[0]
	other.crash = {why = "Under a container"}
	g.earned("felled", [other, me])
	for i in 6: g.cups.one_of("cuts", "check_%d" % i)
	g.earned("cut", 0); g.earned("rolled", 0)
	for id in ["takedown", "scenery", "roll"]: has(id)
	none("cop")
	g.earned("felled", [me, other])
	g.earned("finish", 2)
	none("first_win")
	g.earned("finish", 1)
	for id in ["first_win", "clean", "top_level"]: has(id)
	none("every_track")
	for t in ["canyon", "neon"]:
		g.track = t
		g.earned("finish", 1)
	has("every_track")
	g.clear_race()
func wheelies():
	g.job = "race"; g.track = "park"; g.gather(); g.begin("park")
	var r = g.show_.race; var me = g.show_.seen[0]; var foe = r.racers.filter(func (c): return c != me)[0]
	r.said.emit(me, "started", 0.35); none("start"); r.said.emit(me, "started", 1.0); has("start")
	me.coins = 9; r.said.emit(me, "coin", r.coins[0]); none("ten"); me.coins = 10; r.said.emit(me, "coin", r.coins[0]); has("ten")
	r.said.emit(foe, "struck", {who = me, how = "yarn"}); none("yarn"); r.said.emit(me, "struck", {who = foe, how = "yarn"}); has("yarn")
	foe.place = 2; r.said.emit(me, "struck", {who = foe, how = "needle"}); none("needle"); foe.place = 1; r.said.emit(me, "struck", {who = foe, how = "needle"}); has("needle")
	for i in 39: r.said.emit(me, "drift3", 1.0)
	none("pink"); r.said.emit(me, "drift3", 1.0); has("pink")
	for i in 49: r.said.emit(me, "tricked", 1.0)
	none("tricks"); r.said.emit(me, "tricked", 1.0); has("tricks")
	r.said.emit(me, "hurt", {how = "yarn", lost = 0}); me.place = 3; r.said.emit(me, "lap", 3); me.place = 1; r.said.emit(me, "finish", 1); has("first_race"); has("first_win"); none("clean"); none("comeback")
	for t in ["kitchen", "canyon", "lantern"]:
		none("all_won"); g.begin(t); r = g.show_.race; me = g.show_.seen[0]; me.place = 7; r.said.emit(me, "lap", 3); me.place = 1; r.said.emit(me, "finish", 1)
	has("clean"); has("comeback"); has("all_won"); none("everybody")
	for i in 8: g.seats[0].look.kind = i; g.gather(); g.begin("park"); g.show_.seen[0].place = 5; g.show_.race.said.emit(g.show_.seen[0], "finish", 5)
	has("everybody"); none("together")
	g.seats.append({dev = 1, look = {kind = 1, tone = 1, hat = 0}, kart = 0}); g.gather(); g.begin("park"); g.show_.race.said.emit(g.show_.seen[0], "finish", 5); has("together"); g.seats.pop_back()
	# Cups: lost, won, won on wild.
	g.job = "cup"; g.gather(); g.points["s0"] = -1; g.end_cup(); has("cup_done"); none("cup_won")
	g.set_.pace = 1; g.gather(); g.points["s0"] = 60; g.end_cup(); has("cup_won"); none("cup_wild"); g.set_.pace = 2; g.gather(); g.points["s0"] = 60; g.end_cup(); has("cup_wild")
	# Times.
	g.job = "trial"; g.best.clear(); g.ghosts.clear()
	for t in ["park", "kitchen", "canyon", "lantern"]:
		none("four_times"); g.track = t; g.solo(); me = g.show_.seen[0]; me.done = g.medal(t, 1); me.laps = [30.0, 30.0, 30.0]; g.finish()
	has("four_times"); none("gold_time"); none("ghost"); g.track = "park"; g.solo(); me = g.show_.seen[0]; me.done = g.medal("park", 0) - 0.1; me.laps = [28.0, 28.0, 28.0]; g.finish(); has("ghost"); has("gold_time")
func vigil():
	var p = g.play; var y = p.you
	var kill = func (kind): var f = p.foes.filter(func (q): return q.kind == kind)[0]; f.back_home(); f.awake = true; f.struck(y, 99999.0, 0.0, f.position); return f
	g.start(1); p.slipped(); none("slips"); for i in 99: p.slipped()
	has("slips"); p.parried(y.position); has("parry"); none("parry50"); for i in 49: p.parried(y.position)
	has("parry50")
	kill.call("husk"); none("unseen"); var f = p.foes.filter(func (q): return q.kind == "husk")[1]; f.struck(y, 1.0, 0.0, f.position); has("unseen"); kill.call("soldier"); none("knight"); kill.call("knight"); has("knight")
	y.light = 90000; none("raised"); p.raise("life"); has("raised"); for i in 13: p.raise("might")
	none("strong"); p.raise("wind"); has("strong")
	for i in 4:
		none("all_lamps"); p.danger = 0.0; y.position = p.lamps[i].at + Vector3(1, 0, 0); p.look_around(0.01); p.use(); g.mode = "game"
	has("lamp"); has("all_lamps"); p.travel(1); has("travel")
	for i in p.items: none("found_all"); p.near = {what = "item", item = i}; p.use()
	has("found_all"); y.position = Vector3(-17, 5, -74.2); p.near = {what = "gate"}; p.use(); none("short"); y.position = Vector3(-20, 5, -74.2); p.use(); has("short")
	# The three: hit and drinking first, then neither.
	p.enter("bellward"); p.touched = 3; p.used = ["flask"]; kill.call("bellward"); has("bellward"); for id in ["untouched", "dry", "cruel", "all_arms", "trials"]: none(id)
	g.fight("bellward"); y.equip("great"); p.touched = 1; kill.call("bellward"); has("dry"); none("untouched")
	g.fight("maren"); y.equip("spear"); p.ease_ = 2; kill.call("maren"); has("maren"); has("untouched"); has("cruel"); has("all_arms"); none("everyone"); none("trials"); none("dawn")
	g.fight("king"); kill.call("king"); has("king"); has("everyone"); has("trials"); none("dawn")
	g.start(1); p.leave_light(y.position, 40); p.look_around(0.01); has("fetched"); none("fell"); y.die("blow"); has("fell"); p.arrive()
	p.enter("king"); kill.call("king"); has("dawn"); none("one_life"); has("fast"); g.start(1); p.enter("king"); kill.call("king"); has("one_life")
	y.move = load("res://moves.gd").get_script_constant_map().values().filter(func (d): return d is Dictionary and d.has("riposte"))[0].riposte; y.move_name = "riposte"
	for i in 19: y.done = {prey = p.foes[0]}; p.foes[0].back_home(); y.does([0, "pierce"])
	has("riposte"); none("riposte20"); p.foes[0].back_home(); y.done = {prey = p.foes[0]}; y.does([0, "pierce"]); has("riposte20")
	none("downs200"); p.cups.sums["downs"] = 199; kill.call("husk"); has("downs200")
