extends RefCounted
# Who sits in the other cars. Rivals race, and lean on you when you come alongside. The police do not care about winning.
var race: Node3D; var lane := 0.0; var skill := 1.0; var rage := 0.4; var think := 0.0; var push := 0.0; var use := 0.0; var plan := "chase"; var plan_t := 0.0; var prey: RefCounted; var angle := 0.0; var gave := 0.0; var far := 0.0
func aim(c: RefCounted, dt: float, to: float, ahead: float, vt: float, k: float) -> Dictionary:
	var road: RefCounted = c.road; var free: float = road.half - 0.9; to = dodge(c, clampf(to, -free, free), vt); var want := atan2(to - c.d, ahead); var bend: float = road.num(road.k, c.s + c.v * 0.12); var need: float = (want - c.psi) * k + bend * c.v * (1.0 - c.assist); var x := clampf(need * maxf(c.v, 8.0) / (c.spec.grip * c.help), -1.0, 1.0)
	var over: float = c.v - vt; return {x = x, gas = 1.0 if over < 0.0 else 0.0, brake = over > 2.0, boost = 0, dt = dt}
func dodge(c: RefCounted, to: float, _vt: float) -> float:      # the free place nearest to where it wants to be
	var road: RefCounted = c.road; var see: float = 22.0 + c.v * 1.55; var shut: Array = []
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
	var road: RefCounted = c.road; think -= dt; push = maxf(0.0, push - dt); use = maxf(0.0, use - dt); var ahead: float = 11.0 + c.v * 0.55; var to: float = road.num(road.best, c.s + ahead) * 0.86 + lane; var vt: float = minf(road.num(road.v, c.s + c.v * 0.10), road.num(road.v, c.s + c.v * 0.32) + 7.0) * skill * (1.0 + (c.pace - 1.0) * 1.0)
	if think <= 0.0:
		think = randf_range(0.7, 1.6); lane = randf_range(-1.6, 1.6)
		if c.nitro > 0.35 and road.num(road.v, c.s + 90.0) > 74.0 and randf() < 0.5: use = randf_range(0.8, 2.0)
		if randf() < rage and race.clock > 5.0: push = 1.3
	c.nitro = minf(1.0, c.nitro + dt * 0.045)
	if push > 0.0:
		var best := 99.0
		for o: RefCounted in race.racers: if o != c and o.wrecked <= 0.0 and not o.done: var g: float = road.gap(c.s, o.s); if absf(g) < 6.5 and absf(o.d - c.d) < 5.5 and absf(g) < best: best = absf(g); to = o.d + signf(o.d - c.d) * 1.2
	var w := aim(c, dt, to, (ahead if push <= 0.0 else 16.0) * (0.62 if c.has_meta("dodge") else 1.0), vt, 3.8); w.boost = 1 if use > 0.0 and c.v < vt - 1.0 else 0
	# through the tight ones they slide like everybody else
	c.stylish = true; c.was_brake = true
	return w
func cop(c: RefCounted, dt: float) -> Dictionary:
	var road: RefCounted = c.road; plan_t -= dt; if prey == null or prey.wrecked > 0.0 or prey.done or think <= 0.0: choose(c)
	think -= dt; if prey == null: return aim(c, dt, 0.0, 30.0, 50.0, 3.0)
	var g: float = road.gap(c.s, prey.s); var ahead: float = 10.0 + c.v * 0.45; var to: float = road.num(road.best, c.s + ahead) * 0.8; var vt: float = prey.v + clampf(g * 0.55, -9.0, 30.0); c.nitro = 1.0
	if g < 34.0 and g > -14.0:
		if plan_t <= 0.0: plan_t = randf_range(2.6, 4.6); plan = ["pit", "ram", "box", "pit"][randi() % 4]; angle = 1.0 if c.d > prey.d else -1.0
		match plan:
			"pit":       # nose beside the rear wheel, then turn in
				vt = prey.v + clampf((g - 3.1) * 1.6, -7.0, 16.0); to = prey.d + angle * 2.35; ahead = 13.0
				if absf(g - 3.1) < 1.3 and absf(c.d - prey.d) < 3.4: to = prey.d - angle * 1.6; ahead = 7.0
			"ram":       # alongside, then into the wall with you
				vt = prey.v + clampf((g - 0.2) * 1.5, -8.0, 16.0); to = prey.d + angle * 3.2; ahead = 13.0
				if absf(g) < 2.0: to = prey.d - angle * 2.5; ahead = 7.0
			"box":       # past you, in front of you, and then slower
				if g > -8.0 and angle != 0.0: vt = prey.v + 17.0; to = prey.d + angle * 3.6; ahead = 13.0
				else: angle = 0.0; to = prey.d; vt = prey.v * 0.86; if g < -16.0: vt = prey.v * 0.72
	elif g < 0.0: vt = maxf(prey.v * 0.55, 18.0)
	var most: float = road.num(road.v, c.s + c.v * 0.12) * 1.22; var w := aim(c, dt, to, ahead, minf(vt, most), 3.6); w.boost = 2 if g > 55.0 else (1 if g > 14.0 or plan == "box" and g > -8.0 else 0); if w.gas == 0.0: w.boost = 0
	return w
func choose(c: RefCounted) -> void:
	think = randf_range(4.0, 7.0); var best := 1e9; prey = null
	for o: RefCounted in race.racers: if o.wrecked <= 0.0 and not o.done: var g: float = absf(c.road.gap(c.s, o.s)); g = g * (0.45 if o.who == "me" else 1.0) + randf() * 14.0; if g < best: best = g; prey = o
