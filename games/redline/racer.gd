extends RefCounted
# One car on the road, and how it drives. It lives in road terms: s along, d to the right, psi = where it travels against the road's direction,
# slip = how far the nose points away from where it travels. Everybody uses this: you, the rivals and the police.
const G := 25.0
const SPECS := {          # top speed m/s, pull, grip in bends, grip in a drift, weight, how fast the nitro fills
	vesper = {top = 83.0, acc = 18.0, grip = 28.5, drift = 40.0, mass = 1.0, nitro = 1.0, line = "Balanced. Goes where you point it"},
	mako = {top = 86.5, acc = 17.0, grip = 26.5, drift = 40.0, mass = 1.1, nitro = 0.95, line = "Long legs. Fastest on the straights"},
	bruiser = {top = 81.5, acc = 19.5, grip = 26.5, drift = 42.0, mass = 1.45, nitro = 1.05, line = "Heavy. Wins every shoving match"},
	wasp = {top = 80.5, acc = 20.5, grip = 31.0, drift = 41.0, mass = 0.85, nitro = 1.05, line = "Light. Sticks in the bends, hates contact"},
	halo = {top = 85.0, acc = 18.5, grip = 30.0, drift = 38.0, mass = 0.95, nitro = 0.85, line = "Fast everywhere, slower to fill the nitro"}}
var road: RefCounted; var spec: Dictionary; var name := ""; var who := "rival"          # me, rival, cop
var s := 0.0; var d := 0.0; var v := 0.0; var psi := 0.0; var slip := 0.0; var y := 0.0; var vy := 0.0; var air := false; var airtime := 0.0
var x := 0.0; var drifting := 0; var drift_t := 0.0; var straight := 0.0; var nitro := 0.35; var burn := 0; var charge := 0.0; var assist := 0.35; var pace := 1.0; var help := 1.0
var spin := 0.0; var spin_to := 0.0; var roll := 0.0; var roll_to := 0.0; var lap := 0; var total := 0.0; var done := false; var time := 0.0; var laps_t: Array = []; var lap_from := 0.0
var wrecked := 0.0; var ghost := 0.0; var flat := 0.0; var shove := 0.0; var shoved := 0.0; var shover: RefCounted; var lift: Callable; var crash := {}; var grade := 0.0; var brake := false; var gas := 0.0; var was_brake := false; var frozen := false
var up := Vector3.UP; var body := Vector3.ZERO; var bodyv := Vector3.ZERO; var bump := 0.0; var news: Array = []; var seen_v := 0.0; var scrape := 0.0; var gy := 0.0; var place := 1; var hang := 1.0; var stunts := 0; var tow := 0.0; var tough := 1.0; var stylish := false
func put(r: RefCounted, at: float, side: float, speed := 0.0) -> void: road = r; s = at; d = side; v = speed; psi = 0.0; slip = 0.0; x = 0.0; drifting = 0; air = false; vy = 0.0; spin = 0.0; roll = 0.0; spin_to = 0.0; roll_to = 0.0; y = floor_(); gy = y; up = road.frame(s).y; shove = 0.0; seen_v = speed
func say(what: String, much: Variant = 0.0) -> void: news.append([what, much])
func floor_() -> float: return road.at(s, d).y + (lift.call(s, d) if lift.is_valid() else 0.0)
func step(dt: float, w: Dictionary) -> void:
	if wrecked > 0.0: tumble(dt); return
	ghost = maxf(0.0, ghost - dt); flat = maxf(0.0, flat - dt); shoved = maxf(0.0, shoved - dt); scrape = maxf(0.0, scrape - dt * 6.0); var before := s; gas = w.gas; brake = w.brake; var tapped := brake and not was_brake; was_brake = brake; x = move_toward(x, w.x, dt * (6.0 if absf(w.x) > absf(x) else 9.0)); if frozen: v = move_toward(v, 0.0, dt * 40.0); gas = 0.0
	var k: float = road.num(road.k, s); var along := v * cos(psi) / maxf(0.35, 1.0 - k * d)
	if air: fly(dt, tapped, w.x)
	else: drive(dt, tapped, k, along)
	burn = 0 if nitro <= 0.0 or done or frozen or flat > 0.0 else int(w.boost)
	if burn > 0: nitro = maxf(0.0, nitro - dt * (0.17 if burn == 1 else 0.36)); if nitro <= 0.0: say("empty")
	psi += -k * along * dt; psi = clampf(psi, -1.25, 1.25)
	s += along * dt; d += (v * sin(psi) + shove) * dt; shove = move_toward(shove, 0.0, dt * 26.0); walls(dt); height(dt)
	if s >= road.len: s -= road.len
	elif s < 0.0: s += road.len
	total += road.gap(before, s); pose(dt)
func drive(dt: float, tapped: bool, k: float, along: float) -> void:
	var top: float = spec.top * pace * (1.0 + [0.0, 0.15, 0.27][burn] + tow * 0.05) * (0.62 if flat > 0.0 else 1.0); var pull: float = spec.acc * help
	if gas > 0.0 and not brake: v += (pull * (1.0 - pow(clampf(v / top, 0.0, 1.3), 1.7)) + [0.0, 13.0, 24.0][burn]) * gas * dt
	elif brake and drifting == 0 and not frozen: v = move_toward(v, 0.0, 36.0 * dt)
	elif burn > 0: v += 10.0 * dt
	else: v = move_toward(v, 0.0, (3.0 + v * 0.07) * dt)
	if v > top: v = move_toward(v, top, (4.0 + (v - top) * 1.2) * dt)
	v -= grade * 5.0 * dt; v = maxf(v, 0.0); var turn := 0.0
	if drifting == 0:
		var g: float = spec.grip * help * (0.6 if flat > 0.0 else 1.0); turn = x * minf(g / maxf(v, 8.0), 1.35) * clampf(v / 9.0, 0.0, 1.0); slip = lerpf(slip, x * 0.055 * clampf(v / 40.0, 0.0, 1.0) if not stylish or absf(k) < 0.0085 or v < 30.0 else signf(k) * 0.36, 1.0 - exp(-dt * (7.0 if not stylish else 3.2)))
		if tapped and absf(x) > 0.22 and v > 21.0: drifting = 1 if x > 0.0 else -1; drift_t = 0.0; straight = 0.0; v *= 0.975; say("drift")
	else:
		drift_t += dt; var into := x * drifting; var g: float = spec.drift * help; turn = drifting * g / maxf(v, 14.0) * (0.56 + 0.50 * into); slip = lerpf(slip, drifting * (0.44 + 0.27 * into + (0.08 if brake else 0.0)), 1.0 - exp(-dt * 4.6)); v -= (2.0 + 9.0 * absf(slip) * clampf(into, 0.0, 1.0)) * dt; if brake: v -= 9.0 * dt
		var worth := absf(slip) * v / 34.0 * dt; nitro = minf(1.0, nitro + worth * 0.15 * spec.nitro); charge = minf(3.0, charge + worth * 0.20)
		straight = straight + dt if into < 0.14 else 0.0
		if straight > (0.10 if into < -0.3 else 0.24) or v < 17.0: end_drift()
	turn += k * along * assist * (1.0 - absf(x) * 0.5) if v > 5.0 else 0.0; psi += turn * dt
	if absf(x) < 0.12 and drifting == 0: psi = lerpf(psi, 0.0, 1.0 - exp(-dt * assist * 2.4))
	if v < 12.0: psi = move_toward(psi, 0.0, dt * 1.4)
func end_drift() -> void:
	psi += slip * 0.16; slip *= 0.72; if drift_t > 0.75: var kick := clampf(drift_t * 2.4, 2.0, 7.0); v += kick; say("snap", drift_t)
	drifting = 0; drift_t = 0.0
# ---- off the ground
func height(dt: float) -> void:
	var g := floor_(); var vg := clampf((g - gy) / dt, -60.0, 60.0); gy = g; grade = clampf(vg / maxf(v, 10.0), -0.4, 0.4)
	if not air:
		var free := y + vy * dt - 0.5 * G * dt * dt
		if v > 26.0 and free > g + 0.05 and vy > -3.0 and (vy - vg > 5.0 or free > g + 0.5): lift_off()
		else: y = g; vy = lerpf(vy, minf(vg, 13.5), 1.0 - exp(-dt * 40.0))
		if not air: return
	vy -= G * dt; y += vy * dt; airtime += dt
	if y <= g: land(vy - vg, g)
func lift_off() -> void:
	air = true; airtime = 0.0; vy = minf(vy, 13.5); spin = 0.0; roll = 0.0; spin_to = 0.0; roll_to = 0.0; stunts = 0; hang = clampf(2.0 * vy / G + 0.12, 0.35, 2.4); say("air")
	if who == "me" and (drifting != 0 or brake) and hang > 0.62: var way := drifting if drifting != 0 else (1 if x >= 0.0 else -1); spin_to = -way * TAU
	drifting = 0
func fly(dt: float, tapped: bool, x_: float) -> void:
	slip = move_toward(slip, 0.0, dt * 0.8); psi += x * 0.10 * dt
	if who != "me": pass
	elif tapped and airtime > 0.05 and absf(roll - roll_to) < 0.2 and spin_to == 0.0:
		if absf(x_) > 0.3: roll_to += signf(x_) * TAU
		else: spin_to = TAU
	elif tapped and absf(x_) > 0.3 and spin_to == 0.0 and absf(roll_to - roll) < 1.6: roll_to += signf(x_) * TAU
	spin = move_toward(spin, spin_to, dt * TAU / minf(0.95, hang * 0.80)); roll = move_toward(roll, roll_to, dt * TAU / minf(0.62, hang * 0.62))
	if airtime > 0.35: nitro = minf(1.0, nitro + dt * 0.10 * spec.nitro); charge = minf(3.0, charge + dt * 0.22)
func land(hard: float, g: float) -> void:
	air = false; y = g; vy = maxf((g - gy) / 0.016, -4.0); bodyv.y += clampf(hard * 0.32, -5.0, 0.0); var off := maxf(absf(spin_to - spin), absf(roll_to - roll))
	if off > 1.9 and who != "cop": wreck(Vector3(0, 5, 0), "Landed on its side", null); return
	var turns := int(roundf(absf(roll_to) / TAU)); var flips := int(roundf(absf(spin_to) / TAU)); say("land", absf(hard)); if turns + flips > 0: nitro = minf(1.0, nitro + 0.22 * (turns + flips)); charge = minf(3.0, charge + 0.35 * (turns + flips)); say("stunt", [turns, flips])
	elif airtime > 0.9: say("jump", airtime)
	spin = 0.0; roll = 0.0; spin_to = 0.0; roll_to = 0.0
# ---- the sides
func walls(dt: float) -> void:
	var edge: float = road.half + 0.55 - absf(sin(slip)) * 0.9; if absf(d) <= edge: return
	var out := signf(d); var hit := (v * sin(psi) + shove) * out; d = out * edge
	if air and y > gy + 2.2 and hit < 6.0: psi = -out * absf(psi) * 0.3; return
	if hit > 0.6:
		if hit > 21.0 * tough and ghost <= 0.0 or (shoved > 0.0 and shover != null and hit > (6.5 if who != "rival" or shover.who != "rival" else 13.0) and ghost <= 0.0): wreck(road.vec(road.R, s) * -out * 6.0 + Vector3(0, 6.5, 0), "Into the wall", shover if shoved > 0.0 else null); return
		say("wall", hit); v *= 1.0 - minf(0.30, hit * 0.014); bodyv.z += out * hit * 0.10
	scrape = 1.0; v = maxf(0.0, v - (5.0 + v * 0.05) * dt); psi = -out * absf(psi) * (0.32 if hit > 3.0 else 0.0) - out * 0.012; shove = minf(shove * out, 0.0) * out * 0.3
	if drifting == out as int: end_drift()
# ---- wrecks: a body thrown through the air until the clock runs out
func wreck(push: Vector3, why: String, by: RefCounted) -> void:
	if wrecked > 0.0 or ghost > 0.0: return
	var f: Basis = road.frame(s); var go := f * Basis(Vector3.UP, -psi) * Vector3(0, 0, v * 0.82); wrecked = 2.3 if who == "me" else 2.7; crash = {p = road.at(s, d, 0.0) * Vector3(1, 0, 1) + Vector3(0, y + 0.2, 0), v = go + push, b = f * Basis(Vector3.UP, -psi - slip), w = Vector3(randf_range(-2, 2) + go.z * 0.05, randf_range(-3, 3), randf_range(-2, 2) - go.x * 0.05) + f.z * (6.5 * (1.0 if randf() < 0.5 else -1.0)), why = why, by = by}; drifting = 0; air = false; burn = 0; say("wreck", why)
func tumble(dt: float) -> void:
	var c := crash; c.v.y -= G * dt; c.p += c.v * dt; var q: Vector3 = c.w; if q.length() > 0.01: c.b = (Basis(q.normalized(), q.length() * dt) * c.b).orthonormalized()
	var here := near_(c.p); var g: float = road.at(here.x, clampf(here.y, -road.half - 1.4, road.half + 1.4)).y + 0.45
	if absf(here.y) > road.half + 0.9 and c.p.y < g + 1.6: var r: Vector3 = road.vec(road.R, here.x) * signf(here.y); var o: float = c.v.dot(r); if o > 0.0: c.v -= r * o * 1.5; c.w *= 0.8; say("crunch", o)
	if c.p.y < g: c.p.y = g; if c.v.y < -2.0: say("crunch", -c.v.y)
	if c.p.y <= g + 0.01: c.v.y = absf(c.v.y) * 0.38; c.v.x *= exp(-dt * 1.7); c.v.z *= exp(-dt * 1.7); c.w = c.w * exp(-dt * 1.3) * (0.90 if absf(c.v.y) > 1.0 else 1.0)
	var gone: float = road.gap(s, here.x); if absf(gone) < 60.0 and gone > 0.0: total += gone; s = road.lap(here.x)
	wrecked -= dt; if wrecked <= 0.0: wrecked = 0.0; back()
func near_(p: Vector3) -> Vector2:        # which place of the road is this
	var a := s; for i in 5: a += clampf((p - road.mid(a)).dot(road.vec(road.T, a)), -12.0, 12.0)
	return Vector2(a, (p - road.mid(a)).dot(road.vec(road.R, a)))
func back() -> void: var keep := total; put(road, s, road.num(road.best, s) * 0.5, minf(46.0, road.num(road.v, s))); total = keep; ghost = 2.0; nitro = maxf(nitro, 0.25); body = Vector3.ZERO; bodyv = Vector3.ZERO; say("back")
# ---- how it sits on its springs; and where it is, for whoever draws it
func pose(dt: float) -> void:
	var pull := (v - seen_v) / dt; seen_v = v; var lean := (x * 0.05 + drifting * 0.055) * clampf(v / 45.0, 0.0, 1.0); var want := Vector3(clampf(-pull * 0.0022, -0.045, 0.06) if not air else 0.0, 0.0, lean); bodyv += ((want - body) * 95.0 - bodyv * 11.0) * dt; body += bodyv * dt; body = body.clamp(Vector3(-0.16, -0.22, -0.2), Vector3(0.16, 0.25, 0.2)); up = up.lerp(road.frame(s).y if not air else Vector3.UP, 1.0 - exp(-dt * (16.0 if not air else 2.0))).normalized()
func where() -> Transform3D:
	if wrecked > 0.0: return Transform3D(crash.b, crash.p - crash.b.y * 0.45)
	var f: Basis = road.frame(s); var z := (f.z - up * f.z.dot(up)).normalized(); var b := Basis(up.cross(z).normalized(), up, z); var p: Vector3 = road.at(s, d); p.y = y; var nose := atan(grade) if not air else atan2(vy, maxf(v, 20.0)) * 0.55; var road_nose := asin(clampf(z.y, -1.0, 1.0)); b = b * Basis(Vector3.UP, -psi - slip + spin); b = b * Basis(Vector3.RIGHT, -(nose - road_nose) if air or lift.is_valid() and nose > road_nose + 0.02 else 0.0)
	if roll != 0.0: p += Vector3.UP * 0.55 * (1.0 - cos(roll)); b = b * Basis(Vector3(0, 0, 1), roll)
	return Transform3D(b, p)
