extends Node3D
# What lies on the road after a knock: torn sheet, trim, lamp shells, slats, brackets. It flies, lands, slides, comes to rest and stays there, and whoever
# drives through it kicks it on. Six shapes, each drawn once for all its pieces; what lies still costs nothing.
const Shade := preload("shade.gd")
const SHAPES := ["sheet", "strip", "lamp", "bracket", "slats", "lump"]; const MANY := 44
var road: RefCounted; var race: Node3D; var pools: Array = []; var moving: Array = []; var lying: Array = []; var turn_ := 0; var fewer := 1.0
static func made(p: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:          # every face for itself, so that edges stay sharp
	var v := PackedVector3Array(); var n := PackedVector3Array(); for i in range(0, idx.size(), 3): var a := p[idx[i]]; var b := p[idx[i + 1]]; var c := p[idx[i + 2]]; var q := (c - a).cross(b - a).normalized(); v.append_array([a, b, c]); n.append_array([q, q, q])
	var col := PackedColorArray(); col.resize(v.size()); col.fill(Color.WHITE); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = col; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
static func plate(nx: int, nz: int, f: Callable, p := PackedVector3Array(), idx := PackedInt32Array()) -> Array:
	var o := p.size(); for j in nz + 1: for i in nx + 1: p.append(f.call(float(i) / nx - 0.5, float(j) / nz - 0.5))
	for j in nz: for i in nx: var a := o + j * (nx + 1) + i; idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	return [p, idx]
static func shape(n: String) -> ArrayMesh:
	var q: Array
	match n:
		"sheet": q = plate(4, 3, func(x: float, z: float) -> Vector3: var e := 1.0 + 0.24 * sin(x * 17.0 + z * 9.0) * absf(x) * 2.0; return Vector3(x * 0.33 * e, 0.05 * sin(x * 5.0 + 1.0) + 0.06 * z * x * 4.0 + 0.018 * sin(z * 21.0 + x * 13.0), z * 0.22 * (1.0 + 0.3 * sin(x * 23.0))))
		"strip": q = plate(7, 1, func(x: float, z: float) -> Vector3: return Vector3(x * 0.66, 0.13 * x * x * 2.0 + 0.02 * sin(x * 14.0), z * 0.075 + 0.05 * x * x))
		"lamp": q = plate(4, 3, func(x: float, z: float) -> Vector3: return Vector3(x * 0.30, 0.075 * (1.0 - 3.4 * (x * x + z * z)), z * 0.17 * (1.0 - x * 0.5)))
		"bracket": q = plate(1, 3, func(x: float, z: float) -> Vector3: return Vector3(x * 0.05, 0.0 if z < 0.1 else (z - 0.1) * 0.35, z * 0.38)); q = plate(3, 1, func(x: float, z: float) -> Vector3: return Vector3(x * 0.20, 0.012, z * 0.05 - 0.12), q[0], q[1])
		"slats":
			q = [PackedVector3Array(), PackedInt32Array()]; for k in 4: q = plate(3, 1, func(x: float, z: float) -> Vector3: return Vector3(x * 0.52 * (1.0 - 0.1 * k), 0.03 * sin(x * 3.0 + k), z * 0.022 + (k - 1.5) * 0.045), q[0], q[1])
			q = plate(1, 3, func(x: float, z: float) -> Vector3: return Vector3(x * 0.03 - 0.12, 0.012, z * 0.18), q[0], q[1])
		_: q = plate(3, 3, func(x: float, z: float) -> Vector3: return Vector3(x * 0.15 + 0.02 * sin(z * 19.0), 0.05 * cos(x * 5.0) * cos(z * 5.0), z * 0.12 + 0.02 * sin(x * 23.0)))
	return made(q[0], q[1])
func build(r: Node3D) -> void:
	race = r; road = r.road; var mat: ShaderMaterial = r.world.shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.3})
	for n: String in SHAPES:
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = shape(n); m.instance_count = MANY; var i := MultiMeshInstance3D.new(); i.multimesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 600, 6000)); add_child(i)
		var free_: Array = []; for k in MANY: m.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); free_.append(k)
		pools.append({m = m, free = free_})
func one(k: int, p: Vector3, v: Vector3, c: Color, big: float, s: float, d: float) -> void:
	var pool: Dictionary = pools[k]
	if pool.free.is_empty():          # the oldest of its kind makes room
		var old: Variant = null; for l: Array in [lying, moving]: for o: Dictionary in l: if o.k == k: old = o; break
		if old == null: return
		away(old)
	var i: int = pool.free.pop_back(); pool.m.set_instance_color(i, c); moving.append({k = k, i = i, p = p, v = v, b = Basis(Vector3(randf() - 0.5, randf() - 0.5, randf() + 0.1).normalized(), randf() * 6.0), w = Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14)), s = s, d = d, big = big, g = p.y - 0.6, up = Vector3.UP, t = 0.0, look = randi() % 5, hits = 0})
func away(o: Dictionary) -> void: pools[o.k].m.set_instance_transform(o.i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); pools[o.k].free.append(o.i); moving.erase(o); lying.erase(o)
# where = in front, behind or along the side of what was hit, in its own terms; that says what sort of thing breaks off there.
func burst(p: Vector3, v: Vector3, n: int, paint: Color, end: float, s: float, d: float) -> void:
	for i in int(ceilf(n * fewer)):
		var q := randf(); var k := 0; var c := paint
		if absf(end) > 0.5:
			if q < 0.16: k = 2; c = Color(0.86, 0.90, 0.93) if end > 0.0 else Color(0.62, 0.05, 0.05)
			elif q < 0.34: k = 4; c = Color(0.10, 0.10, 0.11)
			elif q < 0.52: k = 1; c = Color(0.12, 0.12, 0.13) if randf() < 0.6 else paint
			elif q < 0.70: k = 0
			elif q < 0.82: k = 3; c = Color(0.42, 0.42, 0.43)
			else: k = 5; c = Color(0.10, 0.10, 0.11) if randf() < 0.5 else paint
		elif q < 0.36: k = 1; c = Color(0.12, 0.12, 0.13) if randf() < 0.5 else paint
		elif q < 0.66: k = 0
		elif q < 0.78: k = 3; c = Color(0.42, 0.42, 0.43)
		else: k = 5; c = paint if randf() < 0.6 else Color(0.10, 0.10, 0.11)
		one(k, p + Vector3(randf_range(-0.4, 0.4), randf_range(-0.1, 0.35), randf_range(-0.4, 0.4)), v * randf_range(0.5, 0.95) + Vector3(randf_range(-1, 1), randf_range(0.25, 1.1), randf_range(-1, 1)) * (3.0 + minf(n, 10) * 0.45), c, randf_range(0.7, 1.35), s, d)
func under(o: Dictionary) -> void:          # which place of the road it is over, and how high that is
	var base := 0.0 if o.d < 500.0 else 1000.0; var a: float = o.s; for i in 2: a += clampf((o.p - road.at(a, base)).dot(road.along(a, base)), -14.0, 14.0)
	o.s = road.lap(a); var off: float = (o.p - road.at(a, base)).dot(road.across(a, base)); var free_: Vector2 = road.room(o.s, o.d); var f := Vector2(free_.x - 1.3 - base, free_.y + 1.3 - base)
	if off < f.x or off > f.y: var side: Vector3 = road.across(a, base); var out := signf(off); var vn: float = o.v.dot(side) * out; if vn > 0.0: o.v -= side * out * vn * 1.4
	if off < f.x or off > f.y: o.p -= road.across(a, base) * (off - clampf(off, f.x, f.y)); off = clampf(off, f.x, f.y)
	o.d = base + off; o.g = road.at(o.s, o.d).y + 0.02; o.up = road.frame(o.s, o.d).y
func step(dt: float) -> void:
	turn_ += 1; var i := moving.size() - 1
	while i >= 0:
		var o: Dictionary = moving[i]; i -= 1; o.t += dt; if (turn_ + o.look) % 5 == 0 or o.hits == 0 and o.p.y < o.g + 0.6 and (turn_ + o.look) % 2 == 0: under(o)
		o.v.y -= 16.0 * dt; o.v *= exp(-dt * 0.25); o.p += o.v * dt; var l: float = o.w.length(); if l > 0.05: o.b = (Basis(o.w / l, l * dt) * o.b).orthonormalized()
		if o.p.y < o.g and o.v.y < 0.0 or o.p.y < o.g - 0.05:
			if o.hits == 0: under(o)
			o.hits += 1; o.p.y = maxf(o.p.y, o.g); o.v.y = absf(o.v.y) * 0.32 if absf(o.v.y) > 1.6 else 0.0; var f := exp(-dt * 6.0) if o.v.y == 0.0 else 0.74; o.v.x *= f; o.v.z *= f; o.w *= 0.55 if o.v.y > 0.0 else exp(-dt * 9.0)
			if o.v.y == 0.0:          # it lies down flat
				var y: Vector3 = o.b.y * signf(o.b.y.dot(o.up) + 0.001); var ax := y.cross(o.up); if ax.length() > 0.01: o.b = (Basis(ax.normalized(), minf(ax.length(), dt * 9.0)) * o.b).orthonormalized()
				if o.v.length() < 0.5: o.v = Vector3.ZERO; moving.erase(o); lying.append(o)
		pools[o.k].m.set_instance_transform(o.i, Transform3D(o.b * Basis.from_scale(Vector3.ONE * o.big), o.p))
	var cars: Array = race.racers + race.cops; i = lying.size() - 1
	while i >= 0:
		var o: Dictionary = lying[i]; i -= 1; if (turn_ + o.i) % 4 != 0: continue
		if road.gap(o.s, race.me.s) > 160.0 and race.kind == "run": away(o); continue
		for c: RefCounted in cars:
			if c.v < 5.0 or absf(c.d - o.d) > 1.15 or absf(road.gap(c.s, o.s)) > 2.2 + c.v * 0.036: continue
			o.v = road.along(o.s, o.d) * c.v * randf_range(0.12, 0.45) + road.across(o.s, o.d) * randf_range(-4.0, 4.0) + Vector3.UP * randf_range(1.5, 2.0 + c.v * 0.06); o.w = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20)); o.p.y += 0.05; lying.erase(o); moving.append(o); if c == race.me: race.told.emit("scrap", c.v)
			break
func let_go() -> void: race = null
