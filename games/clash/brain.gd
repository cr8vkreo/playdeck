extends RefCounted
# The computer player. It presses the same buttons as everybody else, sees what
# happened a few frames ago, and makes more mistakes the lower its level.
const Fighter = preload("fighter.gd")
var level := 5
var luck := RandomNumberGenerator.new()
var plan := ""
var left := 0
var press := 0               # buttons down this frame
var stick := Vector2.ZERO
var c := Vector2.ZERO
var wait := 0
var guard := 0
var asked := -1

func setup(n: int, seed_: int):
	level = n
	luck.seed = seed_

static func none() -> Dictionary: return {stick = Vector2.ZERO, c = Vector2.ZERO, held = 0, hard = 1.0}

func chance(p: float) -> bool: return luck.randf() < p
func skill() -> float: return level / 9.0

func think(w, f) -> Dictionary:
	press = 0
	c = Vector2.ZERO
	var o = null
	for x in w.fighters:
		if x != f and not x.state in [Fighter.DEAD, Fighter.REBIRTH] and (o == null or x.pos.distance_to(f.pos) < o.pos.distance_to(f.pos)): o = x
	if f.state == Fighter.DEAD: return none()
	if f.hitlag > 0:
		# DI: across the flight, towards the middle.
		stick = Vector2(-signf(f.pos.x), 0.6).normalized() if chance(skill()) or stick.length() > 0.5 else Vector2.ZERO
		return out()
	match f.state:
		Fighter.HURT, Fighter.TUMBLE:
			stick = Vector2(-signf(f.pos.x), 0.0)
			if f.pos.y < 14 and f.v.y + f.kv.y < 0 and f.tech_lock <= 0 and chance(0.06 + 0.25 * skill()): press |= Fighter.GUARD
			if f.state == Fighter.TUMBLE and f.t > 10 and w.frame % 8 < 4: stick = Vector2.ZERO
			if f.state == Fighter.TUMBLE: home(w, f)
			return out()
		Fighter.HELD:
			stick = Vector2(1 if w.frame % 6 < 3 else -1, 0) if chance(0.3 + 0.6 * skill()) else Vector2.ZERO
			return out()
		Fighter.HOLD:
			stick = Vector2.ZERO
			if f.t > 14:
				if o and f.t < 40 and chance(0.05): press |= Fighter.A
				elif chance(0.12): stick = [Vector2(f.face, 0), Vector2(-f.face, 0), Vector2(0, 1), Vector2(0, -1)][luck.randi() % 4] if absf(f.pos.x) < 40 else Vector2(signf(f.pos.x), 0)
			return out()
		Fighter.DOWN:
			stick = Vector2(-signf(f.pos.x), 0) if chance(0.10) else Vector2.ZERO
			if f.t > 28 and chance(0.08): press |= [Fighter.A, Fighter.GUARD][luck.randi() % 2]
			return out()
		Fighter.LEDGE:
			stick = Vector2.ZERO
			if f.t > 12 + luck.randi() % 40:
				match luck.randi() % 5:
					0: press |= Fighter.A
					1: press |= Fighter.GUARD
					2, 3: press |= Fighter.JUMP
					4: stick = Vector2(f.face, 0)
			return out()
		Fighter.DIZZY:
			stick = Vector2(1 if w.frame % 4 < 2 else -1, 0)
			return out()
		Fighter.REBIRTH:
			stick = Vector2(0.6, 0) if f.t > 50 else Vector2.ZERO
			return out()
	var floor_: Array = w.stage.solid[0]
	var outside: bool = f.pos.x < floor_[0] or f.pos.x > floor_[1]
	if not f.ground and (outside or f.pos.y < -2):
		home(w, f)
		return out()
	if not o: return none()
	var d: Vector2 = o.pos - f.pos
	var way := signf(d.x) if d.x else 1.0
	var far := absf(d.x)
	# Guard what is coming, if it is seen in time.
	if guard > 0:
		guard -= 1
		press |= Fighter.GUARD
		stick = Vector2.ZERO
		if guard == 0 and far < 14 and f.state == Fighter.SHIELD:
			if chance(0.5): press |= Fighter.A
			elif chance(0.5): press = (press & ~Fighter.GUARD) | Fighter.JUMP
			else: stick = Vector2(-way, 0)
		return out()
	if f.ground and f.state in [Fighter.IDLE, Fighter.WALK, Fighter.DASH, Fighter.RUN, Fighter.CROUCH] and o.state == Fighter.ATTACK and o.t == 4 and asked != w.frame and far < 24 and absf(d.y) < 20:
		asked = w.frame
		if chance(0.12 + 0.55 * skill()):
			guard = 14 + luck.randi() % 12
			press |= Fighter.GUARD
			stick = Vector2.ZERO
			return out()
	# A drawn bow, let go sooner or later.
	if f.state == Fighter.ATTACK and f.move.get("script", "") == "longshot":
		stick = Vector2(0, clampf(d.y / maxf(20.0, far), -1, 1))
		if f.t <= f.move.chg and f.charge < 8 + level * 5 and far > 26: press |= Fighter.B
		return out()
	if not f.ground: return in_air(w, f, o, d, way, far)
	if wait > 0:
		wait -= 1
		stick = Vector2.ZERO
		if f.state == Fighter.ATTACK or f.state in [Fighter.LAND, Fighter.GRAB]: return out()
	if f.state == Fighter.SQUAT:
		if plan == "full": press |= Fighter.JUMP
		return out()
	if left <= 0 or f.state in [Fighter.IDLE, Fighter.WALK] and left > 40: choose(f, o, far, d)
	left -= 1
	# Somebody hanging on the edge or flying: wait near it, not over it.
	if absf(o.pos.x) > floor_[1] and absf(f.pos.x) > floor_[1] - 14 and signf(f.pos.x) == signf(o.pos.x):
		stick = Vector2(-signf(f.pos.x) * 0.5, 0)
		if far < 20 and absf(d.y) < 14 and chance(0.08): stick = Vector2(0, -1); press |= Fighter.A
		return out()
	match plan:
		"near":
			stick = Vector2(way, 0) if far > 26 else Vector2(way * 0.6, 0)
			if d.y > 18 and far < 22: act(f, ["up", "full"][luck.randi() % 2], way)
			elif d.y < -8 and f.plat >= 0: stick = Vector2(0, -1)
			elif far < reach(f): act(f, "", way)
			elif far < 44 and chance(0.03 + 0.05 * skill()): act(f, "hop", way)
		"shoot":
			stick = Vector2.ZERO
			if f.state in [Fighter.IDLE, Fighter.WALK] and chance(0.15):
				stick = Vector2(way * 0.4, 0)
				if f.face == int(way): press |= Fighter.B; left = 0
		"back":
			stick = Vector2(-way, 0)
			if absf(f.pos.x) > floor_[1] - 18: left = 0
		"rest": stick = Vector2.ZERO
	return out()

func reach(f) -> float: return {kite = 13.0, brick = 18.0, sable = 20.0, juno = 15.0, pepper = 14.0, mako = 17.0, wren = 15.0, pip = 11.0}[f.kit.id] + 1.0

func choose(f, _o, far: float, _d: Vector2):
	left = 18 + luck.randi() % 40
	var r := luck.randf()
	plan = "near"
	if level < 4 and r < 0.35: plan = "rest"
	elif far > 60 and r < {kite = 0.35, juno = 0.35, pepper = 0.30, wren = 0.60, pip = 0.40}.get(f.kit.id, 0.0): plan = "shoot"
	elif far < 24 and r < 0.16: plan = "back"

func act(f, what: String, way: float):
	if not f.state in [Fighter.IDLE, Fighter.WALK, Fighter.DASH, Fighter.RUN, Fighter.CROUCH, Fighter.TURN] or not chance(0.12 + 0.45 * skill()): return
	if what == "":
		what = ["jab", "tilt", "tilt", "grab", "smash", "down", "hop", "hop", "special", "dsmash"][luck.randi() % 10]
	match what:
		"jab": stick = Vector2.ZERO; press |= Fighter.A
		"tilt": stick = Vector2(way * 0.5, 0); press |= Fighter.A
		"down": stick = Vector2(0, -0.6); press |= Fighter.A
		"up": stick = Vector2(0, 0.6); press |= Fighter.A
		"grab": press |= Fighter.Z
		"smash": c = Vector2(way, 0)
		"dsmash": c = Vector2(0, -1)
		"hop", "full":
			plan = what
			left = 30
			press |= Fighter.JUMP
			stick = Vector2(way * 0.9, 0)
		"special":
			stick = [Vector2(way, 0), Vector2(0, -1)][luck.randi() % 2]
			if stick.x and absf(f.pos.x + way * 60) > f.world.stage.solid[0][1] - 4: stick = Vector2(0, -1)
			press |= Fighter.B
	wait = 6

func in_air(w, f, o, d: Vector2, way: float, far: float) -> Dictionary:
	stick = Vector2(way if far > 6 else 0.0, 0)
	if f.state == Fighter.ATTACK:
		# Towards the floor: fall fast, and cut the landing short.
		if f.v.y <= 0 and not f.fast and f.t > 8 and w.frame % 6 == 0 and chance(skill()): stick.y = -1
		return out()
	if f.state != Fighter.AIR: return out()
	if far < reach(f) + 4 and absf(d.y) < 18 and chance(0.10 + 0.3 * skill()):
		if d.y > 8: c = Vector2(0, 1)
		elif d.y < -9: c = Vector2(0, -1)
		elif int(way) == f.face: c = Vector2(way, 0) if chance(0.6) else Vector2.ZERO
		else: c = Vector2(way, 0)
		if c == Vector2.ZERO: press |= Fighter.A; stick = Vector2.ZERO
	elif d.y > 24 and f.jumps > 0 and f.v.y < 0.3 and chance(0.08): press |= Fighter.JUMP
	return out()

# Back to the stage: drift, jump, and then the special that goes up.
func home(w, f):
	var floor_: Array = w.stage.solid[0]
	var way := -signf(f.pos.x)
	stick = Vector2(way, 0)
	var gap: float = absf(f.pos.x) - floor_[1]
	if gap < 0 and f.pos.y < 0: stick = Vector2(-way, 0)      # under the floor: out first
	if not f.state in [Fighter.AIR, Fighter.TUMBLE, Fighter.ATTACK]: return
	if f.state == Fighter.ATTACK:
		if f.key == "ub": stick = Vector2(way * clampf(gap / 40.0, 0.0, 1.0), 1.0 if f.pos.y < 6 else 0.3).normalized() if gap > -2 else Vector2(0, 1)
		return
	var low: float = -4.0 if gap < 45 else 12.0
	if f.v.y + f.kv.y > 0.2: return
	if f.jumps > 0 and f.pos.y < low + 6:
		if w.frame % 4 == 0: press |= Fighter.JUMP
	elif f.pos.y < low - 8 and (f.jumps == 0 or f.pos.y < -30) and chance(0.35):
		stick = Vector2(0, 1)
		press |= Fighter.B

func out() -> Dictionary: return {stick = stick, c = c, held = press, hard = 1.0}
