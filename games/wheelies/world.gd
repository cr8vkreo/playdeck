extends Node3D
# Builds a track to look at: the road, what lies around it, what stands beside it, sky and light.
const Make := preload("make.gd")
const Props := preload("props.gd")
const Body := preload("body.gd")
const Kit := preload("kit.gd")
const LOOKS := {
	park = {road = 4, ground = 0, base = "4a4658", beside = "77697f", kerb = ["ff5a14", "f6f1e8"], seam = "ffb21a", a = "7a6c84", b = "3f7a3c", high = "33196e", mid = "f0508a", low = "ffb04a", band = 0.30, far = 1, hill = ["6a2f7c", "2a1650"], stars = 0.0, disc = "ffe28a", sun = "ffc48a", power = 1.05, sky = "a48cf0", fill = 0.62, fog = "e0706e", from = Vector3(-34, 236, 0), fence = "jersey", fences = ["ff5a14", "17a89a", "7b3dff"], ramp = ["ff5a14", "1c1430"]},
	kitchen = {road = 5, ground = 1, base = "17141f", beside = "7c86a6", kerb = ["ff2430", "f6f1e8"], seam = "14e0cc", a = "1a1626", b = "a01c2c", high = "120824", mid = "3a1050", low = "8a1c4c", band = 0.30, far = 3, hill = ["1b2246", "141a38"], stars = 0.0, disc = "2a1450", sun = "ffd0a0", power = 0.80, sky = "a08cf0", fill = 0.62, fog = "4a1440", from = Vector3(-62, -40, 0), fence = "rail", fences = ["ff2f3c", "14e0cc"], ramp = ["ff2430", "f6f1e8"]},
	canyon = {road = 6, ground = 2, base = "55403f", beside = "8f4028", kerb = ["ffb21a", "17121f"], seam = "fff1d6", a = "93432a", b = "6e2a20", high = "150c34", mid = "6a1c4c", low = "ff6a1c", band = 0.26, far = 2, hill = ["5a2030", "2c1020"], stars = 0.35, disc = "ffb040", sun = "ffb080", power = 1.05, sky = "b48ad0", fill = 0.58, fog = "a03c2c", from = Vector3(-34, 60, 0), fence = "guard", fences = ["ffb21a"], ramp = ["ffb21a", "17121f"]},
	lantern = {road = 3, ground = -1, base = "3b2f78", beside = "3b2f78", kerb = ["ffffff", "ffffff"], seam = "ffe3a3", a = "2a2458", b = "342c6c", high = "0b0a26", low = "4a2f7c", hill = ["2b2260", "211a4c"], stars = 1.0, disc = "fff0c4", mid = "4a2f7c", band = 0.0, far = 0, ramp = ["ff5d6e", "fff1d6"], sun = "cfc4ff", power = 0.75, sky = "9a8cff", fill = 0.72, fog = "3a2b6c", from = Vector3(-55, 20, 0), fence = "", fences = []},
}
var road: RefCounted
var look := {}
var sun := DirectionalLight3D.new()
var env := WorldEnvironment.new()
var root := Node3D.new()
var movers: Array = []
var turning: Array = []
var dome: MeshInstance3D
var luck := RandomNumberGenerator.new()
var stuff: ShaderMaterial
var spinning: ShaderMaterial
var boxes: MultiMeshInstance3D
var coins: MultiMeshInstance3D
var clock := 0.0
const LAVA := -3.4
static var paint := {}
var taken: Array = []           # x, z and how wide, of all that stands somewhere
var grid := {}                  # road points by place, to find the nearest quickly
func _ready() -> void:
	add_child(sun)
	add_child(env)
	env.environment = Environment.new()
func build(r: RefCounted) -> void:
	root.queue_free()
	root = Node3D.new()
	add_child(root)
	movers.clear()
	grid.clear()
	taken.clear()
	road = r
	look = LOOKS[road.id]
	luck.seed = hash(road.id)
	stuff = Make.stuff()
	spinning = Make.stuff()
	spinning.set_shader_parameter("spin", 1.7)
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(look.low)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(look.sky).lerp(Color.WHITE, 0.3)
	e.ambient_light_energy = look.fill
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(look.fog)
	e.fog_depth_begin = 60.0
	e.fog_depth_end = 420.0
	e.fog_density = 0.75
	e.fog_sky_affect = 0.0
	sun.light_color = Color(look.sun)
	sun.light_energy = look.power
	sun.rotation_degrees = look.from
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75.0
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.4
	sun.shadow_opacity = 0.75
	for i in road.n:
		var c := Vector2i(floori(road.P[i].x / 24.0), floori(road.P[i].z / 24.0))
		if not grid.has(c): grid[c] = []
		grid[c].append(i)
	sky()
	ribbon()
	if look.ground >= 0: ground()
	fences()
	stand()
	laid()
func put(m: Mesh, p: Vector3, turn := 0.0, size := 1.0, on: Node3D = root) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = stuff
	n.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), p)
	on.add_child(n)
	return n
func many(m: Mesh, where: Array, shadow := true, mat: Material = null) -> MultiMeshInstance3D:
	# One batch per part of the map, so that what is behind us costs nothing.
	var parts := {}
	for t: Transform3D in where:
		var c := Vector2i(floori(t.origin.x / 90.0), floori(t.origin.z / 90.0)) if mat == null else Vector2i.ZERO
		if not parts.has(c): parts[c] = []
		parts[c].append(t)
	var last: MultiMeshInstance3D
	for c: Vector2i in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = mat != null
		mm.use_colors = mat != null
		mm.mesh = m
		mm.instance_count = parts[c].size()
		for i in parts[c].size():
			mm.set_instance_transform(i, parts[c][i])
			if mat:
				mm.set_instance_custom_data(i, Color(i * 0.4, 0, 0, 0))
				mm.set_instance_color(i, Color.WHITE)
		last = MultiMeshInstance3D.new()
		last.multimesh = mm
		last.set_meta("where", parts[c])
		last.material_override = mat if mat else stuff
		last.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(last)
	return last
func sky() -> void:
	var q := SphereMesh.new()
	q.radius = 700.0
	q.height = 1400.0
	q.radial_segments = 48
	q.rings = 24
	dome = MeshInstance3D.new()
	dome.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("sky.gdshader")
	for k: Array in [["high", look.high], ["low", look.low], ["hill_a", look.hill[0]], ["hill_b", look.hill[1]], ["disc", look.disc], ["mid", look.mid]]: m.set_shader_parameter(k[0], Color(k[1]))
	m.set_shader_parameter("stars", look.stars)
	m.set_shader_parameter("hills", 1.0 if road.id != "kitchen" else 0.0)
	m.set_shader_parameter("band", look.band)
	m.set_shader_parameter("far", look.far)
	m.set_shader_parameter("bangs", 1.0 if road.id == "canyon" else 0.0)
	m.set_shader_parameter("noise", Make.noise())
	m.set_shader_parameter("disc_size", {park = 0.20, canyon = 0.12, lantern = 0.13, kitchen = 0.001}[road.id])
	m.set_shader_parameter("where", {park = Vector3(0.8, 0.17, 0.56), canyon = Vector3(-0.9, 0.16, 0.25), lantern = Vector3(0.55, 0.42, -0.6), kitchen = Vector3(0.5, 0.25, 0.8)}[road.id])
	dome.material_override = m
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	root.add_child(dome)
# The road and the felt beside it: one strip with a thick edge, in pieces so that far ones can be left out.
func ribbon() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("road.gdshader")
	m.set_shader_parameter("kind", look.road)
	m.set_shader_parameter("long", road.len)
	m.set_shader_parameter("noise", Make.noise())
	for k: Array in [["base", look.base], ["beside", look.beside], ["kerb_a", look.kerb[0]], ["kerb_b", look.kerb[1]], ["seam", look.seam]]: m.set_shader_parameter(k[0], Color(k[1]))
	var under := StandardMaterial3D.new()
	under.albedo_color = Color(look.beside).darkened(0.45)
	under.roughness = 1.0
	var piece := 60
	var from := 0
	while from < road.n:
		var to := mini(from + piece, road.n)
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var ix := PackedInt32Array()
		var sv := PackedVector3Array()
		var sn := PackedVector3Array()
		var si := PackedInt32Array()
		var rows := 0
		var lines := []
		for i in range(from, to + 1): lines.append(i * road.ds)
		# Extra lines where a hole begins and ends.
		for g: Array in road.laid.gaps:
			for x: float in [g[0], g[0] + 0.01, g[1] - 0.01, g[1]]: if x > from * road.ds and x < to * road.ds: lines.append(x)
		lines.sort()
		for s: float in lines:
			var h: float = road.num(road.half, s)
			var w: float = road.side(s) + 0.3
			for f: float in [-1.0, -2.0, -0.5, 0.0, 0.5, 2.0, 1.0]:
				var d: float = f * w if absf(f) == 1.0 else signf(f) * h if absf(f) == 2.0 else f * h
				v.append(road.at(s, d))
				var up: Vector3 = road.vec(road.R, s).cross(road.vec(road.T, s)).normalized()
				nn.append((up - road.vec(road.R, s) * road.slant(s, 1.0)).normalized())
				uv.append(Vector2(d, s))
				uv2.append(Vector2(h, w - h))
			for q in 2:
				var o := -1.0 if q == 0 else 1.0
				var out: Vector3 = road.vec(road.R, s) * o
				sv.append(road.at(s, o * w))
				sn.append(out)
				sv.append(road.at(s, o * w, -1.6 if look.ground == 0 or look.ground == 2 else -0.8))
				sn.append(out)
				sv.append(road.at(s, o * w, -1.6 if look.ground == 0 or look.ground == 2 else -0.8))
				sn.append(Vector3.DOWN)
			rows += 1
		for i in rows - 1:
			var hole := false
			for g: Array in road.laid.gaps:
				var mid: float = (lines[i] + lines[i + 1]) * 0.5
				if mid > g[0] and mid < g[1]: hole = true
			if hole: continue
			for j in 6:
				var a := i * 7 + j
				for z: int in [a, a + 7, a + 1, a + 1, a + 7, a + 8]: ix.append(z)
			var b := i * 6
			for z: int in [b, b + 1, b + 6, b + 1, b + 7, b + 6, b + 3, b + 9, b + 4, b + 4, b + 9, b + 10, b + 2, b + 5, b + 8, b + 5, b + 11, b + 8]: si.append(z)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = ix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(0, m)
		a = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = sv
		a[Mesh.ARRAY_NORMAL] = sn
		a[Mesh.ARRAY_INDEX] = si
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		under.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(1, under)
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if look.road != 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
		from = to
# How far to the road, and how high it is there. Bridges are left out unless asked for.
func near(x: float, z: float, bridges := false) -> Vector2:
	var best := 9999.0
	var high := 0.0
	var c := Vector2i(floori(x / 24.0), floori(z / 24.0))
	for i in range(-2, 3):
		for j in range(-2, 3):
			for q: int in grid.get(c + Vector2i(i, j), []):
				if road.reach[q] < 0.5 and not bridges: continue
				var p: Vector3 = road.P[q]
				var f: float = Vector2(p.x - x, p.z - z).length() - road.half[q] - road.reach[q]
				if f < best:
					best = f
					high = p.y
	return Vector2(best, high)
var hills := FastNoiseLite.new()
func floor_at(x: float, z: float) -> float:
	if look.ground == 1: return -16.0
	hills.seed = 4
	hills.frequency = 0.012
	var q := near(x, z)
	var wild := hills.get_noise_2d(x, z) * 11.0 + 3.0
	if look.ground == 2: wild = roundf(wild / 2.6) * 2.6 + (roundf(maxf(0.0, hills.get_noise_2d(x * 1.7 + 300.0, z * 1.7)) * 4.0) * 5.0)
	wild += smoothstep(150.0, 260.0, Vector2(x, z + 20.0).length()) * 16.0
	if q.x > 900.0: return wild
	return lerpf(q.y - 1.1, wild, smoothstep(5.0, 30.0, q.x)) if q.x > 2.5 else q.y - 1.1
func ground() -> void:
	var step := 5.0
	var wide := 72
	var x0 := -wide * step * 0.5
	var z0 := x0 - 20.0
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var ix := PackedInt32Array()
	if look.ground == 1:
		for q: Vector2 in [Vector2(-500, -500), Vector2(500, -500), Vector2(-500, 500), Vector2(500, 500)]:
			v.append(Vector3(q.x, -16.0, q.y))
			nn.append(Vector3.UP)
		ix = PackedInt32Array([0, 1, 2, 1, 3, 2])
	else:
		var h := PackedFloat32Array()
		for j in wide + 1: for i in wide + 1: h.append(floor_at(x0 + i * step, z0 + j * step))
		for j in wide + 1:
			for i in wide + 1:
				v.append(Vector3(x0 + i * step, h[j * (wide + 1) + i], z0 + j * step))
				var l := h[j * (wide + 1) + maxi(0, i - 1)]
				var r := h[j * (wide + 1) + mini(wide, i + 1)]
				var u := h[maxi(0, j - 1) * (wide + 1) + i]
				var d := h[mini(wide, j + 1) * (wide + 1) + i]
				nn.append(Vector3(l - r, 2.0 * step, u - d).normalized())
		for j in wide:
			for i in wide:
				var a := j * (wide + 1) + i
				for z: int in [a, a + 1, a + wide + 1, a + 1, a + wide + 2, a + wide + 1]: ix.append(z)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = preload("ground.gdshader")
	m.set_shader_parameter("kind", look.ground)
	m.set_shader_parameter("noise", Make.noise())
	for k: String in ["a", "b", "seam"]: m.set_shader_parameter(k, Color(look[k]))
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	if look.ground == 2:
		var hot := m.duplicate() as ShaderMaterial
		hot.set_shader_parameter("kind", 3)
		var q := PlaneMesh.new()
		q.size = Vector2(900, 900)
		put(q, Vector3(0, LAVA, 0)).material_override = hot
func fences() -> void:
	if look.fence == "":
		# String lights along both edges, a warm bulb every few metres.
		var where := [[], [], []]
		for i in int(road.len / 9.0):
			var s := i * 9.0
			for o: int in [-1, 1]:
				if road.ground(s, 0.0) < -900.0: continue
				where[i % 3].append(Transform3D(Basis(), road.at(s, o * (road.num(road.half, s) + 0.55), -1.0)))
		for q in 3: many(Props.mesh("pole", Color(["ffd27a", "ff8fb8", "8fe3ff"][q])), where[q], false)
		return
	var gap := 3.05
	var where := []
	for q: String in look.fences: where.append([])
	var s := 0.0
	var i := 0
	while s < road.len:
		if not road.open(s) and road.reach[int(s / road.ds) % road.n] > 1.5:
			for o: int in [-1, 1]:
				var t: Vector3 = road.vec(road.T, s)
				where[i / 2 % where.size()].append(Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), road.at(s, o * (road.side(s) + 0.1), -0.05)))
		s += gap
		i += 1
	for q in where.size(): many(Props.mesh(look.fence, Color(look.fences[q])), where[q])
# Beside the road, further out, and over it.
func stand() -> void:
	var arch := put(Props.mesh("arch") if road.id == "lantern" else Props.mesh("gate", Color({park = "ff5a14", kitchen = "14e0cc", canyon = "ffb21a"}[road.id])), road.at(0, 0, -0.1), 0.0)
	var t: Vector3 = road.vec(road.T, 0)
	arch.rotation.y = atan2(t.x, t.z)
	match road.id:
		"park":
			for q: Array in [[24.0, 0], [150.0, 1], [282.0, 2], [420.0, 3], [560.0, 4], [735.0, 5]]: wall(q[0], q[1], q[1] == 4)
			for q: Array in [["kicks", 88.0, 6.0, "ff5a14"], ["boom", 226.0, 6.0, "7b3dff"], ["deck", 345.0, 6.5, "17c3b2"], ["kicks", 480.0, 6.0, "f6f1e8"], ["boom", 640.0, 6.0, "ff2f7e"]]: giant(q[0], q[1], q[2], q[3])
			scatter([["quarter", "ff5a14"], ["quarter", "7b3dff"], ["quarter", "17c3b2"]], [3, 3, 3], 8.0, 1.1)
			scatter([["palm", "2f8a4c"], ["palm", "3f9c3e"], ["spray", "ff5a14"], ["spray", "17c3b2"], ["spray", "7b3dff"], ["stack", "ffb21a"], ["street", "ffd28a"]], [24, 22, 4, 4, 4, 9, 16], 5.0, 1.1)
			scatter([["cone", "ff5a14"], ["tuft", "3f8a3c"], ["tuft", "57a03c"]], [26, 50, 50], 2.0, 0.9)
			over([200.0, 455.0, 690.0])
		"kitchen":
			scatter([["mug", "e8252f"], ["mug", "17a89a"], ["soda", "e8252f"], ["soda", "2f6bff"], ["soda", "ff8a1c"], ["sauce", "d01c1c"], ["sauce", "ff6a14"], ["stool", "c8182a"], ["stool", "128a80"], ["shaker", "f6f1e8"], ["fork", "ffffff"]], [9, 8, 10, 10, 8, 10, 8, 13, 13, 8, 12], 4.0, 1.35)
			# What the counter stands on.
			var s := 12.0
			var where := []
			while s < road.len:
				var p: Vector3 = road.at(s, 0.0)
				where.append(Transform3D(Basis.from_scale(Vector3(1.0, (p.y + 14.5) / 10.0, 1.0)), Vector3(p.x, -16.0, p.z)))
				s += 30.0
			many(Props.mesh("leg"), where)
			for q: Array in [[60.0, "ff2f3c"], [300.0, "14e0cc"], [470.0, "ffb21a"], [640.0, "ff2f3c"], [790.0, "14e0cc"]]:
				var p: Vector3 = road.at(q[0], 0.0, 9.5)
				put(Props.mesh("ring", Color(q[1])), p).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for q: Array in [[150.0, 5], [420.0, 0], [590.0, 5], [700.0, 4]]: wall(q[0], q[1], true)
			for q: Array in [[34.0, "DELLA'S", "ff2436", 3.6], [190.0, "EAT", "ffa010", 5.0], [330.0, "OPEN 24H", "14e0cc", 3.0], [500.0, "HOT", "ff4a10", 5.0], [680.0, "DINER", "14e0cc", 3.6], [800.0, "DELLA'S", "ff2436", 3.6]]: neon(q[0], q[1], Color(q[2]), q[3])
			for q: Array in [[108.0, 2.0], [375.0, 1.7], [620.0, 2.0]]:
				var w := spot(q[0], 7.0)
				if w.is_empty(): continue
				var back: Vector3 = road.at(q[0] - 24.0, 0.0) - w[0]
				put(Props.mesh("jukebox"), w[0], atan2(back.x, back.z), q[1])
		"canyon":
			for q: Array in [[36.0, 6], [190.0, 2], [420.0, 3], [610.0, 6], [820.0, 0]]: wall(q[0], q[1], true)
			giant("rod", 250.0, 6.0, "2b2a36")
			giant("kicks", 660.0, 6.0, "ffb21a")
			scatter([["spire", "9a4228"], ["spire", "7a3226"], ["tnt", "ffffff"], ["bigone", "e8252f"], ["bigone", "7b3dff"], ["battery", "e8252f"]], [14, 12, 9, 8, 7, 9], 6.0, 1.1)
			scatter([["cactus", "2f7a44"], ["cactus", "3f8a3a"], ["rock", "8a3f28"], ["rock", "6a2f26"]], [18, 16, 34, 26], 3.0, 1.0)
			var s := 0.0
			var where := []
			while s < road.len:
				if road.open(s):
					var p: Vector3 = road.at(s, 0.0)
					var low := near(p.x, p.z)
					if low.x > 2.0 and road.ground(s, 0.0) > -900.0:
						var y := floor_at(p.x, p.z) - 1.0
						where.append(Transform3D(Basis.from_scale(Vector3(0.75, (p.y - 0.6 - y) / 7.0, 0.75)), Vector3(p.x, y, p.z)))
				s += 15.0
			many(Props.mesh("column", Color("8a3f28")), where)
		"lantern":
			var where := [[], [], []]
			for i in 60: where[i % 3].append(Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3.ONE * luck.randf_range(0.9, 2.4)), Vector3(luck.randf_range(-190, 190), luck.randf_range(-6, 60), luck.randf_range(-190, 150))))
			for q in 3:
				where[q] = where[q].filter(func (tr: Transform3D) -> bool: return near(tr.origin.x, tr.origin.z, true).x > 6.0)
				many(Props.mesh("star", Color(["ffd98a", "ff9fc4", "9fd8ff"][q])), where[q], false)
			var puffs := []
			for i in 34: puffs.append(Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3(4, 1.8, 4) * luck.randf_range(0.8, 2.0)), Vector3(luck.randf_range(-230, 230), luck.randf_range(-26, -10), luck.randf_range(-230, 190))))
			many(Props.mesh("cloud", Color("8f7fe0")), puffs, false)
			over([330.0, 700.0, 990.0])
func over(where: Array) -> void:
	for s: float in where:
		var t: Vector3 = road.vec(road.T, s)
		var turn := atan2(t.x, t.z)
		if road.id != "park":
			put(Props.mesh("bunting"), road.at(s, 0, 7.4), turn, 1.35)
			continue
		# A wire between two lamps, and the shoes that somebody threw over it.
		var side := road.side(s) + 1.4 as float
		put(Props.mesh("wire"), road.at(s, 0, 7.9), turn, side / 9.2)
		for o: int in [-1, 1]: put(Props.mesh("street", Color("ffd28a")), road.at(s, o * side, -0.6), turn + (PI / 2 if o < 0 else -PI / 2), 1.08)
		for i in 5:
			var n := MeshInstance3D.new()
			n.mesh = Body.pack("karts/kicks", false).mesh
			n.material_override = Body.coat(Color(["ff5a14", "f6f1e8", "17c3b2", "7b3dff", "ffb21a"][i]))
			var d := (i - 2) * side * 0.31
			n.transform = Transform3D(Basis(Vector3.UP, turn + (i % 2) * 2.0 + 0.6) * Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 0.62), road.at(s, d, 7.9 - 1.1 * (1.0 - pow(i / 2.0 - 1.0, 2.0)) - 1.35))
			root.add_child(n)
func full(p: Vector3, r: float) -> bool: return taken.any(func (t: Vector3) -> bool: return Vector2(t.x - p.x, t.y - p.z).length() < t.z + r)
# A place beside the road with so much room round it, on the outside of the bend if that can be. Which way the road lies comes with it.
func spot(s: float, room: float) -> Array:
	var bend: float = road.vec(road.T, s + 14.0).dot(road.vec(road.R, s))
	var first := -1.0 if bend > 0.0 else 1.0
	for more in 7:
		for o: float in [first, -first]:
			var p: Vector3 = road.at(s, o * (road.num(road.half, s) + road.num(road.reach, s) + room + 1.0 + more * 4.0))
			if near(p.x, p.z, true).x < room or full(p, room): continue
			var y := floor_at(p.x, p.z)
			if y < LAVA + 1.0 and road.id == "canyon": continue
			p.y = y
			taken.append(Vector3(p.x, p.z, room))
			return [p, o]
	return []
static func sheet(i: int) -> StandardMaterial3D:
	if not paint.has(i):
		var m := StandardMaterial3D.new()
		m.albedo_texture = Kit.picture("walls")
		m.uv1_scale = Vector3(0.496, 0.246, 1)
		m.uv1_offset = Vector3((i % 2) * 0.5 + 0.002, (i / 2) * 0.25 + 0.002, 0)
		m.roughness = 0.85
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.28
		paint[i] = m
	return paint[i]
# Something painted, turned to whoever comes along: on a wall, or up on legs for whoever pays.
func wall(s: float, i: int, high: bool) -> void:
	var q := spot(s, 7.0)
	if q.is_empty(): return
	var p: Vector3 = q[0]
	if road.id == "kitchen": p.y = -16.0
	var back: Vector3 = road.at(s - 34.0, 0.0) - p
	var n := put(Props.mesh("board" if high else "slab"), p, atan2(back.x, back.z), 1.0)
	if road.id == "kitchen": n.position.y = road.at(s, 0.0).y - 4.6
	var face := QuadMesh.new()
	face.size = Vector2(12, 6)
	var f := MeshInstance3D.new()
	f.mesh = face
	f.material_override = sheet(i)
	f.position = Vector3(0, 8.6, 0.2) if high else Vector3(0, 3.05, 0.42)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(f)
# One of the karts, as big as the thing it was made of.
func giant(what: String, s: float, size: float, tone: String) -> void:
	var q := spot(s, size * 1.25)
	if q.is_empty(): return
	var n := MeshInstance3D.new()
	n.mesh = Body.pack("karts/" + what, false).mesh
	n.material_override = Body.coat(Color(tone))
	var back: Vector3 = road.at(s - 20.0, 0.0) - q[0]
	n.transform = Transform3D(Basis(Vector3.UP, atan2(back.x, back.z) + 0.9 * q[1]) * Basis(Vector3.RIGHT, -0.10) * Basis.from_scale(Vector3.ONE * size), q[0] + Vector3.UP * -0.1)
	root.add_child(n)
func neon(s: float, text: String, c: Color, high: float) -> void:
	var b := Make.new()
	Props.word(b, text, high, Make.at(Vector3(0, 0, 0.25)), c, 7)
	var wide := 0.0
	for v in b.v: wide = maxf(wide, absf(v.x))
	var q := spot(s, wide * 0.8 + 2.0)
	if q.is_empty(): return
	var other := Color("14e0cc") if c.g < 0.6 else Color("ff2f3c")
	for y: float in [-0.78, 0.78]: b.add(Make.rod(0.13, 0.13, wide * 2.12, 8), Make.at(Vector3(0, y * high, 0.3), Vector3.ONE, Vector3(0, 0, PI / 2)), other, 7)
	for o: int in [-1, 1]: b.add(Make.rod(0.13, 0.13, high * 1.56, 8), Make.at(Vector3(o * wide * 1.06, 0, 0.3)), other, 7)
	b.add(Make.block(Vector3(wide * 2.3, high * 1.8, 0.4), 0.1, 1), Make.at(Vector3(0, 0, -0.2)), Color("1a1030"), 1)
	for o: int in [-1, 1]: b.add(Make.rod(0.3, 0.3, 40, 8), Make.at(Vector3(o * wide * 0.9, -20.0 - high * 0.8, -0.5)), Color("cfd6e6"), 2)
	var p: Vector3 = q[0]
	p.y = road.at(s, 0.0).y + 3.5 + high
	var back: Vector3 = road.at(s - 40.0, 0.0) - p
	put(b.done(), p, atan2(back.x, back.z))
# How far it reaches from its middle, as low down as karts and drivers are.
static func reach(m: Mesh) -> float:
	var r := 0.0
	for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: if v.y < 5.0: r = maxf(r, Vector2(v.x, v.z).length())
	return r
func scatter(kinds: Array, many_: Array, least: float, big: float) -> void:
	for q in kinds.size():
		var thing := Props.mesh(kinds[q][0], Color(kinds[q][1]))
		var r := reach(thing) * big
		var where := []
		var tries := 0
		while where.size() < many_[q] and tries < many_[q] * 14:
			tries += 1
			# Near the road more than far from it.
			var i: int = luck.randi() % road.n
			var o := -1.0 if luck.randf() < 0.5 else 1.0
			var size := luck.randf_range(0.8, 1.35)
			var room := maxf(least, r * size + 0.8)
			var out: float = room + road.half[i] + road.reach[i] + 26.0 * pow(luck.randf(), 1.8) * (2.0 if luck.randf() < 0.3 else 1.0)
			var p: Vector3 = road.P[i] + road.R[i] * o * out
			if near(p.x, p.z, true).x < room - 0.4: continue
			if full(p, r * size): continue
			p.y = floor_at(p.x, p.z) - 0.1
			if road.id == "canyon" and p.y < LAVA + 0.6: continue
			where.append(Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3.ONE * big * size), p))
			taken.append(Vector3(p.x, p.z, r * size))
		many(thing, where)
# Ramps, pads, what rolls about.
func laid() -> void:
	for r: Array in road.laid.ramps:
		var v := PackedVector3Array()
		var steps := 8
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for i in steps:
			for j in 2:
				var s0: float = r[0] + r[1] * i / steps
				var s1: float = r[0] + r[1] * (i + 1) / steps
				var c := Color(look.ramp[(i + j) % 2])
				var d0: float = lerpf(r[3], r[4], j * 0.5)
				var d1: float = lerpf(r[3], r[4], j * 0.5 + 0.5)
				var q := [road.at(s0, d0, r[2] * pow(float(i) / steps, 1.5) + 0.02), road.at(s0, d1, r[2] * pow(float(i) / steps, 1.5) + 0.02), road.at(s1, d0, r[2] * pow((i + 1.0) / steps, 1.5) + 0.02), road.at(s1, d1, r[2] * pow((i + 1.0) / steps, 1.5) + 0.02)]
				for z: int in [0, 2, 1, 1, 2, 3]:
					st.set_color(c)
					st.set_uv2(Vector2(0 if road.id == "lantern" else 1, 0))
					st.add_vertex(q[z])
		for e: float in [r[3], r[4]]:
			for i in steps:
				var s0: float = r[0] + r[1] * i / steps
				var s1: float = r[0] + r[1] * (i + 1) / steps
				var q := [road.at(s0, e, -0.1), road.at(s0, e, r[2] * pow(float(i) / steps, 1.5) + 0.02), road.at(s1, e, -0.1), road.at(s1, e, r[2] * pow((i + 1.0) / steps, 1.5) + 0.02)]
				for z: int in ([0, 1, 2, 2, 1, 3] if e == r[3] else [0, 2, 1, 1, 2, 3]):
					st.set_color(Color("d9a566"))
					st.set_uv2(Vector2(3, 0))
					st.add_vertex(q[z])
		var q := [road.at(r[0] + r[1], r[3], -0.1), road.at(r[0] + r[1], r[4], -0.1), road.at(r[0] + r[1], r[3], r[2]), road.at(r[0] + r[1], r[4], r[2])]
		for z: int in [0, 2, 1, 1, 2, 3, 0, 1, 2, 1, 3, 2]:
			st.set_color(Color("a8763f"))
			st.set_uv2(Vector2(3, 0))
			st.add_vertex(q[z])
		st.generate_normals()
		put(st.commit(), Vector3.ZERO)
	for q: Array in road.laid.pads:
		var b := Make.new()
		b.add(Make.block(Vector3(3.2, 0.06, 4.2), 0.03, 1), Transform3D.IDENTITY, Color("2a2a38"), 0)
		for i in 3: b.add(Make.cut(PackedVector2Array([Vector2(-1.2, -0.5), Vector2(0, 0.35), Vector2(1.2, -0.5), Vector2(1.2, 0.1), Vector2(0, 0.95), Vector2(-1.2, 0.1)]), 0.03), Make.at(Vector3(0, 0.05, -1.3 + i * 1.2), Vector3.ONE, Vector3(-PI / 2, PI, 0)), [Color("ffb02e"), Color("ffd23d"), Color("fff08a")][i], 4)
		var n := put(b.done(), road.at(q[0], q[1], 0.03))
		n.basis = road_basis(q[0])
	for m: Array in road.laid.movers: movers.append([put(Props.mesh(m[0], Color({tyre = "ff5a14", skate = "e8252f", donut = "ff3f8e", barrel = "c8221a", star = "ffd98a"}[m[0]])), Vector3.ZERO, 0.0, m[4]), m])
	var where := []
	for i in 40: where.append(Transform3D.IDENTITY)
	coins = many(Props.mesh("coin", Color("ffc53d")), where, false, spinning)
	boxes = many(Props.mesh("parcel", Color("7a5cff")), where, false, spinning)
	coins.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
	boxes.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
func road_basis(s: float) -> Basis:
	var f: Vector3 = road.vec(road.T, s)
	var r: Vector3 = (road.vec(road.R, s) + Vector3.UP * road.slant(s, 1.0)).normalized()
	return Basis(-r, r.cross(f).normalized() * 1.0, f).orthonormalized()
func fill(n: MultiMeshInstance3D, list: Array, tall: float) -> void:
	if n.multimesh.instance_count != list.size():
		n.multimesh.instance_count = list.size()
		for i in list.size():
			n.multimesh.set_instance_custom_data(i, Color(i * 0.4, 0, 0, 0))
			n.multimesh.set_instance_color(i, Color.WHITE)
	for i in list.size():
		var b: Dictionary = list[i]
		var size := clampf(1.0 - b.gone * 3.0, 0.0, 1.0)
		n.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, size)), road.at(b.s, b.d, tall)))
func show_race(race: Node, dt: float) -> void:
	clock = race.clock
	fill(boxes, race.boxes, 1.15)
	fill(coins, race.coins, 0.75)
	for q: Array in movers:
		var m: Array = q[1]
		var p: Vector2 = road.mover(m, race.clock)
		var way := signf(road.mover(m, race.clock + 0.05).y - p.y)
		var n: MeshInstance3D = q[0]
		n.position = road.at(p.x, p.y, m[4] * (0.98 if m[0] != "skate" else 0.88))
		var f: Vector3 = road.vec(road.R, p.x) * way
		if m[0] == "skate": n.basis = Basis(Vector3.UP, atan2(f.x, f.z)).scaled(Vector3.ONE * m[4])
		elif m[0] == "star": n.basis = Basis(Vector3.UP, clock * 1.5).scaled(Vector3.ONE * m[4] * 0.8)
		else: n.basis = Basis(road.vec(road.T, p.x), -p.y / m[4]) * Basis(Vector3.UP, atan2(road.vec(road.T, p.x).x, road.vec(road.T, p.x).z) + (PI / 2 if m[0] == "barrel" else 0.0)) * Basis.from_scale(Vector3.ONE * m[4])
