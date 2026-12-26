extends RefCounted
# Nothing on the road stands in anything else. The rules of who hits whom, and
# what it does to them, are in race.gd and others.gd; this is what they have in
# common: how big everything is, and that in the end all of it has its own room.
# Cars you drive, wrecks that tumble, vans on their way home, vans that have
# been knocked over, patrol cars that are pulling out.
const Racer := preload("racer.gd")
const DRIVES := 0; const WRECK := 1; const VAN := 2; const LOOSE := 3; const PARKED := 4; const FIXED := 5
var race: Node3D; var road: RefCounted; var knocks := {}; var steps := 0
# One thing on the road: [kind, who, along (from me), across, how it is turned, half as long, half as wide, kg, its lowest, middle ahead of its origin, its highest]
func thing(kind: int, x: Variant) -> Array:
	var m := race.me.s as float
	if kind <= WRECK:
		var c: RefCounted = x; var h := size(c.info); if c.wrecked > 0.0: var z: Array = c.info.size if c.info.has("size") else [-1.0, 0.1, -2.2, 1.0, 1.2, 2.2]; return fallen(WRECK, c, c.shell, Vector3(h.y, (z[4] - z[1]) * 0.5, h.x), Vector3(0.0, (z[4] + z[1]) * 0.5, h.z), c.spec.kg, m)
		return [DRIVES, c, road.gap(m, c.s), c.d, c.turned, h.x, h.y, c.spec.kg, c.y, h.z, c.y + 1.2]
	if kind == PARKED: var at: Array = x.get("at", [x.s, x.d, x.yaw]); var h := size(x.car.info); var y: float = road.at(at[0], clampf(at[1], -road.half, road.half)).y; return [PARKED, x, road.gap(m, at[0]), at[1], at[2], h.x, h.y, 1e6, y, h.z, y + 1.3]
	if kind == FIXED: var y: float = road.at(x.s, clampf((x.d0 + x.d1) * 0.5, -road.half, road.half)).y; return [FIXED, x, road.gap(m, x.s), (x.d0 + x.d1) * 0.5, 0.0, x.long * 0.5, (x.d1 - x.d0) * 0.5, 1e6, y, 0.0, y + x.high]
	var z: Array = race.others.SIZE[x.kind]; var tall: float = race.others.tall[x.kind]
	if x.gone > 0.0: return fallen(LOOSE, x, x.shell, Vector3(z[1], tall * 0.5 - 0.1, z[0]), Vector3(0.0, tall * 0.5 + 0.1, 0.0), z[2], m)
	var low: float = road.at(x.s, x.d).y; return [VAN, x, road.gap(m, x.s), x.d, x.get("turn", 0.0), z[0], z[1], z[2], low, 0.0, low + tall]
# However it lies: the ground it covers, from how low to how high.
func fallen(kind: int, x: Variant, q: RefCounted, half: Vector3, middle: Vector3, kg: float, m: float) -> Array:
	var T: Vector3 = road.along(x.s, x.d); var R: Vector3 = road.across(x.s, x.d); var f: Vector3 = q.b.z if absf(q.b.z.y) < 0.75 else q.b.x if half.x > half.y else q.b.y; var yaw := atan2(f.dot(R), f.dot(T)); var F := T * cos(yaw) + R * sin(yaw); var W := R * cos(yaw) - T * sin(yaw)
	var o: Vector3 = q.b * (middle - q.heart); var y: float = q.p.y + o.y; var up := absf(q.b.x.y) * half.x + absf(q.b.y.y) * half.y + absf(q.b.z.y) * half.z
	return [kind, x, road.gap(m, x.s) + o.dot(T), x.d + o.dot(R), yaw, minf(absf(q.b.x.dot(F)) * half.x + absf(q.b.y.dot(F)) * half.y + absf(q.b.z.dot(F)) * half.z, 4.7), absf(q.b.x.dot(W)) * half.x + absf(q.b.y.dot(W)) * half.y + absf(q.b.z.dot(W)) * half.z, kg, y - up, 0.0, y + up]
static func size(info: Dictionary) -> Vector3:          # half as long, half as wide, how far the middle is ahead
	if not info.has("size"): return Vector3(Racer.LONG, Racer.WIDE, 0.0)
	var z: Array = info.size; return Vector3((z[5] - z[2]) * 0.5 - 0.08, z[3] - 0.07, (z[5] + z[2]) * 0.5)
# Two things: which way is out, how deep, where they touch, all seen from the first; nothing if they are clear of each other.
func between(a: Array, b: Array) -> Array:
	if a[8] > b[10] - 0.15 or b[8] > a[10] - 0.15 or (a[3] > 500.0) != (b[3] > 500.0): return []
	var pa := Vector2(a[9] * cos(a[4]) * facing(a), a[3] + a[9] * sin(a[4]) * facing(a)); var pb := Vector2(b[2] - a[2] + b[9] * cos(b[4]) * facing(b), b[3] + b[9] * sin(b[4]) * facing(b)); var far: float = maxf(a[5], a[6]) + maxf(b[5], b[6]) + 1.0
	if absf(pb.x - pa.x) > far or absf(pb.y - pa.y) > far: return []
	# in a bend the road is shorter on the inside, and the one ahead already points round it
	var k: float = road.bend(road.lap(race.me.s + (a[2] + b[2]) * 0.5), (a[3] + b[3]) * 0.5); var x := pb.x; pb.x = x * clampf(1.0 - k * (pa.y + pb.y) * 0.5, 0.6, 1.4) if a[3] < 500.0 else x; pb.y += k * x * x * 0.5
	return race.meet(pa, a[4], a[5], a[6], pb, b[4] + k * x, b[5], b[6])
static func facing(a: Array) -> float: return a[1].dir if a[0] == VAN else 1.0
func speed(a: Array) -> Vector2:
	if a[0] <= WRECK: return race.speed_of(a[1])
	if a[0] == VAN: return Vector2(a[1].v * a[1].dir, 0.0)
	if a[0] == PARKED: return Vector2(a[1].v, 0.0).rotated(a[4])
	if a[0] == FIXED: return Vector2(a[1].get("u", 0.0), a[1].v)
	var q: RefCounted = a[1].shell; return Vector2(q.v.dot(road.vec(road.T, a[1].s)), q.v.dot(road.vec(road.R, a[1].s)))
# Moves it on the road, and what you see of it too. Gives back how much a wall did not allow.
func move(a: Array, by: Vector2) -> float:
	var asked: float = a[3] + by.y; a[2] += by.x; a[3] = asked; var x: Variant = a[1]
	if a[0] >= PARKED: return 0.0
	var to: Vector3 = road.vec(road.T, x.s) * by.x + road.vec(road.R, x.s) * by.y; x.s = road.lap(x.s + by.x); x.d += by.y
	if a[0] == WRECK: x.shell.p += to; x.shell.s = x.s; x.shell.d = x.d
	elif a[0] == LOOSE: x.shell.p += to; x.shell.s = x.s; x.shell.d = x.d; x.node.position += to
	elif a[0] == VAN: x.node.position += to
	elif by.y != 0.0: var free: Vector2 = road.room(x.s, x.d); var side: float = absf(sin(a[4])) * a[5] + absf(cos(a[4])) * a[6]; x.d = clampf(x.d, minf(free.x - 1.45 + side, 0.0) if x.d < 500.0 else free.x, maxf(free.y + 1.45 - side, 0.0) if x.d < 500.0 else free.y); a[3] = x.d
	return asked - a[3]
func light(a: Array) -> float: return 0.0 if a[0] >= PARKED or race.wire and a[0] <= WRECK and a[1] == race.wire.other else 1.0 / a[7]
func near_me() -> Array:
	var all: Array = []
	for c: RefCounted in race.racers + race.cops: all.append(thing(DRIVES, c))
	if race.busy: for t: Dictionary in race.others.all: if not t.has("ride"): all.append(thing(VAN, t))
	if race.law_: for o: Dictionary in race.law_.posts: for u: Dictionary in o.units: if u.state in ["rolling", "there"]: all.append(thing(PARKED, u))
	for h: Dictionary in race.hazards: if h.get("mover", false) and not h.get("soft", false): all.append(thing(FIXED, h))
	all = all.filter(func(a: Array) -> bool: return absf(a[2]) < 700.0); all.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2]); return all
# The last word of every step.
func step() -> void:
	steps += 1; var all := near_me(); var pairs: Array = []
	for i in all.size():
		for j in range(i + 1, all.size()):
			if all[j][2] - all[i][2] > 14.0: break
			pairs.append([all[i], all[j]])
	for q: Array in pairs: if maxi(q[0][0], q[1][0]) >= LOOSE: knock(q[0], q[1])
	for turn in 5:
		var any := false
		for q: Array in pairs:
			var a: Array = q[0]; var b: Array = q[1]; var o := between(a, b); if o.is_empty() or o[1] < 0.02: continue
			var la := light(a); var lb := light(b); if la + lb <= 0.0: continue
			any = true; var n: Vector2 = o[0]; var deep: float = o[1]; var ra := move(a, -n * deep * la / (la + lb)); var rb := move(b, n * deep * lb / (la + lb) + Vector2(0.0, -ra if lb > 0.0 else 0.0)); if absf(rb) > 0.001 and (la <= 0.0 or absf(move(a, Vector2(0.0, -rb))) > 0.001): apart(a, b, la, lb)
		if not any: break
# Both against the wall: there is no more room sideways, so one goes ahead and one stays behind.
func apart(a: Array, b: Array, la: float, lb: float) -> void:
	if between(a, b).is_empty(): return
	var ga: float = a[2] + a[9] * cos(a[4]) * facing(a); var gb: float = b[2] + b[9] * cos(b[4]) * facing(b); var deep: float = absf(cos(a[4])) * a[5] + absf(sin(a[4])) * a[6] + absf(cos(b[4])) * b[5] + absf(sin(b[4])) * b[6] - absf(gb - ga); if deep <= 0.0: return
	var way := signf(gb - ga) if gb != ga else 1.0; deep = minf(deep, 0.30); move(a, Vector2(-way * deep * la / (la + lb), 0.0)); move(b, Vector2(way * deep * lb / (la + lb), 0.0))
# Something that has been knocked over is still a heavy thing: whoever drives into it feels it, and it goes on from there.
func knock(a: Array, b: Array) -> void:
	if a[0] == FIXED and b[0] == DRIVES and b[1].ghost <= 0.0 or b[0] == FIXED and a[0] == DRIVES and a[1].ghost <= 0.0: return          # race.gd has said what happens then
	var o := between(a, b); if o.is_empty(): return
	var n: Vector2 = o[0]; var close: float = (speed(a) - speed(b)).dot(n); if close < 0.4: return
	var la := light(a); var lb := light(b); var j := close * 1.15 / maxf(la + lb, 1e-6); var at: Vector2 = o[2]
	var hunted: Array = a if a[0] == DRIVES and race.human(a[1]) else b if b[0] == DRIVES and race.human(b[1]) else []; var other: Array = b if hunted == a else a
	if not hunted.is_empty() and other[0] == LOOSE and race.clock - other[1].get("mine", -99.0) < 6.0:
		if hunted == a: la *= 0.25
		else: lb *= 0.25
		j = close * 1.3 / maxf(la + lb, 1e-6)
	if race.wire and (a[0] <= WRECK and a[1] == race.wire.other or b[0] <= WRECK and b[1] == race.wire.other): return          # that one is settled on their computer
	give(a, at - Vector2(0.0, a[3]), -n * j * la, close * lb / (la + lb) * 1.2); give(b, at - Vector2(b[2] - a[2], b[3]), n * j * lb, close * la / (la + lb) * 1.2)
	var s: float = road.lap(race.me.s + a[2] + at.x); var p: Vector3 = road.at(s, at.y, 0.6); race.fx.sparks(p, road.vec(road.T, s) * speed(a).x * 0.5, int(clampf(close * 1.5, 3.0, 20.0)), 5.0); if close > 5.0: race.fx.shards(p, road.vec(road.T, s) * speed(a).x * 0.5, 9)
	for q: Array in [[a, lb], [b, la]]:
		var c: Array = q[0]; if c[0] != DRIVES: continue
		var hard: float = close * (la if c == a else lb) / (la + lb); var id: int = c[1].get_instance_id(); var again: bool = steps - knocks.get(id, -999) < 24 and close < 4.0; knocks[id] = steps          # leaning on it is one crash, not sixty a second
		if not again: race.told.emit("traffic" if race.human(c[1]) else "other_wall", [c[1], p if race.human(c[1]) else close, close])
		var hit_: Array = b if c == a else a; if race.human(c[1]) and hit_[0] == LOOSE and race.clock - hit_[1].get("mine", -99.0) < 6.0: continue          # the one you have just sent flying: it is bumped along, it does not stop you
		if hard > 13.0 and race.street and c[1].ghost <= 0.0: c[1].tell_(); c[1].wreck(Vector3(0, minf(close * 0.06, 2.4), 0), "Into a wreck", null, Vector3(randf_range(-0.8, 0.8), 0, randf_range(-1.2, 1.2)))
# You run into the back of somebody slower: the small car takes off, end over end or off to the side it was hit on, and you drive on with a bent nose.
func launch(c: RefCounted, x: Dictionary, close: float, p: Vector3) -> void:
	var T: Vector3 = road.vec(road.T, x.s); var R: Vector3 = road.vec(road.R, x.s); var off := clampf((x.d - c.d) / 1.6, -1.0, 1.0); var side := signf(off) if absf(off) > 0.12 else (1.0 if x.d > 0.0 else -1.0)
	var hard := clampf(close / 34.0, 0.35, 1.3); var go: Vector3 = T * (x.v + close * 1.12) + R * side * (3.5 + 7.5 * hard * maxf(0.4, absf(off))) + Vector3.UP * (3.4 + 8.0 * hard)
	x.mine = race.clock; race.score += 300.0 if c == race.me else 0.0; c.nitro = minf(1.0, c.nitro + 0.08); race.others.loosen(x, go, R * (2.6 + 3.4 * hard) * (1.0 if randf() < 0.8 else -0.6) + Vector3.UP * side * (1.0 + 2.2 * hard) - T * side * 2.4 * hard); race.others.dent(x, Vector3(-off * 0.6, 0.1, -SIZE_Z), Vector3(0, 0, 1), close)
	c.take(-close * 0.20, -side * 0.5, 0.6, 0.0); c.dent(2.1, off * 0.6, Vector2(-1, 0), close * 0.30); c.tell_(); c.bodyv.y += 1.2
	race.fx.sparks(p, T * c.v * 0.6, 18, 6.0); race.fx.shards(p, T * c.v * 0.7, 10); race.told.emit("traffic", [c, p, close]); knocks[c.get_instance_id()] = steps
const SIZE_Z := 2.2
func give(a: Array, arm: Vector2, dv: Vector2, hard: float) -> void:
	var x: Variant = a[1]
	if a[0] <= WRECK: race.shove(x, arm, dv, hard if x.ghost <= 0.0 else 0.0); return
	if a[0] >= PARKED: return
	var T: Vector3 = road.vec(road.T, x.s); var R: Vector3 = road.vec(road.R, x.s); var way := T * dv.x + R * dv.y
	if a[0] == VAN:
		if dv.length() > 3.2: race.others.loosen(x, T * x.v * x.dir + way + Vector3.UP * minf(hard * 0.05, 2.0), Vector3.UP * (arm.y * dv.x - arm.x * dv.y) * 0.35); a[0] = LOOSE
		else: x.v = maxf(0.0, x.v + dv.x * x.dir); x.wild = 1.0
	else: x.shell.push(x.shell.p + T * arm.x + R * arm.y - Vector3.UP * 0.15, way)
	if a[0] == LOOSE: race.others.dent(x, x.shell.heart + x.shell.b.transposed() * (T * arm.x + R * arm.y), x.shell.b.transposed() * way.normalized(), hard)
# A place for somebody who comes back onto the road: past whatever stopped them if there is room, otherwise well before it; always with a clear lane in front.
const CLEAR := 95.0
func free_place(c: RefCounted) -> Vector2:
	var all := near_me().filter(func(a: Array) -> bool: return not is_same(a[1], c)); var g0: float = road.gap(race.me.s, c.s); var best := Vector2(0.0, c.d); var most := -INF
	for on: float in [0.0, 8.0, 16.0, 24.0, 34.0, 46.0, 60.0, -10.0, -20.0, -32.0, -46.0, -62.0, -80.0]:
		for side: float in ([c.d, 0.0, 3.4, -3.4, road.half - 2.0, 2.0 - road.half] if c.d < 500.0 else [c.d]):
			if c.d < 500.0 and absf(side) > road.half - 1.6: continue
			var free_ := lane(all, g0 + on, side); if free_ < 0.0: continue
			var worth := minf(free_, CLEAR) - (on * 0.25 if on >= 0.0 else -on * 0.6) - absf(side - c.d) * 0.4; if worth > most: most = worth; best = Vector2(on, side)
	return best
# How far a lane is open from there on; less than nothing: somebody is standing right there.
func lane(all: Array, g: float, side: float) -> float:
	var free_ := CLEAR
	for a: Array in all: if absf(a[3] - side) < a[6] + 1.7: var f: float = a[2] - g - a[5] - 2.6; if f > -a[5] * 2.0 - 8.5: free_ = minf(free_, f if f >= 4.0 else -1.0)
	if free_ < 0.0: return free_
	for h: Dictionary in race.hazards:
		var f: float = road.gap(road.lap(race.me.s + g), h.s) - h.long * 0.5 - 2.6; if f > CLEAR or f < -h.long - 10.0: continue
		if absf(h.get("v", 0.0)) < 0.6 and (side < h.d0 - 1.6 or side > h.d1 + 1.6): continue
		if f < 6.0: return -1.0
		free_ = minf(free_, f)
	return free_
