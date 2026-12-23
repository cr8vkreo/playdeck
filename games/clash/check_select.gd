extends SceneTree
# The roster screen, by hand, mouse, keys and with nobody there.
var bad := 0
func ok(what: String, fine: bool, more = ""):
	print(("PASS " if fine else "FAIL ") + what + ("" if fine else "   " + str(more)))
	if not fine: bad += 1
func _initialize(): run.call_deferred()
func key(r, code: int):
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	r._input(e)
func run():
	DirAccess.remove_absolute("user://clash.cfg")
	var r = load("res://Ring.tscn").instantiate()
	root.add_child(r)
	r.set_process(false)
	var c = r.choice
	var M = c.Moves
	var n: int = M.ORDER.size()
	r.to_menu("main")
	r.menu.at = 0
	r.menu.choose()
	ok("VERSUS opens the portraits", r.mode == "select" and c.phase == "fighters" and not c.ready())
	ok("the hand holds its coin", c.hands.size() == 1 and c.hands[0].hold == 0)
	var fits := true
	for i in n:
		var t: Rect2 = c.tile(i)
		fits = fits and Rect2(0, 66, 1280, 362).encloses(t)
		for k in i: fits = fits and not t.intersects(c.tile(k))
	ok("all portraits have room", fits)
	for i in n:
		c.hands[0].p = c.tile(i).get_center()
		c.press(0)
		if r.set_.seats[0].who != M.ORDER[i] or c.hands[0].hold != -1: ok("a coin on " + M.ORDER[i], false, r.set_.seats[0])
		c.undo(0)
		if c.hands[0].hold != 0: ok("and back in the hand", false)
	c.hands[0].p = c.tile(2).get_center()
	c.press(0)
	for i in 20: r.tick()
	ok("ready with one player and one computer", c.ready())
	# Another portrait can be pressed straight away.
	c.hands[0].p = c.tile(3).get_center() + Vector2(60, -60)
	c.press(0)
	ok("pressing another face moves the coin", r.set_.seats[0].who == M.ORDER[3] and c.ready())
	# The computer's coin.
	for i in 40: r.tick()
	c.hands[0].p = c.coins[1].p
	c.press(0)
	ok("the computer's coin can be carried", c.hands[0].hold == 1 and not c.ready())
	c.hands[0].p = c.tile(3).get_center()
	c.press(0)
	ok("and put on the same fighter in other colours", r.set_.seats[1].who == M.ORDER[3] and c.coat(0) != c.coat(1))
	c.set_level(1, 9)
	c.turn_type(2); c.turn_type(2)
	ok("a third seat", c.kind(2) in [0, 1])
	r.set_.seats[2].type = 1; c.settle(2)
	c.set_rule("stocks", 2)
	for i in 20: r.tick()
	key(r, KEY_ENTER)
	ok("Enter goes on to the stages", c.phase == "stage")
	c.undo(0)
	ok("and back", c.phase == "fighters" and r.mode == "select")
	c.start()
	var at: Rect2 = c.stage_tile(0, c.stages().size())
	c.go(c.stages()[0])
	for i in 60: r.tick()
	ok("the fight begins", r.mode == "fight" and r.world.fighters.size() == 3 and r.set_.stage == c.stages()[0] and at.has_area(), r.mode)
	ok("with those rules, colours and levels", r.world.fighters[0].stocks == 2 and r.coats[0] != r.coats[1] and r.brains[1].level == 9 and r.tag(1) == "CPU 9", [r.coats, r.tag(1)])
	r.to_select(false, true)
	ok("coming back everybody is still there", c.ready())
	# A second controller joins.
	r.set_.seats[1].type = 1; r.set_.seats[2].type = 2; r.set_.seats[3].type = 2
	c.open(false, true)
	ok("somebody new joins an empty seat", c.join() and r.set_.seats[2].type == 0 and c.hands.size() == 2 and c.hands[1].hold == 2 and not c.ready())
	c.turn_type(2)
	ok("and leaves again", c.hands.size() == 1 and c.coins[2].by == -1 and c.ready(), [c.hands])
	c.turn_type(2)
	r.set_.seats[1].type = 2; c.settle(1)
	c.start()
	ok("nobody fights alone", c.phase == "fighters" and c.word != "")
	# Training picks two, one after the other.
	r.to_select(true)
	c.hands[0].p = c.tile(0).get_center(); c.press(0)
	ok("training: then the dummy", c.hands[0].hold == 1 and r.set_.seats[0].who == M.ORDER[0])
	c.hands[0].p = c.tile(1).get_center(); c.press(0)
	c.start(); c.go("random")
	for i in 60: r.tick()
	ok("training begins", r.mode == "fight" and r.world.training and r.world.fighters[1].kit.id == M.ORDER[1])
	r.to_select(true)
	c.undo(0)
	ok("back to the first menu", r.mode == "menu" and r.menu.name() == "main")
	# A settings file from before.
	var old := ConfigFile.new()
	old.set_value("set", "seats", [{who = "kite", type = 0}, {who = "brick", type = 1}, {who = "sable", type = 2}, {who = "juno", type = 2}])
	old.save("user://clash.cfg")
	r.keep_load(); r.to_select(false, true); c.start(); c.go("apex")
	for i in 60: r.tick()
	ok("old settings still work", r.mode == "fight")
	print("FAILURES ", bad)
	quit(bad)
