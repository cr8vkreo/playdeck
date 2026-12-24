extends RefCounted
# Somebody who plays with the same buttons as anybody else. skill: how often they see a blow coming.
var play: Node
var skill := 0.85
var road: Array = []
var at := 0
var luck := RandomNumberGenerator.new()
var decided := {}
var stuck := 0.0
var was := Vector3.ZERO
var side := 1.0
var wait := 0.0
var back := 0
var way := "sword"
var parries := false
func setup(p: Node, r: Array, s: float) -> void:
	play = p
	road = r
	skill = s
	at = 0
static func none() -> Dictionary: return {move = Vector2.ZERO, look = Vector2.ZERO, turn = 0.0, run = false, light = false, heavy = false, lock = false, heal = false, swap = false, use = false, roll = false, guard = false, heavy_down = false, mouse = Vector2.ZERO}
func toward(d: Vector3) -> Vector2:                     # the stick for a way on the ground
	var l := Basis(Vector3.UP, -play.cam.yaw) * Vector3(d.x, 0, d.z).normalized()
	return Vector2(l.x, -l.z)
func foe() -> Node3D:
	var best: Node3D = null
	var g := 14.0
	for f: Node3D in play.foes:
		if not f.alive() or not f.visible or not f.awake: continue
		var d: float = f.far() + absf(f.position.y - play.you.position.y) * 3.0
		if f.boss: d = 1.0
		if d < g:
			g = d
			best = f
	return best
func hands(dt: float) -> Dictionary:
	var o := none()
	var y: Node3D = play.you
	wait -= dt
	if not y.alive(): return o
	var f := foe()
	y.lock = f
	# What flies and what runs over the ground.
	for w: Dictionary in play.waves:
		var d := Vector2(y.position.x - w.at.x, y.position.z - w.at.z).length()
		var t: float = (d - w.r) / 9.5
		if t > 0.0 and t < 0.16 and not w.hit and w.most > d and sees(w): return dodge(o, w.at - y.position)
	for s: Dictionary in play.shots:
		var d: Vector3 = s.at - y.chest()
		if d.length() < 3.0 and d.dot(s.dir) < 0.0 and s.age > 0.3 and sees(s): return dodge(o, d.cross(Vector3.UP))
	for l: Dictionary in play.lines:
		var q: Vector3 = l.at + l.dir * l.gone - y.position
		if q.length() < 2.8 and not l.hit and sees(l): return dodge(o, l.dir.cross(Vector3.UP))
	if f == null: return walk(o, dt)
	var d: Vector3 = f.position - y.position
	d.y = 0.0
	var far: float = f.far()
	var reach: float = {sword = 1.35, great = 1.75, spear = 2.1}[y.arm]
	var danger := INF
	var open := true
	if f.state == "act":
		for h: Array in f.move.get("hits", []):
			if f.mt < h[1]:
				open = false
				var late := minf(danger, (h[0] - f.mt))
				danger = late
				break
		if f.mt < 0.35: open = false
	if danger < 0.17 and far < 3.4 * f.size + 1.5:
		var key := [f, f.move_name, int(f.st * 1000.0) / 100000, f.done.size(), snappedf(danger + f.mt, 0.01)]
		if not decided.has(key): decided[key] = luck.randf() < skill
		if decided[key]:
			if parries and danger < 0.10 and y.state == "stand" and f.move.get("parry", true): o.guard = true
			elif not parries or not f.move.get("parry", true):
				if y.state in ["stand", "act"] and y.wind > 0.0: return dodge(o, d if luck.randf() < 0.65 else d.cross(Vector3.UP) * side)
			return o
	if y.hp < y.hp_max * 0.45 and y.flasks > 0 and y.state == "stand" and (far > 4.0 or open and f.state == "act" or danger > 1.3):
		o.heal = true
		return o
	if y.state != "stand" and y.state != "act": return o
	if f.opened and f.state == "open":
		if far > 0.7: o.move = toward(d)
		elif wait <= 0.0:
			o.light = true
			wait = 0.25
		return o
	var tired: bool = y.wind < 30.0
	var free_: bool = danger > 0.75 or danger == INF
	if far > reach:
		o.move = toward(d) * (1.0 if free_ else 0.0)
		o.run = far > 7.0 and not tired
	elif free_ and not tired and wait <= 0.0:
		if danger > 1.2 and y.arm != "great" and luck.randf() < 0.3:
			o.heavy = true
			wait = 0.4
		else:
			o.light = true
			wait = 0.12 if danger > 1.0 and luck.randf() < 0.75 else 0.7
	elif tired and far < 3.0: o.move = toward(-d + d.cross(Vector3.UP) * side) * 0.8
	return o
func sees(t: Dictionary) -> bool:
	if not t.has("bot"): t.bot = luck.randf() < skill
	return t.bot
func dodge(o: Dictionary, d: Vector3) -> Dictionary:
	d.y = 0.0
	if play.you.state in ["stand", "act"]:
		o.move = toward(d)
		o.roll = true
	return o
func walk(o: Dictionary, dt: float) -> Dictionary:
	var y: Node3D = play.you
	if play.boss != null: return o
	if y.hp < y.hp_max * 0.6 and y.flasks > 0 and y.state == "stand" and play.danger <= 0.0:
		o.heal = true
		return o
	if at >= road.size(): return o
	var g: Dictionary = road[at]
	var d: Vector3 = g.p - y.position
	d.y = 0.0
	if way_at != at or way_t <= 0.0:
		way_at = at
		way_t = 2.0
		trail = path(y.position, g.p)
	way_t -= dt
	if g.has("use") and d.length() < 1.6 and play.near.get("what", "") == g.use:
		if wait <= 0.0:
			o.use = true
			wait = 1.0
			at += 1
		return o
	if d.length() < 0.5 and not g.has("use"):
		at += 1
		return o
	while trail.size() > 1 and Vector2(trail[0].x - y.position.x, trail[0].z - y.position.z).length() < 0.45: trail.pop_front()
	if trail.size() > 1:
		d = trail[0] - y.position
		d.y = 0.0
	o.move = toward(d)
	stuck = stuck + dt if y.position.distance_to(was) < 0.6 * dt else maxf(0.0, stuck - dt)
	was = y.position
	if stuck > 0.8:
		o.move = o.move.rotated(side * 1.1)
		if stuck > 1.6:
			stuck = 0.0
			side = -side
			back += 1
			if back % 4 == 3 and at > 0 and not road[at - 1].has("use"): at -= 1
	play.cam.yaw = lerp_angle(play.cam.yaw, y.turned(d), dt * 3.0)
	return o
# Round corners: the shortest way over the ground, in steps of 0.6 m.
var trail: Array = []
var way_at := -1
var way_t := 0.0
func path(a: Vector3, b: Vector3) -> Array:
	const C := 0.6
	var land: RefCounted = play.land
	var s := Vector2i(roundi(a.x / C), roundi(a.z / C))
	var e := Vector2i(roundi(b.x / C), roundi(b.z / C))
	var from := {s: s}
	var high := {s: a.y}
	var far := {s: 0.0}
	var open := {s: Vector2(s - e).length()}
	var best := s
	for n in 5000:
		if open.is_empty(): break
		var q: Vector2i = s
		var g := INF
		for o: Vector2i in open: if open[o] < g:
			g = open[o]
			q = o
		open.erase(q)
		if Vector2(q - e).length() < Vector2(best - e).length(): best = q
		if Vector2(q - e).length() < 1.5: break
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var t := q + d
			var w := Vector3(t.x * C, 0, t.y * C)
			var y: float = land.ground(w.x, w.z, high[q])
			if y < high[q] - 1.0 or y > high[q] + 0.55: continue
			w.y = y
			var c: float = far[q] + d.length()
			if far.has(t) and far[t] <= c: continue
			if land.push(w, 0.42).distance_to(w) > 0.12: continue
			far[t] = c
			from[t] = q
			high[t] = y
			open[t] = c + Vector2(t - e).length()
	var o: Array = []
	var q := best
	while q != s:
		o.push_front(Vector3(q.x * C, 0, q.y * C))
		q = from[q]
	o.append(b)
	return o
static func p(x: float, z: float, more := {}) -> Dictionary:
	var q := {p = Vector3(x, 0, z)}
	q.merge(more)
	return q
static func town() -> Array: return [p(0, 5), p(0, -2), p(-4.2, -4.1, {use = "lamp"}), p(0, -8), p(0, -22), p(0, -34), p(0, -46), p(0, -53.5), p(-7.5, -54.5), p(-9.5, -53.9, {use = "lamp"}), p(-8, -60), p(-6.6, -72), p(0, -84), p(0, -92.8, {use = "fog"}),
	p(0, -118), p(0, -128), p(0, -135), p(-3.2, -136.5, {use = "lamp"}), p(0, -140), p(0, -158), p(-8, -168), p(-8, -186), p(0, -192), p(0, -197.2, {use = "fog"}), p(0, -230), p(0, -246), p(0, -250), p(-3.4, -251.3, {use = "lamp"}), p(0, -256), p(0, -290), p(0, -310.5, {use = "fog"})]
