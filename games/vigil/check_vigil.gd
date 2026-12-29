extends SceneTree
# Plays Vigil by itself: PART = rules, night, fights, keep, pages.
const Bot := preload("check_bot.gd")
const Moves := preload("moves.gd")
var ring: Node
var part := OS.get_environment("PART")
var wrong := 0
var bot := Bot.new()
var script_hands := Bot.none()
var use_bot := false
var t := 0.0
func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11)
	bot.luck.seed = 3 + int(OS.get_environment("SEED"))
	if part == "keep": spoil()
	ring = load("res://Ring.tscn").instantiate()
	ring.launcher = {trophies = func (l: Array) -> void: won = l}
	root.add_child(ring)
	ring.pads.hands = hands
	run.call_deferred()
var won: Array = []
func hands(dt: float) -> Dictionary:
	if use_bot: return bot.hands(dt)
	var o := script_hands.duplicate()
	for k: String in ["light", "heavy", "roll", "use", "heal", "swap"]: script_hands[k] = false
	return o
func ok(c: bool, what: String) -> void:
	if not c:
		wrong += 1
		print("WRONG ", what)
func steps(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame
		t += 1.0 / 60.0
func until(f: Callable, most: float) -> bool:
	for i in int(most * 60.0):
		if f.call(): return true
		await process_frame
		t += 1.0 / 60.0
	return f.call()
func run() -> void:
	await process_frame
	match part:
		"rules": await rules()
		"night": await night()
		"fights": await fights()
		"keep": await keep()
		"stairs": await stairs()
		"pages": await pages()
	if wrong == 0: print("VIGIL ", part, " ALL GOOD")
	else: print("VIGIL ", part, " ", wrong, " wrong")
	quit(1 if wrong else 0)
func alone() -> void: for f: Node3D in ring.play.foes:
	f.state = "dead"
	f.st = 9.0
	f.visible = false
func put(kind: String, away := 2.0) -> Node3D:
	alone()
	var p: Node = ring.play
	for f: Node3D in p.foes:
		if f.kind != kind: continue
		f.back_home()
		f.position = p.you.position + p.you.ahead() * away
		f.yaw = p.you.yaw + PI
		f.awake = true
		f.wait = 99.0
		f.lost = 0.0
		return f
	return null
# ---- the rules, one by one
func rules() -> void:
	var p: Node = ring.play
	var y: Node3D = p.you
	for list: Dictionary in [Moves.YOU, Moves.FOE]:
		for n: String in list:
			var m: Dictionary = list[n]
			var long: float = Moves.length(m)
			for q: Array in m.parts: ok(q[2] <= y.fig.Rig.length(q[0]) + 0.02 and q[3] > 0.0, "clip of " + n + " " + q[0])
			for h: Array in m.hits: ok(h[0] < h[1] and h[1] <= long, "hits of " + n)
			for d: Array in m.get("does", []): ok(d[0] < long, "deeds of " + n)
			if list == Moves.YOU: ok(m.out <= long + 0.05 and m.next <= long + 0.05, "leaving " + n)
	for k: String in Moves.KIND:
		for l: String in ["moves", "more"]: for m: Array in Moves.KIND[k].get(l, []): ok(Moves.FOE.has(m[0]), k + " knows " + m[0])
	ring.start(1)
	await steps(0.2)
	alone()
	y.position = Vector3(0, 5, -54)
	y.yaw = 0.0
	p.cam.snap()
	await steps(0.2)
	# walking and running
	script_hands.move = Vector2(0, 1)
	var from := y.position
	await steps(1.0)
	ok(absf(from.distance_to(y.position) - 3.9) < 0.6, "walks %.2f m a second" % from.distance_to(y.position))
	script_hands.run = true
	from = y.position
	var w: float = y.wind
	await steps(0.8)
	ok(from.distance_to(y.position) > 4.0 and y.wind < w, "runs and pays for it")
	script_hands.run = false
	script_hands.move = Vector2.ZERO
	await steps(2.0)
	ok(y.wind == y.wind_max, "breath comes back")
	# each blow lands once on a husk in front, and costs breath
	for arm: String in Moves.ORDER:
		y.equip(arm)
		for b: String in ["light", "light", "light", "heavy"]:
			y.position = Vector3(0, 5, -54)
			y.yaw = 0.0
			var f := put("knight", 1.7)
			f.hp_max = 5000.0
			f.hp = 5000.0
			f.k = f.k.duplicate()
			f.k.poise = 9999.0
			f.poise = 9999.0
			y.lock = f
			script_hands[b] = true
			w = y.wind
			await steps(0.1)
			ok(y.state == "act" and y.wind < w, arm + " " + b + " starts")
			await steps(1.7 if arm == "great" else 1.1)
			ok(f.hp < 5000.0, "%s %s (%s) lands" % [arm, b, y.move_name])
			ok(5000.0 - f.hp < 25.0 * 4.5, "%s %s hits once: %.0f" % [arm, b, 5000.0 - f.hp])
			f.k = Moves.KIND.knight
			f.hp = 1.0
			await until(func () -> bool: return y.state == "stand", 3.0)
	alone()
	y.equip("sword")
	# rolling through a blow
	y.position = Vector3(0, 5, -54)
	y.yaw = 0.0
	y.lock = null
	y.hp = y.hp_max
	var f := put("knight", 2.4)
	f.attack("knight_sweep")
	await until(func () -> bool: return f.mt > 0.74, 3.0)
	script_hands.move = Vector2(0, 1)
	script_hands.roll = true
	await steps(0.1)
	script_hands.move = Vector2.ZERO
	await steps(1.0)
	ok(y.hp == y.hp_max, "a roll goes through a sweep, health %.0f" % y.hp)
	# standing still
	y.position = Vector3(0, 5, -54)
	y.yaw = 0.0
	f = put("knight", 2.0)
	f.attack("knight_sweep")
	await steps(1.6)
	ok(y.hp < y.hp_max and y.hp > 0, "standing still hurts, health %.0f" % y.hp)
	await steps(1.5)
	alone()
	# a blow is meant: the shield does not break it off, and afterwards nobody stands there waiting
	for arm: String in Moves.ORDER:
		y.equip(arm)
		for way: String in ["walk", "guard"]:
			y.hp = y.hp_max
			y.wind = y.wind_max
			y.position = Vector3(0, 5, -54)
			y.yaw = 0.0
			f = put("knight", 1.7)
			f.hp = 1.0
			script_hands.light = true
			await until(func () -> bool: return y.state == "act", 0.5)
			if way == "guard": script_hands.guard = true
			else: script_hands.move = Vector2(1, 0)
			await until(func () -> bool: return y.state != "act", 3.0)
			ok(not f.alive(), "%s: the blow lands although you already want to %s" % [arm, way])
			var free_at: float = y.move.get("walk", y.move.out)          # first you may roll, then strike again, then walk
			ok(y.mt >= free_at and y.mt < free_at + 0.10, "%s: free to %s %.2f s after the blow" % [arm, way, y.mt - free_at])
			if way == "guard":          # held down since before: it blocks, it is not a parry
				f = put("soldier", 1.7)
				await steps(0.03)
				ok(y.guard and y.struck(f, 10.0, 0.0, y.chest()) == "block", "%s: a shield held down since the blow blocks" % arm)
			script_hands.guard = false
			script_hands.move = Vector2.ZERO
			await steps(0.6)
	alone()
	y.equip("sword")
	# the shield
	y.hp = y.hp_max
	y.wind = y.wind_max
	y.position = Vector3(0, 5, -54)
	y.yaw = 0.0
	f = put("soldier", 1.7)
	script_hands.guard = true
	await steps(0.5)
	f.attack("sold_cut")
	await steps(1.1)
	ok(y.hp < y.hp_max and y.hp > y.hp_max - 8.0 and y.wind < y.wind_max, "the shield takes most of it, %.0f" % y.hp)
	script_hands.guard = false
	# thrown back, and the deep thrust
	await steps(1.2)
	y.hp = y.hp_max
	y.position = Vector3(0, 5, -54)
	y.yaw = 0.0
	f = put("soldier", 1.7)
	f.attack("sold_cut")
	await until(func () -> bool: return f.mt > 0.50, 3.0)
	script_hands.guard = true
	await until(func () -> bool: return f.opened, 1.0)
	script_hands.guard = false
	ok(f.opened and y.hp == y.hp_max, "a late shield throws the blow back")
	await steps(0.5)
	script_hands.light = true
	await steps(1.6)
	ok(not f.alive() or f.hp < f.hp_max * 0.35, "the deep thrust goes in, %.0f left" % f.hp)
	ok("parry" in ring.cups.got and "riposte" in ring.cups.got, "both are remembered")
	# an empty chest cannot block
	alone()
	y.hp = 300.0
	y.hp_max = 300.0
	f = put("knight", 2.0)
	y.position = Vector3(0, 5, -54)
	y.yaw = 0.0
	y.wind = 1.0
	script_hands.guard = true
	f.attack("knight_sweep")
	await until(func () -> bool: return y.state == "open", 2.0)
	ok(y.state == "open", "out of breath, the guard breaks")
	script_hands.guard = false
	alone()
	await steps(1.5)
	# the flask
	y.figures()
	y.hp = 20.0
	var n: int = y.flasks
	script_hands.heal = true
	await steps(1.3)
	ok(y.hp > 60.0 and y.flasks == n - 1, "a drink helps")
	# out of a drink, away from a blow: a roll comes when it is asked for
	y.hp = 20.0
	script_hands.heal = true
	await steps(0.3)
	script_hands.move = Vector2(0, 1)
	script_hands.roll = true
	await steps(0.1)
	ok(y.state == "roll", "a roll out of a drink")
	script_hands.move = Vector2.ZERO
	await steps(1.0)
	y.hp = y.hp_max
	# a hop back stays on its feet
	var low := 9.0
	var was: Vector3 = y.position
	script_hands.roll = true
	for i in 30:
		await steps(1.0 / 60.0)
		low = minf(low, y.fig.spot("Head").y - y.position.y)
	ok(low > 1.2 and y.position.distance_to(was) > 1.4, "a hop back stays on its feet: %.2f m, head %.2f m" % [y.position.distance_to(was), low])
	# from behind: softly it does not hear, and the stab goes deep; at a run it turns round
	for soft: bool in [true, false]:
		y.position = Vector3(-2.0, 5, -53.0)
		y.yaw = 0.0
		y.vel = Vector3.ZERO
		f = put("soldier", 5.0)
		f.awake = false
		f.yaw = y.yaw
		p.cam.yaw = y.yaw
		y.lock = null
		script_hands.guard = soft
		script_hands.move = Vector2(0, 1)
		await until(func () -> bool: return f.awake or y.position.distance_to(f.position) < 1.35, 4.0)
		script_hands.move = Vector2.ZERO
		script_hands.guard = false
		ok(f.awake != soft, "it hears you run, not walk: " + str(soft))
		if soft:
			var whole: float = f.hp
			await steps(0.05)
			script_hands.light = true
			await steps(0.1)
			ok(y.move_name == "stab" and f.state == "stabbed", "the blow from behind: %s %s" % [y.move_name, f.state])
			await steps(1.2)
			ok(f.hp < whole * 0.5, "and it goes deep: %.0f of %.0f" % [f.hp, whole])
			await steps(1.2)
	alone()
	# falling, the light left behind, fetching it
	y.light = 500
	y.position = Vector3(3, 5, -56)
	await steps(0.1)
	f = put("knight", 1.8)
	y.hp = 1.0
	f.attack("knight_sweep")
	await until(func () -> bool: return not y.alive(), 3.0)
	ok(not y.alive() and y.light == 0 and p.drop.get("n", 0) == 500, "you fall and the light stays there")
	await until(func () -> bool: return y.alive(), 9.0)
	ok(y.alive() and y.hp == y.hp_max and y.position.distance_to(Vector3(0, 1, 12.5)) < 1.5, "you wake on the jetty")
	alone()
	y.position = p.drop.at + Vector3(0.5, 0, 0)
	await steps(0.3)
	ok(y.light == 500 and p.drop.is_empty() and "fetched" in ring.cups.got, "and can fetch it")
	# a lantern: rest, rise, steps, travel
	y.position = Vector3(-4.2, 1, -4.0)
	await steps(1.7)
	ok(p.near.get("what") == "lamp", "the lantern is offered")
	script_hands.use = true
	await steps(0.4)
	ok(ring.mode == "rest" and p.lamps[0].lit and p.here == 0, "it is lit and you kneel")
	ok(p.foes.filter(func (q: Node3D) -> bool: return q.alive() and not q.boss).size() == 24, "everybody is back")
	var cost: int = p.cost()
	ok(p.raise("life") and y.light == 500 - cost and y.hp_max > 100.0, "light makes you stronger")
	ok(not (y.light < p.cost() and p.raise("life")), "but not for nothing")
	p.lamps[1].lit = true
	p.travel(1)
	ok(y.position.distance_to(p.lamps[1].at) < 2.0, "from one lantern to another")
	ring.mode = "game"
	alone()
	await steps(1.0)
	# the gate opens from one side only
	y.position = Vector3(-17.4, 5, -74.2)
	await steps(0.3)
	script_hands.use = true
	await steps(0.7)
	ok(not p.gate_open, "the gate stays shut from the square")
	var before := y.position.x
	script_hands.move = p.cam.basis.x.x * Vector2(-1, 0)
	p.cam.yaw = 0.0
	script_hands.move = Vector2(-1, 0)
	await steps(1.5)
	ok(y.position.x > -18.6, "and cannot be walked through (%.1f from %.1f)" % [y.position.x, before])
	script_hands.move = Vector2.ZERO
	y.position = Vector3(-19.9, 5, -74.2)
	await steps(0.6)
	script_hands.use = true
	await steps(0.3)
	ok(p.gate_open, "from behind it opens")
	# things to find
	var most: int = y.flasks_max
	for i: Dictionary in p.items:
		y.position = Vector3(i.at.x, i.at.y, i.at.z)
		await until(func () -> bool: return y.state == "stand" and p.near.get("what") == "item", 1.5)
		script_hands.use = true
		await steps(0.3)
	ok(p.taken.size() == p.items.size() and y.flasks_max == most + 2 and y.shards == 2 and "found_all" in ring.cups.got, "everything can be found (%d of %d)" % [p.taken.size(), p.items.size()])
	# the sea
	y.position = Vector3(8, 1, 12)
	await until(func () -> bool: return not y.alive(), 4.0)
	ok(not y.alive() and p.drop.is_empty() == (y.light == 0 and p.drop.is_empty()), "the sea keeps you")
	if not p.drop.is_empty(): ok(p.land.ground(p.drop.at.x, p.drop.at.z, p.drop.at.y + 0.3) > -5.0, "but not your light")
	await until(func () -> bool: return y.alive(), 9.0)
	ok(y.alive(), "and gives you back")
	print("rules took %.0f s of play" % t)
# ---- from the jetty to the lamp
# Every flight of stairs, up and down: rolling, running and swinging all the way.
func stairs() -> void:
	var p: Node = ring.play
	var y: Node3D = p.you
	ring.start(1)
	await steps(0.2)
	alone()
	p.lines.clear()
	for b: PackedFloat32Array in p.land.boxes:
		if b[7] == 0.0: continue
		for way: float in [1.0, -1.0]:
			for how: String in ["roll", "run", "sword", "great", "spear"]:
				if y.state == "dead": p.arrive()
				if how in ["sword", "great", "spear"]: y.equip(how)
				var up := signf(b[7]) * way                                   # +1: towards +z
				var z0 := b[1] - up * (b[3] + 1.2)
				y.unbind()
				y.fall = 0.0
				y.position = Vector3(b[0] + (-1.3 if way > 0.0 else 1.1), 0.0, z0)
				y.position.y = p.land.ground(y.position.x, z0, b[6] - signf(b[7]) * up * absf(b[7]) * b[3] + 0.3)
				if y.position.y < -5.0: continue
				y.yaw = PI if up > 0.0 else 0.0
				p.cam.snap()
				var low: float = 0.0
				for n in 130:
					y.wind = 99.0
					y.hp = y.hp_max
					script_hands = Bot.none()
					script_hands.move = Vector2(0, 1)
					script_hands.run = how == "run"
					if n % 20 == 0:
						if how == "roll": script_hands.roll = true
						elif how != "run": script_hands.light = true
					await steps(1.0 / 60.0)
					var g: float = p.land.ground(y.position.x, y.position.z, y.position.y + 1.2)
					if g > -5.0: low = maxf(low, g - y.position.y)
					if y.state == "dead": break
				ok(y.state != "dead" and low < 0.75, "stairs at %d, %s %+d: %s, %.2f under, %s %s" % [b[1], how, up, y.state, low, y.position, p.last_fall])
	script_hands = Bot.none()
func night() -> void:
	var p: Node = ring.play
	ring.start(1)
	await steps(0.1)
	use_bot = true
	var trips := 0
	bot.setup(p, Bot.town(), 0.93)
	var best := 0
	var lost := 0
	var here := t
	while t < 1500.0 and p.ending < 0.0:
		await steps(0.5)
		if ring.mode == "rest":
			while p.raise(["life", "might", "wind", "lamp"][trips % 4]): trips += 1
			ring.stand_up()
		if not p.you.alive():
			lost += 1
			print("fell at %s after %.0f s, step %d, by %s" % [ring.where(), t, bot.at, p.you.lock.kind if p.you.lock else p.boss.kind if p.boss else p.last_fall + str(p.you.position)])
			await until(func () -> bool: return p.you.alive(), 10.0)
			bot.at = {-1: 0, 0: 3, 1: 10, 2: 18, 3: 28}[p.here]
			here = t
		if bot.at > best:
			best = bot.at
			here = t
		if p.boss != null: here = t
		if t - here > 75.0:
			ok(false, "stuck at step %d, %s, %s, foe %s" % [bot.at, p.you.position, p.you.state, bot.foe()])
			break
		if lost > 24: break
	ok(p.ending >= 0.0, "the lamp is lit (%.0f s, fell %d times, step %d)" % [t, lost, best])
	use_bot = false
	if p.ending >= 0.0:
		await until(func () -> bool: return ring.mode == "end", 25.0)
		ok(ring.mode == "end" and p.beam.visible, "and shines")
		ok(p.beaten.size() == 3 and "dawn" in ring.cups.got, "all three rest")
		ring.menu.press()
		await steps(0.5)
		ok(ring.mode == "game", "you can stay")
	print("night: %.0f s, fell %d times, level %s, trophies %d" % [t, lost, p.you.level, ring.cups.got.size()])
# ---- the three on their own
func fights() -> void:
	var p: Node = ring.play
	var only := OS.get_environment("ONLY")
	var times := int(OS.get_environment("TIMES")) if OS.has_environment("TIMES") else 2
	var ease := int(OS.get_environment("EASE")) if OS.has_environment("EASE") else 1
	for id: String in ["bellward", "maren", "king"]:
		if only != "" and only != id: continue
		var used := {}
		var wins := 0
		var row: Array = []
		for i in times:
			ring.set_.ease = ease
			ring.fight(id)
			var b: Node3D = p.boss
			p.you.equip(["sword", "spear", "great"][i % 3])
			bot.setup(p, [], float(OS.get_environment("SKILL")) if OS.has_environment("SKILL") else 0.88)
			bot.parries = i % 4 == 3
			use_bot = true
			var begin := t
			var far := 0.0
			while t - begin < 240.0 and p.you.alive() and b.alive():
				await process_frame
				t += 1.0 / 60.0
				if b.state == "act": used[b.move_name] = used.get(b.move_name, 0) + (1 if b.mt < 0.02 else 0)
				if not is_finite(b.position.x) or p.land.ground(b.position.x, b.position.z, b.position.y + 1.0) < -5.0:
					ok(false, "%s left the ground at %s in %s" % [id, b.position, b.move_name])
					break
				if p.arena.has("box"): far = maxf(far, absf(b.position.x) - 12.6)
				else: far = maxf(far, Vector2(b.position.x - p.arena.mid[0], b.position.z - p.arena.mid[2]).length() - p.arena.r - 1.8)
			ok(far <= 0.3, "%s stays in the ring (%.1f out)" % [id, far])
			if not b.alive(): wins += 1
			row.append("%s %s %.0fs hp%.0f/%.0f" % [p.you.arm, "won" if not b.alive() else "lost", t - begin, maxf(0, p.you.hp), 100.0 * maxf(0, b.hp) / b.hp_max])
			await until(func () -> bool: return ring.mode == "over", 12.0)
			ok(ring.mode == "over", "a page follows the fight")
		print(id, "  won ", wins, " of ", times, "  ", row, "\n   ", used)
		if only == "": ok(wins > 0, "%s can be beaten" % id)
# ---- what is kept, and rubbish in the file
func spoil() -> void:
	var f := ConfigFile.new()
	f.set_value("set", "sound", "loud")
	f.set_value("set", "stick", 900)
	f.set_value("night", "state", {here = 99, lit = "yes", taken = [1, "i0"], beaten = ["bellward", "me"], level = {life = 5000, wind = "x"}, light = -4, drop = {x = NAN, y = 0.0, z = "q", n = 7}, arm = "spoon", time = INF, gate = 3})
	f.set_value("fights", "maren", {time = "fast"})
	f.save("user://vigil.cfg")
func keep() -> void:
	var p: Node = ring.play
	ok(ring.set_.sound == 90 and ring.set_.stick == 10, "bad settings are put right")
	ring.go_on()
	await steps(0.5)
	ok(p.you.level.life == 30 and p.you.level.wind == 0 and p.you.arm == "sword" and p.you.light == 0 and is_finite(p.time) and p.beaten == ["bellward"], "a broken night still opens")
	ok(p.you.alive() and is_finite(p.you.position.x), "and you stand in it")
	ring.start(2)
	await steps(0.2)
	p.you.light = 777
	p.you.equip("spear")
	p.lamps[2].lit = true
	p.here = 2
	p.beaten = ["bellward"]
	ring.keep_night()
	ring.fight("king")
	await steps(1.0)
	ok(p.you.level.life == 6, "a single fight has its own strength")
	ring.to_menu()
	await steps(0.3)
	ring.queue_free()
	await steps(0.1)
	ring = load("res://Ring.tscn").instantiate()
	root.add_child(ring)
	ring.pads.hands = hands
	p = ring.play
	ring.go_on()
	await steps(0.3)
	ok(p.you.light == 777 and p.you.arm == "spear" and p.here == 2 and p.lamps[2].lit and p.beaten == ["bellward"] and p.ease_ == 2 and p.you.level.life == 0, "the night is as it was")
	ok(not p.fogs.bellward.node.visible and p.fogs.maren.node.visible, "the first mist is gone, the second is not")
	p.you.light = 800
	var pos: Vector3 = p.you.position
	ring.pause()
	ok(ring.mode == "pause", "it can be stopped")
	await steps(0.5)
	ok(p.you.position == pos, "and then nothing moves")
	ring.menu.back()
	ok(ring.mode == "game", "and goes on")
	ring.pause()
	ring.leave()
	var f := ConfigFile.new()
	f.load("user://vigil.cfg")
	ok(f.get_value("night", "state").light == 800, "leaving keeps the light")
# ---- every page, every row
func pages() -> void:
	var m: RefCounted = ring.menu
	var seen := {}
	for start: Array in [["menu", "main"], ["rest", "rest"], ["pause", "pause"], ["over", "lost"], ["over", "won"], ["end", "end"]]:
		for sub: String in ["", "ease", "fights", "keys", "options", "leave", "over", "levels", "travel", "arms"]:
			ring.mode = start[0]
			m.open(start[1])
			if sub != "":
				if start[0] in ["over", "end"]: continue
				m.go(sub)
			ok(m.rows.size() > 0 and m.heading()[0] != "", "page %s %s has something on it" % [start[1], sub])
			seen[m.name()] = true
			for d: Vector2i in [Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0)]:
				m.move(d)
				ok(m.at >= 0 and m.at < m.rows.size(), "stays on the page")
				await process_frame
	ring.set_.sound = 90
	ring.mode = "menu"
	m.open("main")
	m.go("options")
	for i in m.rows.size():
		m.at = i
		m.turn(1)
		m.turn(-1)
	ok(m.rows.size() == 9, "nine options")
	m.open("main")
	m.go("ease")
	m.at = 0
	m.press()
	await steps(0.2)
	ok(ring.mode == "game" and ring.play.bite < 1.0 and ring.play.patience > 1.0, "a gentle night is gentle")
	ring.menu.open("main")
	for w: String in ring.play.NOTES: for pad in [true, false]:
		ring.pads.by_pad = pad
		ok(not "[" in ring.pads.words(ring.play.NOTES[w][0]), "words for " + w)
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://trophies.json"))
	ok(rows.size() == 30 and rows[-1].id == "everything", "thirty trophies")
	for r: Dictionary in rows: ring.cups.win(r.id)
	ok(won.size() == 30, "the station hears of all of them")
