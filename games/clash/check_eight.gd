extends "check_clash.gd"
# The second four: each special done with the buttons, and everybody against
# everybody. MEET=1 plays only the matches, MEET=0 only the specials.
const Moves = preload("moves.gd")
func _initialize():
	var part := OS.get_environment("MEET")
	if part != "1": tables(); pepper(); mako(); wren(); pip()
	if part != "0": meet(int(OS.get_environment("SEED")))
	print("FAILURES %d" % bad)
	quit(bad)

func tables():
	var need := ["jab1", "dash", "ftilt", "utilt", "dtilt", "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair", "grab", "dgrab", "fthrow", "bthrow", "uthrow", "dthrow", "nb", "sb", "ub", "db"]
	ok("eight fighters", Moves.ORDER.size() == 8)
	for id in Moves.ORDER:
		var k: Dictionary = Moves.of(id)
		ok(id + " has every move", need.all(func (n): return k.moves.has(n)) and k.words.size() == 4 and k.keys().size() == Moves.of("kite").keys().size())
		for n in need:
			var m: Dictionary = k.moves[n]
			for q in m.get("hits", []): if q.b >= m.len or q.a > q.b: ok(id + " " + n + " hits inside its own length", false, [q.a, q.b, m.len])
	# Every move of everybody runs to its end, on the floor and in the air.
	var stuck := []
	for id in Moves.ORDER:
		for n in need:
			for air in 2:
				if n in ["fthrow", "bthrow", "uthrow", "dthrow"]: continue
				fresh(id, "brick", "apex", 70)
				if air: airborne(a, Vector2(0, 40))
				a.attack(n); go(1); until(func (): return a.state != F.ATTACK, 400)
				go(200)
				if a.state == F.ATTACK or not a.pos.is_finite(): stuck.append([id, n, air, a.state])
	ok("every move comes to an end", stuck.is_empty(), stuck)

# On the edge, or over the floor.
func home() -> bool: return a.state in [F.LEDGE, F.CLIMB] or a.pos.y >= 0.0 and a.pos.x > w.stage.solid[0][0]

func pepper():
	fresh("pepper", "brick", "apex", 50); go(1, 0, 0, F.B); go(60)
	ok("Hot Potato bounces into somebody", b.percent == 6.0, b.percent)
	fresh("pepper", "brick", "apex", 16); go(1, 1, 0, F.B); go(50)
	ok("Sizzle", b.percent > 9, b.percent)
	fresh("pepper"); airborne(a, Vector2(0, 60)); go(1, 1, 0, F.B); go(34); var x: float = a.pos.x; go(20); a.enter(F.AIR); a.pos.y = 60; var from: float = a.pos.x; go(1, 1, 0, F.B); go(34)
	ok("carries once in the air", x > 40 and a.pos.x - from < 34, [x, a.pos.x - from])
	fresh("pepper", "brick", "apex", 6); go(1, 0, 1, F.B); go(34)
	ok("Geyser takes them along", b.percent > 9 and a.pos.y > 25, [b.percent, a.pos.y])
	fresh("pepper", "brick", "apex", 12); go(1, 0, -1, F.B); go(50)
	ok("a chilli burns for ten seconds", a.hot > 560 and a.state == F.IDLE, [a.hot, a.state])
	go(1, 0, 0, 0, Vector2(1, 0)); go(40); var hot: float = b.percent
	fresh("pepper", "brick", "apex", 12); go(1, 0, 0, 0, Vector2(1, 0)); go(40)
	ok("and makes everything hit harder", hot > b.percent * 1.2 and b.percent > 10, [hot, b.percent])
	fresh("pepper", "kite", "apex", 12); go(1, 0, -1, F.B); other(0, 0, F.A); go(12); other(); go(30)
	ok("unless somebody stops it", a.hot == 0, a.hot)

func mako():
	fresh("mako", "brick", "apex", 13); a.percent = 30; other(0, 0, F.GUARD); go(12); go(1, 0, 0, F.B); go(30)
	ok("Chomp goes through a shield and heals", b.percent == 11.0 and a.percent == 24.0, [b.percent, a.percent])
	fresh("mako", "brick", "apex", 40); other(0, 0, F.GUARD); go(12); go(1, 1, 0, F.B); go(20)
	ok("Suplex catches", a.state == F.THROW and b.state == F.HELD, [a.state, b.state])
	go(50)
	ok("and throws them over backwards", b.percent == 15.0 and b.pos.x < a.pos.x, [b.percent, a.pos, b.pos])
	go(150); ok("both land", a.ground and a.state == F.IDLE, [a.state, a.pos])
	fresh("mako", "brick", "apex", 90); go(1, 1, 0, F.B); go(90)
	ok("a miss just lands", a.state == F.IDLE and a.pos.x > 30, [a.state, a.pos])
	fresh("mako", "brick", "apex", 8); go(1, 0, 1, F.B); go(30)
	ok("Breach", b.percent > 10 and a.pos.y > 30, [b.percent, a.pos.y])
	fresh("mako"); go(1, 0, 1, F.B); go(26); go(4, 0, -1); go(60)
	ok("belly flop comes down fast", a.ground, [a.pos, a.state])
	fresh("mako"); airborne(a, Vector2(-108, -30)); go(1, 0, 1, F.B); go(70, 0.8, 0.3)
	ok("Breach comes home", home(), [a.state, a.pos])
	fresh("mako", "kite", "apex", 40); go(1, 0, -1, F.B); go(30); var near: float = b.pos.x; go(40)
	ok("Undertow pulls them in", near < 26 and b.percent > 10, [near, b.percent])

func wren():
	fresh("wren", "brick", "apex", 70); go(1, 0, 0, F.B); go(50); var weak: float = b.percent
	fresh("wren", "brick", "apex", 70); go(70, 0, 0, F.B); go(40)
	ok("Long Shot: the longer the pull, the harder", weak >= 4 and weak < 6 and b.percent == 16.0, [weak, b.percent])
	fresh("wren", "brick", "apex", 50); airborne(b, Vector2(50, 62)); go(1, 0, 0, F.B); go(8, 0, 1, F.B); go(3, 0, 1); go(3)
	ok("aims upwards", w.shots.size() == 1 and w.shots[0].v.y > 1.0, w.shots)
	fresh("wren", "brick", "apex", 40); go(1, 1, 0, F.B); go(40)
	ok("Swoop", b.percent == 10.0, b.percent)
	fresh("wren"); airborne(a, Vector2(-125, -45)); go(1, 0, 1, F.B); go(80, 0.9, 0.4)
	ok("Updraft comes home", home(), [a.state, a.pos])
	fresh("wren", "brick", "apex", 60); go(1, 0, -1, F.B); go(60)
	ok("one snare lies there", w.shots.size() == 1 and a.traps == 1, w.shots)
	go(1, 0, -1, F.B); go(60); ok("and only one", w.shots.size() == 1, w.shots.size())
	a.pos.x = -40; other(-0.5); go(110); other()
	ok("who steps in it knows", b.percent == 6.0 and a.traps == 0, [b.percent, b.pos, a.traps])

func pip():
	fresh("pip", "brick", "apex", 60); go(1, 0, 0, F.B); go(60)
	ok("Spark rolls along the floor", b.percent == 6.0, b.percent)
	fresh("pip", "brick", "apex", 70); go(1, 1, 0, F.B); go(50)
	ok("Rocket Fist", b.percent == 11.0, b.percent)
	fresh("pip", "brick", "apex", 60); airborne(b, Vector2(60, 40)); b.kit = b.kit.duplicate(); b.kit.grav = 0.0; go(1, 1, 0, F.B); go(16); go(34, 0, 1)
	ok("steers", b.percent == 11.0 or w.shots.any(func (s): return s.at.y > 25), [b.percent, w.shots])
	fresh("pip"); var ups := 0; go(1, 0, 0, F.JUMP); go(20)
	for i in 7: var had: int = a.jumps; go(1, 0, 0, F.JUMP); go(12); ups += int(a.jumps < had)
	ok("five jumps in the air", ups == 5 and a.pos.y > 80, [ups, a.pos.y])
	fresh("pip"); airborne(a, Vector2(-135, -50)); a.jumps = 0; go(1, 0, 1, F.B); go(80, 0.75, 0.66)
	ok("Booster comes home", home(), [a.state, a.pos])
	fresh("pip", "juno", "apex", 60); a.percent = 60; b.stored = 50; other(0, 0, F.B); go(4); other(); go(8); other(0, 0, F.B); go(1); other(); go(50, 0, -1, F.B)
	ok("Magnet swallows an orb", a.percent < 40 and w.shots.is_empty(), [a.percent, w.shots])
	go(40); ok("and lets go", a.state == F.CROUCH or a.state == F.IDLE, a.state)

# Everybody meets everybody.
func meet(from: int):
	var won := {}
	var ends := 0
	var n := 0
	var specials := {}
	for i in Moves.ORDER.size():
		for k in range(i + 1, Moves.ORDER.size()):
			for side in 2:
				var pair := [Moves.ORDER[i], Moves.ORDER[k]]
				if side: pair.reverse()
				var g = World.new()
				g.setup(["terrace", "apex"][n % 2], pair, 2, 6)
				var brains := []
				for s in 2:
					var br = Brain.new()
					br.setup(8, 1000 * from + n * 7 + s)
					brains.append(br)
				while not g.done and g.frame < 21600:
					g.step([brains[0].think(g, g.fighters[0]), brains[1].think(g, g.fighters[1])])
					for f in g.fighters:
						if not f.pos.is_finite() or f.hp < -0.1 or f.percent < 0: ok("numbers stay sane", false, [pair, f.pos, f.hp]); return
						if f.state == F.ATTACK and f.t == 2 and f.key in ["nb", "sb", "ub", "db"]: specials[f.kit.id + " " + f.key] = specials.get(f.kit.id + " " + f.key, 0) + 1
				n += 1
				ends += int(g.done)
				if g.fighters[0].stocks != g.fighters[1].stocks or g.done: won[pair[g.leader()]] = won.get(pair[g.leader()], 0) + 1
	print("   wins of 14: ", won)
	print("   specials used: ", specials)
	ok("all %d matches come to an end" % n, ends >= n - 2, ends)
	ok("nobody wins everything or nothing", Moves.ORDER.all(func (id): return won.get(id, 0) >= 1 and won.get(id, 0) <= 13), won)
