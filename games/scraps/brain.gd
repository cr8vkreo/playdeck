extends RefCounted
# A computer player. It tries a handful of moves in its head, a second ahead, and does the one that ends up nearest to where it wants to be.
const Pal := preload("pal.gd")
class Ghost extends "stage.gd":
	func cue(_k: String, _at: Vector2, _more: Variant = null) -> void: pass
	func bump(_c: Vector2i, _by: Variant) -> void: pass
	func slam(_a: Variant) -> void: pass
	func yarn(_a: Variant) -> void: pass
	func poke(_a: Variant) -> void: pass
	func crumble(_c: Vector2i) -> void: pass
	func popped(_a: Variant) -> void: pass
	func look_like(s: Variant) -> void:
		w = s.w; h = s.h; grid = s.grid; flags = s.flags; fans = s.fans; grabs = false; lifts.clear(); for l: Dictionary in s.lifts: lifts.append(l.duplicate())
	func forward(dt: float) -> void: for l: Dictionary in lifts: l.t += dt; var o := sin(l.t * 1.05) * 3.0; var n: Vector2 = l.base + (Vector2(0, o) if l.up else Vector2(o, 0)); l.d = n - l.p; l.p = n
const COPY := ["p", "v", "ground", "wall", "under", "drop", "state", "face", "pace", "early", "late", "rising", "hover", "hovers", "by_wall", "last_wall", "lock", "stun", "low", "since", "tall", "was_down"]
# [towards the goal, jump held for this long, a second press at, down at]
const MOVES := [[1, 0.0, 9.0], [1, 0.12, 9.0], [1, 0.45, 9.0], [1, 0.45, 0.55], [-1, 0.0, 9.0], [0, 0.45, 0.5], [0, 0.0, 9.0], [-1, 0.45, 9.0], [-1, 0.45, 0.40], [1, 0.45, 0.32], [0.6, 0.3, 9.0], [1, -0.18, 9.0], [1, 0.2, 0.42]]
var stage: Variant
var me: Variant
var ghost := Ghost.new(); var shade := Pal.new()
var field := PackedFloat32Array(); var rail := {}; var aim := Vector2i(-1, -1); var fresh := 0.0
var plan: Array = MOVES[0]; var t := 9.0; var again_ := 0.12; var far := 0.95
var seek := Vector2(-1, -1); var look := 0.0
var target := Vector2(-1, -1)       # set by a mini-game; else the finish
var slip := 0.0                     # how often it does something silly
var bored := 0.0; var best := 1e9; var wild := 0.0
var shy: Array = []                 # points to keep away from
var hop := false                    # wants to be on somebody's head
var grain := 0.0167; var last_spread := 9.0
# Less thinking, for games with four of them.
var quick := false:
	set(on): quick = on; again_ = 0.27 if on else 0.12; far = 0.8 if on else 0.95
func _init(s: Variant, a: Variant) -> void: stage = s; me = a; shade.stage = ghost; t = fmod(a.seat * 0.037, 0.12) + 9.0

func goal() -> Vector2:
	if target.x >= 0.0: return target
	for f: Variant in stage.foes: if f.kind == "iron" and f.dead <= 0.0: if stage.goal.x < 0.0 or absf(f.p.x - me.p.x) < 14.0: return iron(f)
	if seek.x >= 0.0: return seek
	return stage.goal
# A closed door, a wall of blocks: fetch the key, go to the door, or hit the switch.
func other_way() -> void:
	seek = Vector2(-1, -1); var g: Vector2 = stage.goal; if g.x < 0.0 or target.x >= 0.0: return
	spread(Vector2i(floori(g.x), floori(g.y))); if near(me.p) < 9000.0: return
	spread(Vector2i(floori(me.p.x), floori(me.p.y + 0.1))); var best_ := 9000.0; var have: bool = stage.pals.any(func (q: Variant) -> bool: return q.keys > 0)
	for y in stage.h: for x in stage.w:
		var c: int = stage.at(x, y); var d := 9999.0; var q := Vector2(x + 0.5, y)
		if c == 107 and not have: d = reach(Vector2i(x, y))
		elif c == 68 and have: d = minf(reach(Vector2i(x - 1, y)), reach(Vector2i(x + 1, y))); q.x += -1.0 if reach(Vector2i(x - 1, y)) < reach(Vector2i(x + 1, y)) else 1.0
		elif c == 120: d = reach(Vector2i(x, y - 1)) + 40.0; q.y -= 1.0
		if d < best_: best_ = d; seek = q
	aim = Vector2i(-1, -1)
func iron(f: Variant) -> Vector2:
	if f.phase == "stuck": return f.p + Vector2(0, 1.9)
	var side := signf(me.p.x - f.p.x) if absf(me.p.x - f.p.x) > 0.2 else 1.0; var x: float = f.p.x + side * 4.3
	if absf(x - f.home.x) > 8.5: x = f.p.x - side * 4.3
	return Vector2(x, f.home.y)
# How far every cell is from the goal, going through what is open.
func spread(c: Vector2i) -> void:
	rail.clear(); for l: Dictionary in stage.lifts: for q in range(-3, 4): for z in range(-1, 2): rail[Vector2i(floori(l.base.x) + z + (0 if l.up else q), floori(l.base.y) + (q if l.up else 0))] = true
	aim = c; fresh = 1.0; var w: int = stage.w; var h: int = stage.h; field.resize(w * h); field.fill(9999.0); c = c.clamp(Vector2i.ZERO, Vector2i(w - 1, h - 1)); field[c.y * w + c.x] = 0.0; var line: Array = [c]; var i := 0
	# How far down the next thing to stand on is. Fans and springs carry you.
	var deep := PackedByteArray(); deep.resize(w * h)
	for x in w:
		var n := 9; var lift_ := 0
		for y in h: deep[y * w + x] = 0 if lift_ > 0 else n; lift_ -= 1; var f: int = stage.flag(x, y); var letter: int = stage.at(x, y); n = 0 if f & 3 or rail.has(Vector2i(x, y)) else mini(9, n + 1); lift_ = 7 if letter == 102 else 9 if letter == 115 else lift_
	while i < line.size():
		var q: Vector2i = line[i]; i += 1; var d := field[q.y * w + q.x]
		for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := q + s; if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or stage.flag(n.x, n.y) & 1: continue
			var e := deep[n.y * w + n.x]; var cost := 1.0 + 0.25 * mini(e, 6); if stage.flag(n.x, n.y) & 4: cost += 2.0
			if s.y < 0 and deep[q.y * w + q.x] > 4: cost += 9.0        # nobody jumps that high
			if d + cost < field[n.y * w + n.x] - 0.01: field[n.y * w + n.x] = d + cost; line.append(n)
func reach(c: Vector2i) -> float: return field[c.y * stage.w + c.x] if c.x >= 0 and c.y >= 0 and c.x < stage.w and c.y < stage.h and field.size() == stage.w * stage.h else 9999.0
func near(q: Vector2) -> float:
	var c := Vector2i(floori(q.x), floori(q.y + 0.1)); var d := reach(c)
	if d > 9000.0: d = minf(minf(reach(c + Vector2i(0, 1)), reach(c + Vector2i(0, -1))), minf(reach(c + Vector2i(1, 0)), reach(c + Vector2i(-1, 0))))
	# Between two cells, so that a small step counts.
	var g := Vector2(aim) + Vector2(0.5, 0.0); if d < 3.0: return minf(d, q.distance_to(g))
	var r := minf(reach(c + Vector2i(1, 0)), 9990.0); var l := minf(reach(c + Vector2i(-1, 0)), 9990.0); if r < 9000.0 and l < 9000.0: d += clampf(r - l, -1.0, 1.0) * (q.x - c.x - 0.5)
	return d

func wish_at(m: Array, at: float, way: float) -> Dictionary:
	var o := Pal.blank(); o.x = m[0] * way
	if m[1] < 0.0: at += m[1]                    # a little run-up
	var long := absf(m[1]) if m[1] >= 0.0 else 0.45
	o.jump = at >= 0.0 and at < long or at >= m[2] and at < m[2] + 0.34; o.jumped = long > 0.0 and at >= 0.0 and at < grain or at >= m[2] and at < m[2] + grain
	return o
func think(dt: float) -> Dictionary:
	fresh -= dt; t += dt; wild -= dt; look -= dt; if look < 0.0: look = 1.5; other_way()
	var g := goal(); var c := Vector2i(floori(g.x), floori(g.y))
	last_spread += dt
	if (c != aim or fresh < 0.0) and (not quick or last_spread > 0.35): last_spread = 0.0; spread(c)
	if me.state == "bubble": var o := Pal.blank(); o.jump = true; return o
	if not me.alive(): return Pal.blank()
	var here := near(me.p); if here < best - 0.4: best = here; bored = 0.0
	else: bored += dt
	if bored > 2.6: bored = 0.8; best = here + 1.0; wild = 0.55 + stage.luck.randf() * 0.4; plan = MOVES[stage.luck.randi_range(1, MOVES.size() - 1)]; t = 0.0
	if t >= again_ and wild <= 0.0: choose()
	return wish_at(plan, t, way_())
var side := 1.0
func way_() -> float: return side
func choose() -> void:
	var c := Vector2i(floori(me.p.x), floori(me.p.y + 0.1)); var r := reach(c + Vector2i(1, 0)); var l := reach(c + Vector2i(-1, 0)); side = signf(aim.x + 0.5 - me.p.x) if r == l else (1.0 if r < l else -1.0); if side == 0.0: side = 1.0
	# Going on with what it does is worth something; else it dithers.
	var top := -1e9; var pick: Array = MOVES[0]; var keep := t < 0.7 and t > 0.0; var from := 0.0
	if keep: top = value(plan, t) + 0.5; pick = plan; from = t
	for m: Array in MOVES:
		if not me.ground and m[1] == 0.45 and m[2] > 8.0 and me.hovers < 1 and me.wall == 0: continue
		var s := value(m, 0.0); if slip > 0.0: s += stage.luck.randf_range(-1.0, 1.0) * slip
		if s > top: top = s; pick = m; from = 0.0
	plan = pick; t = from
func value(m: Array, from: float) -> float:
	ghost.look_like(stage); for k: String in COPY: shade.set(k, me.get(k))
	shade.power = 0; shade.safe = 0.0; shade.ride = null; if me.ride: for i in stage.lifts.size(): if stage.lifts[i] == me.ride: shade.ride = ghost.lifts[i]
	var dt := 1.0 / 30.0 if quick else 1.0 / 60.0; grain = dt + 0.0001; var at := from; var every := 2 if quick else 3; var end := 0.0; var bad := 0.0; var close := 1e9; var i := 0; var hop_ := 0.0
	while end < far:
		ghost.forward(dt); var o := wish_at(m, at, side); shade.step(dt, o); at += dt; end += dt; i += 1
		if shade.p.y < -0.5: grain = 0.0167; return -500.0 + end * 40.0
		if i % every == 0:
			var d := danger(end)
			if d > 1.0: grain = 0.0167; return -400.0 + end * 60.0
			if d < 0.0: hop_ = 1.0
			if shade.ground: close = minf(close, near(shade.p) + end * 0.8)
	grain = 0.0167; var last := near(shade.p); if not shade.ground:
		# Still up in the air: is there anything below?
		var y := floori(shade.p.y); var deep := 0; while deep < 12 and y - deep >= 0 and not stage.flag(floori(shade.p.x), y - deep) & 3: deep += 1
		if y - deep < 0 or deep >= 12: bad += 60.0
		bad += 0.4
	for q: Vector2 in shy: bad += maxf(0.0, 4.0 - shade.p.distance_to(q)) * 2.0
	return -minf(last, close + 0.5) - bad + hop_ * 1.5
func danger(end: float) -> float:
	var r: Rect2 = shade.box()
	for y in range(floori(r.position.y), floori(r.end.y) + 1): for x in range(floori(r.position.x + 0.05), floori(r.end.x - 0.05) + 1):
		var c: int = stage.at(x, y); if c == 94 and shade.v.y <= 0.5 and r.position.y < y + 0.5 or c == 118 and r.end.y > y + 0.5: return 2.0
		if c == 115 and shade.v.y <= 0.0 and r.position.y < y + 0.6: shade.v.y = 24.5; shade.rising = true; shade.ground = false; shade.hovers = 1
	for f: Variant in stage.foes:
		if f.dead > 0.0 or f.kind in ["yarn", "patch", "button"] or absf(f.p.x - shade.p.x) > 5.0: continue
		var q: Vector2 = f.p + Vector2(f.v.x * end, 0.0) if f.kind != "moth" else f.p
		if f.kind == "iron" and f.phase in ["aim", "wait"]: q = Vector2(f.p.x, f.home.y)
		if absf(q.x - shade.p.x) < f.half + shade.half + 0.12 and shade.p.y < q.y + f.tall + 0.05 and q.y < shade.p.y + shade.tall + 0.1:
			if shade.v.y < -1.0 and shade.p.y > q.y + f.tall * 0.45 and not f.kind in ["cushion", "roller", "cutter"]: shade.v.y = 17.0; shade.rising = true; return -1.0
			if f.kind == "iron" and f.phase == "stuck" and shade.p.y > q.y + 0.9: continue
			return 2.0
	return 0.0
