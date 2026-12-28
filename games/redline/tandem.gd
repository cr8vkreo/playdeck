extends RefCounted
# Two cars, one road, door to door. First you follow, then they follow you. The one in front is judged like in practice; the one behind for staying close,
# for the same angle at the same moment, and for not touching. Then the two runs are added up.
const Racer := preload("racer.gd"); const Drift := preload("drift.gd")
const FROM := 250.0; const TO := 1596.0
const LOCALS := [          # who is up here at night: skill 0-1, how much angle, how close they dare, how often something goes wrong
	{id = "hana", name = "HANA", car = "wasp", paint = 6, livery = 1, mark = 0, skill = 0.30, angle = 0.80, near = 11.0, slip_up = 0.30, line = "Runs the tea house at the top. Small angles, no hurry", hint = "FIRST TIME UP HERE"},
	{id = "bram", name = "BRAM", car = "bruiser", paint = 3, livery = 2, mark = 9, skill = 0.40, angle = 1.18, near = 10.0, slip_up = 0.26, line = "Tyre dealer. All smoke, all angle, and the line suffers", hint = "WARMED UP"},
	{id = "leo", name = "LEOTIE", car = "vesper", paint = 1, livery = 4, mark = 2, skill = 0.64, angle = 1.0, near = 8.6, slip_up = 0.15, line = "Links the whole mountain into one slide", hint = "GETTING SERIOUS"},
	{id = "oswin", name = "OSWIN", car = "mako", paint = 8, livery = 3, mark = 11, skill = 0.80, angle = 1.05, near = 7.6, slip_up = 0.10, line = "Fast in, late, and close enough to read your plate", hint = "HARD"},
	{id = "noct", name = "NOCTURNE", car = "halo", paint = 11, livery = 0, mark = 9, skill = 0.96, angle = 1.12, near = 6.7, slip_up = 0.03, line = "Nobody has seen the face. A hand's width from your door", hint = "BEST UP HERE"}]
var road: RefCounted; var who: Dictionary; var leads := true; var pv := PackedFloat32Array(); var ps := PackedFloat32Array(); var pd := PackedFloat32Array(); var trail_d := PackedFloat32Array(); var trail_s := PackedFloat32Array(); var trail_t := PackedFloat32Array()
var od := 0.0; var odv := 0.0; var os_ := 0.0; var osv := 0.0; var wrote := {}; var weak := 1.0; var weak_t := 0.0; var clock := 0.0; var asked := -1; var bends: Array; var was_turn := 0.0; var gap := 0.0
func set_up(r: RefCounted, w: Dictionary, lead: bool, b: Array) -> void:
	road = r; who = w; leads = lead; bends = b; var n: int = r.n; pv.resize(n); ps.resize(n); pd.resize(n); for a: PackedFloat32Array in [trail_d, trail_s, trail_t]: a.resize(n)
	trail_t.resize(n); trail_t.fill(-1.0); trail_d.resize(n); trail_s.resize(n); var raw := PackedFloat32Array(); raw.resize(n); var hard: float = lerpf(4.6, 9.9, w.skill)
	for i in n: pv[i] = minf(27.5, sqrt(hard / maxf(0.004, absf(r.k[i])))); pd[i] = r.best[i] * lerpf(0.20, 0.72, w.skill)
	for t in 2:
		for j in n: var i := n - 1 - j; pv[i] = minf(pv[i], sqrt(pow(pv[(i + 1) % n], 2.0) + 2.0 * 5.2 * r.ds))
		for i in n: pv[(i + 1) % n] = minf(pv[(i + 1) % n], sqrt(pv[i] * pv[i] + 2.0 * lerpf(3.6, 5.4, w.skill) * r.ds))
	for i in b.size():          # the slide of each bend begins before it, and is kept up to the next one when that goes the same way
		var e: Dictionary = b[i]; var big: float = e.way * clampf(0.32 + 8.0 / e.wide, 0.38, 0.66) * w.angle; var next: Dictionary = b[(i + 1) % b.size()]; var a := int((e.s0 - 11.0) / r.ds); var z := int((e.s1 + 1.0) / r.ds); if next.way == e.way and r.gap(e.s1, next.s0) < 70.0: z = int((e.s1 + r.gap(e.s1, next.s0)) / r.ds)
		for j in range(a, z + 1): raw[posmod(j, n)] = big
	for i in n: var t := 0.0; var g := 0.0; for j in range(-4, 5): var f := exp(-j * j / 6.0); t += raw[posmod(i + j, n)] * f; g += f; ps[i] = t / g
	for t in 3: var o := pd.duplicate(); for i in n: pd[i] = (o[posmod(i - 2, n)] + o[posmod(i - 1, n)] + o[i] + o[(i + 1) % n] + o[(i + 2) % n]) * 0.2
func remember(me: RefCounted) -> void: var i = int(me.s / road.ds) % road.n; trail_d[i] = me.d; trail_s[i] = me.slip; trail_t[i] = clock
func begin(c: RefCounted) -> void: od = c.d - road.num(pd, c.s); odv = 0.0; os_ = 0.0; osv = 0.0; weak = 1.0; wrote = {}; was_turn = c.turned
func drive(c: RefCounted, me: RefCounted, dt: float) -> void:
	clock += dt; remember(me); c.ghost = maxf(0.0, c.ghost - dt); c.scrape = maxf(0.0, c.scrape - dt * 6.0); c.shoved = maxf(0.0, c.shoved - dt)
	if not wrote.is_empty():          # somebody ran into it: take over what that did
		od += clampf(c.d - wrote.d, -1.5, 1.5); var f := Vector2(c.u * cos(c.turned) - c.w * sin(c.turned), c.u * sin(c.turned) + c.w * cos(c.turned)) - (wrote.v as Vector2); odv += clampf(f.y, -6.0, 6.0) * 0.8; osv += clampf(c.r - wrote.r, -3.0, 3.0) * 0.6; c.v = maxf(0.0, wrote.speed + clampf(f.x, -8.0, 8.0))
	gap = road.gap(c.s, me.s) if not leads else road.gap(me.s, c.s); var q := -1
	for i in bends.size(): if c.s > bends[i].s0 - 14.0 and c.s < bends[i].s1: q = i
	if q >= 0 and q != asked: asked = q; if randf() < who.slip_up: weak = randf_range(0.35, 0.75); weak_t = randf_range(0.8, 1.7)          # a small mistake: less angle, a wider way, slower
	weak_t -= dt; weak = move_toward(weak, 1.0, dt * (0.9 if weak_t <= 0.0 else 0.0)); var fast: float = minf(road.num(pv, c.s), road.num(pv, c.s + 5.0)) * lerpf(0.86, 1.0, weak); var slip: float = road.num(ps, c.s) * weak; var d: float = road.num(pd, c.s) - signf(road.num(road.k, c.s)) * (1.0 - weak) * 1.6
	if leads: fast *= 1.0 if gap < 26.0 else clampf(1.0 - (gap - 26.0) * 0.012, 0.72, 1.0)
	else:          # the same way round as the car in front, a moment later
		var i = int(c.s / road.ds) % road.n; var t: float = clock - trail_t[i]; if trail_t[i] >= 0.0 and t < 4.0: var m = 0.62 * who.skill + 0.25; d = lerpf(d, trail_d[i], m); if absf(trail_s[i]) > 0.15 and absf(trail_s[i]) < 1.0: slip = lerpf(slip, trail_s[i], m * 0.7)
		var most := fast * 1.10 + 1.0; fast = clampf(me.v + (gap - who.near) * 1.25, 0.0, most); if gap < 5.4: fast = minf(fast, me.v - 2.0)
	fast = maxf(fast, 0.0); var push := clampf((fast - c.v) * 4.0, -9.5, lerpf(4.2, 6.6, who.skill)); c.v = maxf(0.0, c.v + push * dt); var v: float = c.v; slip *= smoothstep(6.0, 11.0, v)
	odv += (-od * 7.0 - odv * 4.6) * dt; od += odv * dt; osv += (-os_ * 26.0 - osv * 8.0) * dt; os_ = clampf(os_ + osv * dt, -0.9, 0.9)
	var to := d + od; var wall: float = road.half + 1.45 - 1.1 - absf(sin(slip)) * 1.7; if absf(to) > wall: if absf(odv) > 1.0: c.say("wall", absf(odv)); c.scrape = 1.0
	to = clampf(to, -wall, wall); var step_: float = v * dt; var before: float = c.s; var k: float = road.num(road.k, c.s); var side := clampf((to - c.d) * 7.0, -v * 0.35, v * 0.35); if v < 0.5: side = 0.0
	c.d += side * dt; var ahead := sqrt(maxf(0.0, v * v - side * side)); c.s = road.lap(c.s + ahead * dt / maxf(0.35, 1.0 - k * c.d)); c.total += road.gap(before, c.s); c.was_s = c.s; var psi := atan2(side, maxf(ahead, 0.5)); var turn := psi + slip + os_
	c.turned = lerp_angle(c.turned, turn, 1.0 - exp(-dt * 14.0)); var b := c.turned - psi as float; c.u = v * cos(b); c.w = -v * sin(b); c.r = (c.turned - was_turn) / maxf(dt, 0.001) + k * v; was_turn = c.turned; c.r = clampf(c.r, -4.0, 4.0)
	var much := smoothstep(0.12, 0.42, absf(b)); c.gas = clampf(0.35 + push * 0.12, 0.0, 1.0); c.stop = clampf(-push * 0.10 - 0.15, 0.0, 1.0); c.ax = push; c.ay = k * v * v; c.kr = lerpf(c.kr, much * 0.55, 1.0 - exp(-dt * 8.0)); c.delta = lerpf(c.delta, clampf(-b * 0.95 + k * 2.6, -0.75, 0.75), 1.0 - exp(-dt * 12.0)); c.skid = lerpf(c.skid, much * clampf(v / 9.0, 0.0, 1.0), 1.0 - exp(-dt * 14.0)); c.skid_rear = true; c.sing = c.skid
	c.height(dt); c.tell_(); c.sideways(dt); c.pose(dt); c.gear = 1; while c.gear < 6 and c.u > Racer.GEARS[c.gear - 1] * c.spec.top * 0.92: c.gear += 1
	c.rpm = lerpf(c.rpm, clampf(c.u * (1.0 + c.kr) / (Racer.GEARS[c.gear - 1] * c.spec.top), 0.2, 1.0), 1.0 - exp(-dt * 12.0)); wrote = {d = c.d, v = Vector2(c.u * cos(c.turned) - c.w * sin(c.turned), c.u * sin(c.turned) + c.w * cos(c.turned)), r = c.r, speed = v}
# ---- the judge of the pair: looks at the one behind
var close_sum := 0.0; var match_sum := 0.0; var own_sum := 0.0; var for_ := 0.0; var faults := {me = 0, them = 0}; var closeness := 0.0; var touch_t := 0.0
func watch(lead: RefCounted, chase: RefCounted, dt: float) -> void:
	touch_t = maxf(0.0, touch_t - dt); var g: float = road.gap(chase.s, lead.s); var side: float = absf(chase.d - lead.d); var far := sqrt(g * g + side * side); closeness = lerpf(closeness, clampf(1.0 - (far - 6.0) / 17.0, 0.0, 1.0) if g > -1.0 else 0.0, 1.0 - exp(-dt * 6.0))
	if absf(road.num(road.k, chase.s)) < 1.0 / 90.0 and absf(lead.slip) < 0.2: return
	for_ += dt; close_sum += closeness * dt; var same: float = 1.0 - clampf(absf(chase.slip - lead.slip) / 0.55, 0.0, 1.0); match_sum += (same if absf(lead.slip) > 0.15 or absf(chase.slip) > 0.15 else 0.3) * dt; own_sum += clampf(absf(chase.slip) / 0.42, 0.0, 1.0) * dt
func behind_score() -> float: return 100.0 * (0.52 * close_sum + 0.26 * match_sum + 0.22 * own_sum) / maxf(for_, 0.5)
