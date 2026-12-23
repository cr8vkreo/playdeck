extends RefCounted
# The fighters: how they move, and every attack frame by frame.
# Lengths are in units (a fighter is 12 to 17 tall), speeds in units per frame,
# 60 frames a second. A move is
#   len    frames until it is over          iasa  first frame it can be cut short
#   hits   what it hits with, see h()       land  landing lag of an aerial
#   auto   [a, b]: landing before a or after b costs nothing extra
#   chg    the frame a smash holds on while it is charged
const ORDER := ["kite", "brick", "sable", "juno", "pepper", "mako", "wren", "pip"]

# From frame a to b: damage, angle (361 picks one by strength), base knockback,
# growth, the circles [x forward, y, radius], the limb that carries it, and
#   n = a new number hits again, set = fixed knockback, fx = look and sound,
#   shield = extra shield damage, only = "ground" / "air", through = shields do
#   not stop it, drink = percent it heals
static func h(a: int, b: int, d: float, ang: float, base: float, grow: float, at: Array, limb := "hf", more := {}) -> Dictionary:
	var out := {a = a, b = b, d = d, ang = ang, base = base, grow = grow, at = at, limb = limb, n = 0, set = 0.0, fx = "hit", shield = 0.0, only = ""}
	for k in more: out[String(k)] = more[k]
	return out

static func ride(names: Dictionary) -> Dictionary: return names

static var made := {}
static func of(id: String) -> Dictionary:
	if made.is_empty(): made = {kite = kite(), brick = brick(), sable = sable(), juno = juno(), pepper = pepper(), mako = mako(), wren = wren(), pip = pip()}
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

# Good at everything, best at nothing, and very hot.
static func pepper() -> Dictionary:
	return {id = "pepper", name = "PEPPER", line = "A bit of everything, served hot",
		about = "No weak spots and nothing hard to learn. Eat a chilli when there is time: for ten seconds everything hits harder.",
		h = 14.0, w = 3.2, weight = 98, walk = 1.3, dash = 1.75, run = 1.8, dash_len = 13, squat = 4, jump = 2.65, short = 1.6, hop_x = 0.9, air_jump = 2.5, jumps = 1,
		grav = 0.105, fall = 1.9, fast = 2.6, drift = 0.055, air = 0.95, air_stop = 0.012, stop = 0.065, land = 4, wall = true, shield = 8.0,
		moves = {
			jab1 = {len = 20, iasa = 16, next = "jab2", hits = [h(2, 4, 4, 65, 5, 50, [[9, 9, 2.6], [5, 9, 2.4]], "hf", {set = 20.0})]},
			jab2 = {len = 22, iasa = 18, next = "jab3", hits = [h(3, 5, 4, 65, 5, 50, [[9, 9, 2.6], [5, 9, 2.4]], "hb", {set = 20.0})]},
			jab3 = {len = 36, hits = [h(5, 8, 6, 45, 35, 80, [[12, 8, 3.0], [7, 8, 2.6]], "ff")]},
			dash = {len = 40, iasa = 36, slide = true, hits = [h(6, 9, 10, 65, 40, 75, [[8, 6, 3.6]], "both"), h(10, 18, 7, 65, 25, 70, [[8, 6, 3.0]], "both")]},
			ftilt = {len = 28, aim = true, hits = [h(6, 9, 10, 361, 10, 95, [[12, 7, 2.8], [7, 7, 2.6]], "ff")]},
			utilt = {len = 30, hits = [h(5, 12, 8, 92, 28, 115, [[5, 15, 3.4], [0, 18, 3.2]], "hf")]},
			dtilt = {len = 30, iasa = 26, hits = [h(6, 9, 9, 78, 30, 85, [[12, 2, 3.0], [7, 2, 2.6]], "fb")]},
			fsmash = {len = 46, chg = 8, lunge = 0.9, hits = [h(14, 17, 17, 361, 28, 97, [[14, 9, 4.0], [8, 9, 3.2]], "hf", {fx = "fire"})]},
			usmash = {len = 44, chg = 5, hits = [h(9, 14, 16, 88, 32, 96, [[4, 19, 4.4], [0, 15, 3.6]], "both", {fx = "fire"})]},
			dsmash = {len = 48, chg = 4, hits = [h(7, 10, 14, 60, 35, 75, [[12, 2, 3.2]], "ff"), h(15, 18, 13, 60, 35, 75, [[-12, 2, 3.2]], "ff", {n = 1})]},
			nair = {len = 44, land = 14, auto = [3, 34], hits = [h(3, 6, 12, 361, 15, 95, [[6, 6, 3.4], [0, 6, 3.2]], "ff"), h(7, 26, 8, 361, 5, 85, [[6, 6, 2.8], [0, 6, 2.8]], "ff")]},
			fair = {len = 50, land = 22, auto = [8, 42], hits = [h(14, 17, 15, 361, 25, 92, [[11, 9, 4.0], [7, 11, 3.2]], "hf", {fx = "fire"}), h(18, 20, 14, 275, 15, 90, [[9, 1, 3.8]], "hf", {fx = "fire"})]},
			bair = {len = 36, iasa = 34, land = 16, auto = [4, 26], hits = [h(6, 9, 13, 361, 12, 100, [[-11, 7, 3.2], [-6, 7, 2.8]], "fb"), h(10, 16, 8, 361, 5, 90, [[-10, 7, 2.8]], "fb")]},
			uair = {len = 36, iasa = 34, land = 14, auto = [3, 26], hits = [h(4, 9, 10, 78, 20, 95, [[5, 16, 3.4], [-3, 17, 3.4]], "fb")]},
			dair = {len = 52, land = 24, auto = [5, 40], twirl = true, hits = [h(8, 10, 3, 285, 0, 100, [[1, -1, 3.8], [0, 4, 3.4]], "both", {set = 25.0}), h(13, 15, 3, 285, 0, 100, [[1, -1, 3.8], [0, 4, 3.4]], "both", {n = 1, set = 25.0}), h(18, 20, 3, 285, 0, 100, [[1, -1, 3.8], [0, 4, 3.4]], "both", {n = 2, set = 25.0}), h(24, 27, 6, 60, 35, 90, [[1, -1, 4.4], [0, 4, 3.6]], "both", {n = 3, fx = "fire"})]},
			grab = {len = 30, reach = 11}, dgrab = {len = 40, reach = 14},
			fthrow = {len = 32, rel = 12, d = 8, ang = 45, base = 55, grow = 70}, bthrow = {len = 44, rel = 26, d = 11, ang = 135, base = 60, grow = 72},
			uthrow = {len = 36, rel = 14, d = 8, ang = 90, base = 70, grow = 72}, dthrow = {len = 36, rel = 18, d = 6, ang = 78, base = 70, grow = 45},
			nb = {len = 40, name = "Hot Potato", script = "toss", fire = 13, land = 0, hits = []},
			sb = {len = 50, name = "Sizzle", script = "sizzle", land = 22, twirl = true, hits = [h(9, 11, 3, 25, 0, 100, [[7, 8, 4.4]], "both", {set = 24.0, fx = "fire"}), h(15, 17, 3, 25, 0, 100, [[7, 8, 4.4]], "both", {n = 1, set = 24.0, fx = "fire"}), h(21, 23, 3, 25, 0, 100, [[7, 8, 4.4]], "both", {n = 2, set = 24.0, fx = "fire"}), h(28, 31, 7, 48, 45, 80, [[9, 8, 4.8]], "both", {n = 3, fx = "fire"})]},
			ub = {len = 50, name = "Geyser", script = "geyser", land = 28, helpless = true, ledge = true, safe = [3, 3], hits = [h(6, 8, 5, 88, 0, 100, [[4, 9, 4.6], [0, 4, 4.0]], "hf", {set = 135.0}), h(11, 12, 2, 88, 0, 100, [[3, 12, 4.6]], "hf", {n = 1, set = 105.0}), h(15, 16, 2, 88, 0, 100, [[3, 12, 4.6]], "hf", {n = 2, set = 90.0}), h(20, 23, 6, 75, 50, 85, [[3, 14, 5.0]], "hf", {n = 3, fx = "fire"})]},
			db = {len = 46, name = "Chilli", script = "chilli", fire = 30, land = 0, hits = []}},
		words = {nb = "Bounces along the floor until it finds somebody.", sb = "Spins forward with both mitts. In the air it carries you once.", ub = "Rides a jet of steam and takes them along.", db = "Eat a chilli. Ten seconds of a quarter more damage, if nobody stops you."}}

# Shields mean nothing in here.
static func mako() -> Dictionary:
	return {id = "mako", name = "MAKO", line = "Get close, grab hold, let go of nothing",
		about = "A wrestler. The bite and the suplex go straight through a shield, and the undertow drags people in.",
		h = 16.0, w = 4.0, weight = 110, walk = 1.2, dash = 1.7, run = 1.75, dash_len = 13, squat = 5, jump = 2.85, short = 1.8, hop_x = 0.85, air_jump = 2.6, jumps = 1,
		grav = 0.12, fall = 2.05, fast = 2.7, drift = 0.05, air = 0.85, air_stop = 0.015, stop = 0.07, land = 5, wall = false, shield = 8.7,
		moves = {
			jab1 = {len = 24, iasa = 20, next = "jab2", hits = [h(4, 6, 5, 65, 10, 55, [[12, 10, 3.0], [7, 10, 2.8]], "hf", {set = 25.0})]},
			jab2 = {len = 34, hits = [h(5, 8, 8, 55, 35, 75, [[13, 11, 3.4], [7, 10, 2.8]], "hb")]},
			dash = {len = 48, slide = true, hits = [h(8, 13, 12, 55, 45, 75, [[10, 5, 4.6]], "head"), h(14, 24, 8, 55, 30, 65, [[10, 3, 4.0]], "head")]},
			ftilt = {len = 34, aim = true, hits = [h(8, 11, 12, 361, 20, 90, [[15, 9, 3.4], [9, 9, 3.0]], "hb")]},
			utilt = {len = 34, hits = [h(7, 11, 11, 95, 35, 95, [[4, 19, 4.2], [0, 15, 3.4]], "head")]},
			dtilt = {len = 34, hits = [h(7, 10, 10, 70, 30, 70, [[14, 2, 3.4], [8, 2, 3.0]], "ff")]},
			fsmash = {len = 54, chg = 10, lunge = 0.9, hits = [h(18, 21, 20, 361, 30, 97, [[14, 11, 4.8], [8, 10, 4.0]], "both", {fx = "heavy"})]},
			usmash = {len = 50, chg = 7, hits = [h(13, 17, 18, 88, 34, 94, [[2, 21, 5.0], [0, 16, 4.2]], "head", {fx = "heavy"})]},
			dsmash = {len = 56, chg = 7, hits = [h(14, 18, 17, 40, 32, 82, [[14, 3, 4.2], [-14, 3, 4.2], [0, 4, 4.0]], "both", {fx = "heavy"})]},
			nair = {len = 46, land = 20, auto = [4, 36], hits = [h(6, 10, 12, 361, 18, 92, [[7, 8, 4.4], [-5, 8, 4.0]], "body"), h(11, 28, 8, 361, 10, 85, [[6, 8, 3.8], [-4, 8, 3.6]], "body")]},
			fair = {len = 48, land = 26, auto = [6, 40], hits = [h(12, 15, 15, 361, 22, 94, [[13, 10, 4.2], [8, 11, 3.6]], "both")]},
			bair = {len = 40, land = 20, auto = [4, 30], hits = [h(8, 12, 14, 361, 18, 98, [[-13, 8, 3.8], [-7, 8, 3.2]], "hb")]},
			uair = {len = 40, land = 20, auto = [4, 30], hits = [h(7, 12, 13, 80, 28, 94, [[3, 20, 4.4], [-3, 19, 4.0]], "both")]},
			dair = {len = 54, land = 32, auto = [6, 44], hits = [h(15, 24, 15, 275, 25, 88, [[1, -1, 5.0], [0, 4, 4.4]], "body", {fx = "heavy"})]},
			grab = {len = 30, reach = 14.5}, dgrab = {len = 40, reach = 18},
			fthrow = {len = 38, rel = 16, d = 11, ang = 40, base = 60, grow = 74}, bthrow = {len = 46, rel = 24, d = 14, ang = 135, base = 65, grow = 76},
			uthrow = {len = 40, rel = 18, d = 11, ang = 90, base = 72, grow = 74}, dthrow = {len = 44, rel = 22, d = 10, ang = 75, base = 70, grow = 45},
			nb = {len = 46, name = "Chomp", script = "chomp", land = 0, hits = [h(10, 13, 11, 60, 45, 60, [[11, 9, 4.0], [6, 9, 3.6]], "both", {fx = "heavy", through = true, drink = 6.0})]},
			sb = {len = 56, name = "Suplex", script = "suplex", land = 22, hits = []},
			suplex = {len = 50, rel = 26, d = 15, ang = 130, base = 62, grow = 76},
			ub = {len = 90, name = "Breach", script = "breach", land = 32, helpless = true, ledge = true, armor = [4, 10], hits = [h(9, 14, 12, 82, 50, 75, [[4, 12, 5.0], [2, 6, 4.6]], "head", {fx = "heavy"}), h(15, 24, 7, 80, 35, 65, [[2, 13, 4.4]], "head")]},
			db = {len = 64, name = "Undertow", script = "undertow", land = 0, armor = [6, 34], hits = [h(36, 40, 13, 82, 48, 70, [[9, 5, 5.0], [-9, 5, 5.0], [0, 6, 5.4]], "both", {fx = "heavy"})]}},
		words = {nb = "A bite no shield can stop. It heals you a little too.", sb = "Leap at them. Whoever is caught goes over backwards.", ub = "Shoots up out of nowhere. Hold down to belly flop.", db = "Pulls everybody near you closer, then lets them have it."}}

# Up there, out of reach, and aiming.
static func wren() -> Dictionary:
	return {id = "wren", name = "WREN", line = "Never fights where you want to",
		about = "Two bows and a cape of feathers. Aim the long shot, lay a snare, and glide away with two jumps in the air.",
		h = 14.2, w = 3.0, weight = 80, walk = 1.4, dash = 1.8, run = 1.85, dash_len = 12, squat = 4, jump = 2.4, short = 1.45, hop_x = 0.9, air_jump = 2.15, jumps = 2,
		grav = 0.08, fall = 1.55, fast = 2.4, drift = 0.06, air = 1.05, air_stop = 0.012, stop = 0.065, land = 4, wall = true, shield = 7.5,
		moves = {
			jab1 = {len = 20, iasa = 16, next = "jab2", hits = [h(3, 5, 3, 65, 5, 50, [[9, 9, 2.4], [5, 9, 2.2]], "hf", {set = 20.0})]},
			jab2 = {len = 30, hits = [h(5, 8, 6, 45, 30, 75, [[11, 10, 2.8], [6, 9, 2.4]], "ff")]},
			dash = {len = 38, slide = true, hits = [h(6, 9, 9, 68, 40, 75, [[9, 5, 3.2]], "ff"), h(10, 17, 6, 68, 25, 70, [[9, 5, 2.8]], "ff")]},
			ftilt = {len = 30, aim = true, hits = [h(7, 10, 9, 361, 15, 90, [[13, 7, 2.6], [8, 7, 2.4]], "fb")]},
			utilt = {len = 32, hits = [h(6, 9, 9, 95, 32, 100, [[4, 19, 3.4], [2, 13, 3.0]], "ff")]},
			dtilt = {len = 28, iasa = 25, hits = [h(6, 9, 8, 80, 32, 80, [[12, 2, 2.8], [7, 2, 2.4]], "ff")]},
			fsmash = {len = 48, chg = 8, hits = [h(15, 17, 16, 361, 25, 95, [[17, 9, 3.4], [11, 9, 3.0], [6, 9, 2.6]], "both", {fx = "slash"})]},
			usmash = {len = 46, chg = 6, hits = [h(11, 13, 5, 90, 0, 100, [[2, 18, 4.0]], "both", {set = 40.0, fx = "slash"}), h(16, 19, 12, 88, 36, 92, [[1, 21, 4.6]], "both", {n = 1, fx = "slash"})]},
			dsmash = {len = 46, chg = 4, hits = [h(8, 11, 13, 30, 32, 72, [[12, 2, 3.0], [-12, 2, 3.0], [0, 3, 3.0]], "ff")]},
			nair = {len = 42, land = 14, auto = [4, 32], twirl = true, hits = [h(5, 8, 4, 361, 0, 100, [[7, 7, 3.4], [-7, 7, 3.4]], "both", {set = 25.0, fx = "slash"}), h(12, 15, 4, 361, 0, 100, [[7, 7, 3.4], [-7, 7, 3.4]], "both", {n = 1, set = 25.0, fx = "slash"}), h(19, 22, 6, 361, 25, 90, [[8, 7, 3.6], [-8, 7, 3.6]], "both", {n = 2, fx = "slash"})]},
			fair = {len = 42, land = 18, auto = [5, 34], hits = [h(8, 11, 11, 361, 18, 92, [[12, 8, 3.2], [7, 8, 2.8]], "ff"), h(12, 16, 8, 361, 10, 85, [[11, 8, 2.8]], "ff")]},
			bair = {len = 38, land = 16, auto = [4, 28], hits = [h(7, 10, 12, 361, 14, 98, [[-12, 7, 3.0], [-7, 7, 2.6]], "fb")]},
			uair = {len = 38, land = 14, auto = [4, 28], hits = [h(6, 10, 11, 82, 24, 98, [[3, 17, 3.4], [-3, 17, 3.2]], "fb")]},
			dair = {len = 46, land = 22, auto = [6, 38], hits = [h(11, 20, 12, 285, 20, 85, [[2, -3, 3.6], [1, 2, 3.0]], "both", {fx = "slash"})]},
			grab = {len = 32, reach = 11}, dgrab = {len = 42, reach = 14},
			fthrow = {len = 32, rel = 12, d = 7, ang = 45, base = 60, grow = 60}, bthrow = {len = 34, rel = 14, d = 8, ang = 130, base = 60, grow = 66},
			uthrow = {len = 38, rel = 14, d = 7, ang = 90, base = 75, grow = 65}, dthrow = {len = 38, rel = 18, d = 6, ang = 70, base = 72, grow = 40},
			nb = {len = 34, name = "Long Shot", script = "longshot", chg = 9, fire = 12, land = 0, hits = []},
			sb = {len = 46, name = "Swoop", script = "swoop", land = 18, hits = [h(9, 28, 10, 58, 42, 72, [[6, 7, 4.2]], "body", {fx = "slash"})]},
			ub = {len = 62, name = "Updraft", script = "updraft", land = 20, helpless = true, ledge = true, hits = [h(8, 12, 6, 85, 50, 50, [[7, 9, 4.0], [-7, 9, 4.0]], "both"), h(26, 30, 6, 85, 50, 70, [[7, 9, 4.2], [-7, 9, 4.2]], "both", {n = 1})]},
			db = {len = 36, name = "Snare", script = "snare", fire = 9, land = 0, hits = []}},
		words = {nb = "Hold to draw, let go to shoot. Up and down aim it.", sb = "Dives forward and pulls up at the end.", ub = "Two beats of the wings. Steer in between.", db = "Lay one snare. Whoever steps in it is thrown up and stuck for a moment."}}

# Half the size, twice the trouble.
static func pip() -> Dictionary:
	return {id = "pip", name = "PIP", line = "Tiny, bouncy and full of volts",
		about = "Five jumps in the air and very hard to hit. Weighs next to nothing, so one clean hit is a long flight.",
		h = 10.5, w = 3.0, weight = 72, walk = 1.25, dash = 1.75, run = 1.7, dash_len = 11, squat = 3, jump = 2.2, short = 1.4, hop_x = 0.9, air_jump = 1.8, jumps = 5,
		grav = 0.078, fall = 1.55, fast = 2.3, drift = 0.05, air = 0.88, air_stop = 0.012, stop = 0.07, land = 4, wall = false, shield = 6.6,
		moves = {
			jab1 = {len = 17, iasa = 13, next = "jab2", hits = [h(2, 4, 3, 70, 0, 100, [[8, 6, 2.4], [4, 6, 2.2]], "hf", {set = 18.0})]},
			jab2 = {len = 18, iasa = 14, next = "jab3", hits = [h(2, 4, 3, 70, 0, 100, [[8, 6, 2.4], [4, 6, 2.2]], "hb", {set = 18.0})]},
			jab3 = {len = 32, hits = [h(5, 8, 5, 45, 35, 80, [[9, 6, 3.0], [5, 6, 2.6]], "both", {fx = "zap"})]},
			dash = {len = 38, iasa = 34, slide = true, hits = [h(5, 9, 9, 70, 42, 75, [[6, 5, 3.8]], "head"), h(10, 20, 6, 70, 28, 68, [[6, 4, 3.2]], "head")]},
			ftilt = {len = 26, aim = true, hits = [h(5, 8, 8, 361, 12, 92, [[10, 5, 2.6], [6, 5, 2.4]], "ff")]},
			utilt = {len = 25, hits = [h(4, 9, 7, 95, 28, 118, [[1, 13, 3.8]], "head")]},
			dtilt = {len = 24, iasa = 20, hits = [h(5, 8, 7, 30, 20, 65, [[10, 1.5, 2.6], [6, 1.5, 2.4]], "ff")]},
			fsmash = {len = 44, chg = 7, lunge = 1.0, hits = [h(12, 15, 15, 361, 27, 98, [[12, 6, 3.6], [7, 6, 3.0]], "hf", {fx = "zap"})]},
			usmash = {len = 42, chg = 5, hits = [h(9, 14, 15, 88, 32, 98, [[0, 15, 4.6]], "head", {fx = "zap"})]},
			dsmash = {len = 50, chg = 4, twirl = true, hits = [h(7, 9, 3, 80, 0, 100, [[8, 3, 3.6], [-8, 3, 3.6]], "both", {set = 25.0, fx = "zap"}), h(13, 15, 3, 80, 0, 100, [[8, 3, 3.6], [-8, 3, 3.6]], "both", {n = 1, set = 25.0, fx = "zap"}), h(20, 24, 9, 65, 40, 85, [[8, 3, 4.2], [-8, 3, 4.2]], "both", {n = 2, fx = "zap"})]},
			nair = {len = 40, land = 12, auto = [3, 32], hits = [h(4, 8, 10, 361, 14, 95, [[0, 5, 5.4]], "body", {fx = "zap"}), h(9, 24, 6, 361, 8, 85, [[0, 5, 4.6]], "body", {fx = "zap"})]},
			fair = {len = 44, land = 16, auto = [5, 36], hits = [h(6, 8, 3, 361, 0, 100, [[9, 6, 3.2]], "ff", {set = 25.0}), h(13, 15, 3, 361, 0, 100, [[9, 6, 3.2]], "fb", {n = 1, set = 25.0}), h(20, 23, 7, 361, 25, 95, [[10, 6, 3.6]], "ff", {n = 2})]},
			bair = {len = 34, land = 14, auto = [4, 26], hits = [h(6, 9, 12, 361, 14, 98, [[-9, 5, 3.4], [-5, 5, 2.8]], "fb")]},
			uair = {len = 32, land = 12, auto = [3, 24], hits = [h(4, 9, 9, 80, 24, 100, [[3, 12, 3.4], [-3, 12, 3.4]], "fb")]},
			dair = {len = 50, land = 20, auto = [5, 40], twirl = true, hits = [h(9, 11, 3, 280, 0, 100, [[0, -2, 3.8]], "both", {set = 25.0}), h(14, 16, 3, 280, 0, 100, [[0, -2, 3.8]], "both", {n = 1, set = 25.0}), h(19, 21, 3, 280, 0, 100, [[0, -2, 3.8]], "both", {n = 2, set = 25.0}), h(25, 28, 5, 280, 25, 85, [[0, -2, 4.2]], "both", {n = 3, fx = "zap"})]},
			grab = {len = 28, reach = 9}, dgrab = {len = 38, reach = 12},
			fthrow = {len = 32, rel = 12, d = 7, ang = 45, base = 55, grow = 68}, bthrow = {len = 38, rel = 18, d = 9, ang = 130, base = 60, grow = 72},
			uthrow = {len = 40, rel = 22, d = 8, ang = 90, base = 72, grow = 78}, dthrow = {len = 38, rel = 24, d = 6, ang = 80, base = 72, grow = 42},
			nb = {len = 38, name = "Spark", script = "spark", fire = 12, land = 0, hits = []},
			sb = {len = 50, name = "Rocket Fist", script = "fist", fire = 14, land = 0, hits = []},
			ub = {len = 64, name = "Booster", script = "booster", land = 22, helpless = true, ledge = true, hits = [h(8, 11, 9, 70, 50, 60, [[0, 1, 5.4]], "body", {fx = "fire"})]},
			db = {len = 40, name = "Magnet", script = "magnet", land = 0, hits = [h(4, 6, 6, 60, 45, 55, [[0, 5, 6.8]], "body", {fx = "zap"})]}},
		words = {nb = "Rolls along the floor and over the edge.", sb = "The hand flies off. Steer it with up and down.", ub = "Rockets on. Fly where the stick points.", db = "Hold it to swallow shots and heal from them."}}
