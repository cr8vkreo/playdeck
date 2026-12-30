extends RefCounted
# Every move with the ball. Sideways counts from the hand that has it (1) to
# the other one (-1), forward is where he faces, in metres and sixtieths.
#   path  [frame, side, height, forward]   height 0.12 is the floor
#   body  [frame, lean, twist, dip, bow]   what the body does with it
#   go    [frame, side, forward, speed]    the push: which way and how fast
#   next  from here on another move may follow; swap: it ends in the other hand
const FLOOR := 0.121
# How much longer everything takes than it was written down: a crossover is half a second's work, not a twitch.
const SLOW := 1.75
const LUNGE := 0.68            # and how much of the written push is used
static var ALL := paced()
static func paced() -> Dictionary:
	var out := {}
	for m: String in BASE:
		var k: Dictionary = BASE[m].duplicate(true); k.len = int(round(k.len * SLOW)); k.next = int(round(k.next * SLOW)); k.bite = int(round(k.bite * SLOW)); k.go[0] = int(round(k.go[0] * 1.25)); k.go[3] *= LUNGE
		for r: Array in k.path: r[0] = r[0] * SLOW
		for r: Array in k.body: r[0] = r[0] * SLOW
		out[m] = k
	return out
# What each of them does when he sizes somebody up: R2 and a flick from a stand goes through it, one after the other.
const OWN := {vale = ["legs", "yoyo", "size", "cross"], mori = ["size", "cross", "inout", "legs"], monroe = ["hesi", "legs", "size"], cruz = ["size", "legs", "hesi"], crowe = ["size", "inout", "legs"], osei = ["size", "cross"], reyes = ["legs", "size", "around"], duarte = ["size", "legs", "cross"], booker = ["size", "cross"], stahl = ["size", "hesi"]}
const BASE := {
	# From the triple threat: the ball stays at the hip, only the free foot goes.
	jab = {name = "JAB STEP", len = 24, next = 12, style = 4, bite = 8, shake = 0.46, cost = 0.003, show = 0.12, keep = true, held = true, freeze = true,
		path = [[0, 0.24, 1.02, 0.24], [7, 0.34, 0.92, 0.34], [14, 0.34, 0.92, 0.34], [24, 0.24, 1.02, 0.24]],
		body = [[0, 0, 0, 0.05, 0.06], [7, 0.20, 0.22, 0.13, 0.20], [13, 0.20, 0.22, 0.13, 0.20], [24, 0, 0, 0.05, 0.06]], go = [6, 0.0, 0.0, 0.0]},
	cross = {name = "CROSSOVER", len = 21, next = 13, swap = true, style = 8, bite = 9, shake = 0.62, cost = 0.012, show = 0.55,
		path = [[0, 0.42, 0.74, 0.24], [5, 0.60, 0.60, 0.32], [10, 0.06, 0.121, 0.56], [15, -0.50, 0.46, 0.36], [21, -0.44, 0.72, 0.24]],
		body = [[0, 0, 0, 0.05, 0.05], [5, 0.36, 0.30, 0.20, 0.20], [12, -0.32, -0.30, 0.23, 0.22], [21, -0.10, -0.04, 0.09, 0.08]], go = [8, -1.0, 0.25, 3.7]},
	power = {name = "KILLER CROSSOVER", len = 25, next = 17, swap = true, style = 14, bite = 11, shake = 0.86, cost = 0.024, show = 0.75,
		path = [[0, 0.42, 0.72, 0.24], [7, 0.80, 0.58, 0.32], [13, -0.02, 0.121, 0.62], [18, -0.62, 0.42, 0.38], [25, -0.46, 0.70, 0.26]],
		body = [[0, 0, 0, 0.06, 0.06], [7, 0.52, 0.44, 0.27, 0.26], [14, -0.46, -0.42, 0.30, 0.28], [25, -0.14, -0.05, 0.11, 0.10]], go = [11, -1.0, 0.45, 5.4]},
	# The stick held to a side: one long one to get room, with the ball or across.
	escape = {name = "ESCAPE", len = 28, next = 19, swap = true, style = 12, bite = 10, shake = 0.70, cost = 0.022, show = 0.50, far = true,
		path = [[0, 0.42, 0.72, 0.24], [6, 0.66, 0.58, 0.30], [12, -0.04, 0.121, 0.56], [18, -0.60, 0.46, 0.30], [28, -0.46, 0.76, 0.22]],
		body = [[0, 0, 0, 0.06, 0.06], [6, 0.40, 0.34, 0.24, 0.22], [13, -0.44, -0.36, 0.28, 0.22], [28, -0.08, -0.04, 0.08, 0.06]], go = [9, -1.0, -0.12, 6.2]},
	escape_out = {name = "ESCAPE", len = 27, next = 18, style = 12, bite = 10, shake = 0.62, cost = 0.022, show = 0.45, far = true,
		path = [[0, 0.42, 0.74, 0.24], [6, 0.22, 0.66, 0.34], [12, 0.62, 0.121, 0.36], [18, 0.62, 0.60, 0.26], [27, 0.44, 0.78, 0.22]],
		body = [[0, 0, 0, 0.06, 0.06], [6, -0.36, -0.28, 0.24, 0.20], [13, 0.42, 0.30, 0.26, 0.20], [27, 0.06, 0.02, 0.08, 0.06]], go = [9, 1.0, -0.12, 6.0]},
	legs = {name = "BETWEEN THE LEGS", len = 23, next = 14, swap = true, style = 11, bite = 11, shake = 0.55, cost = 0.013, show = 0.35, split = true,
		path = [[0, 0.40, 0.76, 0.18], [5, 0.38, 0.60, 0.28], [11, 0.0, 0.121, 0.04], [17, -0.40, 0.50, -0.10], [23, -0.42, 0.72, 0.18]],
		body = [[0, 0, 0, 0, 0], [6, 0.14, 0.30, 0.22, 0.20], [14, -0.18, -0.30, 0.23, 0.20], [23, 0, 0, 0.07, 0.06]], go = [10, -0.55, -0.15, 2.4]},
	back = {name = "BEHIND THE BACK", len = 24, next = 16, swap = true, style = 13, bite = 11, shake = 0.66, cost = 0.015, show = 0.25,
		path = [[0, 0.40, 0.80, 0.14], [5, 0.44, 0.84, -0.16], [10, 0.10, 0.62, -0.32], [14, -0.24, 0.121, -0.12], [19, -0.42, 0.62, 0.12], [24, -0.40, 0.80, 0.18]],
		body = [[0, 0, 0, 0, 0], [6, 0.16, -0.38, 0.07, 0.04], [14, -0.22, 0.30, 0.10, 0.06], [24, 0, 0, 0.02, 0.02]], go = [11, -0.9, 0.35, 4.0]},
	wrap = {name = "WRAPAROUND", len = 27, next = 18, swap = true, style = 18, bite = 12, shake = 0.82, cost = 0.024, show = 0.35,
		path = [[0, 0.40, 0.82, 0.16], [5, 0.48, 0.92, -0.12], [11, 0.06, 0.88, -0.36], [16, -0.42, 0.70, -0.10], [20, -0.52, 0.121, 0.24], [27, -0.42, 0.82, 0.22]],
		body = [[0, 0, 0, 0, 0], [7, 0.24, -0.55, 0.12, 0.05], [17, -0.32, 0.45, 0.14, 0.08], [27, 0, 0, 0.02, 0.02]], go = [12, -0.8, 0.75, 5.6]},
	hesi = {name = "HESITATION", len = 22, next = 14, style = 8, bite = 9, shake = 0.52, cost = 0.008, show = 0.45, freeze = true,
		path = [[0, 0.42, 0.84, 0.24], [7, 0.48, 1.08, 0.26], [12, 0.48, 1.10, 0.28], [17, 0.46, 0.121, 0.36], [22, 0.40, 0.80, 0.22]],
		body = [[0, 0, 0, 0, 0], [8, 0.05, 0.10, -0.05, -0.10], [13, 0.05, 0.10, -0.04, -0.10], [22, 0, 0, 0.10, 0.12]], go = [14, 0.15, 1.0, 3.6]},
	hang = {name = "HANG TIME HESI", len = 30, next = 19, style = 14, bite = 13, shake = 0.80, cost = 0.018, show = 0.55, freeze = true,
		path = [[0, 0.42, 0.86, 0.24], [8, 0.52, 1.20, 0.22], [16, 0.52, 1.24, 0.26], [22, 0.48, 0.121, 0.44], [30, 0.40, 0.76, 0.26]],
		body = [[0, 0, 0, 0, 0], [9, 0.10, 0.16, -0.08, -0.16], [16, 0.10, 0.16, -0.06, -0.14], [21, 0, -0.08, 0.20, 0.24], [28, 0, 0, 0.08, 0.10]], go = [18, 0.10, 1.0, 5.8]},
	inout = {name = "IN AND OUT", len = 22, next = 14, style = 10, bite = 9, shake = 0.70, cost = 0.013, show = 0.45,
		path = [[0, 0.42, 0.74, 0.26], [6, 0.10, 0.62, 0.42], [9, 0.14, 0.54, 0.44], [14, 0.54, 0.121, 0.44], [22, 0.44, 0.74, 0.26]],
		body = [[0, 0, 0, 0.05, 0.05], [7, -0.32, -0.34, 0.21, 0.20], [14, 0.28, 0.24, 0.20, 0.18], [22, 0, 0, 0.08, 0.08]], go = [10, 0.75, 0.7, 4.6]},
	size = {name = "SIZE UP", len = 24, next = 13, style = 6, bite = 12, shake = 0.34, cost = 0.005, show = 0.40, keep = true,
		path = [[0, 0.40, 0.76, 0.20], [5, 0.44, 0.121, 0.30], [10, 0.30, 0.62, 0.34], [14, 0.36, 0.121, 0.34], [19, 0.42, 0.66, 0.26], [24, 0.40, 0.78, 0.20]],
		body = [[0, 0, 0, 0, 0], [6, -0.14, -0.14, 0.14, 0.08], [12, 0.16, 0.18, 0.15, 0.08], [18, -0.10, -0.10, 0.14, 0.06], [24, 0, 0, 0.05, 0.02]], go = [6, 0.0, 0.4, 1.0]},
	retreat = {name = "SNATCH BACK", len = 24, next = 15, style = 11, bite = 8, shake = 0.72, cost = 0.017, show = 0.20,
		path = [[0, 0.40, 0.78, 0.26], [5, 0.40, 0.121, 0.44], [11, 0.32, 0.66, 0.16], [17, 0.36, 0.121, 0.08], [24, 0.40, 0.80, 0.18]],
		body = [[0, 0, 0, 0, 0.10], [6, 0, 0.12, 0.18, 0.18], [13, 0, -0.08, 0.10, -0.18], [24, 0, 0, 0.02, 0]], go = [5, 0.0, -1.0, 5.0]},
	spin = {name = "SPIN MOVE", len = 30, next = 24, swap = true, style = 16, bite = 13, shake = 0.78, cost = 0.024, show = 0.10, turn = 1.0,
		path = [[0, 0.40, 0.74, 0.18], [6, 0.48, 0.121, 0.28], [12, 0.48, 0.66, 0.20], [19, 0.46, 0.76, 0.24], [25, -0.30, 0.121, 0.52], [30, -0.42, 0.78, 0.24]],
		body = [[0, 0, 0, 0.04, 0.04], [10, 0.10, 0, 0.20, 0.14], [20, -0.08, 0, 0.18, 0.12], [30, 0, 0, 0.04, 0.04]], go = [8, -0.65, 0.8, 5.0]},
	half = {name = "HALF SPIN", len = 28, next = 20, style = 13, bite = 11, shake = 0.74, cost = 0.017, show = 0.15, turn = 0.42,
		path = [[0, 0.40, 0.76, 0.18], [6, 0.38, 0.121, 0.26], [12, 0.36, 0.74, 0.16], [19, 0.40, 0.121, 0.28], [28, 0.40, 0.80, 0.20]],
		body = [[0, 0, 0, 0.04, 0.04], [9, 0.14, 0, 0.18, 0.10], [18, -0.18, 0, 0.15, 0.08], [28, 0, 0, 0.04, 0.04]], go = [15, 0.6, 0.75, 4.8]},
	# Out of the street book: more show, more risk, more for the lights.
	shamm = {name = "THE LEASH", len = 26, next = 19, swap = true, style = 24, bite = 13, shake = 1.0, cost = 0.024, show = 0.90, trick = true,
		path = [[0, 0.40, 0.72, 0.24], [6, 0.50, 0.121, 0.72], [12, 0.52, 0.40, 0.98], [15, 0.30, 0.42, 0.92], [20, -0.20, 0.121, 0.50], [26, -0.42, 0.78, 0.22]],
		body = [[0, 0, 0, 0, 0], [8, 0.34, 0.40, 0.24, 0.28], [14, 0.22, 0.30, 0.26, 0.30], [20, -0.34, -0.34, 0.20, 0.16], [26, 0, 0, 0.04, 0.04]], go = [14, -1.0, 0.55, 5.6]},
	yoyo = {name = "YO-YO", len = 34, next = 25, swap = true, style = 26, bite = 20, shake = 0.92, cost = 0.022, show = 0.70, trick = true,
		path = [[0, 0.40, 0.72, 0.22], [5, 0.0, 0.121, 0.72], [10, -0.40, 0.58, 0.54], [15, 0.0, 0.121, 0.74], [20, 0.42, 0.58, 0.54], [26, 0.0, 0.121, 0.72], [34, -0.42, 0.78, 0.22]],
		body = [[0, 0, 0, 0, 0], [6, -0.24, -0.24, 0.18, 0.10], [14, 0.26, 0.26, 0.20, 0.10], [24, -0.36, -0.34, 0.22, 0.14], [34, 0, 0, 0.04, 0.04]], go = [22, -1.0, 0.4, 5.2]},
	around = {name = "AROUND THE WORLD", len = 38, next = 29, style = 30, bite = 22, shake = 0.80, cost = 0.020, show = 0.60, trick = true, freeze = true,
		path = [[0, 0.40, 0.84, 0.20], [6, 0.42, 1.00, -0.18], [12, -0.14, 0.96, -0.32], [18, -0.44, 0.98, 0.08], [24, -0.04, 1.02, 0.40], [30, 0.40, 0.80, 0.30], [34, 0.44, 0.121, 0.34], [38, 0.42, 0.74, 0.24]],
		body = [[0, 0, 0, 0, 0], [8, 0.10, -0.34, 0.02, -0.04], [17, -0.12, 0.40, 0.02, -0.04], [28, 0.08, 0, 0.08, 0.06], [38, 0, 0, 0.05, 0.04]], go = [31, 0.2, 1.0, 4.6]},
	nutmeg = {name = "NUTMEG", len = 34, next = 30, swap = true, style = 45, bite = 14, shake = 1.15, cost = 0.026, show = 1.0, trick = true, nut = true,
		path = [[0, 0.40, 0.70, 0.26], [6, 0.30, 0.60, 0.34], [13, 0.05, 0.121, 0.95], [22, -0.10, 0.52, 1.75], [28, -0.34, 0.121, 1.00], [34, -0.40, 0.74, 0.30]],
		body = [[0, 0, 0, 0, 0], [8, 0.20, 0.30, 0.26, 0.24], [16, -0.36, -0.40, 0.22, 0.18], [34, 0, 0, 0.06, 0.06]], go = [11, -0.55, 1.0, 6.2]}}

static func at(rows: Array, t: float) -> Array:
	var n := rows.size()
	if t <= rows[0][0]: return rows[0]
	for k in range(1, n):
		if t <= rows[k][0]:
			var a: Array = rows[k - 1]; var b: Array = rows[k]; var s: float = (t - a[0]) / (b[0] - a[0]); var out: Array = [t]
			for c in range(1, a.size()): out.append(lerpf(a[c], b[c], s))
			return out
	return rows[-1]
static func smooth(rows: Array, t: float) -> Array:
	for k in range(1, rows.size()):
		if t <= rows[k][0]:
			var a: Array = rows[k - 1]; var b: Array = rows[k]; var s := clampf((t - a[0]) / (b[0] - a[0]), 0, 1); s = s * s * (3.0 - 2.0 * s); var out: Array = [t]
			for c in range(1, a.size()): out.append(lerpf(a[c], b[c], s))
			return out
	return rows[-1]
# The ball falls faster and faster, and slows on its way up.
static func ball(rows: Array, t: float) -> Vector3:
	if t <= rows[0][0]: return Vector3(rows[0][1], rows[0][2], rows[0][3])
	for k in range(1, rows.size()):
		if t <= rows[k][0]:
			var a: Array = rows[k - 1]; var b: Array = rows[k]; var s: float = (t - a[0]) / (b[0] - a[0]); var h := s * s * (3.0 - 2.0 * s)
			if b[2] <= FLOOR + 0.001: h = pow(s, 1.55)
			elif a[2] <= FLOOR + 0.001: h = 1.0 - pow(1.0 - s, 1.55)
			var f := s if a[2] <= FLOOR + 0.001 or b[2] <= FLOOR + 0.001 else s * s * (3.0 - 2.0 * s)
			return Vector3(lerpf(a[1], b[1], f), lerpf(a[2], b[2], h), lerpf(a[3], b[3], f))
	return Vector3(rows[-1][1], rows[-1][2], rows[-1][3])
# Which move a flick asks for. up: to the hoop, off: to the empty hand.
static func pick(up: float, off: float, sweep: float, turbo: bool, street: bool, close: bool, still := false) -> String:
	if absf(sweep) > 2.8: return "spin"
	if absf(sweep) > 1.4: return "half"
	var a := rad_to_deg(atan2(off, up))        # 0 the hoop, 90 the other hand, 180 back, -90 the ball hand
	if street:
		if absf(a) < 45: return "nutmeg" if close else "shamm"
		if a >= 45 and a < 135: return "yoyo"
		if a <= -45 and a > -135: return "shamm"
		return "around"
	if turbo and still and absf(a) < 150: return "own"      # his own size-up
	if absf(a) <= 28: return "inout" if turbo else "size"
	if a > 28 and a <= 62: return "inout"
	if a > 62 and a <= 112: return "power" if turbo else "cross"
	if a > 112 and a <= 152: return "wrap" if turbo else "legs"
	if a > 152 or a <= -152: return "retreat" if turbo else "back"
	if a < -112: return "retreat"
	return "hang" if turbo else "hesi"
