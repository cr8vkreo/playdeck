extends Node3D
# Everything that moves on the road, and what happens when two of them want the same place.
const Racer := preload("racer.gd"); const Mind := preload("mind.gd"); const Car := preload("car.gd"); const Shade := preload("shade.gd"); const Stage := preload("events.gd"); const Fx := preload("fx.gd")
const NAMES := ["Ines", "Kofi", "Marlow", "Yuna", "Dex", "Sable", "Rook", "Vega", "Tamsin", "Odell"]
signal told(what: String, more: Variant)
var world: Node3D; var road: RefCounted; var me: RefCounted; var racers: Array = []; var cops: Array = []; var minds := {}; var looks := {}; var traffic: Array = []; var hazards: Array = []; var clock := 0.0; var go := -3.6; var laps := 2; var kind := "race"; var events: Node3D; var fx: Node3D; var order: Array = []; var auto := false; var level := 1
var heat := 0.0; var chase := false; var calm := 22.0; var lost := 0.0; var caught := false; var next_unit := 0.0; var next_block := 14.0; var busted := 0.0; var police := true; var busy := true; var score := 0.0; var busts := 0; var felled := 0; var cop_felled := 0; var guard := false; var street := true; var helper: RefCounted; var tinted := 0.0
var test := {}; var near_t := {}; var slick := 1.0; var trail: Array = []; var show_t := 0.0; var blocks: Array = []; var dark: Array = []
func set_up(w: Node3D, how: Dictionary) -> void:
	world = w; road = w.road; kind = how.kind; test = how.get("test", {}); laps = how.get("laps", 2); police = how.get("police", true); busy = how.get("traffic", true); level = how.get("level", 1); street = how.get("street", true) and kind != "time"; slick = road.slick; fx = Fx.new(); add_child(fx); fx.build(self); events = Stage.new(); add_child(events); events.race = self; events.road = road
	if street: events.build(self)
	blocks.clear(); var n: int = how.get("field", 8) if kind == "race" else 1; var ids: Array = Car.IDS; var names := NAMES.duplicate(); names.shuffle(); var where: int = mini(n - 1, how.get("start", 5))
	for i in n:
		var c := Racer.new(); var mine := i == where or n == 1; var l: Dictionary = how.look if mine else {car = ids[(i * 2 + 1 + i / 5) % 5], paint = (i * 5 + 2) % 12, livery = [0, 1, 2, 0, 4, 3, 5, 0][i % 8], mark = [9, 11, 9, 2, 11, 11, 9, 0][i % 8]}
		c.who = "me" if mine else "rival"; c.spec = Racer.SPECS[l.car]; c.name = "You" if mine else names[i]; c.put(road, road.len - 14.0 - i * 7.5, 3.1 if i % 2 else -3.1); c.total = -14.0 - i * 7.5; c.lift = events.lift if street else Callable(); c.wet = slick; c.solid_only = not street; c.fuel = street; c.fine = 4 if mine else 2; if not street: c.tough = 99.0
		racers.append(c); dress(c, l, mine)
		if mine: me = c; aid(how.get("aid", {}))
		else: brain(c, 0.875 + 0.032 * level + 0.007 * (n - i) + randf_range(-0.006, 0.006))
	if not test.is_empty(): me.put(road, test.from, 0.0); me.total = 0.0; go = -2.2
	order = racers.duplicate(); if busy: cars_about()
	if kind == "chase": heat = 1.2; calm = 5.0
func brain(c: RefCounted, skill: float) -> void: var m := Mind.new(); m.race = self; m.skill = skill; m.rage = 0.25 + 0.15 * level; m.lane = randf_range(-1.5, 1.5); minds[c] = m; c.assist = 0.92; c.tcs = 1; c.calm_ = 0; c.manual = false; c.follow = 0.0; c.brakes = false; if street and c != me: c.tough = 1.35
func aid(a: Dictionary) -> void: me.assist = [0.55, 0.76, 0.90][a.get("steer", 1)]; me.follow = [0.0, 0.0, 0.55][a.get("steer", 1)]; me.tcs = a.get("tcs", 1); me.calm_ = a.get("esc", 1); me.brakes = a.get("brakes", false); me.manual = a.get("manual", false)
func dress(c: RefCounted, l: Dictionary, near: bool) -> void:
	var node := Car.new(); add_child(node); node.dress(l, near, world.shade); node.light("gain", world.look.gain); node.light("solid", 1.0 if near else 0.0); var sh := MeshInstance3D.new(); sh.mesh = PlaneMesh.new(); sh.material_override = dark_mat(); sh.sorting_offset = 6; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sh); looks[c] = {car = node, shadow = sh, skid = [null, null], smoke = 0.0, flame = fx.flame(node, l.car)}
	if c.who == "cop": var b := MeshInstance3D.new(); b.mesh = world.props.bar; var m: ShaderMaterial = world.shade.mat(Shade.PROP, "", {bright = 5.0}); b.material_override = m; node.body.add_child(b); b.position = Vector3(0, node.info.size[4] - 0.02, -0.15); looks[c].bar = m
func dark_mat() -> ShaderMaterial:
	if dark.is_empty(): dark.append(world.shade.mat(Shade.SHADOW, ", blend_mix, depth_draw_never", {dark = 0.72 if world.look.night < 0.5 else 0.85}))
	return dark[0]
func me_car() -> String: return looks[me].car.look.car
func bye(c: RefCounted) -> void: looks[c].car.queue_free(); looks[c].shadow.queue_free(); looks.erase(c); minds.erase(c); cops.erase(c)

# ---- one step of the world
func step(dt: float, wish: Dictionary) -> void:
	clock += dt; go += dt; var before := go - dt
	for i in 3: if before < i - 3.0 and go >= i - 3.0: told.emit("count", 3 - i)
	if before < 0.0 and go >= 0.0:
		told.emit("go", 0); clock = 0.0; for c: RefCounted in racers: c.time = 0.0; if c.who != "me": c.v = randf_range(0.5, 4.0)
		if wish.gas > 0.5 and wish.get("rev", 0.0) > 0.15 and wish.rev < 0.75: me.v = 9.0; me.kr = 0.0; me.nitro = minf(1.0, me.nitro + 0.2); told.emit("launch", 0)
	if street: events.step(dt)
	if go < 0.0: me.gas = wish.gas; me.rpm = lerpf(me.rpm, 0.18 + 0.72 * wish.gas + 0.03 * sin(show_t * 47.0) * wish.gas, 1.0 - exp(-dt * 9.0)); draw(dt); return
	for c: RefCounted in racers:
		var w: Dictionary = wish if c == me and not auto and not guard else (helper.rival(c, dt) if c == me and helper and not auto else {}) if c == me and not auto else minds[c].rival(c, dt) if minds.has(c) else {x = 0.0, gas = 0.0, brake = false, boost = 0}
		if c.done and c == me:
			if not minds.has(c): brain(c, 0.8)
			w = minds[c].rival(c, dt); w.boost = 0
		c.time += dt if not c.done else 0.0; if c != me: var g: float = me.total - c.total; var k := 1.0 if street else 0.35; c.pace = clampf(1.0 + g * 0.0006 * k, 1.0 - 0.09 * k, 1.0 + (0.06 + 0.02 * level) * k) if not c.done else 0.8; c.help = 1.06 if street and g > 90.0 and not c.done else 1.0
		c.tow = 0.0; for o: RefCounted in racers: if o != c and o.wrecked <= 0.0: var q: float = road.gap(c.s, o.s); if q > 4.6 and q < 38.0 and absf(o.d - c.d) < 1.9 and c.v > 30.0: c.tow = maxf(c.tow, 1.0 - (q - 4.6) / 45.0)
		if c.tow > 0.0: c.nitro = minf(1.0, c.nitro + dt * 0.05); c.charge = minf(3.0, c.charge + dt * 0.07)
		if c == me: me.want_v = minf(road.num(road.plan, me.s + me.v * 0.10), road.num(road.plan, me.s + me.v * 0.30) + 2.0) * sqrt(me.spec.grip / 1.30) * 0.97
		c.step(dt, w); if kind != "chase": lapped(c)
	if kind != "time" and street: law(dt)
	for c: RefCounted in cops.duplicate(): var m: RefCounted = minds[c]; c.step(dt, m.cop(c, dt) if not c.frozen else {x = 0.0, gas = 0.0, brake = false, boost = 0}); if c.get_meta("dead", false) and c.wrecked <= 0.0: bye(c)
	var all: Array = racers + cops
	for i in all.size(): for j in range(i + 1, all.size()): touch(all[i], all[j])
	roads(dt); solid(all); for c: RefCounted in all: tell(c)
	order.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return (a.done and (not b.done or a.time < b.time)) or (not b.done and a.total > b.total)); for i in order.size(): order[i].place = i + 1
	draw(dt)
func lapped(c: RefCounted) -> void:
	var l := int(floorf(c.total / road.len)); if l <= c.lap: return
	if c.lap >= 0 and l > 0: c.laps_t.append(c.time - c.lap_from); c.lap_from = c.time; if c == me and not c.done: told.emit("lap", [l, c.laps_t[-1]])
	c.lap = l; if kind != "chase" and l >= laps and not c.done: c.done = true; if c == me: told.emit("finish", c.place)
# ---- contact: two boxes that turn, meet at a corner, and push each other there
func touch(a: RefCounted, b: RefCounted) -> void:
	if a.wrecked > 0.0 or b.wrecked > 0.0 or a.ghost > 0.0 or b.ghost > 0.0 or absf(a.y - b.y) > 1.3: return
	var g: float = road.gap(a.s, b.s); if absf(g) > 5.0 or absf(b.d - a.d) > 5.0: return
	var o := meet(Vector2(0.0, a.d), a.turned, Racer.LONG, Racer.WIDE, Vector2(g, b.d), b.turned, Racer.LONG, Racer.WIDE); if o.is_empty(): return
	var n: Vector2 = o[0]; var deep: float = o[1]; var at: Vector2 = o[2]; var ma: float = a.spec.kg; var mb: float = b.spec.kg; var fa := mb / (ma + mb)          # n looks from a to b
	a.s = road.lap(a.s - n.x * deep * fa); a.d -= n.y * deep * fa; b.s = road.lap(b.s + n.x * deep * (1.0 - fa)); b.d += n.y * deep * (1.0 - fa)
	var ra := at - Vector2(0.0, a.d); var rb := at - Vector2(g, b.d); var hit := bang(a, b, ma, mb, ra, rb, n); a.walls(); b.walls(); if a.wrecked > 0.0 or b.wrecked > 0.0 or hit < 0.4: return
	# who did it: whoever was going into the other
	var va := speed_of(a).dot(n); var vb := -speed_of(b).dot(n); var atk: RefCounted = a if va > vb else b; var vic: RefCounted = b if atk == a else a; var from := ra if vic == a else rb; if hit > 1.6: vic.shoved = 1.4; vic.shover = atk; vic.set_meta("force", hit)
	if atk.who == "cop" and hit > 1.0 and absf(n.y) > 0.6 and from.x < -0.8: vic.r += signf(n.y) * (1.0 if vic == a else -1.0) * minf(0.35 + hit * 0.10, 1.2); vic.say("pit")
	var p: Vector3 = road.at(a.s + at.x, at.y, 0.6); fx.sparks(p, road.vec(road.T, a.s) * a.v * 0.8, int(clampf(hit * 2.0, 3.0, 14.0)), 5.0); a.bodyv.z -= n.y * minf(hit, 10.0) * 0.08; b.bodyv.z += n.y * minf(hit, 10.0) * 0.08; if hit > 1.0: told.emit("thump", [atk, vic, hit, p])
	if street and (hit > 17.0 or atk.burn == 2 and hit > 8.0) and absf(n.x) > 0.7: vic.shover = atk; vic.tell_(); vic.wreck(road.vec(road.R, vic.s) * randf_range(-4, 4) + Vector3(0, 6, 0), "Hit from behind" if from.x < 0.0 else "Head on", atk)
static func speed_of(c: RefCounted) -> Vector2: return Vector2(c.u * cos(c.turned) - c.w * sin(c.turned), c.u * sin(c.turned) + c.w * cos(c.turned))
static func bang(a: RefCounted, b: RefCounted, ma: float, mb: float, ra: Vector2, rb: Vector2, n: Vector2) -> float:
	var v: Vector2 = speed_of(b) + Vector2(-rb.y, rb.x) * b.r - speed_of(a) - Vector2(-ra.y, ra.x) * a.r; var vn: float = -v.dot(n); if vn <= 0.0: return 0.0
	var ia := 1.0 / ma; var ib := 1.0 / mb; var j: float = vn * 1.18 / (ia + ib + pow(ra.cross(n), 2.0) * ia / Racer.INERTIA + pow(rb.cross(n), 2.0) * ib / Racer.INERTIA); var t := Vector2(-n.y, n.x); var vt: float = v.dot(t); var f: float = clampf(-vt / (ia + ib + pow(ra.cross(t), 2.0) * ia / Racer.INERTIA + pow(rb.cross(t), 2.0) * ib / Racer.INERTIA), -0.28 * j, 0.28 * j); var P: Vector2 = n * j + t * f
	b.take(P.x * ib, P.y * ib, rb.x, -rb.y); a.take(-P.x * ia, -P.y * ia, ra.x, -ra.y); return vn
# Do two turned boxes overlap: the way out, how deep, and where they touch. Along the road is x, across it y.
static func meet(pa: Vector2, ta: float, la: float, wa: float, pb: Vector2, tb: float, lb: float, wb: float) -> Array:
	var ax := Vector2(cos(ta), sin(ta)); var ay := Vector2(-ax.y, ax.x); var bx := Vector2(cos(tb), sin(tb)); var by := Vector2(-bx.y, bx.x); var c := pb - pa; var best := 1e9; var way := Vector2.ZERO
	for n: Vector2 in [ax, ay, bx, by]:
		var far := absf(ax.dot(n)) * la + absf(ay.dot(n)) * wa + absf(bx.dot(n)) * lb + absf(by.dot(n)) * wb; var q := c.dot(n); var deep := far - absf(q); if deep <= 0.0: return []
		if deep < best: best = deep; way = n if q >= 0.0 else -n
	var sum := Vector2.ZERO; var k := 0
	for e: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var q := pa + ax * e.x * la + ay * e.y * wa; var h := q - pb; if absf(h.dot(bx)) <= lb + 0.02 and absf(h.dot(by)) <= wb + 0.02: sum += q; k += 1
		q = pb + bx * e.x * lb + by * e.y * wb; h = q - pa; if absf(h.dot(ax)) <= la + 0.02 and absf(h.dot(ay)) <= wa + 0.02: sum += q; k += 1
	return [way, best, sum / k if k > 0 else (pa + pb) * 0.5]
func tell(c: RefCounted) -> void:
	for n: Array in c.news:
		if n[0] == "wreck": fallen(c)
		if n[0] == "wall" and n[1] > 1.5 or n[0] == "crunch": var p: Vector3 = looks[c].car.global_position; fx.sparks(p + Vector3(0, 0.4, 0), road.vec(road.T, c.s) * c.v * 0.7, 14 if n[0] == "crunch" else 10, 6.0); if n[0] == "crunch": fx.debris(p, Vector3(0, 3, 0) + road.vec(road.T, c.s) * 14.0, 3, looks[c].car.look.paint)
		if c == me or n[0] in ["wreck", "wall", "crunch"]: told.emit(n[0] if c == me else "other_" + n[0], [c, n[1]])
	c.news.clear()
func fallen(c: RefCounted) -> void:
	var p: Vector3 = looks[c].car.global_position; fx.boom(p, 0.6 if c != me else 0.26); fx.debris(p, road.vec(road.T, c.s) * c.v * 0.6 + Vector3(0, 6, 0), 16, looks[c].car.look.paint); looks[c].car.light("hit", Vector4(randf_range(-0.7, 0.7), 0.6, [2.1, -1.8][randi() % 2], 1.0)); var by: RefCounted = c.crash.by
	if c.who == "cop": c.set_meta("dead", true); if by == me or me.wrecked <= 0.0 and absf(road.gap(c.s, me.s)) < 40.0: by = me; cop_felled += 1; heat = minf(3.0, heat + 0.25); score += 1500.0
	if by == me and c != me: me.nitro = minf(1.0, me.nitro + 0.5); me.charge = minf(3.0, me.charge + 0.6); if c.who == "rival": felled += 1; heat += 0.28
	told.emit("felled", [c, by])
# ---- things that stand in the way: fallen towers, roadblocks, spikes
func solid(all: Array) -> void:
	for h: Dictionary in hazards.duplicate():
		if h.has("until") and clock > h.until:
			hazards.erase(h); if h.has("node") and is_instance_valid(h.node): h.node.queue_free()
			continue
		for c: RefCounted in all:
			if c.wrecked > 0.0 or c.ghost > 0.0 and not h.get("soft", false): continue
			var g: float = road.gap(c.s, h.s); if absf(g) > h.long * 0.5 + 2.0 or c.d < h.d0 - 0.85 or c.d > h.d1 + 0.85 or c.y > road.at(h.s, c.d).y + h.high: continue
			if h.get("soft", false):
				if c.who != "cop" and c.flat <= 0.0: c.flat = 3.6; if c == me: told.emit("spiked", 0)
				continue
			if c.who == "cop" and h.get("law", false): continue
			if c.v > 21.0: c.tell_(); c.wreck(Vector3(0, 7.5, 0), h.get("why", "Wreckage"), h.get("by"))
			else: c.u *= -0.25; c.w *= 0.3; c.r += dt_side(c, h) * 3.0; c.s = road.lap(c.s - signf(g) * 0.25); c.d += 1.2 * dt_side(c, h); c.tell_(); c.say("wall", c.v + 2.0)
func dt_side(c: RefCounted, h: Dictionary) -> float: return -0.1 if c.d < (h.d0 + h.d1) * 0.5 else 0.1
# ---- the other people on the road
func cars_about() -> void:
	for i in 8: var t := {s = 0.0, d = 0.0, v = 22.0, kind = [0, 1, 0, 2][i % 4], gone = 0.0, node = null, c = Color.from_hsv(randf(), [0.0, 0.5, 0.1, 0.0][i % 4], randf_range(0.35, 0.95)), p = Vector3.ZERO, vel = Vector3.ZERO, b = Basis(), w = Vector3.ZERO, seen = false}; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = world.props.lorry if t.kind == 2 else world.props.van; m.instance_count = 1; m.set_instance_color(0, t.c); m.set_instance_transform(0, Transform3D()); var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.material_override = van_mat(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); t.node = mi; var sh := MeshInstance3D.new(); sh.mesh = PlaneMesh.new(); sh.material_override = dark_mat(); sh.sorting_offset = 6; mi.add_child(sh); sh.scale = Vector3(1.35, 1, 3.0 if t.kind < 2 else 5.4); sh.position.y = 0.04; place_van(t, 160.0 + i * 95.0 + randf() * 40.0); traffic.append(t)
var van_: ShaderMaterial
func van_mat() -> ShaderMaterial:
	if van_ == null: van_ = world.shade.mat(Shade.PROP, "", {lift = 0.35})
	return van_
func place_van(t: Dictionary, ahead: float) -> void: t.s = road.lap((me.s if me else 0.0) + ahead); t.d = (road.half * 0.52) * (1.0 if randf() < 0.6 else -1.0); t.v = randf_range(20.0, 28.0); t.gone = 0.0; t.seen = false
func roads(dt: float) -> void:
	for t: Dictionary in traffic:
		if t.gone > 0.0:
			t.gone -= dt; t.vel.y -= 25.0 * dt; t.p += t.vel * dt; t.b = (turn(t.w, dt) * t.b).orthonormalized(); var gy: float = road.at(t.s, t.d).y; if t.p.y < gy + 0.4 and t.vel.y < 0.0: t.vel.y = -t.vel.y * 0.35; t.vel *= 0.85; t.w *= 0.7; t.p.y = gy + 0.4
			t.node.transform = Transform3D(t.b, t.p); if t.gone <= 0.0: place_van(t, randf_range(420.0, 800.0))
			continue
		t.s = road.lap(t.s + t.v * dt / maxf(0.4, 1.0 - road.num(road.k, t.s) * t.d)); var g: float = road.gap(me.s, t.s); t.node.transform = Transform3D(road.frame(t.s), road.at(t.s, t.d)); if g < -160.0: place_van(t, randf_range(420.0, 800.0)); continue
		for o: Dictionary in traffic: if o != t and o.gone <= 0.0 and absf(o.d - t.d) < 2.0: var q: float = road.gap(t.s, o.s); if q > 0.0 and q < 16.0: t.v = minf(t.v, o.v)
		var long := 5.0 if t.kind < 2 else 7.2
		for c: RefCounted in racers + cops:
			if c.wrecked > 0.0 or c.ghost > 0.0 or c.air and c.y > road.at(t.s, t.d).y + 2.0: continue
			var q: float = road.gap(c.s, t.s); var side: float = absf(c.d - t.d)
			if absf(q) < long and side < 2.05:
				var o := meet(Vector2(0.0, c.d), c.turned, Racer.LONG, Racer.WIDE, Vector2(q, t.d), 0.0, 2.35 if t.kind < 2 else 4.6, 0.98 if t.kind < 2 else 1.2); if o.is_empty(): continue
				var n: Vector2 = o[0]; var m: float = [1500.0, 1700.0, 7000.0][t.kind]; var close: float = (speed_of(c) - Vector2(t.v, 0.0)).dot(n); c.s = road.lap(c.s - n.x * o[1]); c.d -= n.y * o[1]; if close < 0.3: continue
				if t.kind == 2 and close > 19.0: c.tell_(); c.wreck(Vector3(0, 6, 0), "Into a lorry", null); t.v += 4.0; told.emit("traffic", [c, road.at(t.s, t.d)]); continue
				var j: float = close * 1.15 / (1.0 / c.spec.kg + 1.0 / m); var ra: Vector2 = o[2] - Vector2(0.0, c.d); c.take(-n.x * j / c.spec.kg, -n.y * j / c.spec.kg, ra.x, -ra.y); c.tell_(); var at: Vector3 = road.at(c.s + o[2].x, o[2].y, 0.6); fx.sparks(at, road.vec(road.T, c.s) * c.v * 0.7, int(clampf(close * 2.0, 3.0, 14.0)), 5.0); c.say("wall", close)
				if close < 5.0 and t.kind < 2 or t.kind == 2: t.v = maxf(4.0, t.v + n.x * j / m); continue
				t.gone = 2.6; t.p = road.at(t.s, t.d, 0.3); t.b = road.frame(t.s); t.vel = road.vec(road.T, t.s) * (t.v + n.x * j / m) + road.vec(road.R, t.s) * n.y * j / m + Vector3(0, minf(1.5 + close * 0.22, 7.0), 0); t.w = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * minf(close * 0.2, 4.0); fx.debris(t.p, t.vel * 0.7, 10, 9); told.emit("traffic", [c, t.p]); if c == me: heat += 0.12
			elif c == me and not t.seen and q < -1.0 and q > -7.0: t.seen = true; if side < 3.3 and c.v - t.v > 18.0: me.nitro = minf(1.0, me.nitro + 0.07); me.charge = minf(3.0, me.charge + 0.10); heat += 0.03; score += 150.0; told.emit("close", 0)
static func turn(w: Vector3, dt: float) -> Basis: var l := w.length(); return Basis(Quaternion(w.normalized(), l * dt)) if l > 0.02 else Basis()
# ---- the police: quiet until you have earned them
func law(dt: float) -> void:
	calm = maxf(0.0, calm - dt); if not police: return
	if not chase:
		if me.v > 42.0: heat += dt * (0.012 if kind == "race" else 0.05)
		if heat >= 1.0 and calm <= 0.0 and not me.done and me.wrecked <= 0.0 and not (kind == "race" and me.total > (laps - 0.25) * road.len): chase = true; lost = 0.0; next_unit = 0.0; next_block = randf_range(11.0, 16.0); told.emit("chase", int(heat))
		return
	heat = clampf(heat + dt * 0.012, 1.0, 3.0); if kind == "chase": heat = minf(3.0, heat + dt * 0.006); score += me.v * dt
	var n := mini(4, 1 + int(heat)) if kind == "race" else mini(5, 2 + int(heat)); var live := cops.filter(func(c: RefCounted) -> bool: return not c.get_meta("dead", false)); next_unit -= dt
	if live.size() < n and next_unit <= 0.0 and not me.done and lost < 1.0: next_unit = 3.2 if live.is_empty() else 7.0; unit(-70.0 - randf() * 30.0 if randf() < 0.75 or me.v < 30.0 else 210.0)
	next_block -= dt; if next_block <= 0.0 and heat > 1.45 and not me.done: next_block = randf_range(19.0, 27.0); block()
	var close := 999.0
	for c: RefCounted in live:
		var g: float = absf(road.gap(c.s, me.s)); close = minf(close, g); if g > 330.0 and road.gap(c.s, me.s) > 0.0 or me.done and g > 60.0: bye(c)
	lost = lost + dt if close > 150.0 else maxf(0.0, lost - dt * 2.0); if live.is_empty(): lost += dt * 0.5
	if lost > (5.0 if kind == "race" else 7.0) or me.done and live.is_empty(): over()
	if kind == "chase" and me.wrecked > 0.0 and close < 45.0: caught = true
	if caught and me.wrecked <= 0.0: caught = false; busted = 2.0
	busted = busted + dt if me.v < 9.0 and close < 13.0 and me.wrecked <= 0.0 and me.ghost <= 0.0 and not me.done else maxf(0.0, busted - dt)
	if busted > 1.7: busted = 0.0; busts += 1; told.emit("busted", busts); me.charge = 0.0; me.nitro = 0.0; me.ghost = 3.0; me.u = 0.0; me.w = 0.0; me.r = 0.0; me.tell_(); heat = maxf(1.0, heat - 0.7); for c: RefCounted in live: c.v *= 0.3; if kind == "race": over()
func over() -> void:
	chase = false; lost = 0.0; calm = 30.0 if kind == "race" else 7.0; heat = 0.25 if kind == "race" else maxf(1.0, heat - 0.5); told.emit("clear", 0); score += 2000.0; for c: RefCounted in cops.duplicate(): if absf(road.gap(c.s, me.s)) > 60.0: bye(c)
	for c: RefCounted in cops: c.set_meta("dead", true); c.wrecked = 0.0; c.frozen = true
func unit(at: float) -> void:
	var c := Racer.new(); var heavy := heat > 2.0 and randf() < 0.4; var l := {car = "bruiser" if heavy else "mako", paint = 11, livery = 6, mark = 9}; c.who = "cop"; c.name = "Police"; c.spec = Racer.SPECS[l.car].duplicate(); c.spec.top = 88.0; c.spec.kg = 2150.0 if heavy else 1550.0; c.spec.hp = 760.0 if heavy else 600.0; c.spec.grip = 1.52; c.spec.front = 0.35; c.tough = 1.9; c.assist = 0.94; c.wet = slick; c.nitro = 1.0; c.lift = events.lift; c.put(road, road.lap(me.s + at), randf_range(-3.0, 3.0), clampf(me.v * (1.05 if at < 0.0 else 0.6), 14.0, road.num(road.plan, me.s + at))); cops.append(c); var m := Mind.new(); m.race = self; minds[c] = m; dress(c, l, false)
func block() -> void:
	var at: float = me.s + clampf(me.v * 6.0, 200.0, 420.0); if absf(road.num(road.k, at)) > 0.005 or road.inside(at) or events.busy_at(at) or (kind == "race" and me.total + 480.0 > laps * road.len): next_block = 2.0; return
	at = road.lap(at); var gap_ := randf_range(-road.half + 2.6, road.half - 2.6); var x: float = -road.half + 1.2
	while x < road.half - 0.8:
		if absf(x - gap_) > 4.9: var c := Car.new(); add_child(c); c.dress({car = "bruiser", paint = 11, livery = 6, mark = 9}, false, world.shade); c.light("gain", world.look.gain); c.transform = Transform3D(road.frame(at) * Basis(Vector3.UP, PI * 0.5 + 0.25 * signf(x)), road.at(at, x)); var b := MeshInstance3D.new(); b.mesh = world.props.bar; b.material_override = world.shade.mat(Shade.PROP, "", {bright = 5.0}); c.add_child(b); b.position = Vector3(0, c.info.size[4], -0.15); blocks.append(b.material_override); hazards.append({s = at, long = 2.4, d0 = x - 2.2, d1 = x + 2.2, high = 1.3, until = clock + 11.0, node = c, law = true, why = "Roadblock", glow = road.at(at, x, 1.6)}); x += 4.7
		else: x += 0.6
	if heat > 2.2: var n := MeshInstance3D.new(); n.mesh = world.props.spikes; n.material_override = van_mat(); add_child(n); var q: float = road.lap(at + 26.0); var d: float = -gap_ * 0.6; n.transform = Transform3D(road.frame(q), road.at(q, d, 0.03)); hazards.append({s = q, long = 0.6, d0 = d - 3.7, d1 = d + 3.7, high = 0.4, until = clock + 11.0, node = n, soft = true})
	told.emit("block", 0)
# ---- showing it
func draw(dt: float) -> void:
	show_t += dt; var blink := int(show_t * 5.0) % 2; var pools: Array = []; for m: ShaderMaterial in blocks: m.set_shader_parameter("bright", 6.0 if blink else 1.5)
	for h: Dictionary in hazards: if h.has("glow") and pools.size() < 4 and absf(road.gap(me.s, h.s)) < 220.0: pools.append(Vector4(h.glow.x, h.glow.y, h.glow.z, 1.1 if (blink + pools.size()) % 2 else -1.1))
	for c: RefCounted in looks.keys():
		var l: Dictionary = looks[c]; var n: Node3D = l.car; var t: Transform3D = c.where(); n.global_transform = t; var far: float = absf(road.gap(me.s, c.s)); if far > 600.0: n.visible = false; l.shadow.visible = false; continue
		n.visible = c.ghost <= 0.0 or fmod(show_t, 0.16) < 0.10; n.pitch = c.body.x if c.wrecked <= 0.0 else 0.0; n.roll = c.body.z if c.wrecked <= 0.0 else 0.0; n.heave = clampf(c.body.y, -0.07, 0.12) if c.wrecked <= 0.0 else 0.0; n.spin = fposmod(n.spin + c.u * (1.0 + (c.kr if c.kr > 0.0 else c.kf)) * dt / 0.34, TAU); n.steer = -c.delta if c.wrecked <= 0.0 else 0.3; n.pose()
		var li: Color = road.light(c.s, clampf(c.d, -road.half, road.half)); var q: float = lerpf(n.get_meta("sh", li.r), li.r, 1.0 - exp(-dt * 16.0)); n.set_meta("sh", q); n.light("shade", q * world.look.shade); var tun := 1.0 if road.inside(c.s) else 0.0; n.light("tunnel", tun); if tun > 0.0: n.light("along", c.s)
		n.light("near_col", Vector3(li.r, li.g, li.b) * world.look.night * 0.55 + Vector3(0.6, 0.45, 0.25) * tun * 0.5 + (Vector3(0.9, 0.02, 0.05) if blink else Vector3(0.02, 0.1, 1.0)) * (0.6 * tinted if c == me else 0.0)); n.light("brake", 1.0 if c.stop > 0.04 and c.gear > 0 else 0.0); if c.wrecked <= 0.0 and c.ghost > 1.9: n.light("hit", Vector4.ZERO)
		var gp: Vector3 = road.at(c.s, c.d, 0.035); var hi: float = maxf(0.0, t.origin.y - gp.y); l.shadow.visible = hi < 7.0 and c.wrecked <= 0.0; l.shadow.global_transform = Transform3D(road.frame(c.s) * Basis(Vector3.UP, -c.psi - c.slip + c.spin) * Basis.from_scale(Vector3(1.25 + hi * 0.1, 1, 2.55 + hi * 0.15)), gp)
		if l.has("bar"): var on = not c.frozen and c.wrecked <= 0.0; l.bar.set_shader_parameter("bright", (7.0 if blink else 2.0) if on else 0.0); if on and pools.size() < 4 and far < 160.0: pools.append(Vector4(t.origin.x, t.origin.y + 1.3, t.origin.z, 1.0 if blink else -1.0))
		fx.follow(c, l, t, dt, far)
	pools.resize(4); for i in 4: if pools[i] == null: pools[i] = Vector4.ZERO
	world.road_mat.set_shader_parameter("cops", pools); var close := 0.0; for c: RefCounted in cops: if not c.frozen: close = maxf(close, 1.0 - absf(road.gap(c.s, me.s)) / 22.0)
	tinted = lerpf(tinted, clampf(close, 0.0, 1.0), 1.0 - exp(-dt * 6.0)); fx.step(dt); world.tick(dt)
func let_go() -> void:
	trail.clear()
	for c: RefCounted in racers + cops: c.lift = Callable(); c.shover = null; c.crash = {}
	for m: RefCounted in minds.values(): m.race = null; m.prey = null
	if helper: helper.race = null
	helper = null; racers.clear(); cops.clear(); minds.clear(); looks.clear(); order.clear(); hazards.clear(); me = null
