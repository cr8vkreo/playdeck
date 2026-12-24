extends RefCounted
# One kart: driving, hopping, drifting, flying, falling, getting hit. No pictures here.
const PULL := 27.0
const TIERS := [0.85, 1.9, 3.1]
const KICK := [0.75, 1.25, 1.95]
signal said(what, more)
var road: RefCounted
var name := ""
var who := 0
var kart := 0
var seat := -1                 # a person's place, or -1
var fast := 24.0               # top speed on the flat
var keen := 1.0                # how quickly it gets there
var agile := 1.0
var weight := 1.0
var p := Vector3.ZERO
var yaw := 0.0                 # the way it goes
var v := 0.0
var lat := 0.0                 # pushed sideways
var vy := 0.0
var s := 0.0
var d := 0.0
var gone := 0.0                # metres since the line
var air := false
var air_t := 0.0
var hop := false
var trick := false
var steer := 0.0
var gas := 0.0
var drift := 0
var charge := 0.0
var boost := 0.0
var spin := 0.0
var spin_all := 1.0
var safe := 0.0
var gold := 0.0
var small := 0.0
var size := 1.0          # as big as it is right now
var wrap := 0.0
var draft := 0.0
var rescue := 0.0
var coins := 0
var item := ""
var left := 0
var roll := 0.0                # the wheel of items still turns
var next_item := ""
var place := 1
var lap := 0
var laps: Array = []
var lap_from := 0.0
var done := 0.0                # when it crossed the line for the last time
var off := false
var back := 0.0                # driving the wrong way for this long
var asked := {}
var lean := 0.0
var early := -1.0              # when the gas went down before the start
var burnt := 0.0
var helped := false            # somebody who is still learning: the kart keeps itself on the road

func tier() -> int:
	for i in [2, 1, 0]: if charge >= TIERS[i]: return i + 1
	return 0
func ahead() -> Vector3: return Vector3(cos(yaw), 0, sin(yaw))
func put(s_: float, d_: float) -> void:
	s = road.lap(s_)
	d = d_
	p = road.at(s, d)
	yaw = road.heading(s)
	v = 0.0
	vy = 0.0
	lat = 0.0
	air = false
	drift = 0
	charge = 0.0
func push(t: float, loud := "boost") -> void:
	boost = maxf(boost, t)
	said.emit(loud, t)
func hurt(how: String, long := 1.1) -> bool:
	if gold > 0.0 or safe > 0.0 or rescue > 0.0: return false
	if wrap > 0.0:
		wrap = 0.0
		safe = 0.8
		said.emit("popped", how)
		return false
	spin = long
	spin_all = long
	safe = long + 1.6
	v *= 0.35
	drift = 0
	charge = 0.0
	boost = 0.0
	var lost := mini(coins, 3)
	coins -= lost
	said.emit("hurt", {how = how, lost = lost})
	return true

func step(dt: float, w: Dictionary) -> void:
	asked = w
	for q: String in ["boost", "safe", "gold", "small", "wrap", "burnt"]: set(q, maxf(0.0, get(q) - dt))
	size = lerpf(size, 0.55 if small > 0.0 else 1.0, 1.0 - exp(-9.0 * dt))
	if rescue > 0.0:
		rescue -= dt
		p = road.at(s, d, 0.3 + 5.0 * clampf(rescue / 1.3, 0.0, 1.0))
		if rescue <= 0.0:
			safe = 1.2
			said.emit("back", 0)
		return
	var out := spin > 0.0
	if out: spin = maxf(0.0, spin - dt)
	var turn: float = 0.0 if out or burnt > 0.0 else w.steer
	steer = lerpf(steer, turn, 1.0 - exp(-13.0 * dt))
	gas = 0.0 if out or burnt > 0.0 else w.gas
	off = absf(d) > road.num(road.half, s) and not air
	# How fast.
	var top := fast * (1.0 + 0.008 * coins)
	if small > 0.0: top *= 0.74
	if gold > 0.0: top *= 1.16
	if off and gold <= 0.0 and boost <= 0.0: top *= 0.56
	if boost > 0.0:
		top = fast * 1.34
		v = move_toward(v, top, (62.0 if v < top else 12.0) * dt)
	elif gas > 0.0:
		if v < top: v = move_toward(v, top, (4.5 + 21.0 * keen * (1.0 - clampf(v / top, 0.0, 1.0))) * dt)
		else: v = move_toward(v, top, (34.0 if off else 9.0) * dt)
	elif w.brake > 0.0 and not out: v = move_toward(v, -8.0, (40.0 if v > 0.0 else 14.0) * dt)
	else: v = move_toward(v, 0.0, (16.0 if out else 9.0) * dt)
	# Which way.
	var grip := clampf(absf(v) / 8.0, 0.0, 1.0) * (1.0 if v >= 0.0 else -1.0)
	var rate := steer * 1.30 * agile * grip
	if drift != 0:
		rate = drift * (0.98 + 0.66 * steer * drift) * (0.94 + 0.06 * agile) * grip
		charge += dt * (0.72 + 0.62 * maxf(0.0, steer * drift)) * (0.0 if air else 1.0)
	if air: rate *= 0.45
	yaw += rate * dt
	if helped and not out and v > 4.0:
		# Close to the edge and pointing over it: the nose comes round, more so where there is nothing to land on.
		var edge: float = road.num(road.half, s)
		var near := clampf((absf(d) - edge * 0.55) / (edge * 0.45), 0.0, 1.0)
		var turned := wrapf(yaw - road.heading(s + v * 0.12), -PI, PI)
		if near > 0.0 and turned * signf(d) > 0.0: yaw -= turned * near * (6.5 if road.open(s) else 3.0) * dt
	lean = lerpf(lean, drift * 0.42 + steer * 0.10 * grip if drift != 0 else steer * 0.12 * grip, 1.0 - exp(-10.0 * dt))
	# Hop, drift, trick.
	if w.hopped and not out and burnt <= 0.0:
		if not air and v > 4.0:
			vy = 4.6
			air = true
			hop = true
			air_t = 0.0
			p.y += 0.03
			said.emit("hop", 0)
		elif air and not hop and not trick and air_t < 0.55:
			trick = true
			said.emit("trick", 0)
	if drift != 0 and (not w.hop or v < 7.0 or out):
		var q := tier()
		drift = 0
		charge = 0.0
		if q > 0 and not out and v >= 7.0: push(KICK[q - 1], "drift%d" % q)
	# Move.
	lat *= exp(-5.0 * dt)
	var was_y := p.y
	p += ahead() * v * dt + road.vec(road.R, s) * lat * dt
	var q: Vector2 = road.find(p, s)
	var went: float = road.gap(s, q.x)
	gone += went
	s = q.x
	d = q.y
	back = back + dt if v > 3.0 and went < -0.02 else 0.0
	var side: float = road.side(s) - 0.75
	if absf(d) > side and not road.open(s):
		var over := absf(d) - side
		p -= road.vec(road.R, s) * signf(d) * over
		d = signf(d) * side
		var rel := wrapf(yaw - road.heading(s), -PI, PI)
		if rel * signf(d) > 0.0 and cos(rel) > 0.0:
			var hard := absf(sin(rel))
			if hard * v > 5.0: said.emit("wall", hard * v)
			v *= 1.0 - hard * 0.75
			yaw -= rel * 0.55
			lat = -signf(d) * (2.0 + hard * 5.0)
			if hard > 0.55 and drift != 0:
				drift = 0
				charge = 0.0
		elif cos(rel) <= 0.0: v *= 0.96
	elif helped and road.open(s):
		var rim: float = road.num(road.half, s) - 0.55
		if absf(d) > rim:
			p -= road.vec(road.R, s) * signf(d) * (absf(d) - rim)
			d = signf(d) * rim
			v *= 1.0 - 0.25 * dt
	# Up and down.
	var low: float = road.ground(s, d)
	if air:
		air_t += dt
		vy -= PULL * dt
		p.y += vy * dt
		if p.y <= low and p.y > low - 2.2 and vy <= 0.5:
			p.y = low
			air = false
			said.emit("land", -vy)
			vy = 0.0
			if trick: push(0.85, "tricked")
			trick = false
			if hop or w.hop:
				if w.hop and absf(w.steer) > 0.22 and v > 9.0 and not out:
					drift = 1 if w.steer > 0.0 else -1
					charge = 0.0
					said.emit("drift", drift)
			hop = false
		elif p.y < road.vec(road.P, s).y - 9.0: fall()
	else:
		var rise := (low - was_y) / dt
		if low < -900.0 or rise < vy - PULL * dt * 1.5 - 2.2:
			air = true
			hop = false
			trick = false
			air_t = 0.0
			vy = clampf(vy, -4.0, 14.0)
			p.y = was_y + vy * dt
			if low > -900.0 or vy > 2.0: said.emit("jump", vy)
		else:
			p.y = low
			vy = lerpf(vy, rise, 0.5)
func fall() -> void:
	said.emit("fell", 0)
	coins = maxi(0, coins - 2)
	rescue = 1.9
	spin = 0.0
	drift = 0
	charge = 0.0
	boost = 0.0
	# Back onto the road, before the hole.
	for q in 14:
		if road.ground(s, 0.0) > -900.0 and road.ground(s + 3.0, 0.0) > -900.0: break
		s = road.lap(s - 2.0)
		gone -= 2.0
	for g: Array in road.laid.gaps:
		var before: float = road.gap(s, g[0])
		if before > 0.0 and before < 16.0: # close before the jump: give it a run
			s = road.lap(g[0] + (g[1] - g[0]) + 4.0)
			gone += before + (g[1] - g[0]) + 4.0
	d = clampf(d, -2.0, 2.0)
	var r := rescue
	put(s, d)
	rescue = r
