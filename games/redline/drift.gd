extends RefCounted
# Sliding, judged. The road is cut into bends; every bend has a clip point on the inside. The same judge looks at you and at whoever drives with you:
# how much angle, how fast, how close to the clip point, and whether it was one slide or three.
const Racer := preload("racer.gd")
const OPEN := 1.0 / 80.0          # bent more than this is a bend
const EDGE := 1.45                # from the edge of the road to the wall
static func bends_of(road: RefCounted) -> Array:
	var o: Array = []; var i := 0
	while i < road.n:
		var k: float = road.k[i]
		if absf(k) < OPEN: i += 1; continue
		var a := i; var top := i; var turn := 0.0
		while i < road.n and road.k[i] * k > 0.0 and absf(road.k[i]) >= OPEN:
			if absf(road.k[i]) > absf(road.k[top]): top = i
			turn += road.k[i] * road.ds; i += 1
		var way := signf(k); o.append({n = o.size() + 1, s0 = a * road.ds, s1 = i * road.ds, way = way, wide = 1.0 / absf(road.k[top]), turn = rad_to_deg(absf(turn)), clip = top * road.ds, clip_d = way * (road.half - 1.7), par = clampf(sqrt(9.4 / absf(road.k[top])), 9.0, 27.0)})
	return o
static func shape(b: Dictionary) -> String: return "HAIRPIN" if b.turn > 105.0 else "SHARP" if b.wide < 38.0 else "MIDDLE" if b.wide < 52.0 else "OPEN"
# ---- the judge of one car
class Judge extends RefCounted:
	var road: RefCounted; var bends: Array; var tell: Callable; var best := {}
	var points := 0.0; var chain := 0.0; var links := 0; var idle := 0.0; var on := false; var side := 0; var slid_for := 0.0; var longest := 0.0; var top := 0.0; var lost := 0; var near_wall := 0.0
	var at := -1; var sum := {}; var marks: Array = []; var last := {n = 0, score = 0}; var seen := {}; var faults := 0; var wall_t := 0.0; var was_s := -1.0
	func times() -> float: return minf(1.0 + links * 0.5, 8.0)
	func bend_at(s: float) -> int:
		for i in bends.size(): if s >= bends[i].s0 - 10.0 and s <= bends[i].s1 + 5.0: return i
		return -1
	func step(dt: float, c: RefCounted) -> void:
		wall_t = maxf(0.0, wall_t - dt); var a := absf(c.slip); var now: bool = a > (0.15 if on else 0.21) and c.v > 6.5 and a < 1.35 and not c.air
		if now:
			if not on: on = true; idle = 0.0; tell.call("slide", 0)
			var way := 1 if c.slip > 0.0 else -1
			if way != side:
				if side != 0 and chain > 60.0: links += 1; tell.call("link", links)
				side = way
			slid_for += dt; longest = maxf(longest, slid_for); idle = 0.0; chain += c.v * minf(a, 0.85) * 10.0 * dt; near(dt, c)
		elif on:
			idle += dt; if idle > 0.55: on = false; slid_for = 0.0
		else:
			idle += dt; if chain > 0.0 and idle > 1.5: bank()
		if a > 1.45 and c.v > 2.0: lose("SPUN", c)
		bend(dt, c)
	func near(dt: float, c: RefCounted) -> void:          # the tail close to the outer wall, without touching it
		var room: float = road.half + EDGE - absf(c.d - sin(c.turned) * Racer.LONG) - absf(cos(c.turned)) * Racer.WIDE; var outside: bool = signf(c.d - sin(c.turned) * Racer.LONG) != signf(c.slip)
		if room < 0.85 and outside and wall_t <= 0.0:
			near_wall += dt; chain += 420.0 * dt; if near_wall > 0.22: near_wall = -1.2; tell.call("edge", 0); chain += 150.0
		else: near_wall = move_toward(near_wall, 0.0, dt)
	func bank() -> void: var got := chain * times(); points += got; top = maxf(top, got); chain = 0.0; links = 0; side = 0; if got > 250.0: tell.call("bank", got)
	func close_() -> void: if chain > 0.0: bank()
	func lose(why: String, _c: RefCounted) -> void:
		if chain > 0.0 or at >= 0: tell.call("lost", why)
		faults += 1; lost += 1; chain = 0.0; links = 0; side = 0; on = false; slid_for = 0.0; idle = 9.0; if at >= 0: sum.bad = true
	func hit(how: float, c: RefCounted) -> void:
		wall_t = 1.0; if at >= 0 and how > 1.2: sum.bad = sum.get("bad", false) or how > 5.0; sum.rub = true
		if how > 3.5: lose("WALL", c)
	func bend(dt: float, c: RefCounted) -> void:
		var i := bend_at(c.s)
		if i != at:
			if at >= 0 and i != at and sum.t > 0.3: rate()
			at = i; sum = {t = 0.0, a = 0.0, on = 0.0, v = 0.0, clip = 9.0, bad = false, rub = false, breaks = 0, was = false}
		if i < 0: was_s = c.s; return
		var b: Dictionary = bends[i]; var way: float = c.slip * b.way; sum.t += dt; sum.v += c.v * dt; sum.a += clampf(way / 0.60, 0.0, 1.1) * dt; var good: bool = way > 0.17 and c.v > 6.5; sum.on += dt if good else 0.0
		if sum.was and not good: sum.breaks += 1
		sum.was = good
		if was_s >= 0.0 and road.gap(was_s, b.clip) > 0.0 and road.gap(c.s, b.clip) <= 0.0 and c.v > 5.0:
			var nose: float = c.d + sin(c.turned) * Racer.LONG * 0.8; sum.clip = absf(b.clip_d - nose - b.way * Racer.WIDE * 0.5); if good and sum.clip < 1.25: tell.call("clip", b); chain += 250.0
		was_s = c.s
	func rate() -> void:
		var b: Dictionary = bends[at]; var q := score(b); last = {n = b.n, score = q}; seen[b.n] = q; marks.append(q); var fresh: bool = q > best.get(b.n, 0); if fresh: best[b.n] = q
		tell.call("bend", [b.n, q, fresh])
	func score(b: Dictionary) -> int:
		if sum.on < 0.35: return 0
		var angle: float = clampf(sum.a / sum.t, 0.0, 1.0); var held: float = clampf(sum.on / sum.t * 1.12, 0.0, 1.0); var fast: float = clampf((sum.v / sum.t / b.par - 0.55) / 0.50, 0.0, 1.0); var line: float = clampf(1.0 - (sum.clip - 0.7) / 2.9, 0.0, 1.0)
		var q: float = 100.0 * (0.34 * angle + 0.22 * held + 0.24 * fast + 0.20 * line) - (8.0 if sum.rub else 0.0) - 7.0 * maxi(0, sum.breaks - 1); return int(roundf(clampf(q * (0.45 if sum.bad else 1.0), 0.0, 100.0)))
	func mean() -> float:
		if marks.is_empty(): return 0.0
		var t := 0.0; for q: int in marks: t += q
		return t / marks.size()
static func judge(road: RefCounted, bends: Array, tell: Callable) -> Judge: var j := Judge.new(); j.road = road; j.bends = bends; j.tell = tell; return j
