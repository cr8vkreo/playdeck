extends RefCounted
# Who sits in the other cars. They drive the same car as you, on the same tyres, with the same wheel and pedals. Rivals race; in the street they also lean
# on you when you come alongside. The police do not care about winning.
var race: Node3D; var lane := 0.0; var skill := 1.0; var rage := 0.4; var think := 0.0; var push := 0.0; var use := 0.0; var plan := "chase"; var plan_t := 0.0; var prey: RefCounted; var angle := 0.0; var side_ := 0.0; var side_t := 0.0; var err := 0.0; var err_to := 0.0
# Which way to turn the wheel to reach that place of the road that far ahead, and how much foot to reach that speed.
func aim(c: RefCounted, _dt: float, to: float, ahead: float, vt: float, k: float) -> Dictionary:
	var road: RefCounted = c.road; var free: float = road.half + 0.1; to = dodge(c, clampf(to, -free, free), vt); var want := atan2(to - c.d, ahead); var bend: float = road.num(road.k, c.s + c.v * 0.16); var turn: float = (want - c.psi) * k + bend * c.u; var need: float = turn * maxf(c.u, 6.0) - (turn - c.r) * -1.0 * minf(c.u, 30.0) * 0.10
	var most: float = c.most(c.v); var x: float = clampf(need / most, -1.0, 1.0); var spare := sqrt(maxf(0.12, 1.0 - pow(minf(1.0, absf(need) / most), 2.0)))
	# sliding: feet off, eyes where it should go
	var over: float = c.v - vt; var o := {x = x, gas = clampf(0.55 - over * 0.45, 0.0, 1.0) * lerpf(0.55, 1.0, spare), stop = clampf(over * 0.30 - 0.12, 0.0, 1.0) * spare, brake = false, boost = 0}
	if absf(c.slip) > 0.16: o.gas *= 0.35; o.stop *= 0.4
	if o.stop > 0.0: o.gas = 0.0
	o.brake = o.stop > 0.05; return o
func dodge(c: RefCounted, to: float, _vt: float) -> float:      # the free place nearest to where it wants to be
	var road: RefCounted = c.road; var see: float = 22.0 + c.v * 1.7; var shut: Array = []
	for h: Dictionary in race.hazards: var g: float = road.gap(c.s, h.s); if g > -h.long and g < see and not (c.who == "cop" and (h.get("law", false) or h.get("soft", false))): shut.append([h.d0 - 1.35, h.d1 + 1.35, 40.0])
	for t: Dictionary in race.traffic: if t.gone <= 0.0: var g: float = road.gap(c.s, t.s); if g > -8.0 and g < see * 1.1 + (40.0 if t.kind == 2 else 0.0): shut.append([t.d - 2.9, t.d + 2.9, 30.0 if t.kind == 2 else 16.0])
	if shut.is_empty(): c.remove_meta("dodge"); return to
	var best := to; var cost := 1e9; var d: float = -road.half
	while d <= road.half:
		var q := absf(d - to) + absf(d - c.d) * 0.35; for z: Array in shut: if d > z[0] and d < z[1]: q += z[2]
		if q < cost: cost = q; best = d
		d += 0.7
	if absf(best - to) > 0.8: c.set_meta("dodge", 1)
	else: c.remove_meta("dodge")
	return best
func rival(c: RefCounted, dt: float) -> Dictionary:
	var road: RefCounted = c.road; think -= dt; push = maxf(0.0, push - dt); use = maxf(0.0, use - dt); side_t -= dt; if c.lost_for > 2.6: c.back(); return {x = 0.0, gas = 1.0, stop = 0.0, brake = false, boost = 0}
	var ahead: float = 9.0 + c.v * 0.52; var line: float = road.num(road.best, c.s + ahead); var to: float = line; var vt: float = minf(road.num(road.plan, c.s + c.v * 0.06), road.num(road.plan, c.s + c.v * 0.22) + 2.0) * skill * sqrt(c.spec.grip * c.help / 1.30) * (1.0 + (c.pace - 1.0) * 0.6)
	if think <= 0.0:
		think = randf_range(0.7, 1.6); err_to = randf_range(-1.0, 1.0) * (1.02 - skill) * 7.0
		if race.street and c.nitro > 0.35 and road.num(road.plan, c.s + 90.0) > 60.0 and randf() < 0.5: use = randf_range(0.8, 2.0)
		if race.street and randf() < rage and race.clock > 5.0: push = 1.3
	err = lerpf(err, err_to, 1.0 - exp(-dt * 1.5)); to += err; c.nitro = minf(1.0, c.nitro + dt * 0.035)
	# somebody slower in front: pull out to the side with more room and go by; somebody beside: leave them their half of the road
	var near := 99.0
	for o: RefCounted in race.racers:
		if o == c or o.wrecked > 0.0 or o.ghost > 0.0: continue
		var g: float = road.gap(c.s, o.s); var dd: float = o.d - c.d; if g < -5.5 or g > 46.0: continue
		if absf(g) < 5.8:
			if absf(dd) < 4.6: var room := 2.45; to = minf(to, o.d - room) if dd > 0.0 else maxf(to, o.d + room)
			continue
		var close: float = c.v - o.v; var due := g / maxf(close, 0.1)
		if g < near and absf(dd) < 2.7 and (due < 2.6 or g < 13.0):
			near = g; if side_t <= 0.0: side_t = 1.6; var after: float = road.num(road.k, c.s + 70.0); side_ = -signf(o.d) if absf(o.d) > 1.2 else (signf(after) if absf(after) > 0.002 else (1.0 if randf() < 0.5 else -1.0))
			to = o.d + side_ * 2.7; if absf(to) > road.half - 0.2: to = o.d - side_ * 2.7; side_ = -side_
			var room: float = absf(c.d - o.d); if room < 1.95 and g < 6.0 + close * 0.75: vt = minf(vt, o.v + (g - 6.4) * 0.9)
	if near > 90.0 and side_t > 0.0: to = lerpf(to, line + side_ * 1.0, 0.4)
	if push > 0.0:
		var best := 99.0
		for o: RefCounted in race.racers: if o != c and o.wrecked <= 0.0 and not o.done: var g: float = road.gap(c.s, o.s); if absf(g) < 6.0 and absf(o.d - c.d) < 5.0 and absf(g) < best: best = absf(g); to = o.d + signf(o.d - c.d) * 1.0
	# off its line the bend is tighter for it
	var off: float = absf(c.d - road.num(road.best, c.s)); vt *= 1.0 - clampf(off - 1.5, 0.0, 5.0) * 0.011 * clampf(absf(road.num(road.k, c.s + 20.0)) * 160.0, 0.0, 1.0)
	var o_ := aim(c, dt, to, ahead * (0.70 if c.has_meta("dodge") or push > 0.0 else 1.0), vt, 3.2); o_.boost = 1 if use > 0.0 and c.v < vt - 4.0 and absf(o_.x) < 0.3 else 0
	return o_
func cop(c: RefCounted, dt: float) -> Dictionary:
	var road: RefCounted = c.road; plan_t -= dt; if prey == null or prey.wrecked > 0.0 or prey.done or think <= 0.0: choose(c)
	if c.lost_for > 1.5: c.back()
	think -= dt; if prey == null: return aim(c, dt, 0.0, 30.0, 30.0, 3.0)
	var g: float = road.gap(c.s, prey.s); var ahead: float = 9.0 + c.v * 0.45; var to: float = road.num(road.best, c.s + ahead); var vt: float = prey.v + clampf(g * 0.55, -9.0, 26.0); c.nitro = 1.0
	if g < 34.0 and g > -14.0:
		if plan_t <= 0.0: var angry: bool = plan == "hang" and randf() < 0.45 + 0.17 * race.heat; plan_t = randf_range(2.4, 3.6) if angry else randf_range(3.0, 5.5) - 0.6 * race.heat; plan = ["pit", "ram", "box", "pit"][randi() % 4] if angry else "hang"; angle = 1.0 if c.d > prey.d else -1.0
		match plan:
			"hang":      # close behind, waiting for a chance
				vt = prey.v + clampf((g - 9.0) * 0.8, -8.0, 16.0); to = prey.d + angle * 1.0; ahead = 16.0
			"pit":       # nose beside the rear wheel, then turn in
				vt = prey.v + clampf((g - 3.2) * 1.6, -7.0, 14.0); to = prey.d + angle * 2.35; ahead = 14.0
				if absf(g - 3.2) < 1.3 and absf(c.d - prey.d) < 3.4: to = prey.d - angle * 1.2; ahead = 9.0
			"ram":       # alongside, then into the wall with you
				vt = prey.v + clampf((g - 0.2) * 1.5, -8.0, 14.0); to = prey.d + angle * 3.2; ahead = 14.0
				if absf(g) < 2.0: to = prey.d - angle * 2.0; ahead = 9.0
			"box":       # past you, in front of you, and then slower
				if g > -8.0 and angle != 0.0: vt = prey.v + 14.0; to = prey.d + angle * 3.6; ahead = 14.0
				else: angle = 0.0; to = prey.d; vt = prey.v * 0.86; if g < -16.0: vt = prey.v * 0.72
	elif g < 0.0: vt = maxf(prey.v * 0.55, 12.0)
	var most: float = road.num(road.plan, c.s + c.v * 0.10) * 1.10; var o := aim(c, dt, to, ahead, minf(vt, most), 3.4); o.boost = 2 if g > 55.0 else (1 if g > 14.0 or plan == "box" and g > -8.0 else 0); if o.gas < 0.5 or absf(o.x) > 0.5: o.boost = 0
	return o
func choose(c: RefCounted) -> void:
	think = randf_range(4.0, 7.0); var best := 1e9; prey = null
	for o: RefCounted in race.racers: if o.wrecked <= 0.0 and not o.done: var g: float = absf(c.road.gap(c.s, o.s)); g = g * (0.45 if o.who == "me" else 1.0) + randf() * 14.0; if g < best: best = g; prey = o
