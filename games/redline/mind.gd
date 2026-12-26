extends RefCounted
# Who sits in the other cars. They drive the same car as you, on the same tyres, with the same wheel and pedals. Rivals race; in the street they also lean
# on you when you come alongside. The police do not care about winning.
var race: Node3D; var lane := 0.0; var skill := 1.0; var rage := 0.4; var think := 0.0; var push := 0.0; var use := 0.0; var plan := "chase"; var plan_t := 0.0; var prey: RefCounted; var angle := 0.0; var side_ := 0.0; var side_t := 0.0; var err := 0.0; var err_to := 0.0; var hold := 999.0; var takes := -1; var asked := -1
# Which way to turn the wheel to reach that place of the road that far ahead, and how much foot to reach that speed.
func aim(c: RefCounted, _dt: float, to: float, ahead: float, vt: float, k: float) -> Dictionary:
	var road: RefCounted = c.road; var free: Vector2 = road.room(c.s + ahead * 0.6, c.d); hold = 999.0; to = dodge(c, clampf(to, free.x - 0.1, free.y + 0.1), vt); vt = minf(vt, hold); var want := atan2(to - c.d, ahead); var bend: float = road.bend(c.s + c.v * 0.16, c.d); var turn: float = (want - c.psi) * k + bend * c.u; var need: float = turn * maxf(c.u, 6.0) - (turn - c.r) * -1.0 * minf(c.u, 30.0) * 0.10
	var most: float = c.most(c.v); var x: float = clampf(need / most, -1.0, 1.0); var spare := sqrt(maxf(0.12, 1.0 - pow(minf(1.0, absf(need) / most), 2.0)))
	# sliding: feet off, eyes where it should go
	var over: float = c.v - vt; var o := {x = x, gas = clampf(0.55 - over * 0.45, 0.0, 1.0) * lerpf(0.55, 1.0, spare), stop = clampf(over * 0.30 - 0.12, 0.0, 1.0) * spare, brake = false, boost = 0}
	if absf(c.slip) > 0.16: o.gas *= 0.35; o.stop *= 0.4
	if o.stop > 0.0: o.gas = 0.0
	o.brake = o.stop > 0.05; return o
# The short cut: whether it takes the next one, and where it has to steer for that. Gives nothing when it stays on the road.
func side_way(c: RefCounted, ahead: float) -> Array:
	var road: RefCounted = c.road; if c.d > 500.0: var l: Dictionary = road.lane_near(c.s); return [road.LANE, road.lnum(l, l.plan, c.s + c.v * 0.1)]
	for i in road.lanes.size():
		var l: Dictionary = road.lanes[i]; var g: float = road.gap(c.s, l.sg); if g < 0.0 or g > 130.0: continue
		if asked != i: asked = i; takes = i if randf() < 0.30 else -1
		if takes == i and road.gap(l.s0, c.s + ahead) > 0.0: return [l.side * road.lnum(l, l.off, c.s + ahead), minf(road.num(road.plan, c.s + c.v * 0.12), road.lnum(l, l.plan, c.s + c.v * 0.15) + maxf(0.0, road.gap(c.s, l.s0)) * 0.08)]
	return []
func dodge(c: RefCounted, to: float, _vt: float) -> float:      # the free place nearest to where it wants to be
	if c.d > 500.0: c.remove_meta("dodge"); return to
	var road: RefCounted = c.road; var see: float = 22.0 + c.v * 1.7; var shut: Array = []
	for h: Dictionary in race.hazards: var g: float = road.gap(c.s, h.s); if g > -h.long and g < see and not (c.who == "cop" and (h.get("law", false) or h.get("soft", false))):
		var due: float = clampf(g / maxf(c.v, 5.0), 0.0, 3.0); if h.has("free") and race.clock + due < h.free: hold = minf(hold, sqrt(2.0 * 9.0 * maxf(0.0, g - 14.0))); continue
		var go: float = h.get("v", 0.0) * due; shut.append([minf(h.d0, h.d0 + go) - 1.35, maxf(h.d1, h.d1 + go) + 1.35, 40.0])
	for t: Dictionary in race.others.all: var g: float = road.gap(c.s, t.s); if g > -8.0 and g < see * (1.1 if t.dir > 0.0 else 2.0) + (40.0 if t.kind == 2 else 0.0): shut.append([t.d - 2.9, t.d + 2.9, 30.0 if t.kind == 2 or t.dir < 0.0 or t.gone > 0.0 or t.has("stalled") else 16.0])
	for o: RefCounted in race.racers + race.cops: if o != c and (o.wrecked > 0.0 or o.v < 9.0): var g: float = road.gap(c.s, o.s); if g > -5.0 and g < see: shut.append([o.d - 2.6, o.d + 2.6, 24.0])          # nobody drives into a wreck on purpose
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
	var ahead: float = 9.0 + c.v * 0.52; var by: Array = side_way(c, ahead) if race.street else []; var line: float = road.num(road.best, c.s + ahead) if by.is_empty() else by[0]; var to: float = line; var vt: float = minf(road.num(road.plan, c.s + c.v * 0.06), road.num(road.plan, c.s + c.v * 0.22) + 2.0) * skill * sqrt(c.spec.grip * c.help / 1.30) * (1.0 + (c.pace - 1.0) * 0.6)
	if not by.is_empty(): vt = by[1] * skill; push = 0.0; if c.d > 500.0: use = 0.0; var q := aim(c, dt, line, 8.0 + c.v * 0.4, vt, 3.0); q.boost = 0; return q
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
		for o: RefCounted in [get_meta("at")] if has_meta("at") else race.racers: if o != c and o.wrecked <= 0.0 and not o.done: var g: float = road.gap(c.s, o.s); if absf(g) < 6.0 and absf(o.d - c.d) < 5.0 and absf(g) < best: best = absf(g); to = o.d + signf(o.d - c.d) * 1.0
	# off its line the bend is tighter for it
	var off: float = absf(c.d - road.num(road.best, c.s)); vt *= 1.0 - clampf(off - 1.5, 0.0, 5.0) * 0.011 * clampf(absf(road.num(road.k, c.s + 20.0)) * 160.0, 0.0, 1.0)
	var o_ := aim(c, dt, to, ahead * (0.70 if c.has_meta("dodge") or push > 0.0 else 1.0), vt, 3.2); o_.boost = 1 if use > 0.0 and c.v < vt - 4.0 and absf(o_.x) < 0.3 else 0
	return o_
# To a standstill, whichever way it rolls: in reverse the brake pedal is what drives it.
func halt(c: RefCounted) -> Dictionary: return {x = 0.0, gas = 0.55 if c.u < -0.5 else 0.0, stop = 1.0 if c.u > 0.5 else 0.0, brake = c.u > 0.5, boost = 0}
# Backing up: somebody stands behind it. Goes round them, on the side with more road.
func past(c: RefCounted, goal: Vector2) -> Vector2:
	var road: RefCounted = c.road; var near_ := -24.0; var out := goal
	for t: Variant in race.others.all + race.cops:
		if is_same(t, c): continue
		var q: float = road.gap(c.s, t.s); if q > -1.5 or q < maxf(near_, goal.x + 3.0) or absf(t.d - lerpf(c.d, goal.y, clampf(q / goal.x, 0.0, 1.0))) > 2.5 and absf(t.d - c.d) > 2.4: continue
		var side := 1.0 if c.d > t.d else -1.0
		if absf(c.d - t.d) < 1.8: side = -1.0 if t.d > 0.0 else 1.0
		if absf(t.d + side * 3.0) > road.half - 0.8: side = -side
		near_ = q; out = Vector2(minf(q - 3.0, -6.0) if absf(c.d - t.d) > 2.3 else minf(q + 2.5, -5.0), t.d + side * 3.0)
	return out
func escort(c: RefCounted, dt: float) -> Dictionary:          # nobody to chase: stays behind you, a little to the side
	var road: RefCounted = c.road; var me: RefCounted = race.me; var g: float = road.gap(c.s, me.s); if c.lost_for > 3.0: c.back()
	think -= dt; if think <= 0.0: think = 1.2; angle = -1.0 if me.d > 0.0 else 1.0
	if me.d > 500.0 or c.d > 500.0: return aim(c, dt, 0.0 if c.d < 500.0 else road.LANE, 26.0, clampf(me.v, 8.0, 24.0), 3.0)
	var vt: float = maxf(0.0, me.v + clampf((g - 13.0) * 0.6, -14.0, 20.0)); if g < 9.0 and me.v < 2.0 or g < -2.0 and me.v < 6.0: return halt(c)
	var o := aim(c, dt, me.d + angle * 3.4, 10.0 + c.v * 0.5, minf(vt, road.num(road.plan, c.s + c.v * 0.1) * 1.05), 3.2); o.boost = 1 if g > 60.0 and absf(o.x) < 0.4 else 0; return o
func cop(c: RefCounted, dt: float) -> Dictionary:
	if race.hunt and race.hunt.state != "chase" and c != race.me: return escort(c, dt)
	var road: RefCounted = c.road; plan_t -= dt; if prey == null or prey.wrecked > 0.0 or prey.done or think <= 0.0: choose(c)
	if c.lost_for > 1.5 and absf(road.gap(c.s, race.me.s)) > 80.0 or c.lost_for > 5.0: c.back()
	think -= dt; if c.get_meta("tired", false): c.nitro = 0.0; return aim(c, dt, road.half * 0.6 if c.d < 500.0 else road.LANE, 26.0, 14.0, 3.0)
	var me: RefCounted = race.me if race.hunt == null or race.hunt.sus == null else race.hunt.sus; var by: float = road.gap(c.s, me.s)
	if me.wrecked > 0.0 and by > -30.0 and by < 130.0 and c.d < 500.0:          # they stop beside a wreck instead of driving into it
		var side := 1.0 if c.d > me.d else -1.0; if me.d * side > road.half * 0.35: side = -side
		var q := aim(c, dt, me.d + side * 3.6, 14.0 + c.v * 0.3, sqrt(2.0 * 7.0 * maxf(0.0, by - 7.0)), 3.2); q.boost = 0; if by < 9.0: q.gas = 0.0; q.stop = 1.0 if c.v > 0.5 else 0.0; q.brake = c.v > 0.5
		return q
	if prey == null: return aim(c, dt, 0.0 if c.d < 500.0 else road.LANE, 30.0, 30.0, 3.0)
	if prey.d > 500.0 or c.d > 500.0:          # they follow you down a short cut, or wait for you where it ends
		var l: Dictionary = road.lane_near(c.s); var far: float = road.gap(c.s, prey.s); var see_: float = 9.0 + c.v * 0.45; c.nitro = 1.0
		if c.d > 500.0: var q := aim(c, dt, road.LANE, see_, minf(road.lnum(l, l.plan, c.s + 6.0) * 1.05, prey.v + clampf(far * 0.5, -6.0, 18.0)), 3.2); return q
		var in_: float = road.gap(c.s, l.sg); if in_ > 4.0 and road.gap(l.s0, c.s + see_) > 0.0: return aim(c, dt, l.side * road.lnum(l, l.off, c.s + see_), see_, minf(road.num(road.plan, c.s + c.v * 0.1) * 1.08, road.lnum(l, l.plan, c.s + c.v * 0.12) * 1.04 + maxf(0.0, road.gap(c.s, l.s0)) * 0.1), 3.2)
		return aim(c, dt, road.num(road.best, c.s + see_), see_, minf(road.num(road.plan, c.s + c.v * 0.10) * 1.08, prey.v + clampf(far * 0.4, -8.0, 14.0)), 3.2)
	var g: float = road.gap(c.s, prey.s); var ahead: float = 9.0 + c.v * 0.45; var to: float = road.num(road.best, c.s + ahead); var vt: float = prey.v + clampf(g * 0.55, -9.0, 26.0); c.nitro = 1.0
	if g < -3.0 and g > -300.0 and prey.u < 9.0 and c.d < 500.0:          # it went past: stops, and backs up to you
		var goal := Vector2(g, clampf(prey.d, 3.0 - road.half, road.half - 3.0)); goal = past(c, goal); var way := atan2(goal.y - c.d, goal.x); var off := wrapf(way - c.turned, -PI, PI); var fast := clampf(sqrt(2.0 * 3.5 * maxf(0.0, absf(g) - 7.0)) + maxf(0.0, -prey.u), 0.0, 9.0 + maxf(0.0, -prey.u)); if c.u > 11.0 or absf(g) < 7.5 and prey.u > -1.0: return halt(c)
		if absf(off) < PI * 0.5: return {x = clampf(off * 1.6, -1.0, 1.0), gas = 0.5 if c.u < fast else 0.0, stop = 0.4 if c.u > fast + 1.5 else 0.0, brake = false, boost = 0}
		return {x = clampf(-wrapf(off + PI, -PI, PI) * 1.6, -1.0, 1.0), gas = 0.35 if c.u < -fast - 1.5 else 0.0, stop = 0.7 if c.u > -fast else 0.0, brake = c.u > 0.5, boost = 0}
	if g < 34.0 and g > -14.0:
		if plan_t <= 0.0: var angry: bool = plan == "hang" and randf() < 0.22 + 0.10 * race.heat + 0.24 * race.law_.keen; plan_t = randf_range(2.2, 3.2) if angry else randf_range(4.6, 7.6) - 0.6 * race.heat - 1.8 * race.law_.keen; plan = ["pit", "ram", "box", "pit"][randi() % 4] if angry else "hang"; angle = 1.0 if c.d > prey.d else -1.0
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
	if race.hunt:
		prey = race.hunt.sus if race.hunt.state == "chase" else null
		if c != race.me and prey and race.hunt.gang.size() > 1:          # your partner takes one of the others
			var low := 140.0; for o: RefCounted in race.hunt.gang: var g: float = absf(c.road.gap(c.s, o.s)); if o != race.hunt.sus and not race.hunt.riding(o) and o.wrecked <= 0.0 and g < low: low = g; prey = o
		return
	for o: RefCounted in race.racers: if o.wrecked <= 0.0 and not o.done and not o.spent: var g: float = absf(c.road.gap(c.s, o.s)); g = g * (0.45 if o.who == "me" else 1.0) + randf() * 14.0; if g < best: best = g; prey = o
