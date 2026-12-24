extends Node3D
# Builds a track to look at: the road, what lies around it, what stands beside it, sky and light.
const Make := preload("make.gd")
const Props := preload("props.gd")
const LOOKS := {
	park = {road = 0, ground = 0, base = "6f7f9c", beside = "57a544", kerb = ["ff5d6e", "fff1d6"], seam = "fff1d6", a = "6cc04a", b = "8fd05c", high = "3d9be8", low = "d4f1ff", hill = ["6fae7a", "4c9a5a"], stars = 0.0, disc = "fff3c4", sun = "fff2dc", power = 0.88, sky = "b9d8ff", fill = 0.52, fog = "c5e8fb", from = Vector3(-48, 35, 0), fence = "peg", fences = ["ffc53d", "3fa7f0", "ff5d8f"]},
	kitchen = {road = 1, ground = 1, base = "b9b4ac", beside = "8a5230", kerb = ["e5484d", "fff6e6"], seam = "fff1d6", a = "2c3350", b = "3d4668", high = "0b1130", low = "33407c", hill = ["1b2246", "141a38"], stars = 0.0, disc = "e8efff", sun = "ffc98a", power = 0.82, sky = "7284d6", fill = 0.55, fog = "232c58", from = Vector3(-62, -40, 0), fence = "wafer", fences = ["d9a05a"]},
	canyon = {road = 2, ground = 2, base = "9c6f45", beside = "c4935c", kerb = ["d9483b", "fff1d6"], seam = "fff1d6", a = "cf8f55", b = "b0683c", high = "4f7fc4", low = "ffd9a0", hill = ["b5654c", "93453c"], stars = 0.0, disc = "fff0c0", sun = "ffe0b4", power = 0.85, sky = "c9a8d8", fill = 0.50, fog = "f3c79a", from = Vector3(-30, 60, 0), fence = "flap", fences = ["b9824f", "d3a06a"]},
	lantern = {road = 3, ground = -1, base = "3b2f78", beside = "3b2f78", kerb = ["ffffff", "ffffff"], seam = "ffe3a3", a = "2a2458", b = "342c6c", high = "0b0a26", low = "4a2f7c", hill = ["2b2260", "211a4c"], stars = 1.0, disc = "fff0c4", sun = "cfc4ff", power = 0.75, sky = "9a8cff", fill = 0.72, fog = "3a2b6c", from = Vector3(-55, 20, 0), fence = "", fences = []},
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
	for k: Array in [["high", look.high], ["low", look.low], ["hill_a", look.hill[0]], ["hill_b", look.hill[1]], ["disc", look.disc]]: m.set_shader_parameter(k[0], Color(k[1]))
	m.set_shader_parameter("stars", look.stars)
	m.set_shader_parameter("hills", 1.0 if road.id != "kitchen" else 0.0)
	m.set_shader_parameter("noise", Make.noise())
	m.set_shader_parameter("disc_size", {park = 0.09, canyon = 0.16, lantern = 0.13, kitchen = 0.001}[road.id])
	m.set_shader_parameter("where", {park = Vector3(0.4, 0.5, 0.7), canyon = Vector3(-0.9, 0.16, 0.25), lantern = Vector3(0.55, 0.42, -0.6), kitchen = Vector3(0, -1, 0)}[road.id])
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
	var gap := 1.5 if look.fence == "peg" else 3.05
	var where := []
	for q: String in look.fences: where.append([])
	var s := 0.0
	var i := 0
	while s < road.len:
		if not road.open(s) and road.reach[int(s / road.ds) % road.n] > 1.5:
			for o: int in [-1, 1]:
				var t: Vector3 = road.vec(road.T, s)
				where[(i / (4 if look.fence == "peg" else 1)) % where.size()].append(Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), road.at(s, o * (road.side(s) + 0.1), -0.05)))
		s += gap
		i += 1
	for q in where.size(): many(Props.mesh(look.fence, Color(look.fences[q])), where[q])
# Beside the road, further out, and over it.
func stand() -> void:
	var arch := put(Props.mesh("arch"), road.at(0, 0, -0.1), 0.0)
	var t: Vector3 = road.vec(road.T, 0)
	arch.rotation.y = atan2(t.x, t.z)
	match road.id:
		"park":
			scatter([["tree", "ff7a2b"], ["tree", "ff5d8f"], ["tree", "58c04c"], ["pine", "2f9e6a"], ["cushion", "7a5cff"], ["cushion", "ffc53d"], ["reel", "e5484d"], ["reel", "3fa7f0"]], [16, 12, 22, 34, 7, 7, 5, 5], 5.0, 1.0)
			scatter([["flower", "ff5d8f"], ["flower", "fff1d6"], ["flower", "7a5cff"]], [36, 36, 30], 2.0, 0.8)
			over([200.0, 455.0, 690.0])
		"kitchen":
			scatter([["mug", "e5484d"], ["mug", "35c2a5"], ["tin", "ffc53d"], ["tin", "3fa7f0"], ["jar", "b8506a"], ["jar", "e8a33d"], ["shaker", "f3ede0"], ["fork", "ffffff"]], [6, 5, 9, 9, 8, 8, 6, 16], 5.0, 1.5)
			# What the worktop stands on.
			var i := 0
			var s := 12.0
			var where := [[], []]
			while s < road.len:
				var p: Vector3 = road.at(s, 0.0)
				where[i % 2].append(Transform3D(Basis.from_scale(Vector3(1.5, (p.y + 14.5) / 10.0, 1.5)), Vector3(p.x, -16.0, p.z)))
				s += 30.0
				i += 1
			many(Props.mesh("tin", Color("e5484d")), where[0])
			many(Props.mesh("tin", Color("4c9f8f")), where[1])
			for q: Array in [[60.0, "ffc53d"], [300.0, "e5484d"], [470.0, "35c2a5"], [640.0, "ffc53d"], [790.0, "ff8a3d"]]:
				var p: Vector3 = road.at(q[0], 0.0, 9.5)
				put(Props.mesh("lamp", Color(q[1])), p).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			window()
		"canyon":
			scatter([["box", "c99a66"], ["box", "b98450"], ["tubes", "d3a06a"], ["cactus", "4f9f5a"], ["cactus", "6fb04a"]], [16, 14, 12, 30, 30], 5.0, 1.2)
			var i := 0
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
				i += 1
			many(Props.mesh("pillar", Color("b98450")), where)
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
	if road.id in ["park", "canyon"]:
		var puffs := []
		for i in 22: puffs.append(Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3.ONE * luck.randf_range(3.0, 6.0)), Vector3(luck.randf_range(-300, 300), luck.randf_range(55, 95), luck.randf_range(-300, 260))))
		many(Props.mesh("cloud", Color("ffffff") if road.id == "park" else Color("ffd9b8")), puffs, false)
func over(where: Array) -> void:
	for s: float in where:
		var t: Vector3 = road.vec(road.T, s)
		put(Props.mesh("bunting"), road.at(s, 0, 7.4), atan2(t.x, t.z), 1.35)
		for o: int in [-1, 1]: put(Props.mesh("peg", Color("ffc53d")), road.at(s, o * 10.4, -0.4), atan2(t.x, t.z), 5.2) if road.id == "park" else null
func scatter(kinds: Array, many_: Array, room: float, big: float) -> void:
	for q in kinds.size():
		var where := []
		var tries := 0
		while where.size() < many_[q] and tries < many_[q] * 14:
			tries += 1
			# Near the road more than far from it.
			var i: int = luck.randi() % road.n
			var o := -1.0 if luck.randf() < 0.5 else 1.0
			var out: float = room + road.half[i] + road.reach[i] + 26.0 * pow(luck.randf(), 1.8) * (2.0 if luck.randf() < 0.3 else 1.0)
			var p: Vector3 = road.P[i] + road.R[i] * o * out
			if near(p.x, p.z, true).x < room - 0.5: continue
			if where.any(func (t: Transform3D) -> bool: return Vector2(t.origin.x - p.x, t.origin.z - p.z).length() < room * 1.5): continue
			p.y = floor_at(p.x, p.z) - 0.1
			where.append(Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3.ONE * big * luck.randf_range(0.8, 1.35)), p))
		many(Props.mesh(kinds[q][0], Color(kinds[q][1])), where)
# The kitchen window with the moon in it, and walls far off.
func window() -> void:
	var b := Make.new()
	for i in 5: b.add(Make.block(Vector3(4, 90, 3), 0.5, 1), Make.at(Vector3(-60 + i * 30, 45, 0)), Color("cfd6ee"), 1)
	for i in 3: b.add(Make.block(Vector3(124, 4, 3), 0.5, 1), Make.at(Vector3(0, i * 45, 0)), Color("cfd6ee"), 1)
	b.add(Make.ball(13.0, 30), Make.at(Vector3(18, 62, -40)), Color("fff6d8"), 4)
	for i in 40: b.add(Make.ball(0.6, 6), Make.at(Vector3(fmod(i * 37.3, 116.0) - 58, fmod(i * 23.7, 84.0) + 4, -46)), Color("dfe6ff"), 4)
	var n := put(b.done(), Vector3(0, -4, -230))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put(b.done(), Vector3(230, -4, -20), -PI / 2).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
				var c := Color("ff5d6e") if (i + j) % 2 == 0 else Color("fff1d6")
				var d0: float = lerpf(r[3], r[4], j * 0.5)
				var d1: float = lerpf(r[3], r[4], j * 0.5 + 0.5)
				var q := [road.at(s0, d0, r[2] * pow(float(i) / steps, 1.5) + 0.02), road.at(s0, d1, r[2] * pow(float(i) / steps, 1.5) + 0.02), road.at(s1, d0, r[2] * pow((i + 1.0) / steps, 1.5) + 0.02), road.at(s1, d1, r[2] * pow((i + 1.0) / steps, 1.5) + 0.02)]
				for z: int in [0, 2, 1, 1, 2, 3]:
					st.set_color(c)
					st.set_uv2(Vector2(0, 0))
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
	for m: Array in road.laid.movers: movers.append([put(Props.mesh(m[0], Color({yarn = "ff5d8f", mouse = "9aa4b4", biscuit = "d9a05a", tube = "c99a66", star = "ffd98a"}[m[0]])), Vector3.ZERO, 0.0, m[4]), m])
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
		n.position = road.at(p.x, p.y, m[4] * (0.98 if m[0] != "mouse" else 0.75))
		var f: Vector3 = road.vec(road.R, p.x) * way
		if m[0] == "mouse": n.basis = Basis(Vector3.UP, atan2(f.x, f.z)).scaled(Vector3.ONE * m[4])
		elif m[0] == "star": n.basis = Basis(Vector3.UP, clock * 1.5).scaled(Vector3.ONE * m[4] * 0.8)
		else: n.basis = Basis(road.vec(road.T, p.x), -p.y / m[4]) * Basis(Vector3.UP, atan2(road.vec(road.T, p.x).x, road.vec(road.T, p.x).z) + (PI / 2 if m[0] == "tube" else 0.0)) * Basis.from_scale(Vector3.ONE * m[4])
