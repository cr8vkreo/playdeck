extends Node3D
const Body := preload("body.gd")
# Smoke, sparks, fire, bits of car and rubber on the road. Fixed pools, so a big crash costs no more than a small one.
const Shade := preload("shade.gd"); const Scrap := preload("scrap.gd"); var scrap: Node3D
const SMOKE := """
varying flat vec4 cu; varying flat vec4 col; void vertex() { cu = INSTANCE_CUSTOM; col = COLOR; float s = length(MODEL_MATRIX[0].xyz); float a = cu.y * 6.283; vec2 p = VERTEX.xy; p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)) * s; vec3 c = MODEL_MATRIX[3].xyz; wp = c + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y; dome = above(vec3(0.0, 1.0, 0.0)); fog = foggy(wp, CAMERA_POSITION_WORLD); POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wp, 1.0)); }
uniform sampler2D puff : filter_linear_mipmap; void fragment() { float f = floor(cu.z * 3.99); float t = texture(puff, (UV + vec2(mod(f, 2.0), floor(f / 2.0))) * 0.5).r; vec3 c = col.rgb; if (moon > 0.5) c *= moonlit(wp, vec3(0.0, 1.0, 0.0), 0.8, 1.0) * 0.80 + 0.05; ALBEDO = veil(c * (0.75 + 0.5 * t), wp, CAMERA_POSITION_WORLD); ALPHA = t * cu.x; }
"""
const STREAK := "varying flat vec4 col; void vertex() { col = COLOR; } void fragment() { ALBEDO = col.rgb * 2.2; ALPHA = col.a * smoothstep(1.0, 0.2, abs(UV.x * 2.0 - 1.0)); }"
const SKID := "varying flat vec4 col; void vertex() { col = COLOR; } void fragment() { ALBEDO = vec3(0.004); ALPHA = col.a * smoothstep(1.0, 0.55, abs(UV.x * 2.0 - 1.0)); }"
const FLAME := "uniform float on = 0.0; uniform vec3 tint = vec3(0.2, 0.5, 1.0); uniform float clock = 0.0; varying float z; void vertex() { z = -VERTEX.z / 1.5; VERTEX.xy *= 1.0 + 0.25 * sin(clock * 60.0 + z * 20.0); VERTEX.z *= on; } void fragment() { float k = 1.0 - z; ALBEDO = mix(tint * 2.6, vec3(2.0), pow(k, 7.0)); ALPHA = clamp(on, 0.0, 1.0) * k * 0.9; }"
const FLARE := "uniform float on = 0.0; uniform vec3 tint = vec3(0.2, 0.5, 1.0); void fragment() { float d = length(UV - 0.5) * 2.0; float k = clamp(1.0 - d, 0.0, 1.0); ALBEDO = tint * 1.4 * k * k + vec3(1.6) * smoothstep(0.80, 0.95, k); ALPHA = clamp(on * 0.8, 0.0, 1.0) * k; }"
var race: Node3D; var pools := {}; var flames: ShaderMaterial; var time := 0.0; var low := false
func build(r: Node3D) -> void:
	race = r; scrap = Scrap.new(); add_child(scrap); scrap.build(r); var s: RefCounted = r.world.shade; var q := QuadMesh.new(); pool("smoke", q, s.mat(SMOKE, ", blend_mix, depth_draw_never, cull_disabled", {puff = Shade.pic("art/smoke")}), 220 if r.kind != "drift" and r.kind != "tandem" else 340, true, 8); pool("fire", q, s.mat(SMOKE, ", blend_add, depth_draw_never, cull_disabled", {puff = Shade.pic("art/smoke"), haze = 0.0}), 120, true, 9); pool("spark", q, s.mat(STREAK, ", blend_add, depth_draw_never, cull_disabled"), 160, false, 10); var b := BoxMesh.new(); b.size = Vector3.ONE; pool("bit", b, s.mat(Shade.PROP), 110, false, 0); var p := PlaneMesh.new(); p.size = Vector2.ONE; pool("skid", p, s.mat(SKID, ", blend_mix, depth_draw_never"), 420, false, 4)
func pool(n: String, mesh: Mesh, mat: Material, size: int, custom: bool, order: int) -> void:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.use_custom_data = custom; m.mesh = mesh; m.instance_count = size; var i := MultiMeshInstance3D.new(); i.multimesh = m; i.material_override = mat; i.sorting_offset = order; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 600, 6000)); add_child(i); var a: Array = []; a.resize(size); for k in size: m.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	pools[n] = {m = m, a = a, at = 0}
func add(n: String, d: Dictionary) -> void: var p: Dictionary = pools[n]; p.a[p.at] = d; p.at = (p.at + 1) % p.a.size()
func puff(p: Vector3, v: Vector3, size: float, grow: float, life: float, c: Color, a: float, n := "smoke") -> void: add(n, {p = p, v = v, s = size, g = grow, t = 0.0, life = life, c = c, a = a, r = randf(), f = randf()})
func sparks(p: Vector3, v: Vector3, n: int, wild: float) -> void: for i in (n if not low else n / 2): add("spark", {p = p, v = v + Vector3(randf_range(-1, 1), randf_range(0.1, 1.2), randf_range(-1, 1)) * wild, t = 0.0, life = randf_range(0.2, 0.6)})
func debris(p: Vector3, v: Vector3, n: int, paint: int) -> void: var c := Color(race.Car.PAINTS[paint]); for i in n * 2: add("bit", {p = p + Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1)), v = v + Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * 8.0, t = 0.0, life = randf_range(1.6, 3.2), c = c if i % 3 else Color("1a1c20"), s = Vector3(randf_range(0.04, 0.20), randf_range(0.012, 0.03), randf_range(0.03, 0.14)), b = Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * 6.0), w = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), g = p.y - 1.0})
func shards(p: Vector3, v: Vector3, n: int) -> void: for i in (n if not low else n / 2): add("bit", {p = p + Vector3(randf_range(-0.4, 0.4), randf_range(-0.1, 0.4), randf_range(-0.4, 0.4)), v = v + Vector3(randf_range(-1, 1), randf_range(0.1, 1), randf_range(-1, 1)) * 5.0, t = 0.0, life = randf_range(1.2, 2.6), c = Color(0.62, 0.74, 0.76) if i % 4 else Color(0.9, 0.96, 1.0), s = Vector3(randf_range(0.03, 0.09), 0.012, randf_range(0.03, 0.08)), b = Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * 6.0), w = Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14)), g = p.y - 0.7})
func steam(p: Vector3, v: Vector3, bad: float, dt: float) -> void:          # white from a broken radiator, black when it gets worse, a flame at the very end
	if randf() < dt * (10.0 if low else 20.0): var black := smoothstep(0.6, 0.95, bad); puff(p + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), v * 0.55 + Vector3(randf_range(-0.4, 0.4), 1.6, randf_range(-0.4, 0.4)), 0.35, 1.9 + bad, randf_range(0.6, 1.3), Color(0.72, 0.73, 0.75).lerp(Color(0.05, 0.05, 0.055), black) * (0.35 if race.world.look.night > 0.5 else 1.0), 0.20 + 0.35 * bad)
	if bad > 0.97 and randf() < dt * 16.0: puff(p + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.2, 0.2)), v * 0.8 + Vector3(0, 2.2, 0), 0.4, 0.6, 0.35, Color(2.2, 0.85, 0.22), 0.8, "fire")
# a piece of the car that came off: a bonnet, a door, a wheel
var loose: Array = []
func throw(car: Node3D, n: String, t: Transform3D, v: Vector3, w: Vector3) -> void:
	var m: MeshInstance3D = car.piece(n); if m == null: return
	if loose.size() >= (12 if low else 28): var o: Dictionary = loose.pop_front(); o.node.queue_free()
	add_child(m); var q := Body.new() as RefCounted; q.fine = 1.0 / 60.0; q.bounce = 0.35; q.rub = 0.5; q.fence = false; var place := t; var mid := Vector3.ZERO; var size := Vector3.ONE
	if n.begins_with("wheel"):
		var i := int(n.right(1)); var r: float = car.info.rim[0 if i < 2 else 1]; var wide: float = car.info.tyre[0 if i < 2 else 1]; var x := 1.0 if i % 2 == 0 else -1.0; place = t * Transform3D(Basis(), Vector3(x * car.info.track[0 if i < 2 else 1], r, car.info.axles[0 if i < 2 else 1])); size = Vector3(x * wide * 1.05, r, r); q.kg = 22.0; for k in 8: for e: float in [-0.5, 0.5]: q.pts.append(Vector3(e * wide, sin(k * PI / 4.0) * r, cos(k * PI / 4.0) * r))
		q.inv = Body.turning(Vector3(wide * 0.5, r, r)); q.bounce = 0.55; q.rub = 0.8
	else: var a: AABB = m.mesh.get_aabb(); mid = a.get_center(); q.box((a.size * 0.5).max(Vector3.ONE * 0.05), 25.0); q.heart = mid
	q.place(race.road, race.road.lap(q_s), q_d, place); q.v = v; q.w = w; loose.append({node = m, q = q, t = 0.0, size = size, big = not n.begins_with("mirror")}); fly_pieces(0.0)
var q_s := 0.0; var q_d := 0.0
func fly_pieces(dt: float) -> void:
	var i := loose.size() - 1
	while i >= 0:
		var o: Dictionary = loose[i]; var q: RefCounted = o.q; o.t += dt; if dt > 0.0 and q.still <= 0.6: q.step(dt)
		elif dt > 0.0 and int(time * 60.0 + i) % 3 == 0: ran_over(o)
		for n: Array in q.news: if n[2] > 5.0 and randf() < 0.5: sparks(n[3], q.v * 0.6, 3, 2.5)
		q.news.clear(); o.node.global_transform = q.where() * Transform3D(Basis.from_scale(o.size), Vector3.ZERO); if o.t > 90.0 or absf(race.road.gap(race.me.s, race.road.lap(q.s))) > 260.0: o.node.queue_free(); loose.remove_at(i)
		i -= 1
# A door or a bumper lies there: whoever drives into it sends it on.
func ran_over(o: Dictionary) -> void:
	var q: RefCounted = o.q
	for c: RefCounted in race.racers + race.cops:
		if c.v < 5.0 or c.wrecked > 0.0 or absf(c.d - q.d) > 1.5 or absf(race.road.gap(c.s, race.road.lap(q.s))) > 2.6 + c.v * 0.03: continue
		q.v = race.road.along(c.s, c.d) * c.v * randf_range(0.35, 0.7) + race.road.across(c.s, c.d) * (signf(q.d - c.d + 0.01) * randf_range(1.0, 6.0)) + Vector3.UP * randf_range(2.0, 5.5); q.w = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8)); q.still = 0.0; q.over = 0.0; c.bodyv.y += 0.5; sparks(q.p, q.v * 0.7, 6, 3.0); if c == race.me: race.told.emit("scrap", c.v * (1.6 if o.big else 1.0))
		return
func boom(p: Vector3, k: float) -> void:
	for i in int(12 * k + 6): var v := Vector3(randf_range(-1, 1), randf_range(0.0, 1.2), randf_range(-1, 1)) * 11.0 * sqrt(k); puff(p, v, 1.6 * k + 0.6, 5.0 * k + 2.0, randf_range(0.35, 0.8), Color(2.6, 1.05, 0.28), 0.95, "fire")
	for i in int(8 * k + 4): puff(p + Vector3.UP, Vector3(randf_range(-3, 3), randf_range(3, 8), randf_range(-3, 3)) * k, 2.0 * k + 0.6, 4.0 * k + 1.0, randf_range(1.2, 2.6), Color(0.05, 0.048, 0.05), 0.8)
	sparks(p, Vector3.UP * 5.0, int(16 * k) + 8, 16.0 * sqrt(k))
func burn(p: Vector3, dt: float) -> void:
	if randf() < dt * 26.0: puff(p + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), Vector3(0, 5, 0), 1.6, 1.6, 0.6, Color(2.3, 0.9, 0.25), 0.8, "fire")
	if randf() < dt * 9.0: puff(p + Vector3.UP * 2.0, Vector3(randf_range(-1, 1), 6, randf_range(-1, 1)), 1.6, 3.0, 2.2, Color(0.04, 0.04, 0.045), 0.7)
func dust(p: Vector3, n: int, wide: float) -> void: for i in n: puff(p + Vector3(randf_range(-1, 1) * wide * 0.4, 0.5, randf_range(-1, 1) * wide * 0.4), Vector3(randf_range(-1, 1) * wide, randf_range(1, 4), randf_range(-1, 1) * wide), 1.6, 4.0, randf_range(0.9, 1.9), Color("dce4f0") if race.road.info.theme == "snow" else Color("8d7a68") if race.world.look.night < 0.5 else Color("4a4652"), 0.55)
func flame(car: Node3D, id: String) -> Array:
	var cone := CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = 1.0; cone.height = 1.0; cone.radial_segments = 8; cone.rings = 3; cone.cap_top = false; cone.cap_bottom = false; var arr := cone.get_mesh_arrays(); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; for i in v.size(): v[i] = Vector3(v[i].x * 0.105, v[i].z * 0.105, -(v[i].y + 0.5) * 1.5)
	arr[Mesh.ARRAY_VERTEX] = v; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mat: ShaderMaterial = race.world.shade.mat(FLAME, ", blend_add, depth_draw_never, cull_disabled"); var glare: ShaderMaterial = race.world.shade.mat(FLARE, ", blend_add, depth_draw_never, cull_disabled"); var at: Array = {vesper = [[0.16, 0.42, -2.05], [-0.16, 0.42, -2.05]], mako = [[0.5, 0.36, -2.12], [-0.5, 0.36, -2.12]], bruiser = [[0.5, 0.33, -2.12], [-0.5, 0.33, -2.12]], wasp = [[0.0, 0.40, -1.78]], halo = [[0.62, 0.30, -2.42], [-0.62, 0.30, -2.42]], comet = [[0.44, 0.27, -2.03], [0.55, 0.27, -2.03]], rogue = [[0.56, 0.29, -2.26]], baron = [[-0.52, 0.27, -2.21], [-0.62, 0.27, -2.21]], onyx = [[0.15, 0.50, -2.38], [-0.15, 0.50, -2.38]], kite = [[-0.48, 0.25, -2.02]], heron = [[0.44, 0.27, -2.07]], ronin = [[-0.56, 0.27, -2.17]], kaito = [[0.55, 0.29, -2.18]], regent = [[0.54, 0.24, -2.50], [-0.54, 0.24, -2.50]], cassius = [[0.60, 0.30, -2.35], [-0.60, 0.30, -2.35]], mammoth = [[0.61, 0.36, -2.34], [-0.61, 0.36, -2.34]], lumen = [[0.11, 0.52, -2.29], [-0.11, 0.52, -2.29]]}[id]
	for q: Array in at:
		var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.position = Vector3(q[0], q[1], q[2]); i.sorting_offset = 7; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; car.body.add_child(i)
		var e := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.95, 0.95); e.mesh = qm; e.material_override = glare; e.position = Vector3(q[0], q[1], q[2] - 0.06); e.rotation.y = PI; e.sorting_offset = 8; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; car.body.add_child(e)
	return [mat, 0.0, glare]
func follow(c: RefCounted, l: Dictionary, t: Transform3D, dt: float, far: float) -> void:
	var f: Array = l.flame; var want := 0.0 if c.burn == 0 or c.wrecked > 0.0 else (1.25 if c.burn == 1 else 2.4); f[1] = lerpf(f[1], want, 1.0 - exp(-dt * 14.0)); f[0].set_shader_parameter("on", f[1]); f[0].set_shader_parameter("clock", time); f[2].set_shader_parameter("on", f[1]); f[2].set_shader_parameter("tint", Vector3(0.12, 0.42, 1.0) if c.burn < 2 else Vector3(1.0, 0.30, 0.08)); f[0].set_shader_parameter("tint", Vector3(0.12, 0.42, 1.0) if c.burn < 2 else Vector3(1.0, 0.30, 0.08))
	if far > 170.0: l.skid = [null, null]; return
	var info: Dictionary = l.car.info; var slide: bool = not c.air and c.wrecked <= 0.0 and (c.skid > 0.22 or c.flat > 0.0 and c.v > 6.0); var end := 1 if c.skid_rear or c.flat > 0.0 else 0; l.smoke += dt * (26.0 if not low else 12.0) * (1.7 if c.slide else 1.0) * clampf(c.skid * 1.4, 0.3, 1.0) if slide else 0.0; var wet: float = race.world.look.wet
	for i in 2:
		var side := 1.0 if i == 0 else -1.0; var p: Vector3 = t * Vector3(side * info.track[end], 0.05, info.axles[end])
		if c.slide and slide and l.smoke > 1.0 and i == int(l.smoke * 7.0) % 2:          # sliding for its own sake: thick white smoke that hangs in the air behind you
			var hot: float = clampf(absf(c.slip) * 1.5 + c.skid * 0.4, 0.2, 1.0); puff(p + Vector3(randf_range(-0.2, 0.2), 0.3, randf_range(-0.2, 0.2)), race.road.along(c.s, c.d) * c.v * 0.20 + Vector3(randf_range(-1.2, 1.2), randf_range(0.5, 1.5), randf_range(-1.2, 1.2)) - t.basis.x * signf(c.slip) * 1.4, 0.7, 4.8 * hot + 0.8, randf_range(1.0, 2.1) * (0.6 + 0.5 * hot), Color(0.96, 0.92, 0.88), 0.46 * (0.4 + 0.6 * hot)); l.smoke -= 0.5
		if slide:
			var last: Variant = l.skid[i]; if last == null: l.skid[i] = p
			elif p.distance_to(last) > 0.9:
				var z: Vector3 = p - last; var up: Vector3 = t.basis.y; var x: Vector3 = up.cross(z.normalized()); if z.length() < 6.0: add("skid", {b = Transform3D(Basis(x * 0.34, up, z * 1.06), (p + last) * 0.5 + up * (0.012 + randf() * 0.01)), a = (0.62 if wet < 0.5 else 0.25) * clampf(c.skid * 1.6, 0.35, 1.0), t = 0.0})
				l.skid[i] = p
			if not c.slide and l.smoke > 1.0 and i == int(l.smoke * 7.0) % 2: var night: float = race.world.look.night; var col := Color(0.62, 0.60, 0.60) if night < 0.5 else Color(0.30, 0.27, 0.36); puff(p + Vector3(randf_range(-0.2, 0.2), 0.25, randf_range(-0.2, 0.2)), race.road.along(c.s, c.d) * c.v * 0.28 + Vector3(randf_range(-1, 1), randf_range(0.5, 1.6), randf_range(-1, 1)) - t.basis.x * signf(c.slip) * 1.0, 0.7, 3.4, randf_range(0.6, 1.25), col, 0.42)
		else: l.skid[i] = null
	if l.smoke > 1.0: l.smoke -= 1.0
	if wet > 0.5 and c.v > 30.0 and not c.air and c.wrecked <= 0.0 and far < 90.0 and randf() < dt * c.v * 0.32: puff(t * Vector3(randf_range(-0.9, 0.9), 0.2, -2.2), race.road.along(c.s, c.d) * c.v * 0.55 + Vector3(0, 1.6, 0), 0.5, 2.6, 0.5, Color(0.26, 0.25, 0.32), 0.20)
	if race.road.info.theme == "snow" and c.v > 24.0 and not c.air and c.wrecked <= 0.0 and far < 80.0 and randf() < dt * c.v * (0.16 if low else 0.30): puff(t * Vector3(randf_range(-0.9, 0.9), 0.2, -2.2), race.road.along(c.s, c.d) * c.v * 0.55 + Vector3(randf_range(-1, 1), 1.3, 0), 0.5, 2.8, 0.6, Color(0.88, 0.91, 0.97), 0.20)          # loose snow behind the wheels
	if c.scrape > 0.4 and c.v > 12.0 and randf() < dt * 40.0: sparks(t * Vector3(-signf(race.road.off(c.d)) * 1.0, 0.45, randf_range(-1.6, 1.8)), race.road.along(c.s, c.d) * c.v * 0.75 - race.road.across(c.s, c.d) * signf(race.road.off(c.d)) * 2.0, 2, 3.0)
	if c.flat > 0.0 and randf() < dt * 30.0: sparks(t * Vector3([-0.9, 0.9][randi() % 2], 0.08, info.axles[randi() % 2]), race.road.along(c.s, c.d) * c.v * 0.6, 2, 3.0)
func step(dt: float) -> void:
	time += dt; fly_pieces(dt); scrap.fewer = 0.5 if low else 1.0; scrap.step(dt)
	for n: String in ["smoke", "fire"]:
		var p: Dictionary = pools[n]; var m: MultiMesh = p.m
		for i in p.a.size():
			var d: Variant = p.a[i]; if d == null: continue
			d.t += dt; if d.t >= d.life: p.a[i] = null; m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); continue
			d.p += d.v * dt; d.v *= exp(-dt * 1.8); var u: float = d.t / d.life; m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (d.s + d.g * sqrt(u))), d.p)); m.set_instance_color(i, d.c); m.set_instance_custom_data(i, Color(d.a * (1.0 - u) * minf(1.0, u * 9.0 + 0.3), d.r + u * 0.12, d.f, 0))
	var sp: Dictionary = pools.spark; var cam := get_viewport().get_camera_3d(); var eye := cam.global_position if cam else Vector3.ZERO
	for i in sp.a.size():
		var d: Variant = sp.a[i]; if d == null: continue
		d.t += dt; if d.t >= d.life: sp.a[i] = null; sp.m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); continue
		d.v.y -= 16.0 * dt; d.p += d.v * dt; var z: Vector3 = d.v * 0.022; var x: Vector3 = z.cross(d.p - eye).normalized() * 0.035; sp.m.set_instance_transform(i, Transform3D(Basis(x, z if z.length() > 0.02 else Vector3(0, 0.02, 0), Vector3.UP), d.p)); sp.m.set_instance_color(i, Color(1.0, 0.72, 0.30, 1.0 - d.t / d.life))
	var b: Dictionary = pools.bit
	for i in b.a.size():
		var d: Variant = b.a[i]; if d == null: continue
		d.t += dt; if d.t >= d.life: b.a[i] = null; b.m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); continue
		d.v.y -= 22.0 * dt; d.p += d.v * dt; if d.p.y < d.g + 0.1 and d.v.y < 0.0: d.v.y *= -0.35; d.v.x *= 0.7; d.v.z *= 0.7; d.w *= 0.6; d.p.y = d.g + 0.1
		if d.w.length() > 0.05: d.b = (race.turn(d.w, dt) * d.b).orthonormalized()
		b.m.set_instance_transform(i, Transform3D(d.b * Basis.from_scale(d.s), d.p)); if d.t <= dt * 1.5: b.m.set_instance_color(i, d.c)
	var k: Dictionary = pools.skid
	for i in k.a.size():
		var d: Variant = k.a[i]; if d == null or d.t > 0.0: continue
		d.t = 1.0; k.m.set_instance_transform(i, d.b); k.m.set_instance_color(i, Color(0, 0, 0, d.a))
