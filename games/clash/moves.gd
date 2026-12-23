extends RefCounted
# The fighters: how they move, and every attack frame by frame.
# Lengths are in units (a fighter is 12 to 17 tall), speeds in units per frame,
# 60 frames a second. A move is
#   len    frames until it is over          iasa  first frame it can be cut short
#   hits   what it hits with, see h()       land  landing lag of an aerial
#   auto   [a, b]: landing before a or after b costs nothing extra
#   chg    the frame a smash holds on while it is charged
const ORDER := ["kite", "brick", "sable", "juno"]

# From frame a to b: damage, angle (361 picks one by strength), base knockback,
# growth, the circles [x forward, y, radius], the limb that carries it, and
#   n = a new number hits again, set = fixed knockback, fx = look and sound,
#   shield = extra shield damage, only = "ground" / "air"
static func h(a: int, b: int, d: float, ang: float, base: float, grow: float, at: Array, limb := "hf", more := {}) -> Dictionary:
	var out := {a = a, b = b, d = d, ang = ang, base = base, grow = grow, at = at, limb = limb, n = 0, set = 0.0, fx = "hit", shield = 0.0, only = ""}
	for k in more: out[String(k)] = more[k]
	return out

static func ride(names: Dictionary) -> Dictionary: return names

static var made := {}
static func of(id: String) -> Dictionary:
	if made.is_empty(): made = {kite = kite(), brick = brick(), sable = sable(), juno = juno()}
	return made[id]

# Fast, falls like a stone, hits like rain.
static func kite() -> Dictionary:
	return {id = "kite", name = "KITE", line = "Quick, light and relentless",
		about = "Falls fast and runs faster. Everything leads into something. Light, so do not get caught.",
		h = 12.5, w = 3.0, weight = 75, walk = 1.6, dash = 2.0, run = 2.2, dash_len = 11, squat = 3, jump = 3.68, short = 2.1, hop_x = 0.83, air_jump = 4.2, jumps = 1,
		grav = 0.23, fall = 2.8, fast = 3.4, drift = 0.08, air = 0.85, air_stop = 0.02, stop = 0.08, land = 4, wall = true, shield = 7.2,
		moves = {
			jab1 = {len = 17, iasa = 15, next = "jab2", hits = [h(2, 3, 4, 70, 0, 100, [[8, 8, 2.2], [5, 8, 2]], "hf", {set = 20.0})]},
			jab2 = {len = 18, iasa = 16, next = "jab3", hits = [h(3, 4, 4, 70, 0, 100, [[9, 8, 2.4], [5, 8, 2]], "hb", {set = 20.0})]},
			jab3 = {len = 34, hits = [h(5, 7, 5, 45, 30, 70, [[10, 6, 2.8], [6, 6, 2.4]], "fb")]},
			dash = {len = 39, iasa = 36, slide = true, hits = [h(4, 7, 7, 72, 35, 90, [[5, 6, 3.4]], "ff"), h(8, 17, 5, 72, 20, 90, [[5, 6, 3.0]], "ff")]},
			ftilt = {len = 26, aim = true, hits = [h(5, 8, 9, 361, 0, 100, [[11, 6, 2.6], [7, 6, 2.4], [4, 6, 2.2]], "ff")]},
			utilt = {len = 23, hits = [h(5, 6, 11, 110, 18, 140, [[-6, 8, 3]], "fb"), h(7, 11, 9, 80, 18, 140, [[2, 14, 3], [0, 10, 2.6]], "fb")]},
			dtilt = {len = 29, iasa = 28, hits = [h(7, 9, 10, 80, 25, 125, [[11, 2, 2.8], [6, 2, 2.4]], "ff")]},
			fsmash = {len = 39, chg = 7, lunge = 1.2, hits = [h(12, 14, 15, 361, 20, 98, [[11, 8, 3.2], [6, 8, 2.8]], "ff"), h(15, 22, 12, 361, 15, 98, [[10, 7, 2.8]], "ff")]},
			usmash = {len = 41, chg = 2, hits = [h(7, 9, 18, 80, 30, 112, [[4, 15, 3.8], [6, 10, 3]], "fb"), h(10, 17, 13, 80, 10, 100, [[-5, 13, 3.4]], "fb")]},
			dsmash = {len = 49, iasa = 46, chg = 3, hits = [h(6, 10, 15, 25, 20, 65, [[11, 2, 2.8], [-11, 2, 2.8], [0, 3, 3]], "ff")]},
			nair = {len = 49, iasa = 42, land = 15, auto = [3, 37], hits = [h(4, 7, 12, 361, 10, 100, [[6, 5, 3.2], [0, 5, 3]], "ff"), h(8, 31, 9, 361, 0, 100, [[6, 5, 2.8], [0, 5, 2.6]], "ff")]},
			fair = {len = 59, iasa = 53, land = 22, auto = [5, 49], hits = [h(6, 8, 7, 361, 10, 100, [[7, 7, 3]], "ff"), h(16, 18, 6, 361, 10, 100, [[8, 6, 3]], "fb", {n = 1}), h(24, 26, 6, 361, 10, 100, [[8, 7, 3]], "ff", {n = 2}), h(33, 35, 5, 361, 10, 100, [[8, 6, 3]], "fb", {n = 3})]},
			bair = {len = 39, iasa = 38, land = 20, auto = [3, 24], hits = [h(4, 7, 15, 361, 0, 100, [[-10, 6, 3], [-5, 6, 2.6]], "fb"), h(8, 19, 9, 361, 0, 100, [[-9, 6, 2.6]], "fb")]},
			uair = {len = 39, iasa = 36, land = 18, auto = [2, 26], hits = [h(8, 9, 5, 90, 0, 100, [[2, 14, 3.4]], "ff", {set = 40.0}), h(11, 14, 13, 85, 40, 116, [[1, 15, 3.8]], "fb", {n = 1})]},
			dair = {len = 49, iasa = 45, land = 18, auto = [4, 35], twirl = true, hits = [h(5, 7, 3, 290, 0, 100, [[2, -1, 3.2], [1, 3, 3]], "ff", {set = 30.0}), h(8, 10, 3, 290, 0, 100, [[2, -1, 3.2], [1, 3, 3]], "fb", {n = 1, set = 30.0}), h(11, 13, 3, 290, 0, 100, [[2, -1, 3.2], [1, 3, 3]], "ff", {n = 2, set = 30.0}), h(14, 16, 3, 290, 0, 100, [[2, -1, 3.2], [1, 3, 3]], "fb", {n = 3, set = 30.0}), h(17, 19, 3, 290, 0, 100, [[2, -1, 3.2], [1, 3, 3]], "ff", {n = 4, set = 30.0}), h(20, 24, 3, 290, 20, 60, [[2, -1, 3.2], [1, 3, 3]], "fb", {n = 5})]},
			grab = {len = 30, reach = 9.5}, dgrab = {len = 40, reach = 12},
			fthrow = {len = 33, rel = 13, d = 7, ang = 45, base = 45, grow = 90}, bthrow = {len = 35, rel = 14, d = 8, ang = 128, base = 60, grow = 75},
			uthrow = {len = 33, rel = 9, d = 7, ang = 90, base = 70, grow = 105}, dthrow = {len = 43, rel = 33, d = 6, ang = 100, base = 65, grow = 55},
			nb = {len = 33, name = "Dart", script = "dart", fire = 8, land = 0, hits = []},
			sb = {len = 58, name = "Streak", script = "streak", land = 20, helpless = true, hits = [h(18, 22, 7, 80, 60, 60, [[0, 6, 4.2]], "body", {fx = "zap"})]},
			ub = {len = 92, name = "Comet", script = "comet", land = 24, helpless = true, ledge = true, hits = [h(43, 72, 14, 80, 60, 60, [[0, 6, 4.6]], "body", {fx = "fire"})]},
			db = {len = 19, name = "Burst", script = "burst", land = 0, hits = [h(1, 1, 5, 0, 0, 100, [[0, 6, 7.4]], "body", {set = 80.0, fx = "zap"})]}},
		words = {nb = "A quick dart. It stings without stopping anybody.", sb = "Flash through them. Press B again to stop short.", ub = "Charge up, then fly wherever the stick points.", db = "Hits on frame one, sends shots back, and a jump cancels it."}}

# Slow, enormous, and only needs to be right twice.
static func brick() -> Dictionary:
	return {id = "brick", name = "BRICK", line = "Two good hits is all it takes",
		about = "The heaviest one here. Slow to start, hard to stop, and armor on the big swings.",
		h = 16.5, w = 4.2, weight = 116, walk = 1.15, dash = 1.55, run = 1.55, dash_len = 14, squat = 5, jump = 3.0, short = 1.9, hop_x = 0.8, air_jump = 2.8, jumps = 1,
		grav = 0.13, fall = 2.0, fast = 2.6, drift = 0.055, air = 0.8, air_stop = 0.02, stop = 0.07, land = 5, wall = false, shield = 9.0,
		moves = {
			jab1 = {len = 28, iasa = 24, next = "jab2", hits = [h(5, 7, 6, 60, 10, 70, [[13, 10, 3.2], [7, 10, 3]], "hf")]},
			jab2 = {len = 32, hits = [h(6, 8, 8, 60, 40, 80, [[13, 12, 3.6], [7, 11, 3]], "hb")]},
			dash = {len = 42, iasa = 38, slide = true, hits = [h(9, 13, 12, 70, 35, 80, [[8, 8, 5]], "body"), h(14, 22, 9, 70, 20, 80, [[8, 8, 4]], "body")]},
			ftilt = {len = 38, aim = true, hits = [h(9, 12, 13, 361, 20, 90, [[16, 9, 3.6], [10, 9, 3.2]], "hf")]},
			utilt = {len = 42, hits = [h(8, 11, 12, 100, 40, 90, [[8, 17, 4]], "hf"), h(12, 15, 12, 95, 40, 90, [[-2, 21, 4.4]], "hf")]},
			dtilt = {len = 34, hits = [h(8, 11, 11, 60, 30, 70, [[15, 3, 3.4], [9, 3, 3]], "hf")]},
			fsmash = {len = 58, chg = 13, lunge = 0.7, armor = [17, 24], hits = [h(23, 26, 22, 361, 30, 100, [[17, 10, 5], [10, 10, 4.2]], "hf", {fx = "heavy"})]},
			usmash = {len = 54, chg = 8, hits = [h(15, 19, 19, 88, 35, 95, [[0, 23, 5.6], [0, 17, 4.6]], "both", {fx = "heavy"})]},
			dsmash = {len = 60, chg = 8, hits = [h(16, 20, 18, 75, 30, 90, [[13, 3, 4.6], [-13, 3, 4.6], [0, 4, 4]], "both", {fx = "heavy"})]},
			nair = {len = 44, land = 24, auto = [5, 34], hits = [h(8, 22, 11, 361, 20, 90, [[9, 8, 4], [-9, 8, 4], [0, 8, 4]], "both")]},
			fair = {len = 54, land = 32, auto = [8, 44], hits = [h(17, 20, 17, 361, 25, 92, [[13, 13, 4.4], [8, 13, 3.6]], "hf", {fx = "heavy"}), h(21, 23, 17, 280, 20, 90, [[11, 3, 4.2]], "hf", {fx = "heavy"})]},
			bair = {len = 36, land = 20, auto = [4, 24], hits = [h(7, 10, 13, 361, 20, 100, [[-14, 7, 3.6], [-8, 7, 3.2]], "fb"), h(11, 17, 9, 361, 10, 90, [[-13, 7, 3]], "fb")]},
			uair = {len = 38, land = 22, auto = [5, 28], hits = [h(7, 12, 14, 80, 30, 95, [[4, 20, 4.6], [-4, 20, 4]], "head")]},
			dair = {len = 56, land = 34, auto = [6, 46], hits = [h(18, 22, 18, 270, 30, 90, [[2, -3, 4.8], [1, 3, 4]], "ff", {fx = "heavy"})]},
			grab = {len = 34, reach = 13}, dgrab = {len = 44, reach = 16},
			fthrow = {len = 40, rel = 18, d = 11, ang = 42, base = 60, grow = 75}, bthrow = {len = 40, rel = 18, d = 12, ang = 135, base = 65, grow = 72},
			uthrow = {len = 38, rel = 18, d = 10, ang = 90, base = 75, grow = 65}, dthrow = {len = 44, rel = 24, d = 8, ang = 70, base = 70, grow = 40},
			nb = {len = 62, name = "Haymaker", script = "haymaker", land = 28, armor = [10, 20], hits = [h(18, 21, 10, 361, 40, 88, [[16, 10, 5.2], [9, 10, 4.4]], "hf", {fx = "heavy"})]},
			sb = {len = 60, name = "Ram", script = "ram", land = 26, armor = [8, 34], hits = [h(12, 36, 13, 50, 50, 70, [[7, 9, 5]], "head", {fx = "heavy"})]},
			ub = {len = 76, name = "Cyclone", script = "cyclone", land = 34, helpless = true, ledge = true, twirl = true, armor = [1, 8], hits = [h(6, 10, 7, 80, 30, 70, [[11, 10, 4], [-11, 10, 4], [0, 9, 5]], "both"), h(18, 22, 4, 70, 30, 60, [[11, 10, 4], [-11, 10, 4]], "both", {n = 1}), h(30, 34, 4, 70, 30, 60, [[11, 10, 4], [-11, 10, 4]], "both", {n = 2}), h(42, 46, 5, 60, 50, 80, [[11, 10, 4.4], [-11, 10, 4.4]], "both", {n = 3})]},
			db = {len = 58, name = "Quake", script = "quake", land = 30, hits = [h(20, 24, 13, 85, 60, 55, [[8, 1, 5], [18, 1, 5], [-8, 1, 5], [-18, 1, 5]], "both", {fx = "heavy", only = "ground"})]}},
		words = {nb = "Press to wind up, press again to let go. Shield keeps the wind-up for later.", sb = "Runs straight through weak hits.", ub = "A rising spin. On the ground it slides instead.", db = "Shakes everybody standing on the floor. In the air it drops you like an anvil."}}

# The sword reaches further than any arm, and the tip hurts most.
static func sable() -> Dictionary:
	var s := func (a: int, b: int, d: float, ang: float, base: float, grow: float, x: float, y: float, reach := 1.0, more := {}) -> Dictionary:
		# Tip first: the first circle that touches is the one that counts.
		var out := h(a, b, d, ang, base, grow, [[x, y, 2.6], [x * 0.72, lerpf(8.0, y, 0.72), 2.4], [x * 0.45, lerpf(8.0, y, 0.45), 2.2]], "sword", {fx = "slash", tip = 1.3 * reach})
		for k in more: out[String(k)] = more[k]
		return out
	return {id = "sable", name = "SABLE", line = "Stay at the end of the blade",
		about = "Long reach, no projectiles. Hits made with the tip of the sword are a third stronger.",
		h = 14.5, w = 3.1, weight = 87, walk = 1.6, dash = 1.75, run = 1.8, dash_len = 15, squat = 4, jump = 2.4, short = 1.5, hop_x = 0.9, air_jump = 2.1, jumps = 1,
		grav = 0.085, fall = 2.2, fast = 2.5, drift = 0.05, air = 0.9, air_stop = 0.005, stop = 0.06, land = 4, wall = false, shield = 7.8,
		moves = {
			jab1 = {len = 26, iasa = 20, next = "jab2", hits = [s.call(4, 7, 5.0, 361.0, 20.0, 50.0, 15.0, 11.0)]},
			jab2 = {len = 28, hits = [s.call(5, 8, 6.0, 361.0, 25.0, 60.0, 15.0, 7.0)]},
			dash = {len = 49, iasa = 40, slide = true, hits = [s.call(12, 15, 11.0, 65.0, 40.0, 70.0, 16.0, 7.0)]},
			ftilt = {len = 35, aim = true, hits = [s.call(7, 8, 10.0, 361.0, 30.0, 70.0, 12.0, 3.0), s.call(9, 10, 10.0, 361.0, 30.0, 70.0, 17.0, 11.0)]},
			utilt = {len = 36, iasa = 32, hits = [s.call(6, 7, 10.0, 100.0, 40.0, 90.0, 13.0, 12.0), s.call(8, 10, 10.0, 95.0, 40.0, 90.0, 3.0, 23.0), s.call(11, 12, 9.0, 80.0, 40.0, 90.0, -11.0, 14.0)]},
			dtilt = {len = 34, iasa = 20, hits = [s.call(7, 9, 9.0, 30.0, 25.0, 50.0, 18.0, 2.0)]},
			fsmash = {len = 47, chg = 4, lunge = 0.5, hits = [s.call(10, 11, 15.0, 361.0, 40.0, 70.0, 8.0, 22.0), s.call(12, 13, 15.0, 361.0, 50.0, 72.0, 18.0, 8.0)]},
			usmash = {len = 54, iasa = 46, chg = 6, hits = [s.call(13, 17, 15.0, 88.0, 45.0, 85.0, 2.0, 25.0)]},
			dsmash = {len = 61, chg = 3, hits = [s.call(6, 8, 13.0, 65.0, 35.0, 70.0, 16.0, 2.0), s.call(21, 23, 14.0, 65.0, 40.0, 70.0, -16.0, 2.0, 1.0, {n = 1})]},
			nair = {len = 49, land = 15, auto = [6, 24], hits = [s.call(6, 7, 5.0, 60.0, 20.0, 40.0, 14.0, 9.0), s.call(15, 21, 9.0, 361.0, 30.0, 70.0, 14.0, 6.0, 1.0, {n = 1}), s.call(17, 21, 9.0, 361.0, 30.0, 70.0, -13.0, 8.0, 1.0, {n = 1})]},
			fair = {len = 33, iasa = 30, land = 15, auto = [4, 27], hits = [s.call(4, 5, 11.0, 361.0, 30.0, 72.0, 9.0, 20.0), s.call(6, 7, 11.0, 361.0, 30.0, 72.0, 15.0, 7.0)]},
			bair = {len = 39, iasa = 35, land = 24, auto = [6, 32], hits = [s.call(7, 11, 12.0, 361.0, 25.0, 80.0, -16.0, 8.0)]},
			uair = {len = 45, iasa = 40, land = 15, auto = [5, 27], hits = [s.call(5, 6, 11.0, 80.0, 25.0, 70.0, 12.0, 18.0), s.call(7, 8, 11.0, 80.0, 25.0, 70.0, 0.0, 24.0), s.call(9, 9, 10.0, 80.0, 25.0, 70.0, -11.0, 16.0)]},
			dair = {len = 59, iasa = 55, land = 32, auto = [5, 48], hits = [s.call(6, 7, 12.0, 270.0, 30.0, 80.0, 11.0, -3.0), s.call(8, 9, 12.0, 270.0, 30.0, 80.0, 0.0, -9.0)]},
			grab = {len = 30, reach = 12.5}, dgrab = {len = 40, reach = 15},
			fthrow = {len = 33, rel = 14, d = 4, ang = 50, base = 70, grow = 45}, bthrow = {len = 33, rel = 8, d = 4, ang = 125, base = 70, grow = 45},
			uthrow = {len = 43, rel = 12, d = 4, ang = 93, base = 70, grow = 60}, dthrow = {len = 43, rel = 18, d = 5, ang = 110, base = 60, grow = 45},
			nb = {len = 48, name = "Breaker", script = "breaker", chg = 16, land = 24, hits = [s.call(18, 21, 9.0, 361.0, 30.0, 80.0, 19.0, 9.0, 1.0, {shield = 30.0})]},
			sb = {len = 30, name = "Four Cuts", script = "cuts", land = 15, hits = [s.call(6, 9, 5.0, 361.0, 20.0, 35.0, 14.0, 10.0)]},
			ub = {len = 40, name = "Rising Edge", script = "rising", land = 34, helpless = true, ledge = true, safe = [1, 5], hits = [s.call(5, 6, 13.0, 74.0, 60.0, 70.0, 11.0, 12.0), s.call(7, 10, 7.0, 74.0, 40.0, 70.0, 7.0, 20.0)]},
			db = {len = 59, name = "Answer", script = "answer", land = 0, hits = []}},
		words = {nb = "Hold it. A full one shatters a shield.", sb = "Up to four cuts, press B in time. Up or down changes them.", ub = "Straight up, untouchable for a blink.", db = "Get hit on purpose and give it straight back."}}

# Floats, waits, and fills the air with trouble.
static func juno() -> Dictionary:
	return {id = "juno", name = "JUNO", line = "The air belongs to them",
		about = "Slow to fall, with two jumps in the air. Orbs, a ring and a mine keep people away.",
		h = 14.0, w = 3.4, weight = 100, walk = 1.05, dash = 1.75, run = 1.5, dash_len = 9, squat = 3, jump = 2.1, short = 1.35, hop_x = 0.9, air_jump = 1.95, jumps = 2,
		grav = 0.066, fall = 1.4, fast = 2.3, drift = 0.045, air = 0.95, air_stop = 0.01, stop = 0.06, land = 4, wall = true, shield = 8.2,
		moves = {
			jab1 = {len = 20, iasa = 16, next = "jab2", hits = [h(3, 5, 4, 70, 10, 50, [[9, 9, 2.6], [5, 9, 2.4]], "hf")]},
			jab2 = {len = 34, hits = [h(6, 9, 8, 45, 25, 80, [[12, 9, 3.2], [7, 9, 2.8]], "both")]},
			dash = {len = 38, slide = true, hits = [h(7, 10, 10, 60, 40, 80, [[7, 7, 4]], "body"), h(11, 18, 7, 60, 30, 70, [[7, 7, 3.4]], "body")]},
			ftilt = {len = 31, aim = true, hits = [h(8, 10, 10, 361, 15, 90, [[13, 7, 2.8], [8, 7, 2.6]], "ff")]},
			utilt = {len = 40, hits = [h(14, 18, 13, 80, 45, 80, [[9, 14, 3.4], [7, 7, 3.2]], "ff")]},
			dtilt = {len = 36, hits = [h(6, 8, 12, 75, 45, 70, [[11, 1, 4.6]], "hf", {fx = "fire"})]},
			fsmash = {len = 47, chg = 6, lunge = 0.6, hits = [h(11, 14, 15, 361, 30, 90, [[13, 9, 3.6], [7, 9, 3]], "hf", {fx = "zap"})]},
			usmash = {len = 58, chg = 6, hits = [h(11, 13, 4, 90, 20, 30, [[8, 16, 4]], "hf", {fx = "fire"}), h(16, 18, 4, 90, 20, 30, [[4, 20, 4.4]], "hf", {n = 1, fx = "fire"}), h(21, 23, 4, 90, 20, 30, [[-2, 21, 4.4]], "hf", {n = 2, fx = "fire"}), h(26, 29, 8, 85, 50, 100, [[0, 20, 5]], "hf", {n = 3, fx = "fire"})]},
			dsmash = {len = 48, chg = 5, hits = [h(9, 11, 14, 70, 40, 70, [[11, 2, 3.4]], "ff"), h(17, 19, 14, 70, 40, 70, [[-11, 2, 3.4]], "ff", {n = 1})]},
			nair = {len = 40, land = 15, auto = [4, 32], hits = [h(5, 8, 13, 361, 20, 90, [[7, 6, 3.4], [0, 6, 3.2]], "ff"), h(9, 27, 9, 361, 10, 80, [[7, 6, 2.8], [0, 6, 2.8]], "ff")]},
			fair = {len = 60, land = 24, auto = [6, 50], hits = [h(6, 8, 4, 361, 10, 50, [[10, 11, 4]], "hf", {fx = "fire", set = 25.0}), h(13, 15, 4, 361, 10, 50, [[12, 9, 4]], "hf", {n = 1, fx = "fire", set = 25.0}), h(20, 22, 4, 361, 10, 50, [[13, 7, 4]], "hf", {n = 2, fx = "fire", set = 25.0}), h(27, 30, 7, 361, 35, 90, [[12, 5, 4.4]], "hf", {n = 3, fx = "fire"})]},
			bair = {len = 40, land = 15, auto = [4, 30], hits = [h(9, 12, 14, 361, 15, 105, [[-12, 8, 3.4], [-7, 8, 3]], "fb"), h(13, 18, 10, 361, 5, 90, [[-11, 8, 3]], "fb")]},
			uair = {len = 40, land = 15, auto = [4, 30], twirl = true, hits = [h(5, 7, 3, 90, 0, 100, [[1, 16, 4]], "ff", {set = 30.0}), h(9, 11, 3, 90, 0, 100, [[1, 16, 4]], "ff", {n = 1, set = 30.0}), h(13, 15, 3, 90, 0, 100, [[1, 16, 4]], "ff", {n = 2, set = 30.0}), h(18, 21, 5, 75, 40, 120, [[1, 17, 4.6]], "ff", {n = 3})]},
			dair = {len = 54, land = 20, auto = [6, 44], hits = [h(16, 21, 15, 280, 20, 90, [[2, -4, 4.4], [4, 2, 3.6]], "hf", {fx = "zap"})]},
			grab = {len = 48, reach = 18}, dgrab = {len = 58, reach = 21},
			fthrow = {len = 30, rel = 11, d = 9, ang = 45, base = 55, grow = 55}, bthrow = {len = 30, rel = 11, d = 8, ang = 135, base = 55, grow = 55},
			uthrow = {len = 40, rel = 20, d = 9, ang = 90, base = 70, grow = 60}, dthrow = {len = 40, rel = 20, d = 6, ang = 80, base = 75, grow = 40},
			nb = {len = 44, name = "Orb", script = "orb", land = 0, hits = []},
			sb = {len = 40, name = "Ring", script = "ring", fire = 14, land = 0, hits = []},
			ub = {len = 52, name = "Blink", script = "blink", land = 26, helpless = true, ledge = true, hits = [h(31, 33, 8, 80, 50, 60, [[0, 7, 6.5]], "body", {fx = "zap"})]},
			db = {len = 40, name = "Mine", script = "mine", fire = 8, land = 0, hits = []}},
		words = {nb = "Hold to grow it, shield to keep it, press again to throw it.", sb = "Flies out and comes back, and hits both ways.", ub = "Gone, and somewhere else. Point the stick.", db = "Drops a mine. Stand in the blast and it lifts you too."}}
