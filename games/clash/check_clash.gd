extends SceneTree
# Every mechanic is done once with the buttons, the way a player would.
const F = preload("fighter.gd")
const World = preload("world.gd")
const Brain = preload("brain.gd")
var bad := 0
var w
var a
var b
var pads := []
func ok(what: String, fine: bool, more = ""):
	print(("PASS " if fine else "FAIL ") + what + ("" if fine else "   " + str(more)))
	if not fine: bad += 1
func fresh(one := "kite", two := "brick", stage := "apex", gap := 40.0):
	w = World.new()
	w.setup(stage, [one, two])
	w.training = true
	a = w.fighters[0]
	b = w.fighters[1]
	for f in [a, b]: f.buffer = 0
	a.pos = Vector2(0, 0)
	b.pos = Vector2(gap, 0)
	a.face = 1
	b.face = -1
	pads = [Brain.none(), Brain.none()]
func go(n := 1, x := 0.0, y := 0.0, held := 0, cs := Vector2.ZERO):
	pads[0] = {stick = Vector2(x, y), c = cs, held = held, hard = 1.0}
	for i in n: w.step(pads)
func other(x := 0.0, y := 0.0, held := 0, hard := 1.0): pads[1] = {stick = Vector2(x, y), c = Vector2.ZERO, held = held, hard = hard}
func until(test: Callable, limit := 200, x := 0.0, y := 0.0, held := 0) -> int:
	for i in limit:
		if test.call(): return i
		go(1, x, y, held)
	return -1
func airborne(f, at: Vector2):
	f.pos = at
	f.was = at
	f.ground = false
	f.plat = -1
	f.enter(F.AIR)

func _initialize():
	var clock := Time.get_ticks_msec()
	moving()
	jumping()
	defending()
	striking()
	knocked()
	edges()
	grabbing()
	specials()
	stages()
	matches()
	print("FAILURES %d   (%d ms)" % [bad, Time.get_ticks_msec() - clock])
	quit(bad)

func moving():
	fresh()
	go(30, 0.5)
	ok("walk", a.state == F.WALK and a.v.x > 0.5 and a.v.x < 1.0, a.v.x)
	fresh(); go(2, 1.0)
	ok("dash", a.state == F.DASH and a.v.x >= a.kit.dash, [a.state, a.v.x])
	go(20, 1.0)
	ok("run", a.state == F.RUN)
	go(8)
	ok("run stop slides", a.state == F.BRAKE and a.v.x > 0.3, [a.state, a.v.x])
	fresh()
	var turns := 0
	var way := 1.0
	for i in 6:
		go(1, way); go(5, way)
		if a.state == F.DASH and a.face == int(way): turns += 1
		way = -way
	ok("dash dance", turns == 6 and absf(a.pos.x) < 25, [turns, a.pos.x])
	fresh(); go(25, 1.0); go(4, -1.0)
	ok("turning round out of a run", a.state == F.PIVOT)
	fresh(); go(25, 1.0); go(1, 0, -1.0)
	ok("run cancelled by a crouch", a.state == F.CROUCH)
	fresh(); go(1, -1.0); go(2, -1.0)
	ok("smash turn", a.face == -1 and a.state == F.DASH, a.state)
	fresh(); go(4, -0.5)
	ok("a slow turn takes its time", a.state == F.TURN and a.face == 1)
	fresh("sable", "brick", "apex", 80); go(3, 1.0)
	for x in [0.4, 0.0, -0.4, -0.7]: go(1, x, -0.6)
	go(7, -0.79, 0)
	ok("moonwalk", a.face == 1 and a.v.x < -0.4 and a.state == F.DASH, [a.face, a.v.x, a.state])

func jumping():
	fresh(); go(1, 0, 0, F.JUMP); go(3)
	var hop: float = a.v.y
	ok("short hop", a.state == F.AIR and hop < 2.2, hop)
	fresh(); go(6, 0, 0, F.JUMP)
	ok("full hop", a.v.y > 2.5, a.v.y)
	go(3); go(1, 0, 0, F.JUMP)
	ok("double jump", a.jumps == 0 and a.v.y > 3.5)
	go(1); go(1, 0, 0, F.JUMP)
	ok("only one of them", a.v.y < 4.1)
	until(func (): return a.v.y < 0); go(1, 0, -1)
	ok("fast fall", a.fast and is_equal_approx(a.v.y, -a.kit.fast), a.v.y)
	fresh(); go(1, 0, 1.0); go(5, 0, 1.0)
	ok("jump with the stick", a.state == F.AIR and a.v.y > 2.5)
	# Wavedash: jump, then an air dodge into the floor on the first frame up.
	fresh("juno"); go(1, 0, 0, F.JUMP)
	until(func (): return not a.ground, 10)
	var x: float = a.pos.x
	go(1, 0.95, -0.3, F.GUARD); go(12)
	ok("wavedash", a.note == "WAVEDASH" and a.pos.x - x > 12, [a.note, a.pos.x - x])
	ok("ten frames, then free", a.state == F.IDLE or a.state == F.LAND and a.t >= 10, [a.state, a.t])
	fresh(); airborne(a, Vector2(0, 80)); go(1, 1, 0, F.GUARD); go(6)
	ok("air dodge cannot be touched", a.state == F.DODGE and a.safe > 0)
	until(func (): return a.state != F.DODGE)
	ok("and leaves you helpless", a.state == F.HELPLESS)
	fresh("kite", "brick", "terrace"); airborne(a, Vector2(-38, 30)); until(func (): return a.ground)
	ok("lands on a platform", a.plat == 0 and is_equal_approx(a.pos.y, 27.0), a.pos)
	go(20); go(1, 0, -1.0); go(3)
	ok("drops through it", not a.ground and a.pos.y < 27)
	fresh(); a.pos = Vector2(-88.0, -25); a.ground = false; a.enter(F.AIR); a.v.y = 0.2
	go(1, 0.6); go(1, -1.0)
	ok("wall jump", a.note == "WALL JUMP" and a.v.x < 0, [a.note, a.pos])

func defending():
	fresh(); go(10, 0, 0, F.GUARD)
	ok("shield", a.state == F.SHIELD)
	var hp: float = a.hp
	go(30, 0, 0, F.GUARD)
	ok("a shield wears out", a.hp < hp - 5)
	go(1); go(15)
	ok("fifteen frames to put it down", a.state == F.IDLE, a.state)
	fresh(); go(10, 0, 0, F.GUARD); go(1, 1, 0, F.GUARD); go(6, 1, 0, F.GUARD)
	ok("roll", a.state == F.ROLL and a.safe > 0)
	fresh(); go(10, 0, 0, F.GUARD); go(1, 0, -1, F.GUARD); go(4, 0, -1, F.GUARD)
	ok("spot dodge", a.state == F.SPOT and a.safe > 0)
	fresh(); go(10, 0, 0, F.GUARD); go(1, 0, 0, F.GUARD | F.JUMP)
	ok("jump out of a shield", a.state == F.SQUAT)
	fresh(); go(10, 0, 0, F.GUARD); go(1, 0, 0, F.GUARD | F.A)
	ok("grab out of a shield", a.state == F.GRAB)
	fresh("kite", "brick", "terrace"); a.pos = Vector2(-38, 27); a.plat = 0; go(10, 0, 0, F.GUARD); go(1, 0, -0.4, F.GUARD); go(4, 0, -0.65, F.GUARD)
	ok("shield drop", a.note == "SHIELD DROP", [a.state, a.tap_y])
	fresh("kite", "brick", "apex", 12); other(0, 0, F.GUARD); go(12); go(1, 0, 0, F.A, Vector2(1, 0)); go(20)
	ok("shield stun and push", b.state == F.BLOCKED and b.pos.x > 12 and b.percent == 0, [b.state, b.pos.x])
	ok("the one who hit is pushed too", a.kv.x < 0)
	# Shield raised just before it lands.
	fresh("kite", "brick", "apex", 12); go(1, 0, 0, 0, Vector2(1, 0)); go(9); other(0, 0, F.GUARD); go(4)
	ok("power shield", b.note == "POWER SHIELD" and b.hp > 59, [b.note, b.hp])
	fresh(); a.hp = 1; go(20, 0, 0, F.GUARD)
	ok("shield break", a.state == F.BROKEN); until(func (): return a.state == F.DIZZY)
	ok("and dizzy", a.state == F.DIZZY and a.lag > 300, a.lag)
	fresh("kite", "brick", "apex", 12); other(0, 0, F.GUARD, 0.3); go(12); var full: float = b.bubble()[1]; b.hard = 1.0
	ok("a light shield is bigger", full > b.bubble()[1]); b.hard = 0.3
	go(1, 0, 0, 0, Vector2(1, 0)); go(13)
	ok("and slides further", b.state == F.BLOCKED and b.kv.x > 1.3, b.kv.x)

func striking():
	fresh("kite", "brick", "apex", 10); go(1, 0, 0, F.A); go(3)
	ok("jab", b.percent > 3.9 and a.hitlag > 0 and b.hitlag > 0, b.percent)
	go(9); go(1, 0, 0, F.A); go(2)
	ok("into the next jab", a.key == "jab2", a.key)
	for m in [["ftilt", 0.5, 0.0], ["utilt", 0.0, 0.6], ["dtilt", 0.0, -0.6]]:
		fresh(); go(6, m[1] * 0.7, m[2] * 0.7); go(1, m[1], m[2], F.A)
		ok(m[0], a.key == m[0], a.key)
	for m in [["fsmash", 1.0, 0.0], ["usmash", 0.0, 1.0], ["dsmash", 0.0, -1.0]]:
		fresh(); go(1, m[1], m[2], F.A)
		ok(m[0], a.key == m[0], a.key)
		fresh(); go(1, 0, 0, 0, Vector2(m[1], m[2]))
		ok(m[0] + " with the right stick", a.key == m[0], a.key)
	fresh(); go(1, 1, 0, F.A); go(50, 0, 0, F.A)
	ok("a smash charges", a.charging and a.charge > 40, a.charge)
	fresh(); go(8, 1); go(1, 1, 0, F.A)
	ok("dash attack", a.key == "dash" and a.v.x > 1.5, a.key)
	for m in [["nair", 0.0, 0.0], ["fair", 0.8, 0.0], ["bair", -0.8, 0.0], ["uair", 0.0, 0.5], ["dair", 0.0, -0.5]]:
		fresh(); airborne(a, Vector2(0, 60)); go(1, m[1], m[2], F.A)
		ok(m[0], a.key == m[0], a.key)
	# Landing lag: always halved, and none before or after the hit.
	var length := func (press: int) -> int:
		fresh("brick"); airborne(a, Vector2(0, 20)); go(1, 0.8, 0, F.A)
		for i in 60:
			if a.ground: break
			go(1, 0, 0, F.GUARD if a.pos.y < press else 0)
		return a.lag
	ok("an aerial lands in half its time by itself", length.call(-1) == 16, a.lag)
	ok("and a shield press changes nothing", length.call(8) == 16 and a.note == "", [a.lag, a.note])
	fresh("brick"); airborne(a, Vector2(0, 2.5)); go(1, 0.8, 0, F.A); until(func (): return a.ground)
	ok("auto-cancel", a.lag == a.kit.land, a.lag)
	fresh("kite", "kite", "apex", 14); go(1, 0, 0, F.JUMP); go(1, 0, 1.0, F.JUMP | F.A)
	ok("jump cancelled up smash", a.key == "usmash", a.key)
	fresh("kite", "kite", "apex", 16); pads[1].c = Vector2(-1, 0); go(1, 0, 0, 0, Vector2(1, 0)); pads[1] = Brain.none(); go(16)
	ok("two equal hits clank", a.state == F.CLASH and b.state == F.CLASH and b.percent == 0, [a.state, b.state, b.percent])
	fresh("kite", "brick", "apex", 10); var first := 0.0
	for i in 4:
		b.pos = Vector2(10, 0); b.enter(F.IDLE); b.ground = true; b.stun = 0; b.launch = {}; b.hitlag = 0; b.kv = Vector2.ZERO; b.percent = 0; b.v = Vector2.ZERO
		a.enter(F.IDLE); a.pos = Vector2.ZERO; a.v = Vector2.ZERO; go(1); go(1, 0, 0, F.A); go(4)
		if i == 0: first = b.percent
	ok("a move gets stale", b.percent < first * 0.85, [first, b.percent])
	fresh("sable", "brick", "apex", 21); go(1, 0, 0, 0, Vector2(1, 0)); go(13); var tip: float = b.percent
	fresh("sable", "brick", "apex", 10); go(1, 0, 0, 0, Vector2(1, 0)); go(13)
	ok("the tip of the sword is stronger", tip > b.percent * 1.2 and b.percent > 0, [tip, b.percent])

func hurt(kind := "fsmash", percent := 0.0, x := 0.0, y := 0.0, held := 0, target := "brick"):
	fresh("kite", target, "apex", 12)
	b.percent = percent
	other(x, y, held)
	var cs: Vector2 = {fsmash = Vector2(1, 0), usmash = Vector2(0, 1), dsmash = Vector2(0, -1)}[kind]
	go(1, 0, 0, 0, cs)
	until(func (): return b.hitlag > 0, 30)

func knocked():
	ok("the old formula", absf(F.strength(100, 15, 100, 20, 100) - 157.5) < 0.6, F.strength(100, 15, 100, 20, 100))
	hurt("fsmash", 0)
	ok("hitlag", b.hitlag >= 7 and a.hitlag == b.hitlag, [a.hitlag, b.hitlag])
	hurt("fsmash", 100); until(func (): return b.hitlag == 0)
	ok("hitstun is 0.4 of the knockback", b.stun == int(b.kb * 0.4) and b.state == F.HURT, [b.stun, b.kb])
	ok("speed is 0.03 of it", absf(b.kv.length() - b.kb * 0.03) < 0.15, [b.kv.length(), b.kb * 0.03])
	var plain: Vector2 = b.kv
	hurt("fsmash", 100); other(-0.7, 0.7); until(func (): return b.hitlag == 0)
	ok("DI bends the flight", rad_to_deg(absf(plain.angle_to(b.kv))) > 14 and rad_to_deg(absf(plain.angle_to(b.kv))) < 18.5, rad_to_deg(plain.angle_to(b.kv)))
	hurt("fsmash", 0); var x: float = b.pos.x
	other(1, 0); go(1); other(); go(1); other(1, 0); go(1)
	ok("smash DI moves you", b.pos.x > x + 11, b.pos.x - x)
	hurt("fsmash", 0, 0, 0); x = b.pos.x; other(1, 0); b.tap_x = 5; b.side = 1; until(func (): return b.hitlag == 0)
	ok("and the last push counts for free", b.pos.x > x + 2.9, b.pos.x - x)
	hurt("fsmash", 30); var kb: float = b.kb
	fresh("kite", "brick", "apex", 12); b.percent = 30; other(0, -1); go(3); go(1, 0, -0, 0, Vector2(1, 0)); until(func (): return b.hitlag > 0, 30)
	ok("crouch cancel", absf(b.kb / kb - 0.667) < 0.02 and b.note == "CROUCH CANCEL", b.kb / kb)
	hurt("dsmash", 90); until(func (): return b.hitlag == 0); until(func (): return b.v.y + b.kv.y < 0 and b.pos.y < 3); other(0, 0, F.GUARD); until(func (): return b.ground, 20)
	ok("tech", b.state == F.TECH and b.safe > 0, [b.state, b.note])
	hurt("dsmash", 90); until(func (): return b.hitlag == 0); until(func (): return b.v.y + b.kv.y < 0 and b.pos.y < 3); other(1, 0, F.GUARD); until(func (): return b.ground, 20); go(5)
	ok("tech roll", b.state == F.TECH and b.v.x > 1.5, b.v)
	hurt("dsmash", 90); until(func (): return b.hitlag == 0); until(func (): return b.ground, 200)
	ok("no tech: flat on the floor", b.state == F.DOWN, b.state)
	other(0, 0); go(30); other(0, 0, F.A); go(1)
	ok("get up attack", b.state == F.GETUP and b.key == "attack", b.key)
	b.enter(F.DOWN); b.t = 40; b.safe = 0; other(); a.pos = b.pos + Vector2(-8, 0); a.enter(F.IDLE); a.hitlag = 0; go(1); go(1, 0, 0, F.A); go(3)
	ok("jab reset", b.note == "JAB RESET" or b.state != F.GETUP, [b.note, b.state])
	b.enter(F.DOWN); b.t = 40; b.percent = 0; b.safe = 0; w.connect_hit(a, b, preload("moves.gd").h(1, 1, 2, 361, 0, 50, []), b.pos)
	ok("a light hit stands you up", b.note == "JAB RESET" and b.state == F.GETUP, [b.note, b.kb])
	hurt("fsmash", 60); until(func (): return b.state == F.TUMBLE); other(1, 0); go(1)
	ok("wiggle out of a tumble", b.state == F.AIR, b.state)
	# Straight down: jump out of it after eight frames.
	fresh("kite", "kite"); airborne(b, Vector2(0, 90)); b.percent = 60; b.take(12, {base = 30, grow = 80, ang = 270}, 1); until(func (): return b.hitlag == 0); go(10); other(0, 0, F.JUMP); go(1)
	ok("meteor cancel", b.note == "METEOR CANCEL" and b.v.y > 0, b.note)
	fresh("kite", "kite"); airborne(b, Vector2(0, 90)); b.percent = 60; b.take(12, {base = 30, grow = 80, ang = 290}, 1); until(func (): return b.hitlag == 0); go(10); other(0, 0, F.JUMP); go(1)
	ok("a spike cannot be cancelled", b.note != "METEOR CANCEL")
	fresh("kite", "kite"); airborne(b, Vector2(92, -12)); b.percent = 60; b.take(12, {base = 40, grow = 80, ang = 180}, 1); b.tech_at = 0; until(func (): return b.hitlag == 0); go(4)
	ok("wall tech", b.note == "WALL TECH" and b.state == F.WALLED, [b.note, b.pos, b.kv])
	fresh("kite", "kite"); airborne(b, Vector2(92, -12)); b.percent = 60; b.take(12, {base = 40, grow = 80, ang = 180}, 1); until(func (): return b.hitlag == 0); go(4)
	ok("or bounce off it", b.kv.x > 0, b.kv)
	# A strong hit into the floor, held down and teched.
	hurt("fsmash", 75, 0, 0); other(0, -1); b.tech_at = 0; until(func (): return b.hitlag == 0)
	ok("down and tech at once", b.state in [F.TECH, F.HURT], b.state)
	hurt("fsmash", 0); other(0, -1); until(func (): return b.hitlag == 0)
	ok("held down through a weak hit", b.state == F.LAND, b.state)

func edges():
	fresh("kite", "kite"); airborne(a, Vector2(-92, 4)); a.face = 1; until(func (): return a.state == F.LEDGE, 40)
	ok("ledge", a.state == F.LEDGE and a.safe > 30, [a.state, a.pos])
	airborne(b, Vector2(-92, 4)); b.face = 1; go(12)
	ok("taken: edge hogged", b.state != F.LEDGE)
	go(1, 0, -1); go(1)
	ok("let go of it", a.state == F.AIR and a.jumps == 1, a.state)
	go(1); go(1, 0.6, 0, F.JUMP); go(8, 1.0); go(1, 1, -0.5, F.GUARD); go(3)
	ok("ledge dash", a.pos.y > -5 and a.safe > 0, [a.pos, a.safe])
	for m in [["attack", 0, 0, F.A], ["roll", 0, 0, F.GUARD], ["jump", 0, 0, F.JUMP], ["stand", 1.0, 0, 0]]:
		fresh(); airborne(a, Vector2(-92, 4)); a.face = 1; until(func (): return a.state == F.LEDGE, 40); go(12); go(1, m[1], m[2], m[3])
		ok("from the ledge: " + m[0], a.state == F.CLIMB and a.key == m[0], [a.state, a.key])
		until(func (): return a.state == F.IDLE, 120)
		ok("   back on the stage", a.ground and a.pos.x > -86, a.pos)
	fresh(); airborne(a, Vector2(-300, 0)); go(1)
	ok("out of the picture", a.state == F.REBIRTH and a.stocks == 4)
	w.training = false; a.pos = Vector2(-300, 0); a.state = F.AIR; go(1)
	ok("costs a stock", a.stocks == 3)
	go(40); go(1, 1.0); go(2)
	ok("back, untouchable for two seconds", a.state == F.AIR and a.safe > 110, [a.state, a.safe])

func grabbing():
	for m in [["fthrow", 1.0, 0.0], ["bthrow", -1.0, 0.0], ["uthrow", 0.0, 1.0], ["dthrow", 0.0, -1.0]]:
		fresh("kite", "brick", "apex", 10); go(1, 0, 0, F.Z); go(8)
		if m[0] == "fthrow":
			ok("grab", a.state == F.HOLD and b.state == F.HELD, [a.state, b.state])
			go(1, 0, 0, F.A)
			ok("pummel", b.percent == 3.0, b.percent)
		go(20); go(1, m[1], m[2])
		ok(m[0], a.key == m[0], a.key)
		until(func (): return b.state == F.HURT, 60)
		ok("   lets fly", b.percent >= 6 and b.held_by == null and a.holds == null, b.percent)
	fresh("kite", "brick", "apex", 10); go(1, 0, 0, F.Z); go(8); var n := 0
	for i in 120:
		other(1 if i % 4 < 2 else -1, 0, F.A if i % 2 else 0); go(1)
		if b.state != F.HELD: break
		n += 1
	ok("shaken off", n < 60 and b.state != F.HELD, n)
	fresh("kite", "brick", "apex", 30); go(8, 1); go(1, 1, 0, F.Z)
	ok("dash grab", a.key == "dgrab")
	fresh(); go(8, 1); go(1, 1, 0, F.JUMP); go(1, 0, 0, F.Z)
	ok("jump cancelled grab", a.key == "grab" and a.v.x > 1.0, [a.key, a.v.x])
	fresh("kite", "brick", "apex", 10); other(0, 0, F.GUARD); go(10); go(1, 0, 0, F.Z); go(8)
	ok("a grab beats a shield", b.state == F.HELD)

func specials():
	fresh("kite", "brick", "apex", 40); go(1, 0, 0, F.B); go(25)
	ok("Dart stings without stopping", b.percent == 3.0 and b.state == F.IDLE, [b.percent, b.state])
	fresh("kite", "brick", "apex", 8); go(1, 0, -1, F.B)
	ok("Burst hits on frame one", b.percent == 5.0 and a.hitlag > 0, b.percent)
	until(func (): return a.hitlag == 0); go(4); go(1, 0, 0, F.JUMP)
	ok("and a jump cancels it", a.state == F.SQUAT, a.state)
	go(3); go(1, 0.95, -0.35, F.GUARD); go(2)
	ok("into a wavedash", a.note == "WAVEDASH", a.note)
	fresh("kite", "juno", "apex", 60); b.stored = 50; other(0, 0, F.B); go(4); other(); go(8); other(0, 0, F.B); go(1); other(); go(1, 0, -1, F.B); go(60, 0, 0, F.B)
	ok("Burst sends an orb back", b.percent > 10, [b.percent, w.shots.size()])
	fresh("kite", "brick", "apex", 200); a.pos.x = -60; go(1, 1, 0, F.B); var x: float = a.pos.x; go(24)
	ok("Streak", a.pos.x > x + 50, a.pos.x - x)
	fresh(); airborne(a, Vector2(-110, -40)); go(1, 0, 1, F.B); go(60, 0.6, 0.8)
	ok("Comet comes home", a.state in [F.LEDGE, F.CLIMB, F.LAND, F.IDLE, F.HELPLESS, F.ATTACK] and a.pos.y > -20, [a.state, a.pos])
	fresh("brick", "kite", "apex", 14); go(1, 0, 0, F.B); go(40); go(1, 0, 0, F.B); go(14)
	ok("Haymaker", b.percent > 15, b.percent)
	fresh("brick", "kite", "apex", 14); go(1, 0, 0, F.B); go(75)
	ok("fully wound and kept", a.stored == 60 and a.state == F.IDLE, [a.stored, a.state])
	fresh("brick", "kite", "apex", 30); go(1, 1, 0, F.B); go(30)
	ok("Ram", b.percent > 10, b.percent)
	fresh("brick", "kite", "apex", 18); go(1, 0, -1, F.B); go(24)
	ok("Quake", b.percent > 10, b.percent)
	fresh("brick", "kite", "apex", 18); airborne(b, Vector2(18, 70)); go(1, 0, -1, F.B); go(24)
	ok("not in the air", b.percent == 0, b.percent)
	fresh("brick", "kite"); airborne(a, Vector2(0, 5)); go(1, 0, 1, F.B); go(20)
	ok("Cyclone", a.pos.y > 10, a.pos.y)
	fresh("sable", "brick", "apex", 16); go(1, 0, 0, F.B); go(80, 0, 0, F.B); go(6)
	ok("Breaker", b.percent > 20, b.percent)
	fresh("sable", "brick", "apex", 14); b.percent = 0; go(1, 1, 0, F.B)
	for i in 70: go(1, 0, 0, F.B if i % 14 < 2 else 0)
	ok("Four Cuts", b.percent > 12, b.percent)
	fresh("sable", "brick", "apex", 12); go(1, 0, 1, F.B); go(24)
	ok("Rising Edge", a.pos.y > 10 and b.percent > 10, [a.pos.y, b.percent])
	fresh("sable", "kite", "apex", 12); pads[1].c = Vector2(-1, 0); go(1); pads[1] = Brain.none(); go(3); go(1, 0, -1, F.B); go(30)
	ok("Answer", a.note == "COUNTER" and b.percent > 10 and a.percent == 0, [a.note, b.percent, a.percent])
	fresh("juno", "brick", "apex", 50); go(1, 0, 0, F.B); go(80); var kept: int = a.stored; go(1, 0, 0, F.B); go(45)
	ok("Orb", kept == 60 and b.percent > 20, [kept, b.percent])
	fresh("juno", "brick", "apex", 50); go(1, 1, 0, F.B); go(100)
	ok("Ring there and back", b.percent > 8, b.percent)
	fresh("juno"); airborne(a, Vector2(-120, -20)); go(1, 0, 1, F.B); go(40, 0.8, 0.6)
	ok("Blink", a.pos.x > -90, a.pos)
	fresh("juno", "brick", "apex", 3); go(1, 0, -1, F.B); go(80)
	ok("Mine", b.percent > 5 and a.mines == 0, [b.percent, a.mines])

func stages():
	for id in World.STAGES:
		fresh("kite", "juno", id); go(300)
		ok("the floor holds: " + id, a.ground and b.ground)
	ok("two stages: one flat, one with three ledges", World.STAGES.size() == 2 and World.STAGES.apex.thin.is_empty() and World.STAGES.terrace.thin.size() == 3)

func matches():
	var wins := {}
	var ends := 0
	var kos := 0
	var notes := {}
	var pairs := [["kite", "brick"], ["sable", "juno"], ["kite", "juno"], ["brick", "sable"], ["kite", "sable"], ["brick", "juno"], ["sable", "sable"], ["kite", "kite"]]
	var time := 0
	var frames := 0
	for n in pairs.size():
		var g = World.new()
		g.setup(["terrace", "apex"][n % 2], pairs[n], 3, 8)
		var brains := []
		for i in 2:
			var br = Brain.new()
			br.setup(9 if n % 2 else 6, 100 + n * 7 + i)
			brains.append(br)
		var from := Time.get_ticks_usec()
		while not g.done and g.frame < 28800:
			g.step([brains[0].think(g, g.fighters[0]), brains[1].think(g, g.fighters[1])])
			for e in g.events:
				if e.kind == "tech": notes[e.words] = notes.get(e.words, 0) + 1
				if e.kind == "ko": kos += 1
			for f in g.fighters:
				if not f.pos.is_finite() or f.hp < -0.1 or f.percent < 0: ok("numbers stay sane", false, [f.pos, f.hp]); return
		time += Time.get_ticks_usec() - from
		frames += g.frame
		ends += int(g.done)
		var won: String = pairs[n][g.leader()]
		wins[won] = wins.get(won, 0) + 1
		print("   %s - %s: %d s, stocks %d : %d" % [pairs[n][0], pairs[n][1], g.frame / 60, g.fighters[0].stocks, g.fighters[1].stocks])
	ok("eight matches come to an end", ends == 8 and kos > 20, [ends, kos])
	print("   ", notes, "   %.2f ms a frame" % (time / 1000.0 / frames))
	# The same buttons always give the same fight.
	var prints := []
	for r in 2:
		var g = World.new()
		g.setup("terrace", ["kite", "brick", "sable", "juno"], 2)
		var brains := []
		for i in 4:
			var br = Brain.new()
			br.setup(7, 50 + i)
			brains.append(br)
		for i in 2400:
			var list := []
			for k in 4: list.append(brains[k].think(g, g.fighters[k]))
			g.step(list)
		prints.append(g.print_of())
	ok("the same buttons, the same fight (four players)", prints[0] == prints[1])
	early()
# A press that comes a moment too soon is what it was meant to be, even when the thumb is long back in the middle.
func early():
	for q in [["fsmash", 1.0, 0.0, F.A], ["dtilt", 0.0, -0.6, F.A], ["utilt", 0.0, 0.6, F.A], ["jab1", 0.0, 0.0, F.A], ["sb", 1.0, 0.0, F.B], ["db", 0.0, -1.0, F.B], ["nb", 0.0, 0.0, F.B]]:
		for soon in [2, 5, 8]:
			fresh(); a.buffer = 8; go(3); a.enter(F.LAND, 14)
			while a.t < 14 - soon: go(1)
			go(2, q[1], q[2], q[3]); var got := ""
			for i in 14:
				go(1)
				if a.state == F.ATTACK: got = a.key; break
			ok("%s, asked for %d frames early" % [q[0], soon], got == q[0], got)
	fresh(); a.buffer = 8; go(3); a.enter(F.LAND, 24); go(2, 1.0, 0.0, F.A); go(26); ok("much too early does nothing", a.state != F.ATTACK, a.key)
	fresh(); a.buffer = 8; go(3); a.enter(F.LAND, 6); a.hitlag = 14; go(2, 1.0, 0.0, F.A); var got := ""
	for i in 24:
		go(1)
		if a.state == F.ATTACK: got = a.key; break
	ok("the freeze of a blow does not eat a press", got == "fsmash", got)
	fresh(); a.buffer = 8; go(3); go(2, 0, 0, F.JUMP); go(2, 0, 0, F.JUMP | F.A); var air := ""
	for i in 12:
		go(1)
		if a.state == F.ATTACK: air = a.key; break
	ok("jump and at once A: a blow in the air", air == "nair", air)
