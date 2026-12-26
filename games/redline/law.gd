extends RefCounted
# The police. They live beside the road: at a station, in a lay-by, in the mouth of a side street. You can see them standing there. Nobody appears out of
# nothing: whoever chases you has pulled out of one of these places, and a roadblock is made of the cars from the next one.
const Racer := preload("racer.gd"); const Mind := preload("mind.gd"); const Car := preload("car.gd"); const Shade := preload("shade.gd")
const HOLD := 5.0          # that long you have to stand among them before they have you
var race: Node3D; var road: RefCounted; var posts: Array = []; var chase := false; var lost := 0.0; var close := 999.0; var calm := 12.0; var next_unit := 0.0; var next_block := 14.0; var busted := 0.0; var busts := 0; var felled := 0; var caught := false; var seen_t := 0.0; var most := 4; var keen := 0.5          # how good they are by now, 0 to 1
func build(r: Node3D) -> void:
	race = r; road = r.road; if not race.police: return
	for q: Dictionary in road.info.posts:
		var o := {s = float(q.s), side = float(q.side), units = [], used = false}
		for i in 2: var heavy: bool = i == 1 and q.kind == "station"; var c := car("bruiser" if heavy else "mako"); var u := {car = c, heavy = heavy, state = "parked", t = 0.0, path = [], s = o.s + (3.4 if i else -3.4), d = o.side * (road.half + 8.2), yaw = -o.side * (0.95 if i else 1.15), v = 0.0, then = Callable(), post = o}; o.units.append(u); stand(u)
		posts.append(o)
func car(what: String) -> Node3D:
	var c := Car.new(); race.add_child(c); c.dress({car = what, paint = 11, livery = 6, mark = 9}, false, race.world.shade); c.light("gain", race.world.look.gain); c.light("solid", 0.0); c.set_meta("bar", lamp(c))
	var sh := MeshInstance3D.new(); sh.mesh = PlaneMesh.new(); sh.material_override = race.dark_mat(); sh.sorting_offset = 6; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.add_child(sh); sh.scale = Vector3(1.25, 1, 2.6); sh.position.y = 0.035; c.set_meta("under", sh); return c
func lamp(c: Node3D) -> ShaderMaterial: var b := MeshInstance3D.new(); b.mesh = race.world.props.bar; var m: ShaderMaterial = race.world.shade.mat(Shade.PROP, "", {bright = 0.0}); b.material_override = m; c.body.add_child(b); b.position = Vector3(0, roof(c) - 0.02, -0.15); return m
func roof(c: Node3D) -> float:          # where the sheet metal is above the seats, not the top of a wing
	if c.id in ["mako", "bruiser"]: return c.info.size[4]
	var y := 0.0; var v: PackedVector3Array = c.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; for p: Vector3 in v: if absf(p.x) < 0.45 and absf(p.z + 0.15) < 0.30: y = maxf(y, p.y)
	return y if y > 0.8 else c.info.size[4]
func stand(u: Dictionary) -> void: put(u, u.s, u.d, u.yaw, 0.0)
func put(u: Dictionary, s: float, d: float, yaw: float, steer: float) -> void: var c: Node3D = u.car; c.transform = Transform3D(road.frame(s) * Basis(Vector3.UP, -yaw), road.at(s, clampf(d, -road.half - 3.0, road.half + 3.0)) + road.vec(road.R, s) * (d - clampf(d, -road.half - 3.0, road.half + 3.0))); c.steer = -steer; c.spin += u.v * 0.05; c.stands(road, s, clampf(d, -road.half, road.half)); var l: Color = road.light(s, clampf(d, -road.half, road.half)); c.light("shade", l.r * race.world.look.shade); c.light("near_col", Vector3(l.r, l.g, l.b) * race.world.look.night * 0.5); c.pose()
# Drives a way of its own, from where it stands to a place on the road. yaw: which way it looks there, 0 = with the traffic.
func roll_out(u: Dictionary, s: float, d: float, yaw: float, fast: float, then: Callable) -> void: u.state = "rolling"; u.t = 0.0; u.v = 0.0; u.fast = fast; u.then = then; u.from = [u.s, u.d, u.yaw]; u.to = [s, d, yaw]; u.long = Vector2(road.gap(u.s, s), d - u.d).length() * 1.12; u.gone = 0.0; u.car.get_meta("bar").set_shader_parameter("bright", 6.0)
func rolling(u: Dictionary, dt: float) -> void:
	var stops: bool = u.fast < 1.0; u.t += dt; var left: float = u.long - u.gone; u.v = minf(u.v + dt * 11.0, sqrt(maxf(0.4, 2.0 * 13.0 * left)) if stops else 30.0); if in_the_way(u): u.v = maxf(0.0, u.v - dt * 36.0)
	u.gone = minf(u.long, u.gone + u.v * dt); var q: float = u.gone / u.long; var a: Array = u.from; var b: Array = u.to; var g: float = road.gap(a[0], b[0]); var k: float = u.long * 0.42
	var p0 := Vector2(0, a[1]); var p1 := p0 + Vector2(cos(a[2]), sin(a[2])) * k; var p3 := Vector2(g, b[1]); var p2 := p3 - Vector2(cos(b[2]), sin(b[2])) * k; var i := 1.0 - q; var p := p0 * i * i * i + p1 * 3.0 * i * i * q + p2 * 3.0 * i * q * q + p3 * q * q * q; var t := (p1 - p0) * i * i + (p2 - p1) * 2.0 * i * q + (p3 - p2) * q * q; var yaw := atan2(t.y, t.x)
	u.at = [road.lap(a[0] + p.x), p.y, yaw]; put(u, u.at[0], p.y, yaw, clampf(wrapf(yaw - u.get("yaw_", yaw), -PI, PI) / maxf(0.002, dt) * 0.12, -0.5, 0.5)); u.yaw_ = yaw
	if q >= 0.999 or stops and left < 0.12: u.state = "there"; u.v = 0.0 if stops else u.v; var f: Callable = u.then; u.then = Callable(); f.call(u)
	elif not stops: for c: RefCounted in race.racers: if c.wrecked <= 0.0 and c.ghost <= 0.0 and absf(road.gap(c.s, u.at[0])) < 3.6 and absf(c.d - p.y) < 2.2: join(u); return
# Looks before it pulls out: somebody where the nose is going next?
func in_the_way(u: Dictionary) -> bool:
	if not u.has("at") or u.t > 6.0: return false
	var nose: Vector2 = Vector2(cos(u.at[2]), sin(u.at[2])) * (3.2 + u.v * 0.28)
	for c: RefCounted in race.racers + race.cops: if absf(road.gap(u.at[0], c.s) + c.u * 0.25 - nose.x) < 4.2 and absf(c.d - u.at[1] - nose.y) < 2.6: return true
	if race.busy: for t: Dictionary in race.others.all: if absf(road.gap(u.at[0], t.s) + t.v * t.dir * 0.25 - nose.x) < (4.6 if not race.others.big(t.kind) else 7.4) and absf(t.d - u.at[1] - nose.y) < 2.8: return true
	for o: Dictionary in posts: for v: Dictionary in o.units: if v != u and v.state in ["rolling", "there"] and v.has("at") and v.t > u.t and absf(road.gap(u.at[0], v.at[0]) - nose.x) < 3.6 and absf(v.at[1] - u.at[1] - nose.y) < 2.4: return true
	return false
func join(u: Dictionary) -> void:          # from here it is a driver like the others
	var c := Racer.new(); var heavy: bool = u.heavy; c.who = "cop"; c.name = "Police"; c.spec = Racer.SPECS["bruiser" if heavy else "mako"].duplicate(); c.spec.top = 88.0; c.spec.kg = 2150.0 if heavy else 1550.0; c.spec.hp = 720.0 if heavy else 560.0; c.spec.grip = 1.36 + 0.18 * keen; c.spec.hp *= 0.90 + 0.22 * keen; c.spec.front = 0.35; c.tough = 1.25 + 0.35 * keen; c.assist = 0.94; c.wet = race.slick; c.nitro = 1.0; var free: Vector2 = road.room(u.at[0], 0.0); c.put(road, u.at[0], clampf(u.at[1], free.x, free.y), u.v); c.turned = u.at[2]; c.tell_(); c.info = u.car.info
	race.cops.append(c); var m := Mind.new(); m.race = race; race.minds[c] = m; u.car.get_meta("under").visible = false; race.adopt(c, u.car); c.set_meta("unit", u); u.state = "out"
func block_here(u: Dictionary) -> void: var x: float = u.at[1]; u.car.get_meta("bar").set_shader_parameter("bright", 6.0); race.hazards.append({s = u.at[0], long = 2.6, d0 = x - 2.3, d1 = x + 2.3, high = 1.3, until = race.clock + 40.0, law = true, why = "Roadblock", unit = u, glow = road.at(u.at[0], x, 1.6)})
func refill(u: Dictionary) -> void:
	if u.state == "out" or not is_instance_valid(u.car): u.car = car("bruiser" if u.heavy else "mako")
	else: u.car.heal(); u.car.get_meta("bar").set_shader_parameter("bright", 0.0); u.car.get_meta("under").visible = true
	u.state = "parked"; u.v = 0.0; u.s = u.post.s + (3.4 if u.post.units[1] == u else -3.4); u.d = u.post.side * (road.half + 8.2); u.yaw = -u.post.side * (0.95 if u.post.units[1] == u else 1.15); u.erase("yaw_"); stand(u)
func live() -> Array: return race.cops.filter(func(c: RefCounted) -> bool: return not c.get_meta("dead", false) and c.wrecked <= 0.0)
func step(dt: float) -> void:
	calm = maxf(0.0, calm - dt); if posts.is_empty(): return
	yard(dt); if race.hunt == null: after(dt)
# The cars at the posts: rolling out, standing across the road, back in their place when nobody looks.
func yard(dt: float) -> void:
	var me: RefCounted = race.me
	for o: Dictionary in posts: for u: Dictionary in o.units:
		if u.state == "rolling": rolling(u, dt)
		elif u.state != "parked" and absf(road.gap(o.s, me.s)) > 480.0 and not (u.state == "there" and race.hazards.any(func(h: Dictionary) -> bool: return h.get("unit") == u and absf(road.gap(h.s, me.s)) < 200.0)): refill(u)
	var blue := int(race.show_t * 5.0) % 2
	for o: Dictionary in posts: for u: Dictionary in o.units: if u.state in ["rolling", "there"]: u.car.get_meta("bar").set_shader_parameter("bright", 7.0 if blue else 2.0)
func after(dt: float) -> void:
	var me: RefCounted = race.me; if not chase: quiet(dt); return
	var heat: float = race.heat; var units := live(); var n := mini(most, 1 + int(heat)); next_unit -= dt; next_block -= dt; var coming := 0; for o: Dictionary in posts: for u: Dictionary in o.units: coming += int(u.state == "rolling" and u.fast >= 1.0)
	if not me.done and me.wrecked <= 0.0:
		for o: Dictionary in posts:
			var g: float = road.gap(me.s, o.s)
			if next_block <= 0.0 and heat > 1.45 and g > 170.0 and g < 330.0 and g > me.v * 3.4 and o.units.all(func(u: Dictionary) -> bool: return u.state == "parked") and absf(road.num(road.k, o.s + 16.0)) < 0.006 and not race.near_end() and open_road(o.s + 16.0): block(o); next_block = randf_range(28.0, 40.0) - heat * 2.0; break
			if units.size() + coming < n and next_unit <= 0.0 and g > -14.0 and g < me.v * randf_range(0.5, 1.9) + 10.0: if call_out(o): next_unit = 3.5; if heat > 2.0 and units.size() + coming + 1 < n: call_out(o, 17.0); break
	close = 999.0
	for c: RefCounted in units:
		var g: float = road.gap(me.s, c.s); close = minf(close, absf(g)); if absf(g) > 380.0 or me.done and absf(g) > 60.0: race.bye(c)
	lost = lost + dt if close > 150.0 and coming == 0 else maxf(0.0, lost - dt * 2.0); if units.is_empty() and coming == 0: lost += dt * 0.5
	if lost > (5.0 if race.kind == "race" else 5.5) or me.done and units.is_empty(): over()
	if race.kind != "race" and me.wrecked > 0.0 and close < 45.0 and me.crash.t > 1.2: caught = true
	if caught and me.wrecked <= 0.0: caught = false; busted = maxf(busted, 0.6)
	busted = busted + dt * (1.0 if me.v < 2.5 else 0.6) * (1.0 if close < 7.0 else 0.6) if me.v < 6.0 and close < 11.0 and me.wrecked <= 0.0 and me.ghost <= 0.0 and not me.done else maxf(0.0, busted - dt * (1.6 if me.v > 6.0 else 0.8))
	if busted > HOLD: busted = 0.0; busts += 1; race.told.emit("busted", busts); me.nitro = 0.0; me.ghost = 3.0; me.u = 0.0; me.w = 0.0; me.r = 0.0; me.tell_(); race.heat = maxf(1.0, race.heat - 0.7); for c: RefCounted in units: c.v *= 0.3; if race.kind == "race": over()
func quiet(dt: float) -> void:
	var me: RefCounted = race.me; seen_t = maxf(0.0, seen_t - dt)
	if me.v > 42.0: race.heat += dt * (0.012 if race.kind == "race" else 0.03)
	if calm > 0.0 or me.done or me.wrecked > 0.0 or race.near_end(): return
	for o: Dictionary in posts:          # they only see you from where they are
		var g: float = road.gap(me.s, o.s); if g < -8.0 or g > 26.0 + me.v * 0.7: continue
		if race.heat >= 1.0 or me.v > 58.0 and race.heat > 0.55: if call_out(o): begin(); if race.heat > 1.6 and most > 1: call_out(o, 17.0); return
# No roadblock where something else already lies on the road.
func open_road(s: float) -> bool: return not (race.fix and race.fix.near(s, 60.0)) and not (race.drama and not race.drama.o.is_empty() and absf(road.gap(race.drama.o.s, s)) < 260.0) and not race.events.spots.any(func(e: Dictionary) -> bool: return e.state != "quiet" and absf(road.gap(e.s, s)) < 150.0) and not race.hazards.any(func(h: Dictionary) -> bool: return absf(road.gap(h.s, s)) < 70.0)
func begin() -> void: chase = true; lost = 0.0; race.heat = maxf(1.0, race.heat); next_unit = 1.6; next_block = randf_range(14.0, 22.0); race.told.emit("chase", int(race.heat))
func call_out(o: Dictionary, more := 0.0) -> bool:
	for u: Dictionary in o.units: if u.state == "parked": var s: float = o.s + 25.0 + more + randf() * 6.0; roll_out(u, s, o.side * road.half * 0.5, 0.0, 20.0, join); o.used = true; race.told.emit("pull", road.at(o.s, o.side * road.half)); return true
	return false
# Both cars of that place go and stand across the road, one gap stays open.
func block(o: Dictionary) -> void:
	var H: float = road.half; var open: float = [-1.0, 0.0, 1.0][randi() % 3] * (H - 3.0); var at := []
	if open == 0.0: at = [-o.side * (H - 2.2), o.side * (H - 2.2)]
	else: var way := -signf(open); at = [way * (H - 2.0), way * (H - 7.2)]; if signf(at[0]) == o.side: pass
	at.sort_custom(func(a: float, b: float) -> bool: return a * o.side < b * o.side)          # the one that goes further leaves first
	for i in 2: var u: Dictionary = o.units[1 - i]; roll_out(u, o.s + 14.0 + i * 5.5, at[i], -o.side * (PI * 0.5 - 0.12), 0.0, block_here)
	if race.heat > 2.2: race.spikes(road.lap(o.s + 40.0), -open * 0.6 if open != 0.0 else 3.0)
	race.told.emit("block", 0)
func over() -> void:
	chase = false; lost = 0.0; calm = 25.0 if race.kind == "race" else 16.0; if race.kind == "run": race.mend(0.12)
	race.heat = 0.25 if race.kind == "race" else maxf(0.6, race.heat - 0.5); race.told.emit("clear", 0); race.score += 2000.0
	for c: RefCounted in race.cops: c.set_meta("tired", true)          # they turn their lamps off and fall back
func let_go() -> void: for o: Dictionary in posts: for u: Dictionary in o.units: u.then = Callable(); u.post = null
