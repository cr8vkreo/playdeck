extends Node3D
# The three stages as they look. The floor is where world.gd says it is.
const Shape = preload("shape.gd")
const LOOKS := {
	rooftops = {low = "ff8a5c", mid = "8a3f8f", high = "141a4a", stars = 1.0, sun = Vector2(0.70, 0.60), sun_colour = "ffd9a0", air = "a0507f", wall = "2a2348", lamp = "ffd27a", lit = 0.42, edge = Color(1.0, 0.62, 0.5)},
	slab = {low = "ffe2b0", mid = "8fcdf0", high = "3f86d8", stars = 0.0, sun = Vector2(0.27, 0.42), sun_colour = "fffbe0", air = "b8dcf0", wall = "6f8fb0", lamp = "e8f6ff", lit = 0.6, edge = Color(0.8, 0.95, 1.0)},
	overpass = {low = "1f6f8f", mid = "1a2a66", high = "070a20", stars = 1.0, sun = Vector2(0.24, 0.30), sun_colour = "e8f2ff", air = "1c3d6b", wall = "10142e", lamp = "7ff0e0", lit = 0.5, edge = Color(0.45, 0.85, 1.0)}}
var world
var id := ""
var thin: Array = []
var cars: Array = []
var turning: Array = []
var clock := 0.0
var toon := ShaderMaterial.new()
var luck := RandomNumberGenerator.new()

static func col(h: String) -> Color: return Color(h)
static func rgb(h: String) -> Vector3:
	var c := Color(h)
	return Vector3(c.r, c.g, c.b)

func setup(w):
	world = w
	id = w.id
	luck.seed = 7
	toon.shader = preload("toon.gdshader")
	var L: Dictionary = LOOKS[id]
	toon.set_shader_parameter("edge", Vector3(L.edge.r, L.edge.g, L.edge.b))
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3400, 1700)
	var sky := ShaderMaterial.new()
	sky.shader = preload("sky.gdshader")
	for k in ["low", "mid", "high", "sun_colour"]: sky.set_shader_parameter(k, rgb(L[k]))
	for k in ["stars", "sun"]: sky.set_shader_parameter(k, L[k])
	thing(sheet, sky).position = Vector3(0, 150, -1100)
	town(L)
	call("build_" + id)
	for p in w.thin:
		var s := Shape.new()
		call("shelf_" + id, s, p[1] - p[0])
		var m := thing(s.mesh(), toon)
		m.position = Vector3((p[0] + p[1]) / 2.0, p[2], 0)
		thin.append(m)

func thing(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func town(L: Dictionary):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = 150
	for i in 150:
		var depth := luck.randf()
		var z := lerpf(-150.0, -760.0, depth)
		var wide := luck.randf_range(24, 62)
		var tall := luck.randf_range(60, 190) * (0.8 + depth)
		var x := luck.randf_range(-1.0, 1.0) * lerpf(330.0, 900.0, depth)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide, tall, wide)), Vector3(x, -170.0 + tall * 0.5, z)))
		mm.set_instance_custom_data(i, Color(luck.randf(), 0.12 + depth * 0.62, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("town.gdshader")
	for k in ["air", "wall", "lamp"]: mat.set_shader_parameter(k, rgb(L[k]))
	mat.set_shader_parameter("lit", L.lit)
	node.material_override = mat
	add_child(node)

func show_frame():
	clock += 1.0 / 60.0
	for i in thin.size():
		var p: Array = world.thin[i]
		thin[i].position = Vector3((p[0] + p[1]) / 2.0, p[2], 0)
	for c in cars:
		c.node.position.x += c.speed
		if absf(c.node.position.x) > 420.0: c.node.position.x = -420.0 * signf(c.speed)
	for t in turning: t.rotation.y += 0.004

# ---- Rooftops --------------------------------------------------------------
func build_rooftops():
	var s := Shape.new()
	var brick := col("8a4a4a")
	var trim := col("e9c9a8")
	s.box(Vector3(0, -78, -2), Vector3(128, 150, 34), brick)
	s.box(Vector3(0, -1.6, -2), Vector3(136, 3.2, 40), trim, Basis.IDENTITY, col("5b5470"))
	s.box(Vector3(0, -5.0, -2), Vector3(131, 3.4, 37), brick.darkened(0.25))
	for row in 5:
		for i in 9:
			var on := luck.randf() < 0.6
			var x := -52.0 + i * 13.0
			var y := -20.0 - row * 20.0
			s.box(Vector3(x, y, 15.2), Vector3(7.2, 11.5, 0.8), trim)
			s.box(Vector3(x, y, 15.6), Vector3(5.6, 9.8, 0.8), col("ffdf8e") if on else col("3b3f6b"))
			s.box(Vector3(x, y, 16.0), Vector3(0.6, 9.8, 0.6), trim)
			s.box(Vector3(x, y - 6.6, 16.0), Vector3(8.6, 1.2, 2.4), trim)
	# Seams of the roof, lines to judge a distance by.
	for i in range(-6, 7): s.box(Vector3(i * 10.0, 0.05, -2), Vector3(0.35, 0.1, 39), col("7a7296"))
	# Behind: a water tower, vents and a string of lamps.
	s.turned([[0, 9], [16, 9.4], [16.2, 10.4], [24, 0.4]], col("9a6a4c"), Transform3D(Basis.IDENTITY, Vector3(-44, 15, -34)), 1.0, 14)
	for a in 4: s.box(Vector3(-44 + (6 if a % 2 else -6), 7, -34 + (6 if a > 1 else -6)), Vector3(1.2, 17, 1.2), col("4a3a48"))
	s.box(Vector3(40, 5, -32), Vector3(24, 13, 12), col("6d6a8a"))
	for i in 5: s.box(Vector3(31.5 + i * 4.2, 5.5, -25.8), Vector3(2.8, 7, 0.4), col("46436a"))
	s.turned([[0, 2.4], [9, 2.4], [9.2, 3.4], [10.6, 3.4], [11.4, 0.5]], col("8b88a8"), Transform3D(Basis.IDENTITY, Vector3(10, 0, -30)))
	for side in [-1.0, 1.0]: s.box(Vector3(side * 64, 9, -20), Vector3(0.9, 20, 0.9), col("3a3450"))
	for i in 17:
		var k := i / 16.0
		s.ball(Vector3(lerpf(-64, 64, k), 19.0 - 9.0 * sin(PI * k), -20), Vector3(0.9, 1.2, 0.9), col(["ffe08a", "ff9fc0", "9fe8ff"][i % 3]), 6)
	thing(s.mesh(), toon)

func shelf_rooftops(s, long: float):
	# A striped awning.
	var n := maxi(5, int(long / 5.0))
	for i in n:
		var c := col("ff6a5e") if i % 2 == 0 else col("fff1dc")
		var w := long / n
		s.box(Vector3(-long / 2.0 + (i + 0.5) * w, -0.7, 0), Vector3(w, 1.4, 20), c)
		s.ball(Vector3(-long / 2.0 + (i + 0.5) * w, -1.6, 9.8), Vector3(w * 0.5, 1.6, 0.7), c, 8)
	for side in [-1, 1]: s.box(Vector3(side * long * 0.45, -2.6, -4), Vector3(0.8, 3.0, 0.8), col("3a3450"))

# ---- The slab --------------------------------------------------------------
func build_slab():
	var s := Shape.new()
	var stone := col("b9c0c9")
	s.box(Vector3(0, -2.5, 0), Vector3(170, 5, 40), stone, Basis.IDENTITY, col("c3cad3"))
	s.box(Vector3(0, -9, 0), Vector3(160, 8.2, 34), stone.darkened(0.18))
	s.box(Vector3(0, -17, 0), Vector3(120, 9, 26), stone.darkened(0.30))
	s.box(Vector3(0, -25.5, 0), Vector3(70, 9, 18), stone.darkened(0.40))
	for i in range(-8, 9):
		s.box(Vector3(i * 10.0, 0.05, 0), Vector3(0.35 if i else 1.0, 0.1, 40), col("9aa4b0") if i else col("ff7a3a"))
		s.box(Vector3(i * 10.0 + 5, -2.5, 20.2), Vector3(5, 5.0, 0.3), col("ffc83a") if i % 2 else col("2c3038"))
	for side in [-1.0, 1.0]:
		for i in 4: s.turned([[0, 0.45], [6 + i % 2 * 3, 0.45]], col("a0522d"), Transform3D(Basis(Vector3.BACK, side * -1.35), Vector3(side * 80, -6.5 - i * 1.6, -12 + i * 8)), 1.0, 6)
		for z in [-17.0, 17.0]: s.box(Vector3(side * 70, 118, z * 0.55), Vector3(0.7, 240, 0.7), col("55606e"), Basis(Vector3.RIGHT, signf(z) * 0.03))
	thing(s.mesh(), toon)
	# Cranes on the horizon.
	for at in [Vector3(-170, -60, -210), Vector3(190, -90, -280)]:
		var c := Shape.new()
		var y := col("f2b43a")
		c.box(Vector3(0, 90, 0), Vector3(8, 220, 8), y)
		for i in 11: c.box(Vector3(0, -10 + i * 19, 4.2), Vector3(1.4, 21, 0.4), y.darkened(0.35), Basis(Vector3.BACK, 0.42 if i % 2 else -0.42))
		c.box(Vector3(40, 200, 0), Vector3(170, 6, 6), y)
		c.box(Vector3(-52, 190, 0), Vector3(20, 16, 10), col("59636f"))
		c.box(Vector3(6, 192, 5), Vector3(10, 10, 6), col("cfe6f5"))
		c.box(Vector3(100, 160, 0), Vector3(0.8, 76, 0.8), col("3a4048"))
		var m := thing(c.mesh(), toon)
		m.position = at
		m.rotation.y = luck.randf_range(-0.5, 0.5)
		turning.append(m)

func shelf_slab(s, long: float): s.box(Vector3(0, -0.8, 0), Vector3(long, 1.6, 20), col("b9c0c9"))

# ---- The overpass ----------------------------------------------------------
func build_overpass():
	var s := Shape.new()
	var road := col("4b5270")
	s.box(Vector3(0, -2.0, 0), Vector3(128, 4, 40), col("7f89ab"), Basis.IDENTITY, road)
	s.box(Vector3(0, -7, 0), Vector3(122, 6.2, 34), col("5f688c"))
	s.box(Vector3(0, -28, 0), Vector3(34, 37, 24), col("545c80"))
	s.box(Vector3(0, -100, 0), Vector3(22, 120, 18), col("474e70"))
	for i in range(-5, 6): s.box(Vector3(i * 11.5, 0.06, 2), Vector3(6, 0.12, 1.0), col("ffe27a"))
	for z in [-18.6, 18.6]: s.box(Vector3(0, 0.08, z), Vector3(126, 0.14, 0.8), col("e8eeff"))
	for i in range(-6, 7): s.box(Vector3(i * 10.0, 2.0, -19.4), Vector3(0.8, 4, 0.8), col("9aa6cc"))
	s.box(Vector3(0, 3.6, -19.4), Vector3(127, 1.6, 0.6), col("b8c4e8"))
	for x in [-46.0, 46.0]:
		s.box(Vector3(x, 24, -24), Vector3(1.3, 50, 1.3), col("39406a"))
		s.box(Vector3(x + (5 if x < 0 else -5), 48.5, -21), Vector3(12, 1.1, 1.6), col("39406a"))
		s.box(Vector3(x + (9 if x < 0 else -9), 47.6, -20), Vector3(5, 0.9, 2.4), col("d6fff6"))
	# A sign over the road.
	s.box(Vector3(0, 66, -30), Vector3(74, 19, 1.4), col("e8f4ff"))
	s.box(Vector3(0, 66, -29.4), Vector3(72, 17, 1.2), col("1f8a6a"))
	for x in [-34.0, 34.0]: s.box(Vector3(x, 28, -31), Vector3(1.4, 60, 1.4), col("39406a"))
	thing(s.mesh(), toon)
	var words := Label3D.new()
	words.text = "CR8V CITY     ½"
	words.font = preload("kit.gd").bold()
	words.font_size = 96
	words.pixel_size = 0.085
	words.outline_size = 0
	words.position = Vector3(0, 66, -28.6)
	add_child(words)
	# Traffic on the road behind.
	var r := Shape.new()
	r.box(Vector3(0, -46, -96), Vector3(1000, 5, 40), col("2b3052"))
	r.box(Vector3(0, -42, -75), Vector3(1000, 3, 1), col("5a648c"))
	thing(r.mesh(), toon)
	for i in 9:
		var c := Shape.new()
		var paint := col(["ff5c6a", "ffd24a", "5ac8ff", "f0f2ff", "8a7aff"][i % 5])
		var way := 1.0 if i % 2 else -1.0
		c.box(Vector3(0, 2.6, 0), Vector3(17, 4, 7.6), paint)
		c.box(Vector3(-0.8 * way, 5.8, 0), Vector3(9, 3, 6.6), col("1d2340"))
		c.box(Vector3(8.8 * way, 2.8, 0), Vector3(0.6, 1.5, 6.4), col("fffbd0"))
		c.box(Vector3(-8.8 * way, 2.8, 0), Vector3(0.6, 1.2, 6.4), col("ff3a3a"))
		c.box(Vector3(24 * way, 0.4, 0), Vector3(30, 0.2, 5), col("8d8a70"))
		var m := thing(c.mesh(), toon)
		m.position = Vector3(luck.randf_range(-400, 400), -43.4, -86.0 if way > 0 else -104.0)
		cars.append({node = m, speed = way * luck.randf_range(1.5, 2.6)})

func shelf_overpass(s, long: float):
	s.box(Vector3(0, -0.7, 0), Vector3(long, 1.4, 20), col("9fe8e0"))
	s.box(Vector3(0, -1.9, 0), Vector3(long * 0.92, 1.2, 17), col("3a7f98"))
	for side in [-1, 1]: s.box(Vector3(side * long * 0.42, -0.65, 10.1), Vector3(2.2, 1.3, 0.3), col("fff27a"))
