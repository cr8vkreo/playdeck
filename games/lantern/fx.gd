extends Node3D
# What flies when somebody is hit: sweat, dust, sparks, a flash, wet from the street, and fire on you when a flame stood you up again.
const SHOW := preload("res://shaders/fx.gdshader")
const MOST := 260
const PUFF := 0.0
const DROP := 0.125
const RING := 0.25
const FLASH := 0.375
const FLAME := 0.5
var game: Node
var few := false
var all: Array = []                # {p, v, c, s, t, long, k, add, fall, grow, seed, drag, flat}
var show_: MultiMeshInstance3D
var luck := RandomNumberGenerator.new()
var warns: Array = []
var next := 0.0
var gone := 0.0
func _ready() -> void:
	if DisplayServer.get_name() == "headless": return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = QuadMesh.new()
	m.instance_count = MOST
	m.visible_instance_count = 0
	show_ = MultiMeshInstance3D.new()
	show_.multimesh = m
	show_.custom_aabb = AABB(Vector3(-500, -50, -500), Vector3(1000, 100, 1000))
	show_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_.layers = 4
	var q := ShaderMaterial.new()
	q.shader = SHOW
	show_.material_override = q
	add_child(show_)
func any() -> Vector3: return Vector3(luck.randfn(), luck.randfn(), luck.randfn()) * 0.6
func put(k: float, p: Vector3, v: Vector3, c: Color, s: float, long: float, o := {}) -> void:
	if show_ == null or all.size() >= MOST - 6: return
	all.append({k = k, p = p, v = v, c = c, s = s, t = 0.0, long = long, add = o.get("add", 0.0), fall = o.get("fall", 0.0), grow = o.get("grow", 0.0), drag = o.get("drag", 0.0), flat = o.get("flat", false), wide = o.get("wide", 1.0), seed = luck.randf()})
func many(n: int) -> int: return maxi(1, n / 2) if few else n
func blow(at: Vector3, way: Vector3, big: bool, thing: bool, fire: bool) -> void:
	var w := way.normalized() if way.length() > 0.01 else Vector3.UP
	put(FLASH, at, Vector3.ZERO, Color(1.0, 0.92, 0.78, 0.85), 0.34 if big else 0.20, 0.085, {add = 1.0, grow = 1.6})
	if big: put(RING, at, Vector3.ZERO, Color(1.0, 0.90, 0.75, 0.30), 0.22, 0.20, {add = 0.8, grow = 5.0})
	for i in many(12 if big else 6): put(DROP, at + any() * 0.05, w * luck.randf_range(1.0, 4.2) + any() * 1.7 + Vector3.UP * 0.9, Color(0.86, 0.90, 0.96, 0.55), luck.randf_range(0.007, 0.014), luck.randf_range(0.25, 0.5), {add = 0.5, fall = 9.0})
	puff(at, 3 if big else 2)
	if fire: for i in many(14): put(FLAME, at + any() * 0.14, w * 1.4 + any() + Vector3.UP * 1.2, Color(1.0, luck.randf_range(0.35, 0.6), 0.12, 0.9), luck.randf_range(0.14, 0.30), luck.randf_range(0.2, 0.45), {add = 1.0, drag = 3.0})
	if thing: for i in many(5): put(DROP, at, any() * 2.4 + Vector3.UP, Color(0.62, 0.48, 0.32, 0.9), 0.018, 0.5, {fall = 9.0})
func ring_(at: Vector3, c: Color, r := 1.5) -> void:
	put(RING, at, Vector3.ZERO, Color(c, 0.8), 0.25, 0.42, {add = 1.0, grow = r * 5.0})
	if r > 3.0:
		put(RING, Vector3(at.x, 0.06, at.z), Vector3.ZERO, Color(c, 0.9), 0.4, 0.6, {add = 1.0, grow = r * 4.0, flat = true})
		for i in many(26):
			var a := luck.randf_range(0, TAU)
			put(FLAME, at + Vector3(cos(a) * 0.4, luck.randf_range(-0.5, 0.5), sin(a) * 0.4), Vector3(cos(a), 0.7, sin(a)) * luck.randf_range(0.8, 2.6), Color(1.0, luck.randf_range(0.3, 0.6), 0.1, 0.9), luck.randf_range(0.2, 0.42), luck.randf_range(0.35, 0.7), {add = 1.0, drag = 2.0})
func puff(at: Vector3, n: int) -> void: for i in many(n): put(PUFF, at + any() * 0.05, any() * 0.6, Color(0.62, 0.60, 0.58, 0.16), luck.randf_range(0.08, 0.16), luck.randf_range(0.25, 0.45), {grow = 2.2, drag = 3.0})
func dust(at: Vector3, n: int) -> void:
	var wet: bool = game.stage.wet and game.stage.in_rain(at)
	for i in many(n):
		var a := luck.randf_range(0, TAU)
		if wet: put(DROP, at, Vector3(cos(a) * luck.randf_range(0.6, 2.0), luck.randf_range(1.0, 3.2), sin(a) * luck.randf_range(0.6, 2.0)), Color(0.72, 0.80, 0.95, 0.6), luck.randf_range(0.010, 0.020), luck.randf_range(0.3, 0.55), {add = 0.4, fall = 9.8})
		else: put(PUFF, at, Vector3(cos(a), 0.25, sin(a)) * luck.randf_range(0.5, 1.6), Color(0.45, 0.42, 0.38, 0.28), luck.randf_range(0.14, 0.26), luck.randf_range(0.5, 0.9), {grow = 2.0, drag = 3.5})
func spark(at: Vector3) -> void:
	put(FLASH, at, Vector3.ZERO, Color(1.0, 0.86, 0.55, 1.0), 0.42, 0.12, {add = 1.0, grow = 1.4})
	put(RING, at, Vector3.ZERO, Color(1.0, 0.82, 0.5, 0.6), 0.16, 0.24, {add = 1.0, grow = 7.0})
	for i in many(14): put(DROP, at, any() * 4.0, Color(1.0, 0.75, 0.38, 1.0), 0.011, luck.randf_range(0.12, 0.30), {add = 1.0, fall = 5.0})
func splash(at: Vector3, n: int) -> void:
	if not game.stage.in_rain(at): return
	for i in many(n + 2): put(DROP, Vector3(at.x, 0.03, at.z), any() * 0.5 + Vector3.UP * luck.randf_range(0.7, 1.6), Color(0.72, 0.80, 0.95, 0.5), luck.randf_range(0.007, 0.013), 0.3, {add = 0.4, fall = 9.8})
func warn(f: Node3D) -> void: warns.append([f, 0.0])
func gather(w: Node3D) -> void:
	var at: Vector3 = w.actor.spot(13)
	put(RING, at, Vector3.ZERO, Color(1.0, 0.62, 0.22, 0.9), 1.3, 0.28, {add = 1.0, grow = -4.0})
	for i in many(20):
		var d := any().normalized() * 0.9
		put(DROP, at + d, -d * 3.4 + w.vel, Color(1.0, 0.68, 0.28, 0.9), 0.014, 0.26, {add = 1.0})
func step(dt: float) -> void:
	if show_ == null: return
	next -= dt
	var y: Node3D = game.you
	if next <= 0.0:
		next = 0.09 if few else 0.045
		if y.burning > 0.0 and y.alive():
			for b: int in [9, 13, [2, 3, 5, 7, 11][luck.randi() % 5]]: put(FLAME, y.actor.spot(b) + any() * 0.05, Vector3(0, luck.randf_range(0.6, 1.3), 0) + y.vel * 0.35, Color(1.0, luck.randf_range(0.30, 0.52), 0.10, minf(0.8, y.burning)), luck.randf_range(0.10, 0.22), luck.randf_range(0.22, 0.42), {add = 1.0})
	for q: Array in warns:
		if not is_instance_valid(q[0]) or q[0].state != "blow" or q[0].landed: q[1] = 9.0
		else:
			q[1] += dt
			gone += dt
			if gone > 0.03:
				gone = 0.0
				put(FLASH, q[0].actor.spot(5) + Vector3.UP * 0.12, Vector3.ZERO, Color(1.0, 0.12, 0.06, 0.9), 0.20, 0.07, {add = 1.0})
				put(PUFF, q[0].actor.spot([9, 13][luck.randi() % 2]) + any() * 0.04, Vector3.UP * 0.3, Color(1.0, 0.10, 0.05, 0.7), 0.16, 0.16, {add = 1.0})
	warns = warns.filter(func (q: Array) -> bool: return q[1] < 1.6)
	var eye: Camera3D = game.cam
	var m := show_.multimesh
	var n := 0
	var left: Array = []
	for d: Dictionary in all:
		d.t += dt
		if d.t >= d.long: continue
		left.append(d)
		d.v.y -= d.fall * dt
		d.v *= maxf(0.0, 1.0 - d.drag * dt)
		d.p += d.v * dt
		if d.fall > 0.0 and d.p.y < 0.015:
			d.p.y = 0.015
			d.v = Vector3.ZERO
		var g: float = d.t / d.long
		var s: float = maxf(0.01, d.s * (1.0 + d.grow * g))
		var b := eye.global_basis
		if d.flat: b = Basis(Vector3.RIGHT, -PI * 0.5)
		var t := Transform3D(b.scaled(Vector3.ONE * s), d.p)
		if d.k == DROP:                     # long in the way it flies
			var v: Vector3 = d.v
			var l := v.length()
			if l > 0.05:
				var up := v / l
				var side := up.cross((eye.global_position - d.p).normalized())
				if side.length() > 0.01:
					side = side.normalized()
					t = Transform3D(Basis(side * s, up * (s + l * 0.022), side.cross(up)), d.p)
		elif d.k == FLAME:
			var side := b.x
			t = Transform3D(Basis(side * s * 0.8, Vector3.UP * s * 1.5, side.cross(Vector3.UP)), d.p)
		m.set_instance_transform(n, t)
		var c: Color = d.c
		c.a *= 1.0 - g * g
		m.set_instance_color(n, c)
		m.set_instance_custom_data(n, Color(d.k, d.add, d.seed, g))
		n += 1
	all = left
	m.visible_instance_count = n
