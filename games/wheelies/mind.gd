extends RefCounted
# A computer at the wheel. It sees what a person sees: the bend ahead, the boxes, what lies on the road.
var c: RefCounted
var race: Node
var skill := 0.7               # 0 asleep .. 1 sharp
var mood := 0.0
var wish := 0.0
var held := 0.0
var trick := false
var was_hop := false
var t := 0.0
var luck := RandomNumberGenerator.new()
func _init(kart: RefCounted, race_: Node, skill_: float, seed_: int) -> void:
	c = kart
	race = race_
	skill = skill_
	luck.seed = seed_
	mood = luck.randf_range(-1.0, 1.0)
func think(dt: float) -> Dictionary:
	t += dt
	var road: RefCounted = c.road
	var far: float = 6.0 + c.v * 0.42
	var half: float = road.num(road.half, c.s + far)
	var turn: float = road.bend(c.s + 4.0, 26.0)
	var want := clampf(turn * half * 15.0, -half * 0.62, half * 0.62) + mood * half * 0.22 + sin(t * 0.7 + mood * 9.0) * half * 0.10 * (1.2 - skill)
	# Boxes when the hands are empty, buttons when they are not.
	if c.item == "" and c.roll <= 0.0: want = towards(race.boxes, want, 34.0, 0.9)
	elif absf(turn) < 0.02: want = towards(race.coins, want, 26.0, 0.7)
	if absf(turn) < 0.025: want = towards(race.pads, want, 30.0, 0.8)
	# Around whatever lies there.
	for o: Dictionary in race.things:
		var q: float = road.gap(c.s, o.s)
		if q > 1.0 and q < 11.0 + 14.0 * skill and o.kind in ["marbles", "yarn"] and absf(o.d - c.d) < 2.4 and c.gold <= 0.0: want = o.d + (3.0 if c.d >= o.d else -3.0)
	for m: Array in road.laid.movers:
		var q: float = road.gap(c.s, m[1])
		if q > 1.0 and q < 26.0:
			var there: float = road.mover(m, race.clock + q / maxf(8.0, c.v)).y
			if absf(there - want) < 3.2: want = there + (4.2 if there < 0.0 else -4.2)
	for r: Array in road.laid.ramps: if road.gap(c.s, r[0]) > 0.0 and road.gap(c.s, r[0]) < 40.0: want = clampf(want, r[3] + 1.4, r[4] - 1.4)
	want = clampf(want, -half + 1.7, half - 1.7)
	wish = lerpf(wish, want, 1.0 - exp(-3.2 * dt))
	var aim: Vector3 = road.at(c.s + far, wish)
	var rel := wrapf(atan2(aim.z - c.p.z, aim.x - c.p.x) - c.yaw, -PI, PI)
	var need := 2.0 * maxf(c.v, 6.0) * sin(rel) / maxf(4.0, Vector2(aim.x - c.p.x, aim.z - c.p.z).length())
	var o := {steer = clampf(need / (c.nimble(c.v) * 0.88), -1.0, 1.0), gas = 1.0, brake = 0.0, hop = false, hopped = false, use = false, behind = false}
	var near: float = road.bend(c.s + 2.0, 15.0)
	if c.drift != 0:
		o.steer = clampf((need * c.drift - c.ROUND) / c.BEND, -1.0, 1.0) * c.drift
		o.hop = near * c.drift > 0.010 or (c.charge > 0.55 and c.tier() == 0 and near * c.drift > -0.004)
		if absf(rel) > 0.75 and rel * c.drift < 0.0: o.hop = false
	elif held > 0.0:
		held -= dt
		o.hop = true
		o.steer = signf(turn) if absf(turn) > 0.01 else o.steer
	elif not c.air and c.v > 14.0 and absf(turn) > 0.026 and absf(near) > 0.018 and near * turn > 0.0 and luck.randf() < (0.4 + skill) * dt * 9.0:
		held = 0.36
		o.hop = true
	o.hopped = o.hop and not was_hop
	was_hop = o.hop
	if c.air and not c.hop and c.vy > 2.0 and not c.trick and luck.randf() < skill * dt * 12.0: o.hopped = true
	# Too fast for the bend and no drift: lift.
	if c.drift == 0 and not c.air and absf(need) > 1.7 and c.v > 15.0: o.gas = 0.0
	use(o, dt)
	return o
func towards(list: Array, want: float, far: float, much: float) -> float:
	var best := far
	var at := want
	for b: Dictionary in list:
		if b.get("gone", 0.0) > 0.0: continue
		var q: float = c.road.gap(c.s, b.s)
		if q > 5.0 and q < best + 1.0 and absf(b.d - c.d) < 1.5 + q * 0.30:
			if q < best - 1.0 or absf(b.d - c.d) < absf(at - c.d): at = b.d
			best = minf(best, q)
	return lerpf(want, at, much) if best < far else want
func use(o: Dictionary, dt: float) -> void:
	if c.item == "" or c.roll > 0.0 or c.spin > 0.0 or luck.randf() > dt * (0.7 + 1.6 * skill): return
	var ahead := 999.0
	var behind := 999.0
	for r: RefCounted in race.racers:
		if r == c: continue
		var q: float = r.gone - c.gone
		if q > 0.0: ahead = minf(ahead, q)
		else: behind = minf(behind, -q)
	match c.item:
		"fizz", "gold": o.use = absf(c.road.bend(c.s, 30.0)) < 0.03 and not c.air
		"yarn": 
			o.use = ahead < 32.0 and absf(c.road.bend(c.s, 20.0)) < 0.03 or behind < 9.0
			o.behind = ahead >= 32.0
		"plane": o.use = ahead < 110.0
		"marbles":
			o.use = behind < 14.0 or t > 90.0
			o.behind = true
		"wrap": o.use = c.wrap <= 0.0
		"needle", "wash": o.use = c.place > 2 or luck.randf() < 0.1
		_: o.use = true
