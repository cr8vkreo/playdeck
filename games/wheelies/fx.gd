extends Node3D
# Sparks, smoke, rubber left on the road, and everything that is thrown.
const Make := preload("make.gd")
const Props := preload("props.gd")
const TIER := [Color("f6f1e8"), Color("38a8ff"), Color("ff9a14"), Color("b45aff")]
const MOST := 320
const SEAMS := 420
var soft := MultiMesh.new()
var glow := MultiMesh.new()
var seams := MultiMesh.new()
var haze := MultiMesh.new()     # smoke and dust: soft, and you see through it
const CLOUDS := 160
var clouds: Array = []
var bits: Array = []
var sewn: Array = []
var next := 0
var luck := RandomNumberGenerator.new()
var things := {}
var last := {}
var stuff: ShaderMaterial
var clock := 0.0
func batch(mm: MultiMesh, m: Mesh, many: int) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = many
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = stuff
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -600.0, Vector3.ONE * 1200.0)
	add_child(n)
func _ready() -> void:
	stuff = Make.stuff()
	var b := Make.new()
	b.add(Make.ball(0.5, 8), Transform3D.IDENTITY, Color.WHITE, 0)
	batch(soft, b.done(), MOST)
	b = Make.new()
	b.add(Make.ball(0.5, 6), Transform3D.IDENTITY, Color.WHITE, 4)
	batch(glow, b.done(), MOST)
	b = Make.new()
	b.add(Make.block(Vector3(0.17, 0.014, 0.92), 0.006, 1), Transform3D.IDENTITY, Color.WHITE, 0)
	batch(seams, b.done(), SEAMS)
	for i in SEAMS: sewn.append(-1.0)
	fog()
func fog() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])
	var x := GradientTexture2D.new()
	x.gradient = g
	x.fill = GradientTexture2D.FILL_RADIAL
	x.fill_from = Vector2(0.5, 0.5)
	x.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = x
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	var q := QuadMesh.new()
	batch(haze, q, CLOUDS)
	get_child(get_child_count() - 1).material_override = m
# A cloud grows, thins out and drifts away.
func cloud(at: Vector3, many: int, c: Color, size := 0.5, life := 0.8, thick := 0.5, spread := 0.8, with := Vector3.ZERO) -> void:
	for i in many:
		if clouds.size() >= CLOUDS: clouds.pop_front()
		var a := luck.randf() * TAU
		clouds.append({p = at + Vector3(cos(a), 0.0, sin(a)) * size * 0.2, v = with + Vector3(cos(a) * spread, luck.randf_range(0.3, 0.9), sin(a) * spread) * luck.randf_range(0.6, 1.2), s = size * luck.randf_range(0.8, 1.25), t = 0.0, l = life * luck.randf_range(0.8, 1.25), c = c, a = thick})
func clear() -> void:
	bits.clear()
	clouds.clear()
	last.clear()
	for k: int in things: things[k].queue_free()
	things.clear()
	seams.visible_instance_count = 0
	next = 0
func puff(at: Vector3, many: int, c: Color, size := 0.25, speed := 3.0, life := 0.5, up := 1.5, fall := 3.0, lit := false, with := Vector3.ZERO) -> void:
	for i in many:
		if bits.size() >= MOST: return
		var a := luck.randf() * TAU
		bits.append({p = at, v = with + Vector3(cos(a) * speed * luck.randf_range(0.3, 1.0), up * luck.randf_range(0.4, 1.2), sin(a) * speed * luck.randf_range(0.3, 1.0)), s = size * luck.randf_range(0.6, 1.3), t = 0.0, l = life * luck.randf_range(0.7, 1.3), c = c, g = fall, lit = lit})
func stitch(at: Vector3, b: Basis, c: Color) -> void:
	seams.set_instance_transform(next, Transform3D(b, at))
	seams.set_instance_color(next, c)
	next += 1
	seams.visible_instance_count = maxi(seams.visible_instance_count, next)
	next = next % SEAMS
# What a kart leaves behind it, every picture.
func trail(c: RefCounted, dt: float) -> void:
	if c.rescue > 0.0: return
	var f: Vector3 = c.ahead().rotated(Vector3.UP, -c.lean)
	var side := f.cross(Vector3.UP).normalized()
	var back: Vector3 = c.p - f * 0.75
	var wake: Vector3 = c.ahead() * c.v
	# Tyres that slide smoke, and leave rubber.
	var slid: float = c.slides()
	if slid > 0.0 and luck.randf() < dt * (44.0 if c.drift != 0 and c.charge < 0.5 else 20.0) * slid:
		var o := 1.0 if luck.randf() < 0.5 else -1.0
		cloud(back + side * o * 0.55 + Vector3.UP * 0.14, 1, Color("ece6f0"), 0.62, 0.8, 0.55, 0.5, wake * 0.34)
	if c.drift != 0 and not c.air:
		var q: int = c.tier()
		var tone: Color = TIER[q]
		for o: int in [-1, 1]:
			var w := back + side * o * 0.55
			if luck.randf() < dt * 60.0: puff(w + Vector3.UP * 0.12, 1 if q == 0 else 2, tone, 0.10 + 0.04 * q, 2.2, 0.26, 2.6 + q * 0.6, 9.0, q > 0, wake * 0.55 - side * c.drift * 2.0)
	if slid > 0.35:
		var q: int = c.tier()
		var tone: Color = TIER[q]
		var key: int = c.get_instance_id()
		var gone: Vector3 = back - last.get(key, Vector3.INF)      # from where the tyres were to where they are
		if gone.length() > 0.8:
			last[key] = back
			var up: Vector3 = (Vector3.UP - side * c.road.slant(c.s, 1.0)).normalized()
			var on := gone.normalized() if gone.length() < 4.0 else c.ahead() as Vector3      # rubber lies the way the kart went, not the way it looks
			var across := up.cross(on).normalized()
			var b := Basis(across, on.cross(across), on)          # uphill the rubber goes uphill
			b.z *= clampf(gone.length() * 1.25, 1.0, 2.4) if gone.length() < 4.0 else 1.0
			for o: int in [-1, 1]: stitch(back + side * o * 0.55 + Vector3.UP * 0.05, b, tone.lerp(Color("120a18"), 0.45) if q > 0 else Color("120c18"))
	if c.boost > 0.0 and luck.randf() < dt * 90.0: puff(back - f * 0.35 + Vector3.UP * 0.35, 2, Color("ffc21f") if luck.randf() < 0.55 else Color("ff4a0c"), 0.24, 0.9, 0.24, 0.6, 0.0, true, wake * 0.72)
	if c.off and c.v > 6.0 and luck.randf() < dt * 26.0: cloud(back + Vector3.UP * 0.16, 1, Color({park = "9a8ca0", kitchen = "cfd6e6", canyon = "b0522c"}.get(c.road.id, "d9a970")), 0.75, 0.8, 0.5, 0.9, wake * 0.3)
	if c.gold > 0.0 and luck.randf() < dt * 30.0: puff(c.p + Vector3.UP * 0.6, 1, Color("ffd84a"), 0.12, 1.8, 0.5, 1.2, 1.0, true, wake * 0.6)
	if c.burnt > 0.0 and luck.randf() < dt * 40.0: cloud(back + Vector3.UP * 0.4, 1, Color("4a4452"), 0.6, 0.9, 0.6, 0.8)
func step(dt: float, race: Node) -> void:
	clock += dt
	for b: Dictionary in bits:
		b.t += dt
		b.v.y -= b.g * dt
		b.v *= exp(-1.6 * dt)
		b.p += b.v * dt
	bits = bits.filter(func (b: Dictionary) -> bool: return b.t < b.l)
	var n := [0, 0]
	for b: Dictionary in bits:
		var u: float = b.t / b.l
		var k := 1 if b.lit else 0
		var mm: MultiMesh = glow if b.lit else soft
		var wide: float = maxf(0.001, b.s * (1.0 - u * u))
		var quick: float = b.v.length()
		if b.lit and quick > 1.5 and b.s < 0.5:            # a spark is a streak, not a ball
			var on: Vector3 = b.v / quick
			var side := on.cross(Vector3.UP if absf(on.y) < 0.95 else Vector3.RIGHT).normalized()
			mm.set_instance_transform(n[k], Transform3D(Basis(side * wide * 0.5, on.cross(side) * -wide * 0.5, on * wide * clampf(quick * 0.22, 1.0, 3.2)), b.p))
		else: mm.set_instance_transform(n[k], Transform3D(Basis.from_scale(Vector3.ONE * wide), b.p))
		mm.set_instance_color(n[k], b.c)
		n[k] += 1
	for b: Dictionary in clouds:
		b.t += dt
		b.v *= exp(-2.2 * dt)
		b.p += b.v * dt
	clouds = clouds.filter(func (b: Dictionary) -> bool: return b.t < b.l)
	for i in clouds.size():
		var b: Dictionary = clouds[i]
		var u: float = b.t / b.l
		haze.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * b.s * (1.0 + 1.9 * sqrt(u))), b.p))
		haze.set_instance_color(i, Color(b.c, b.a * (1.0 - u) * minf(1.0, b.t * 14.0)))
	haze.visible_instance_count = clouds.size()
	soft.visible_instance_count = n[0]
	glow.visible_instance_count = n[1]
	if race == null: return
	var seen := {}
	for o: Dictionary in race.things:
		seen[o.id] = true
		if not things.has(o.id):
			var m := MeshInstance3D.new()
			m.mesh = Props.mesh(o.kind, Color("ff5a14"))
			m.material_override = stuff
			add_child(m)
			things[o.id] = m
		var node: MeshInstance3D = things[o.id]
		var h: float = race.road.heading(o.s)
		if o.kind == "yarn": h += atan2(o.side, o.v)
		var f := Vector3(cos(h), 0, sin(h))
		var g: float = race.road.ground(o.s, o.d)
		var lift: float = 0.0 if g > -900.0 else 1.2
		node.position = race.road.at(o.s, o.d, o.h + lift + (0.12 * sin(o.age * 7.0) if o.kind == "plane" else 0.0))
		var b := Basis(Vector3.UP.cross(f), Vector3.UP, f)
		match o.kind:
			"yarn": node.basis = b * Basis(Vector3.RIGHT, o.age * 26.0) * Basis.from_scale(Vector3.ONE * 0.62)
			"plane":
				node.basis = (b * Basis(Vector3.BACK, 0.22 + sin(o.age * 5.0) * 0.18) * Basis(Vector3.UP, o.age * 24.0)).scaled(Vector3.ONE * 1.15)
				if luck.randf() < dt * 30.0: puff(node.position, 1, Color("ffb21a"), 0.10, 0.2, 0.4, 0.1, 0.0, true)
			"needle":
				node.basis = (b * Basis(Vector3.RIGHT, 0.0 if o.h > 1.5 else 0.25)).scaled(Vector3.ONE * 1.3)
				if luck.randf() < dt * 60.0: puff(node.position - f * 2.0, 2, Color("ffc21f") if luck.randf() < 0.5 else Color("ff4a0c"), 0.18, 0.7, 0.5, 0.1, 0.0, true)
			_: node.basis = b
	for id: int in things.keys():
		if not seen.has(id):
			things[id].queue_free()
			things.erase(id)
