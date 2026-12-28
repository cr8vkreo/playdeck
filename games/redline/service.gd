extends Node3D
# A service lane at the edge of the road, now and then in an endless run: four lit roofs and a painted lane. Drive through it slowly and the crew puts
# right what they can reach. It costs time, and the police do not wait. It only comes when there is something to repair.
const Shade := preload("shade.gd"); const Street := preload("street.gd"); const Kit := preload("kit.gd")
const LONG := 44.0; const WIDE := 1.75; const FAST := 23.0; const MOST := 0.60          # metres, half its width, m/s that is slow enough, how much of a car one lane can mend
var race: Node3D; var road: RefCounted; var on := false; var s := 0.0; var side := 1.0; var d := 0.0; var due := 0.0; var given := 0.0; var state := "off"; var tick := 0.0; var visits := 0; var luck := RandomNumberGenerator.new()
var roofs: Array = []; var lines: Array = []; var boards: Array = []; var coat: ShaderMaterial
func build(r: Node3D) -> void:          # everything is there before the start
	race = r; road = r.road; luck.seed = randi(); due = race.me.total + luck.randf_range(1500.0, 2300.0); coat = race.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.4, bright = 3.2})
	var a := roof(); var b := lane(); var c := board()
	for i in 4: roofs.append(piece(a))
	for i in 11: lines.append(piece(b))
	for i in 2: var n := piece(c); boards.append(n); for q: int in [0, 1]: var l := Label3D.new(); l.text = "SERVICE" if q == 0 else ("150 m" if i == 0 else "SLOW"); l.font = Kit.big(); l.font_size = 96 if q == 0 else 72; l.pixel_size = 0.0068; l.outline_size = 0; l.modulate = Color(0.90, 1.0, 0.94) if q == 0 else Color(1.0, 0.80, 0.25); l.shaded = false; l.position = Vector3(0, 3.62 - q * 0.62, -0.08); l.rotation.y = PI; n.add_child(l)
func piece(m: Mesh) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = coat; i.visible = false; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
# Seen along the road, reaching towards its middle (+x): two posts behind the wall, a roof over the lane with light tubes under it.
static func roof() -> ArrayMesh:
	var t := Street.made(); var steel := Color(0.30, 0.32, 0.34, 0.45); var dark_ := Color(0.055, 0.06, 0.065, 0.5)
	for z: float in [-1.7, 1.7]: Street.box(t, Vector3(0, 2.1, z), Vector3(0.09, 2.1, 0.09), steel); Street.box(t, Vector3(1.9, 4.12, z), Vector3(2.0, 0.07, 0.07), steel)
	Street.box(t, Vector3(1.95, 4.26, 0), Vector3(2.15, 0.07, 2.0), dark_); Street.box(t, Vector3(4.12, 4.26, 0), Vector3(0.05, 0.16, 2.0), Color(0.05, 0.95, 0.42, 0.0))
	for x: float in [1.0, 2.9]: Street.box(t, Vector3(x, 4.14, 0), Vector3(0.07, 0.03, 1.6), Color(0.88, 0.96, 1.0, 0.0))
	Street.box(t, Vector3(0.15, 1.1, 0), Vector3(0.10, 1.1, 1.7), Color(0.10, 0.11, 0.12, 0.6)); Street.box(t, Vector3(0.28, 1.75, 0), Vector3(0.03, 0.10, 1.5), Color(0.75, 0.06, 0.04, 0.4))          # the tool wall
	return t.commit()
static func lane() -> ArrayMesh:          # four metres of it: an edge line on both sides and an arrow
	var t := Street.made(); var g := Color(0.04, 0.62, 0.30, 0.15); var w := Color(0.80, 0.86, 0.82, 0.4)
	for x: float in [-WIDE, WIDE]: Street.box(t, Vector3(x, 0.012, 0), Vector3(0.09, 0.006, 1.6), g)
	for q: float in [-1.0, 1.0]:
		var a := PackedVector3Array(); var b := PackedVector3Array()
		for e: Array in [[a, 0.004], [b, 0.018]]: for p: Vector2 in [Vector2(0, 0.7), Vector2(0, 0.25), Vector2(q * 0.75, -0.45), Vector2(q * 0.75, 0.0)]: e[0].append(Vector3(p.x, e[1], p.y))
		Street.hull(t, a, b, w)
	return t.commit()
static func board() -> ArrayMesh:
	var t := Street.made(); var steel := Color(0.30, 0.32, 0.34, 0.45); for x: float in [-1.0, 1.0]: Street.box(t, Vector3(x, 1.5, 0.06), Vector3(0.06, 1.5, 0.06), steel)
	Street.box(t, Vector3(0, 3.42, 0.0), Vector3(1.75, 0.72, 0.05), Color(0.015, 0.16, 0.10, 0.4)); for y: float in [2.68, 4.16]: Street.box(t, Vector3(0, y, -0.03), Vector3(1.75, 0.03, 0.05), Color(0.05, 0.95, 0.42, 0.0))
	return t.commit()
func near(at: float, wide := 0.0) -> bool: return on and road.gap(s, at) > -70.0 - wide and road.gap(s, at) < LONG + 40.0 + wide
func shuts(t: Dictionary) -> bool: return on and absf(t.d - d) < WIDE + 1.2 and road.gap(s, t.s) > -55.0 and road.gap(s, t.s) < LONG + 6.0
func inside(c: RefCounted) -> bool: var g: float = road.gap(s, c.s); return on and g > -1.0 and g < LONG + 1.0 and absf(c.d - d) < WIDE + 0.35 and c.wrecked <= 0.0
func ahead() -> float: return road.gap(race.me.s, s)
func fits(at: float) -> bool:
	for i in 14: if absf(road.num(road.k, at - 40.0 + i * 8.0)) > 0.0085 or road.inside(at - 40.0 + i * 8.0): return false
	return race.way.quiet(at + LONG * 0.5, LONG * 0.5) and (race.drama == null or race.drama.o.is_empty() or absf(road.gap(race.drama.o.s, at)) > 420.0)
func step(dt: float) -> void:
	var me: RefCounted = race.me
	if not on:
		if me.total < due or me.d > 500.0 or me.wrecked > 0.0: return
		if me.hurt < 0.25: due = me.total + 250.0; return
		var at: float = road.lap(me.s + 460.0); if fits(at): open(at); return
		due = me.total + 25.0; return
	var g := ahead(); tick -= dt
	if state == "open" and g < 330.0: state = "called"; race.told.emit("fix_near", side)
	if inside(me):
		if me.v < FAST and given < MOST and me.hurt > 0.0:
			if state != "work": state = "work"; visits += 1; race.told.emit("fix_in", 0)
			var k := minf(dt * lerpf(0.30, 0.19, clampf(me.v / FAST, 0.0, 1.0)), minf(me.hurt, MOST - given)); given += k; me.hurt -= k; race.looks[me].car.heal(minf(0.9, k * 1.6))
			if tick <= 0.0: tick = 0.22; race.told.emit("fix_work", road.at(me.s, d, 0.6)); race.fx.sparks(me.where() * Vector3([-0.95, 0.95][randi() % 2], 0.45, [-1.4, 1.3][randi() % 2]), road.along(me.s, me.d) * me.v * 0.7 + Vector3.UP * 1.5, 5, 3.0)
			if me.hurt <= 0.0 or given >= MOST: race.told.emit("fix_done", 0); race.looks[me].car.heal(1.0 if me.hurt <= 0.0 else 0.3)
		elif me.v >= FAST and state == "called": state = "fast"; race.told.emit("fix_fast", 0)
	if g < -LONG - 60.0 or g > 900.0: shut()
func open(at: float) -> void:
	on = true; s = at; side = 1.0 if luck.randf() < 0.5 else -1.0; d = side * (road.half - 1.35); given = 0.0; state = "open"; race.way.front = maxf(race.way.front, race.me.total + 460.0 + LONG + 60.0)
	var turned := Basis() if side > 0.0 else Basis(Vector3.UP, PI)
	for i in 4: var q: float = road.lap(s + 2.0 + i * 13.3); roofs[i].transform = Transform3D(road.frame(q) * turned * Basis.from_scale(Vector3(1.18, 1, 1)), road.at(q, side * (road.half + 1.0)) + road.vec(road.R, q) * side * 0.75); roofs[i].visible = true
	for i in 11: var q: float = road.lap(s + 2.0 + i * 4.0); lines[i].transform = Transform3D(road.frame(q, d), road.at(q, d, 0.015)); lines[i].visible = true
	for i in 2: var q: float = road.lap(s - 150.0 + i * 138.0); boards[i].transform = Transform3D(road.frame(q), road.at(q, side * (road.half + 1.0)) + road.vec(road.R, q) * side * 2.3); boards[i].visible = true
func shut() -> void: on = false; state = "off"; due = race.me.total + luck.randf_range(2300.0, 3600.0); for n: Node3D in roofs + lines + boards: n.visible = false
func let_go() -> void: race = null
