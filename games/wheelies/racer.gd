extends RefCounted
# One kart: driving, hopping, drifting, flying, falling, getting hit. No pictures here.
const PULL := 27.0
const TIERS := [0.85, 1.9, 3.1]
const KICK := [0.75, 1.25, 1.95]
# A drift turns this fast by itself, and the stick adds or takes this much.
const ROUND := 1.04
const BEND := 0.80
const LEDGE := 0.35             # so high up a ramp a press is for the trick, not for a hop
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
var lean := 0.0                # how far the nose looks away from the way it goes
var sway := 0.0                # and how fast that changes
var cr := 0.0                  # how fast the way it goes comes round
var pull := 0.0                # speeding up or slowing down, smoothed: the body dives and squats with it
var ready_ := false            # the hop is still held: the next bit of steering starts the drift
var eager := 0.0               # pressed a moment too early: it still counts
var hook := 0.0                # just out of a drift: the tyres bite and pull it where the nose looks
var shaken := 0.0              # just hit something: the nose takes its time to come back
var scrape := 0.0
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
	settle()
func settle() -> void:
	lean = 0.0
	sway = 0.0
	cr = 0.0
	pull = 0.0
	hook = 0.0
	shaken = 0.0
	eager = 0.0
	ready_ = false
# Are the tyres sliding, so that you hear it and see it on the road?
func slides() -> float:
	if air or absf(v) < 6.0: return 0.0
	if drift != 0: return 1.0
	return clampf((absf(lean) - 0.24) * 4.0, 0.0, 1.0)
# How fast it comes round with the stick all the way over: tight when slow, calmer when fast.
func nimble(v_: float) -> float: return lerpf(2.35, 1.46, clampf(v_ / 23.0, 0.0, 1.0)) - 0.16 * clampf((v_ - 24.0) / 8.0, 0.0, 1.0)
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
	settle()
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
	for q: String in ["boost", "safe", "gold", "small", "wrap", "burnt", "eager", "hook", "shaken", "scrape"]: set(q, maxf(0.0, get(q) - dt))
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
	steer = lerpf(steer, turn, 1.0 - exp(-17.0 * dt))
	var had := v
	gas = 0.0 if out or burnt > 0.0 else w.gas
	off = absf(d) > road.num(road.half, s) and not air
	# How fast.
	var top := fast * (1.0 + 0.008 * coins)
	if small > 0.0: top *= 0.74
	if gold > 0.0: top *= 1.16
	if off and gold <= 0.0 and boost <= 0.0: top *= 0.56
	# Uphill it works, downhill it runs. Tyres that turn hard cost a little.
	if not air: top *= 1.0 - clampf(road.vec(road.T, s).y * 0.30, -0.07, 0.07)
	if drift == 0: top *= 1.0 - 0.035 * steer * steer
	if boost > 0.0:
		top = fast * 1.34
		v = move_toward(v, top, (62.0 if v < top else 12.0) * dt)
	elif gas > 0.0:
		top *= lerpf(0.35, 1.0, minf(1.0, gas))
		if v < top: v = move_toward(v, top, (4.5 + 21.0 * keen * (1.0 - clampf(v / top, 0.0, 1.0))) * dt)
		else: v = move_toward(v, top, (26.0 if off else 9.0) * dt)
	elif w.brake > 0.0 and not out: v = move_toward(v, -8.0, (40.0 if v > 0.0 else 14.0) * w.brake * dt)
	else: v = move_toward(v, 0.0, (16.0 if out else 9.0) * dt)
	pull = lerpf(pull, (v - had) / maxf(dt, 0.0001), 1.0 - exp(-10.0 * dt))
	# Which way. The hands turn the nose; the kart itself follows a moment later, and slides that much.
	var grip := clampf(absf(v) / 7.0, 0.0, 1.0) * (1.0 if v >= 0.0 else -1.0)
	var u := clampf(absf(v) / 24.0, 0.0, 1.0)
	var rate := steer * nimble(absf(v)) * agile * grip
	if w.brake > 0.0 and gas > 0.0 and v > 8.0: rate *= 1.0 + 0.30 * w.brake
	var bite := 11.0               # how soon it goes where the nose looks
	var stiff := 17.0              # how soon the nose looks where the hands want it
	var loose := 0.80              # under 1 it swings past a little before it settles
	var want := steer * (0.07 + 0.10 * u) * grip
	if drift != 0:
		var into := steer * drift
		rate = drift * (ROUND + BEND * into) * (0.94 + 0.06 * agile) * grip
		want = drift * (0.47 + 0.15 * into) * clampf(v / 14.0, 0.5, 1.0)
		bite = 6.5
		stiff = 9.5
		loose = 0.66
		charge += dt * (0.72 + 0.62 * maxf(0.0, into)) * (0.0 if air else 1.0)
	elif ready_ and air and absf(steer) > 0.2 and v > 9.0:
		want = signf(steer) * 0.36 # already coming round while it is in the air
		loose = 0.75
	elif hook > 0.0:
		stiff = 8.0
		rate += (lean - want) * 1.7 # what the nose had more, the kart now gets: it drives out of the bend
	if shaken > 0.0:
		stiff = 7.5
		loose = 0.55
	if air:
		rate *= 0.45
		bite = 5.0
	if out:
		want = 0.0
		bite = 6.0
	cr = lerpf(cr, rate, 1.0 - exp(-bite * dt))
	yaw += cr * dt
	sway += ((want - lean) * stiff * stiff - sway * 2.0 * stiff * loose) * dt
	lean = clampf(lean + sway * dt, -1.05, 1.05)
	if helped and not out and v > 4.0:
		# Close to the edge and pointing over it: the nose comes round, more so where there is nothing to land on.
		var edge: float = road.num(road.half, s)
		var near := clampf((absf(d) - edge * 0.55) / (edge * 0.45), 0.0, 1.0)
		var turned := wrapf(yaw - road.heading(s + v * 0.12), -PI, PI)
		if near > 0.0 and turned * signf(d) > 0.0: yaw -= turned * near * (6.5 if road.open(s) else 3.0) * dt
	# Hop, drift, trick. A press that comes a moment early waits for its turn.
	if w.hopped: eager = 0.16
	if not w.hop: ready_ = false
	if eager > 0.0 and not out and burnt <= 0.0:
		if not air and v > 4.0:
			if road.ramp(s, d) > LEDGE: eager = maxf(eager, dt * 1.5) # wait for the edge
			else:
				eager = 0.0
				vy = maxf(vy, 0.0) + 3.9
				air = true
				hop = true
				ready_ = true
				air_t = 0.0
				p.y += 0.03
				said.emit("hop", 0)
		elif air and not hop and not trick and air_t < 0.55:
			eager = 0.0
			trick = true
			said.emit("trick", 0)
	if ready_ and drift == 0 and not air and absf(w.steer) > 0.22 and v > 9.0 and not out:
		drift = 1 if w.steer > 0.0 else -1
		charge = 0.0
		said.emit("drift", drift)
	if drift != 0 and (not w.hop or v < 7.0 or out):
		var q := tier()
		drift = 0
		ready_ = false
		hook = 0.55
		charge = 0.0
		if q > 0 and not out and v >= 7.0: push(KICK[q - 1], "drift%d" % q)
	# Move.
	lat *= exp(-4.2 * dt)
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
			# Along the wall it goes on. The nose stays where it was and comes back by itself.
			var into := absf(sin(rel))
			var hard := into * v
			if hard > 4.0 and scrape <= 0.0:
				said.emit("wall", hard)
				shaken = 0.35
				lat = -signf(d) * minf(6.5, 1.2 + hard * 0.30)
				sway -= signf(d) * minf(5.0, hard * 0.35)
				cr *= 0.3
				v *= 1.0 - 0.60 * pow(into, 1.2)
				scrape = 0.22
			v *= 1.0 - (0.25 + into) * dt
			var give := clampf(lean + rel, -1.05, 1.05) - lean # straight into it: what the tyres cannot give, it turns in the next moments
			yaw -= give
			lean += give
			if into > 0.55 and drift != 0:
				drift = 0
				ready_ = false
				charge = 0.0
		elif cos(rel) <= 0.0: v *= exp(-2.4 * dt)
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
			if w.hop: ready_ = true
			hop = false
		elif p.y < road.vec(road.P, s).y - 9.0: fall()
	else:
		var rise := (low - was_y) / dt
		if low < -900.0 or rise < vy - PULL * dt * 1.5 - 2.2:
			air = true
			hop = false
			trick = false
			ready_ = false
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
