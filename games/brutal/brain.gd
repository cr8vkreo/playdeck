extends RefCounted
# The computer player (DESIGN.md, 6). It sees the fight late, thinks, and presses the same buttons as anybody else. Level 1 Calm, 2 Ready, 3 Hard, 4 Brutal.
const Sim := preload("sim.gd")
const Combo := preload("combo.gd")
const LEVELS := [          # late: ticks until it sees something. guard, low, slip (a mistake in a combo step), tech, shove: how often of 100. combo: hardest trial it knows, 0 = only a few hits
	{late = 32, guard = 25, low = 50, combo = 0, slip = 20, tech = 5, shove = 0, burst = 0, rest = [50, 90], punish = 10, big = 10},
	{late = 24, guard = 50, low = 70, combo = 1, slip = 12, tech = 25, shove = 10, burst = 0, rest = [30, 60], punish = 30, big = 30},
	{late = 17, guard = 72, low = 85, combo = 3, slip = 6, tech = 50, shove = 30, burst = 40, rest = [14, 35], punish = 65, big = 60},
	{late = 12, guard = 88, low = 95, combo = 5, slip = 2, tech = 70, shove = 45, burst = 100, rest = [6, 20], punish = 90, big = 85}]
const STEP_WAIT := 180       # Smoke Step at most once in so many ticks
var level := 3
var how: Dictionary = LEVELS[2]
var luck := 1
var plan := ""; var left := 0; var rest := 0; var beat := 0; var last_step := -STEP_WAIT
var seen: Array = []          # what the other one did, oldest first
var will := {}                # decisions about one thing, made once
var combo := Combo.new(); var knows := 0          # knows: hits after which it lost the thread

func setup(level_: int, seed_: int) -> void: level = clampi(level_, 1, 4); how = LEVELS[level - 1]; luck = maxi(1, seed_)
func roll(n: int) -> int: luck = (luck * 1103515245 + 12345) & 0x7fffffff; return (luck >> 8) % maxi(1, n)
func chance(percent: int) -> bool: return roll(100) < percent
func decide(key: String, percent: int) -> bool:
	if not will.has(key):
		if will.size() > 40: will.clear()
		will[key] = chance(percent)
	return will[key]

func read(sim: Sim, side: int) -> int:
	var me := sim.p[side]; var foe := sim.p[1 - side]; beat += 1
	seen.append([foe.state, foe.move, foe.frame, foe.air, foe.x, foe.y])
	if seen.size() > how.late: seen = seen.slice(seen.size() - how.late)
	if sim.phase == "ko": return Sim.H | Sim.S if level >= 3 and sim.winner == side and beat % 8 < 2 else 0
	if sim.phase != "fight": plan = ""; combo.done = true; return 0
	var toward := Sim.RIGHT if foe.x > me.x else Sim.LEFT; var away := Sim.LEFT if foe.x > me.x else Sim.RIGHT
	var gap: int = absi(foe.x - me.x) - (me.body()[2] + foe.body()[2]) / 2; var past: Array = seen[0]; var now := sim.tick
	if me.state == "thrown": return Sim.T if me.breakable > 0 and beat % 2 and decide("tech%d" % (now / 60), how.tech) else 0
	if me.state == "down": return [0, Sim.LEFT, Sim.RIGHT, Sim.DOWN][(now / 41 + side) % 4]
	if me.state in ["hit", "airhit"]:
		combo.done = true
		if how.burst > 0 and me.bursts == 0 and me.combo > 4 and (level == 4 or me.hp * 100 < me.d.health * how.burst) and decide("burst%d" % (now / 90), 35): return Sim.T | Sim.D if beat % 2 else 0
		return away
	# my own combo goes on
	if not combo.done and me.state in ["move", "squat", "jump", "idle", "walk", "crouch", "dash", "land", "airdash"]:
		if foe.reeling() or me.state == "move" and not me.touched or foe.state == "block" and me.state == "move" and combo.at < 3 or now - knows < 14: return go_on(sim, side)
		combo.done = true; rest = how.rest[0]
	if foe.reeling():
		if foe.state != "down" and me.able() and not me.air and gap < 900 and not foe.held and foe.strain < 90: return begin_combo(sim, side, 0)
		return toward if gap > 500 and not me.air and foe.state != "down" else 0
	if me.state == "move": return 0
	# something comes at me
	if me.state == "block" and beat % 2 and decide("shove%d" % (now / 50), how.shove): return away | Sim.T
	var near_shot := sim.shots.any(func(q: Dictionary) -> bool: return q.who != side and absi(q.x - me.x) < 2600)
	if me.state == "block" or near_shot or past[0] in ["move", "dash", "jump", "airdash"] and foe.state in ["move", "jump"] and gap < 1900:
		var key := "%s%d" % [foe.move, now / 45]
		if me.state == "block" or decide("g" + key, how.guard):
			var must_low: bool = foe.state == "move" and not foe.m().hits.is_empty() and foe.m().hits[0].level == "low"; var right_ := decide("h" + key, how.low)
			return away | (Sim.DOWN if must_low == right_ and not foe.air or foe.air and not right_ else 0)
	# it missed: go and get it
	if past[0] == "move" and foe.state == "move" and foe.frame > foe.m().startup + foe.m().active and gap < 1100 and me.able() and not me.air and decide("p%s%d" % [past[1], now / 45], how.punish): return begin_combo(sim, side, how.combo)
	if left > 0: left -= 1; return act(sim, side, toward, away, gap)
	if rest > 0: rest -= 1; return away if gap < 700 and level > 1 and rest % 20 > 8 else 0
	rest = how.rest[0] + roll(how.rest[1] - how.rest[0]); choose(sim, side, gap); return act(sim, side, toward, away, gap)

func begin_combo(sim: Sim, side: int, hardest: int) -> int:
	var me := sim.p[side]; var foe := sim.p[1 - side]; var list: Array = []
	if hardest == 0 or how.combo == 0: list = [["s_l", 0], ["s_m", 0], ["s_h", 0]] if how.combo == 0 or roll(3) == 0 else [["s_m", 0], ["launcher", 0], ["super_jump", 0], ["a_l", 0], ["a_m", 0], ["a_h", 0], ["a_s", 0]]
	else:
		var known: Array = me.d.combos.filter(func(c: Dictionary) -> bool: return c.level <= hardest and c.against == foe.id and c.steps[0][0] in ["s_l", "c_l"] and (c.steps[-1][0] != "super1" or me.meter >= 1000 and chance(how.big)))
		if known.is_empty(): known = me.d.combos
		list = known[roll(known.size())].steps
	combo.start(list); knows = sim.tick; return go_on(sim, side)
func go_on(sim: Sim, side: int) -> int:
	var was := combo.at; var b := combo.read(sim, side)
	if combo.at != was:
		knows = sim.tick
		if was > 0 and chance(how.slip): combo.done = true; return 0
	return b
func choose(sim: Sim, side: int, gap: int) -> void:
	var me := sim.p[side]; var r := roll(100); left = 14; beat = 0; var step := me.id == "ninja" and sim.tick - last_step > STEP_WAIT
	if me.meter >= 3000 and gap < 800 and chance(how.big / 6): plan = "big"; return
	if me.bursts == 0 and me.hp * 3 < me.d.health and level > 1 and chance(how.big / 5): plan = "rage"; return
	if me.id == "thunder":
		if gap > 2300: plan = "walk" if r < 55 else "dash" if r < 80 else "back_s"
		elif gap > 1100: plan = "back_s" if r < 25 else "dash" if r < 55 else "leap" if r < 70 else "forward_s" if r < 85 else "walk"
		else: plan = "combo" if r < 50 else "low" if r < 65 else "throw" if r < 85 else "down_s"
	else:
		if gap > 2200: plan = "forward_s" if r < 35 else "leap" if r < 60 else "back_s" if step and r < 75 else "dash"
		elif gap > 800: plan = "dash" if r < 40 else "leap" if r < 65 else "forward_s" if r < 75 else "back_s" if step and r < 85 else "walk"
		else: plan = "combo" if r < 55 else "low" if r < 70 else "throw" if r < 88 else "retreat"
	if plan == "walk": left = 24
	if plan == "back_s" and me.id == "ninja": last_step = sim.tick
func act(sim: Sim, side: int, toward: int, away: int, gap: int) -> int:
	var me := sim.p[side]
	if me.air and me.able():
		if plan == "leap" and me.id == "ninja" and gap > 1500 and me.vy < 60 and me.adashes > 0 and beat % 2: return Sim.D
		return [Sim.H, Sim.M, Sim.L][roll(3)] if gap < 800 and me.vy < 0 and me.y < 1300 and beat % 2 else 0
	var once := beat < 3
	match plan:
		"walk": return toward if gap > 500 else 0
		"retreat": return away
		"dash":
			if me.state == "dash": return begin_combo(sim, side, how.combo) if gap < 600 and me.frame >= me.d.dash_cancel_from else 0
			return Sim.D if once and gap > 500 else 0 if gap > 700 or not me.able() else begin_combo(sim, side, how.combo)
		"leap": return Sim.UP | toward if once or me.state == "squat" else 0
		"combo": left = 0; return begin_combo(sim, side, how.combo) if gap < 750 and me.able() else toward
		"low": left = 0; combo.start([["c_m", 0], ["c_h", 0]]); knows = sim.tick; return combo.read(sim, side)
		"throw": return Sim.T if gap < 420 and beat % 6 < 2 else toward
		"forward_s", "back_s", "down_s": return (Sim.S if once else 0) | {"forward_s": toward, "back_s": away, "down_s": Sim.DOWN}[plan]
		"big": return Sim.H | Sim.S | Sim.DOWN if once else 0
		"rage": return Sim.T | Sim.D if once else 0
	return 0
