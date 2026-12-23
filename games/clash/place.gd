extends Node3D
# The two stages as they look. The floor is where world.gd says it is.
#   apex    nothing but floor, on a machine at the edge of a galaxy
#   terrace three ledges over a ruin that floats above the clouds
const Shape = preload("shape.gd")
const LOOKS := {
	apex = {sun = Vector3(0.45, 0.72, 0.55), edge = "7fd8ff", shade = "8f86d8", air = "120a38", ink = "0b0820"},
	terrace = {sun = Vector3(-0.55, 0.62, 0.55), edge = "ffd9a0", shade = "a890c8", air = "f6b98c", ink = "2a1626"}}
var world
var id := ""
var look: Dictionary
var thin: Array = []
var moving: Array = []        # {node, at, speed, wide, bob, turn}
var clock := 0.0
var rock := ShaderMaterial.new()
var sky := ShaderMaterial.new()
var luck := RandomNumberGenerator.new()
static var grain: Texture2D

static func col(h: String) -> Color: return Color(h)

# One small sheet of clouds, used by everything that needs some unrest.
static func noise() -> Texture2D:
	if grain: return grain
	var made := FastNoiseLite.new()
	made.seed = 4
	made.frequency = 0.020
	made.fractal_octaves = 5
	var img := made.get_seamless_image(256, 256)
	img.generate_mipmaps()
	grain = ImageTexture.create_from_image(img)
	return grain

func setup(w):
	world = w
	id = w.id
	luck.seed = 7
	look = LOOKS[id]
	rock.shader = preload("ground.gdshader")
	rock.set_shader_parameter("sun", look.sun)
	for k in ["edge", "shade", "air"]: rock.set_shader_parameter(k, col(look[k]))
	rock.set_shader_parameter("kind", 0 if id == "apex" else 1)
	rock.set_shader_parameter("grain", noise())
	var line := ShaderMaterial.new()
	line.shader = preload("outline.gdshader")
	line.set_shader_parameter("colour", col(look.ink))
	line.set_shader_parameter("width", 0.0010)
	rock.next_pass = line
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3000, 1500)
	sky.shader = preload("space.gdshader") if id == "apex" else preload("dusk.gdshader")
	sky.set_shader_parameter("grain", noise())
	thing(sheet, sky).position = Vector3(0, 60, -1300)
	call("build_" + id)
	for p in w.thin:
		var s := Shape.new()
		call("ledge_" + id, s, p[1] - p[0])
		var m := thing(s.mesh(), rock)
		m.position = Vector3((p[0] + p[1]) / 2.0, p[2], 0)
		thin.append(m)

func thing(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func show_frame():
	clock += 1.0 / 60.0
	for m in moving:
		var n: Node3D = m.node
		m.at.x += m.get("speed", 0.0)
		if absf(m.at.x) > m.get("wide", 1e9): m.at.x = -signf(m.speed) * m.wide
		n.position = m.at + Vector3(0, sin(clock * m.get("pace", 0.5) + m.get("off", 0.0)) * m.get("bob", 0.0), 0)
		n.rotation.y += m.get("turn", 0.0)

# How the light of this place falls on a fighter.
func light(body):
	for m in [body.skin]:
		m.set_shader_parameter("sun", look.sun)
		m.set_shader_parameter("edge", col(look.edge))
		m.set_shader_parameter("shade", col(look.shade))

# ---- Tools -----------------------------------------------------------------
# Outlines at several heights, joined: [y, half wide, half deep, colour, glow].
static func loft(s, rows: Array, corner := 0.22, at := Vector3.ZERO, rough := 0.0, luck_: RandomNumberGenerator = null, seg := 4):
	var rings: Array = []
	for r in rows:
		var ring: Array = []
		var wx: float = r[1]
		var wz: float = r[2]
		var c: float = minf(wx, wz) * corner * 2.0
		for q in [[1, 1], [-1, 1], [-1, -1], [1, -1]]:
			for i in seg:
				var a: float = (i / float(seg - 1)) * PI / 2.0
				var o := Vector2(cos(a), sin(a)) if q[0] * q[1] > 0 else Vector2(sin(a), cos(a))
				ring.append(at + Vector3(q[0] * (wx - c + o.x * c), r[0], q[1] * (wz - c + o.y * c)))
		if rough > 0.0 and luck_:
			var much: float = rough * r[5] if r.size() > 5 else 0.0
			for i in ring.size(): ring[i] += Vector3(luck_.randf_range(-1, 1), luck_.randf_range(-0.7, 0.7), luck_.randf_range(-1, 1)) * much
		rings.append(ring)
	for i in rows.size() - 1:
		var c: Color = rows[i + 1][3]
		c.a = rows[i + 1][4] if rows[i + 1].size() > 4 else 0.0
		var n: int = rings[i].size()
		for k in n:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % n]
			var d: Vector3 = rings[i + 1][(k + 1) % n]
			var e: Vector3 = rings[i + 1][k]
			face(s, [a, b, d, e], c, at)
	for end in [0, rows.size() - 1]:
		var c: Color = rows[end][3]
		c.a = 0.0
		var mid := Vector3(at.x, rows[end][0] + at.y, at.z)
		for k in rings[end].size():
			var up := Vector3.UP if end == 0 else Vector3.DOWN
			var ids := [s.corner(mid, up, c), s.corner(rings[end][k], up, c), s.corner(rings[end][(k + 1) % rings[end].size()], up, c)]
			s.tri(ids[0], ids[1], ids[2])

static func face(s, p: Array, c: Color, mid: Vector3):
	var n: Vector3 = (p[1] - p[0]).cross(p[3] - p[0])
	if n.length() < 0.0001: n = (p[2] - p[1]).cross(p[3] - p[1])
	n = n.normalized()
	if n.dot((p[0] + p[2]) * 0.5 - Vector3(mid.x, p[0].y, mid.z)) < 0.0: n = -n
	var ids := []
	for q in p: ids.append(s.corner(q, n, c))
	s.tri(ids[0], ids[1], ids[2])
	s.tri(ids[0], ids[2], ids[3])

static func lit(c: Color, glow := 1.0) -> Color: return Color(c, glow)
static func dull(h: String) -> Color: return Color(Color(h), 0.0)

# ---- Apex ------------------------------------------------------------------
func build_apex():
	var s := Shape.new()
	var plate := dull("39406e")
	var hull := dull("2a2c55")
	var deep := dull("1b1a3c")
	var beam := Color("49e0ff")
	loft(s, [[0.0, 85.0, 22.0, dull("565fa0")], [-1.2, 85.6, 22.6, dull("8f9be0")], [-2.4, 85.2, 22.2, beam, 1.0], [-3.4, 85.2, 22.2, beam, 1.0], [-4.6, 84.0, 21.4, plate], [-9.0, 78.0, 19.0, plate], [-9.8, 77.0, 18.6, Color("b45cff"), 0.9], [-10.6, 74.0, 17.6, Color("b45cff"), 0.9], [-15.0, 60.0, 14.0, hull], [-19.0, 46.0, 11.5, hull], [-20.0, 45.0, 11.0, beam, 0.8], [-21.0, 42.0, 10.4, beam, 0.8], [-29.0, 24.0, 7.5, deep], [-30.0, 17.0, 6.5, deep]], 0.30)
	# Ribs along the front, thicker towards the middle.
	for i in range(-6, 7):
		var x := i * 12.2
		var k := 1.0 - absf(i) / 8.5
		s.box(Vector3(x * 0.96, -7.2, 20.0), Vector3(2.0, 5.2, 3.6), dull("6d78c0"), Basis(Vector3.RIGHT, 0.42))
		if absi(i) < 5: s.box(Vector3(x * 0.72, -14.4 , 15.4), Vector3(1.6, 8.0 * k + 1.0, 3.0), dull("4a5296"), Basis(Vector3.RIGHT, 0.55))
	# Horns at both ends, so an edge is easy to see from afar.
	for side in [-1.0, 1.0]:
		s.box(Vector3(side * 82.4, -5.6, 0), Vector3(5.0, 4.6, 30), dull("7c88d8"), Basis(Vector3.BACK, side * 0.62))
		s.box(Vector3(side * 85.4, -2.9, 0), Vector3(1.4, 1.4, 26), Color(beam, 1.0))
		for z in [-15.0, 15.0]: s.turned([[0, 0.9], [3.4, 0.1]], dull("aab4ff"), Transform3D(Basis(Vector3.BACK, side * -1.2), Vector3(side * 85.0, -3.0, z)), 1.0, 6)
	thing(s.mesh(), rock)
	# The heart underneath, turning.
	var c := Shape.new()
	c.turned([[-15, 0.05], [-3, 5.6], [2, 6.4], [9, 0.05]], Color(Color("7af2ff"), 0.92), Transform3D.IDENTITY, 1.0, 6)
	moving.append({node = thing(c.mesh(), rock), at = Vector3(0, -43, 0), bob = 1.4, pace = 1.1, turn = 0.018})
	for i in 2:
		var h := Shape.new()
		var r := 14.0 + i * 7.0
		for k in 24:
			var a := TAU * k / 24.0
			if k % 6 == 5: continue
			h.box(Vector3(cos(a) * r, 0, sin(a) * r), Vector3(1.4, 1.6, r * 0.24), dull("5a64b0") if k % 3 else Color(Color("b45cff"), 1.0), Basis(Vector3.UP, -a))
		moving.append({node = thing(h.mesh(), rock), at = Vector3(0, -36 - i * 7, 0), bob = 0.8, pace = 0.8, off = i * 2.0, turn = 0.010 * (1 if i else -1)})
	# Stones that went to pieces long ago.
	for i in 16:
		var a := Shape.new()
		var r := luck.randf_range(3.0, 13.0)
		var from := a.at.size()
		a.ball(Vector3.ZERO, Vector3(r, r * luck.randf_range(0.6, 0.9), r * 0.8), dull(["4d4684", "3b3a74", "5e4f94"][i % 3]), 7)
		for k in range(from, a.at.size()): a.at[k] *= luck.randf_range(0.78, 1.12)
		var far := luck.randf_range(-120.0, -420.0)
		var node := thing(a.mesh(), rock)
		moving.append({node = node, at = Vector3(luck.randf_range(-1, 1) * 420.0, luck.randf_range(-110, 170), far), speed = luck.randf_range(0.04, 0.14), wide = 460.0, bob = 3.0, off = i, turn = luck.randf_range(-0.006, 0.006)})

func ledge_apex(s, long: float): loft(s, [[0.0, long / 2.0, 9.0, dull("565fa0")], [-1.0, long / 2.0, 9.0, Color("49e0ff"), 1.0], [-2.4, long / 2.0 - 2.0, 7.0, dull("39406e")]], 0.3)

# ---- Terrace ---------------------------------------------------------------
func build_terrace():
	var s := Shape.new()
	var stone := dull("d8c3a6")
	var dark := dull("a88a78")
	var gold := dull("e8b04a")
	# The floor, a carved rim, and the island hanging under it.
	loft(s, [[0.0, 68.0, 20.0, dull("e6d6b8")], [-1.6, 68.6, 20.6, dull("f4e6c8")], [-2.2, 67.6, 19.8, gold], [-3.2, 67.6, 19.8, gold], [-8.0, 66.4, 19.0, stone], [-9.2, 67.4, 19.6, dull("f0dfc0")], [-10.4, 66.0, 18.8, dark]], 0.16)
	var g := RandomNumberGenerator.new()
	g.seed = 11
	loft(s, [[-10.0, 65.0, 18.5, dull("6f9a4a")], [-13.0, 65.5, 19.0, dull("5f8c44"), 0.0, 1.4], [-18.0, 58.0, 17.0, dull("8a6a5a"), 0.0, 2.6], [-27.0, 48.0, 15.0, dull("7c5c52"), 0.0, 3.2], [-38.0, 34.0, 12.0, dull("6a4c4a"), 0.0, 3.4], [-52.0, 21.0, 8.5, dull("5a3f44"), 0.0, 3.0], [-66.0, 10.0, 5.0, dull("4c353f"), 0.0, 2.0], [-78.0, 2.0, 1.4, dull("40303a"), 0.0, 0.5]], 0.40, Vector3.ZERO, 1.0, g, 5)
	for i in 5:
		var x: float = [-46.0, -27.0, 16.0, 34.0, 52.0][i]
		loft(s, [[-14.0, 9.0, 6.0, dull("7c5c52")], [-26.0 - i % 3 * 6, 6.0, 4.4, dull("6a4c4a"), 0.0, 1.4], [-40.0 - i % 3 * 8, 1.2, 1.0, dull("4c353f"), 0.0, 0.4]], 0.4, Vector3(x, 0, 5), 1.0, g, 4)
	# Carved squares along the front, a sun in the middle one.
	for i in range(-5, 6):
		s.box(Vector3(i * 11.8, -5.6, 19.4), Vector3(8.6, 3.6, 1.0), dull("c8b092"))
		s.box(Vector3(i * 11.8, -5.6, 19.7), Vector3(6.6, 2.0, 1.0), dull("b0957c") if i else gold)
	# Grass over the edge.
	for i in 46:
		var x := g.randf_range(-65, 65)
		s.turned([[-g.randf_range(3, 9), 0.05], [0, g.randf_range(0.8, 1.6)]], dull(["7fb04e", "6a9c46", "96c25a"][i % 3]), Transform3D(Basis.IDENTITY, Vector3(x, -9.6, 18.6)), 0.5, 5)
	# Behind the floor: columns, some whole, some not, and an arch.
	for q in [[-56, 46, 1], [-40, 30, 0], [40, 24, 0], [56, 46, 1]]:
		column(s, Vector3(q[0], 0, -30), q[1], q[2] == 1, stone, dark, gold)
	s.box(Vector3(-57, 50.5, -30), Vector3(17, 3.4, 9), stone, Basis(Vector3.BACK, 0.05))
	s.box(Vector3(56, 50.5, -30), Vector3(17, 3.4, 9), stone, Basis(Vector3.BACK, -0.04))
	loft(s, [[-0.6, 74.0, 9.0, dull("cdb698")], [-9.0, 72.0, 8.6, dark], [-20.0, 56.0, 6.0, dull("6a4c4a")], [-34.0, 20.0, 3.0, dull("4c353f")]], 0.3, Vector3(0, 0, -32))
	for i in 7:      # fallen blocks
		s.box(Vector3([-28, -22, 24, 30, 48, -48, 12][i], 1.4, -27), Vector3(g.randf_range(3, 6), 3.4, 4), dull("cdb698"), Basis(Vector3.UP, g.randf_range(-0.6, 0.6)))
	# Banners.
	for side in [-1.0, 1.0]:
		for i in 6: s.box(Vector3(side * 56.0, 42.0 - i * 3.6, -24.4), Vector3(7.0, 3.8, 0.4), dull("c8374a") if i < 5 else gold)
		s.box(Vector3(side * 56.0, 33.0, -24.0), Vector3(3.0, 3.0, 0.4), gold, Basis(Vector3.BACK, PI / 4.0))
	thing(s.mesh(), rock)
	# Other islands, further and further away.
	for i in 7:
		var q := Shape.new()
		var w := g.randf_range(16, 40)
		loft(q, [[0.0, w, w * 0.4, dull("8fae62")], [-3.0, w * 1.02, w * 0.42, dull("7d9c56")], [-w * 0.5, w * 0.7, w * 0.3, dull("9a7a70"), 0.0, w * 0.06], [-w * 1.1, w * 0.3, w * 0.16, dull("80626a"), 0.0, w * 0.05], [-w * 1.7, 1.0, 1.0, dull("6a5060"), 0.0, 0.2]], 0.4, Vector3.ZERO, 1.0, g, 4)
		if i % 2 == 0: column(q, Vector3(-w * 0.3, 0, 0), w * 0.7, true, stone, dark, gold); column(q, Vector3(w * 0.1, 0, 0), w * 0.45, false, stone, dark, gold)
		else:
			for k in 3: q.turned([[0, w * 0.05], [w * 0.2, w * 0.04]], dull("6a4a3c"), Transform3D(Basis.IDENTITY, Vector3((k - 1) * w * 0.4, 0, 0)), 1.0, 5); q.ball(Vector3((k - 1) * w * 0.4, w * 0.30, 0), Vector3(w * 0.17, w * 0.15, w * 0.17), dull(["6f9a4a", "86ae52", "5f8c44"][k]), 7)
		var far := lerpf(-170.0, -620.0, i / 6.0)
		moving.append({node = thing(q.mesh(), rock), at = Vector3([-190, 200, -110, 330, -380, 90, -560][i], [-46, -20, 74, 96, 20, -70, 120][i], far), bob = 2.0, pace = 0.35, off = i * 1.3})
	# Birds.
	for i in 6:
		var q := Shape.new()
		for side in [-1.0, 1.0]: q.box(Vector3(side * 1.6, 0.5, 0), Vector3(3.4, 0.35, 1.2), dull("5a4050"), Basis(Vector3.BACK, side * 0.35))
		moving.append({node = thing(q.mesh(), rock), at = Vector3(luck.randf_range(-200, 200), luck.randf_range(70, 130), -200.0 - i * 20), speed = 0.18 + i * 0.02, wide = 320.0, bob = 3.0, pace = 1.4, off = i * 0.7})

static func column(s, p: Vector3, tall: float, whole: bool, stone: Color, dark: Color, gold: Color):
	var r := tall * 0.062 + 1.4
	s.box(p + Vector3(0, 1.0, 0), Vector3(r * 3.2, 2.0, r * 3.2), dark)
	var rows: Array = [[2.0, r * 1.25], [3.4, r * 1.25], [3.6, r]]
	for i in 6: rows.append([lerpf(4.0, tall - 3.0, (i + 1) / 6.0), r * (1.0 - 0.10 * (i + 1) / 6.0)])
	s.turned(rows, stone, Transform3D(Basis.IDENTITY, p), 1.0, 10)
	for i in 10:
		var a := TAU * i / 10.0 + 0.3
		s.box(p + Vector3(cos(a) * r * 0.96, tall * 0.5, sin(a) * r * 0.96), Vector3(0.5, tall - 8.0, 0.5), dark, Basis(Vector3.UP, -a))
	if whole:
		s.turned([[tall - 3.0, r * 0.95], [tall - 1.0, r * 1.5], [tall, r * 1.6]], gold, Transform3D(Basis.IDENTITY, p), 1.0, 10)
		s.box(p + Vector3(0, tall + 0.8, 0), Vector3(r * 3.4, 1.8, r * 3.4), stone)
	else: s.turned([[tall - 3.0, r * 0.9], [tall + 0.6, r * 0.55], [tall + 1.0, 0.1]], stone, Transform3D(Basis(Vector3.BACK, 0.10), p), 1.0, 7)

func ledge_terrace(s, long: float):
	var w := long / 2.0
	loft(s, [[0.0, w, 9.5, dull("efe0c2")], [-1.1, w + 0.5, 10.0, dull("fff0d0")], [-1.6, w - 0.4, 9.2, dull("e8b04a")], [-2.3, w - 0.4, 9.2, dull("e8b04a")], [-3.8, w - 2.2, 8.0, dull("b89a80")], [-4.4, w - 4.0, 6.6, Color("ffd27a"), 0.9], [-5.0, w - 6.0, 5.2, Color("ffd27a"), 0.9]], 0.25)
	for i in range(-1, 2): s.box(Vector3(i * w * 0.55, -1.9, 9.6), Vector3(2.2, 2.2, 0.6), dull("c8374a"), Basis(Vector3.BACK, PI / 4.0))
