extends Node3D
# The bedroom: what you see (built and lit in tools/post/bedroom.py), what you bump into, and everything in it that moves.
signal told(what: String, more: Variant)
const Kit := preload("res://kit.gd")
const SHOW := preload("res://shaders/room.gdshader")
const TOON := preload("res://shaders/toon.gdshader")
const NOTE := preload("res://shaders/note.gdshader")
const LOOKS := {wood = {rough = 0.7}, metal = {rough = 0.3, metal = 0.25}, cloth = {rough = 0.95, weave = 0.12}, paper = {rough = 0.9}, paint = {rough = 0.35}, glow = {rough = 0.6, lamp = 1.6}}
const BRIGHT := 0.36
const FALL := 22.0
const TRAIN := 2.7                  # how fast it goes
const PLATTER := 1.5                # and how fast the record turns
const BALL := 0.85
# Something solid: a block turned about its middle, its top and its underside sloping along its length if they must; a drum, a dome, a ball.
class Shape extends RefCounted:
	enum {BOX, DRUM, DOME, ORB}
	var kind := BOX
	var x := 0.0
	var z := 0.0
	var hx := 0.5
	var hz := 0.5
	var ca := 1.0
	var sa := 0.0
	var lo0 := 0.0
	var lo1 := 0.0
	var hi0 := 1.0
	var hi1 := 1.0
	var lo := 0.0
	var hi := 1.0
	var pow_ := 0.5
	var far := 1.0                    # no part of it is further from its middle
	var tag := ""
	var move := Vector3.ZERO          # how far it went in this step
	var spin := 0.0                   # and how far round
	var off := false
	var thin := false                 # the eye looks past it
	func set_(q: Array) -> Shape:
		kind = "bcds".find(q[0])
		x = q[1]
		z = q[2]
		hx = q[3]
		hz = q[4] if kind == BOX or kind == DOME else q[3]
		ca = cos(float(q[5]))
		sa = sin(float(q[5]))
		lo0 = q[6]
		lo1 = q[7] if kind == BOX else q[6]
		hi0 = q[8]
		hi1 = q[9] if kind == BOX else q[8]
		if kind == DOME: pow_ = q[7]
		tag = q[10]
		return fit()
	func fit() -> Shape:
		lo = minf(lo0, lo1)
		hi = maxf(hi0, hi1)
		far = sqrt(hx * hx + hz * hz) if kind == BOX else maxf(hx, hz)
		thin = minf(hx, hz) < 0.42 or tag in ["slide", "pole", "curtain"]
		return self
	func put(p: Vector3, turn: float) -> void:            # its middle on the ground, and its angle
		move = Vector3(p.x - x, p.y - lo0, p.z - z)
		spin = 0.0
		x = p.x
		z = p.z
		var up := p.y - lo0
		lo0 += up
		lo1 += up
		hi0 += up
		hi1 += up
		lo += up
		hi += up
		ca = cos(turn)
		sa = sin(turn)
	func loc(px: float, pz: float) -> Vector2:
		var a := px - x
		var b := pz - z
		return Vector2(a * ca - b * sa, a * sa + b * ca)
	func world(d: Vector2) -> Vector3: return Vector3(d.x * ca + d.y * sa, 0.0, -d.x * sa + d.y * ca)
	func round_at(from: float, to: float) -> float:        # how much of its width it has between two heights: 1 all of it
		if kind == DOME:
			if from <= lo0: return 1.0
			return sqrt(maxf(0.0, 1.0 - pow(clampf((from - lo0) / (hi0 - lo0), 0.0, 1.0), 1.0 / pow_)))
		if kind == ORB:
			var r := (hi0 - lo0) * 0.5
			var c := lo0 + r
			var d := from - c if from > c else c - to if to < c else 0.0
			return sqrt(maxf(0.0, 1.0 - d * d / (r * r)))
		return 1.0
	# How far a point is from its side (below nought: inside), and which way out: (distance, x, z).
	func side(px: float, pz: float, from: float, to: float) -> Vector3:
		var q := loc(px, pz)
		if kind == BOX:
			var d := Vector2(q.x - clampf(q.x, -hx, hx), q.y - clampf(q.y, -hz, hz))
			var l := d.length()
			if l > 0.0001:
				var n := world(d / l)
				return Vector3(l, n.x, n.z)
			var a := hx - absf(q.x)
			var b := hz - absf(q.y)
			var m := world(Vector2(signf(q.x) if q.x != 0.0 else 1.0, 0.0) if a < b else Vector2(0.0, signf(q.y) if q.y != 0.0 else 1.0))
			return Vector3(-minf(a, b), m.x, m.z)
		var k := round_at(from, to)
		if k <= 0.01: return Vector3(99.0, 1.0, 0.0)
		var l := q.length()
		if l < 0.0001: return Vector3(-minf(hx, hz) * k, 1.0, 0.0)
		if hx == hz:
			var n := world(q / l)
			return Vector3(l - hx * k, n.x, n.z)
		var e := Vector2(q.x / (hx * k), q.y / (hz * k))
		var n := world(Vector2(e.x / hx, e.y / hz).normalized())
		return Vector3(l * (1.0 - 1.0 / maxf(0.001, e.length())), n.x, n.z)
	func top_at(px: float, pz: float) -> float:
		if kind == DRUM or kind == BOX and hi0 == hi1: return hi0
		var q := loc(px, pz)
		if kind == BOX: return lerpf(hi0, hi1, clampf(q.x / hx * 0.5 + 0.5, 0.0, 1.0))
		var e := minf(0.999, Vector2(q.x / hx, q.y / hz).length_squared())
		if kind == DOME: return lo0 + (hi0 - lo0) * pow(1.0 - e, pow_)
		return (lo0 + hi0) * 0.5 + (hi0 - lo0) * 0.5 * sqrt(1.0 - e)
	func low_at(px: float, pz: float) -> float:
		if kind == BOX and lo0 != lo1: return lerpf(lo0, lo1, clampf(loc(px, pz).x / hx * 0.5 + 0.5, 0.0, 1.0))
		if kind == ORB: return lo0 + hi0 - top_at(px, pz)
		return lo0
	func normal(px: float, pz: float) -> Vector3:            # which way its top looks there
		if kind == DRUM or kind == BOX and hi0 == hi1: return Vector3.UP
		var e := 0.03
		return Vector3(top_at(px - e, pz) - top_at(px + e, pz), 2.0 * e, top_at(px, pz - e) - top_at(px, pz + e)).normalized()
var game: Node
var info := {}
var spots := {}
var net := PackedByteArray()
var shapes: Array = []             # what never moves
var movers: Array = []             # what does
var cells := {}                    # what never moves, by where it is
var made := {}                     # name -> [[mesh, kind]]
var mats: Array[ShaderMaterial] = []
var dolls: Array = []              # [node, its materials]
var env := Environment.new()
var world := WorldEnvironment.new()
var sun := DirectionalLight3D.new()
var few := false
var clock := 0.0
var beat := 0.0                    # of the song: the speaker and much else moves with it
var disc: Node3D
var disc_a := 0.0
var platter: Shape
var cone: Node3D
var cone_v := 0.0
var cone_y := 0.0
var train: Array = []              # {back (how far behind), node, shapes: [[shape, forward]]}
var train_s := 0.0
var wait_at := -1.0                # the engine stops here
var path := PackedVector2Array()
var path_l := PackedFloat32Array()
var path_all := 0.0
var toot := 0.0
var ball := {}
var pins: Array = []
var left_ := 0.0
var bowl_t := 0.0                  # since the ball was sent off; the pins stand up again after a while
var throws := 0
var bugs: Array = []
var records: Array = []            # {id, p, node, got, there (it can be seen and taken), t}
var beats: Array = []              # {p, got}
var beat_show: MultiMeshInstance3D
var left := 0                      # notes still there
var climbs: Array = []             # {a, b (its two ends, flat), y0, y1, n}
var poles: Array = []              # {x, z, r, y0, y1}
var cable := PackedVector3Array()
var cable_l := PackedFloat32Array()
var luck := RandomNumberGenerator.new()
func _ready() -> void:
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b0916")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.16
	env.tonemap_white = 5.0
	add_child(sun)
	sun.rotation_degrees = Vector3(-88, 20, 0)
	sun.light_color = Color("e8d8ff")
	sun.light_energy = 0.10
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 26.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_read()
	_furnish()
	reset()
# ---- reading what the tools wrote
func _data(f: FileAccess) -> PackedByteArray:
	var size := int(f.get_line())
	return Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
func _read() -> void:
	var draws := DisplayServer.get_name() != "headless"
	var f := FileAccess.open("res://room/bed.txt", FileAccess.READ)
	info = JSON.parse_string(f.get_line())
	spots = info.spots
	var data := _data(f)
	net = data.slice(int(info.net.at[0]), int(info.net.at[0]) + int(info.net.at[1]) * 2)
	for q: Array in info.shapes: shapes.append(Shape.new().set_(q))
	_cells()
	if draws: _show(data)
	f = FileAccess.open("res://room/things.txt", FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_line())
	data = _data(f)
	for n: String in head:
		made[n] = []
		if not draws: continue
		for d: Dictionary in head[n]:
			var count := int(d.n)
			var lo := Vector3(d.lo[0], d.lo[1], d.lo[2])
			var k := (Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo) / 65535.0
			var v := PackedVector3Array(); v.resize(count)
			var nn := PackedVector3Array(); nn.resize(count)
			var c := PackedColorArray(); c.resize(count)
			var a := int(d.p[0])
			var b := int(d.nn[0])
			var g := int(d.c[0])
			for i in count:
				v[i] = lo + Vector3(data.decode_u16(a + i * 6), data.decode_u16(a + i * 6 + 2), data.decode_u16(a + i * 6 + 4)) * k
				nn[i] = Vector3(data.decode_s8(b + i * 3), data.decode_s8(b + i * 3 + 1), data.decode_s8(b + i * 3 + 2)) / 127.0
				c[i] = Color8(data[g + i * 4], data[g + i * 4 + 1], data[g + i * 4 + 2], data[g + i * 4 + 3])
			var ix := PackedInt32Array(); ix.resize(int(d.f[1]))
			for i in ix.size(): ix[i] = data.decode_u16(int(d.f[0]) + i * 2)
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nn
			arr[Mesh.ARRAY_COLOR] = c
			arr[Mesh.ARRAY_INDEX] = ix
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			made[n].append([m, d.kind])
func _show(data: PackedByteArray) -> void:
	var lit: Texture2D = Kit.picture("res://room/bed_light.jpg")
	var hold := {}
	for m: String in info.mats:
		var d: Dictionary = info.mats[m]
		var q := ShaderMaterial.new()
		q.shader = SHOW
		q.set_shader_parameter("lit", lit)
		q.set_shader_parameter("scale", float(info.scale) * BRIGHT)
		q.set_shader_parameter("glow", m == "glow")
		if d.has("wet"): q.set_shader_parameter("wet", float(d.wet))
		for k: String in ["rough", "metal", "dull"]: if d.has(k): q.set_shader_parameter(k, float(d[k]))
		if d.has("tint"): q.set_shader_parameter("tint", Vector3(d.tint[0], d.tint[1], d.tint[2]))
		if d.has("tex"):
			q.set_shader_parameter("has_tex", true)
			q.set_shader_parameter("even", 0.85 if d.tex == "steel" else 0.35)
			if d.tex == "SIGNS": q.set_shader_parameter("tex", Kit.picture("res://room/bed_signs.jpg"))
			else:
				q.set_shader_parameter("tex", Kit.picture("res://stuff/%s.jpg" % d.tex))
				q.set_shader_parameter("bump", Kit.picture("res://stuff/%s_n.jpg" % d.tex))
				q.set_shader_parameter("map", Kit.picture("res://stuff/%s_m.jpg" % d.tex))
				q.set_shader_parameter("has_bump", true)
				q.set_meta("bumpy", true)
		hold[m] = q
		mats.append(q)
	for c: Dictionary in info.chunks:
		var count := int(c.n)
		var lo := Vector3(c.lo[0], c.lo[1], c.lo[2])
		var k := (Vector3(c.hi[0], c.hi[1], c.hi[2]) - lo) / 65535.0
		var v := PackedVector3Array(); v.resize(count)
		var nn := PackedVector3Array(); nn.resize(count)
		var uv := PackedVector2Array(); uv.resize(count)
		var u2 := PackedVector2Array(); u2.resize(count)
		var col := PackedColorArray(); col.resize(count)
		var a := int(c.p[0])
		var b := int(c.nn[0])
		var d := int(c.uv[0])
		var e := int(c.u2[0])
		var g := int(c.c[0])
		for i in count:
			v[i] = lo + Vector3(data.decode_u16(a), data.decode_u16(a + 2), data.decode_u16(a + 4)) * k
			nn[i] = Vector3(data.decode_s8(b), data.decode_s8(b + 1), data.decode_s8(b + 2)) / 127.0
			uv[i] = Vector2(data.decode_float(d), data.decode_float(d + 4))
			u2[i] = Vector2(data.decode_u16(e), data.decode_u16(e + 2)) / 65535.0
			col[i] = Color8(data[g], data[g + 1], data[g + 2], data[g + 3])
			a += 6
			b += 3
			d += 8
			e += 4
			g += 4
		var ix := PackedInt32Array(); ix.resize(int(c.f[1]))
		for i in ix.size(): ix[i] = data.decode_u16(int(c.f[0]) + i * 2)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = u2
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_INDEX] = ix
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, hold[c.m])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var at := PackedVector4Array()
	var hue := PackedVector3Array()
	var l: Array = info.lamps.slice(0, 10)
	while l.size() < 10: l.append(l[0])
	for q: Array in l:
		at.append(Vector4(q[0], q[1], q[2], float(q[6]) * 0.5))
		hue.append(Vector3(q[3], q[4], q[5]))
	for m in mats:
		m.set_shader_parameter("lamps", at)
		m.set_shader_parameter("hues", hue)
		m.set_shader_parameter("many", 10)
func doll(n: String, parent: Node3D = self) -> Node3D:
	var o := Node3D.new()
	var own: Array = []
	for p: Array in made[n]:
		var i := MeshInstance3D.new()
		i.mesh = p[0]
		i.layers = 2
		var m := ShaderMaterial.new()
		m.shader = TOON
		for k: String in LOOKS[p[1]]: m.set_shader_parameter(k, LOOKS[p[1]][k])
		if p[1] in ["wood", "cloth"]:
			m.set_shader_parameter("grain", Kit.picture("res://stuff/%s.jpg" % p[1]))
			m.set_shader_parameter("has_grain", true)
		i.material_override = m
		own.append(m)
		o.add_child(i)
	parent.add_child(o)
	dolls.append([o, own, dolls.size() % 7])
	return o
# ---- everything that is not nailed down
func _cells() -> void:
	for s: Shape in shapes:
		for i in range(int(floorf((s.x - s.far - 1.8) / 4.0)), int(floorf((s.x + s.far + 1.8) / 4.0)) + 1):
			for j in range(int(floorf((s.z - s.far - 1.8) / 4.0)), int(floorf((s.z + s.far + 1.8) / 4.0)) + 1):
				var c := Vector3(i * 4.0 + 2.0, 0, j * 4.0 + 2.0)
				if s.kind == Shape.BOX:                              # a long board only where it really lies
					var q := s.loc(c.x, c.z)
					if absf(q.x) > s.hx + 4.7 or absf(q.y) > s.hz + 4.7: continue
				var k := Vector2i(i, j)
				if not cells.has(k): cells[k] = []
				cells[k].append(s)
func near(p: Vector3) -> Array:
	var out: Array = cells.get(Vector2i(int(floorf(p.x / 4.0)), int(floorf(p.z / 4.0))), []).duplicate()
	for s: Shape in movers: if not s.off and absf(s.x - p.x) < s.far + 1.8 and absf(s.z - p.z) < s.far + 1.8: out.append(s)
	return out
func _mover(q: Array) -> Shape:
	var s := Shape.new().set_(q)
	movers.append(s)
	return s
func _furnish() -> void:
	var p: Array = spots.platter
	platter = _mover(["c", p[0], p[2], p[3], 0, 0, 10.3, 10.3, p[1], p[1], "disc"])
	disc = doll("disc")
	disc.position = Vector3(p[0], p[1], p[2])
	var a := doll("arm")
	a.position = Vector3(spots.arm[0], float(spots.arm[1]) + 0.1, spots.arm[2])
	a.rotation.y = 0.80
	shapes.append(Shape.new().set_(["b", float(spots.arm[0]) - 1.10, float(spots.arm[2]) - 1.05, 0.13, 1.35, 0.80, 10.85, 10.85, 11.16, 11.16, "metal"]))
	cells.clear()
	_cells()
	cone = doll("cone")
	cone.position = Vector3(spots.bass[0], spots.bass[1], spots.bass[2])
	for q: Array in spots.track: path.append(Vector2(q[0], q[1]))
	path.append(path[0])
	path_l.append(0.0)
	for i in range(1, path.size()): path_l.append(path_l[-1] + path[i].distance_to(path[i - 1]))
	path_all = path_l[-1]
	for i in 4:
		var c := {back = [0.0, 2.95, 5.45, 7.95][i], node = doll(["engine", "wagon1", "wagon2", "wagon3"][i]), shapes = []}
		if i == 0: c.shapes = [[_mover(["b", 0, 0, 0.52, 0.92, 0, 0.1, 0.1, 1.48, 1.48, "train"]), 0.46], [_mover(["b", 0, 0, 0.72, 0.56, 0, 0.1, 0.1, 2.05, 2.05, "train"]), -0.88]]
		else: c.shapes = [[_mover(["b", 0, 0, 0.61, 1.05, 0, 0.1, 0.1, 0.95, 0.95, "train"]), 0.0]]
		train.append(c)
	ball = {node = doll("bowl"), shape = _mover(["s", spots.ball[0], spots.ball[1], BALL, BALL, 0, 0, 0, BALL * 2.0, BALL * 2.0, "bowl"]), p = Vector3.ZERO, v = Vector3.ZERO, roll = Basis(), home = Vector3(spots.ball[0], BALL, spots.ball[1])}
	for q: Array in spots.pins: pins.append({node = doll("pin"), shape = _mover(["c", q[0], q[1], 0.30, 0, 0, 0, 0, 1.94, 1.94, "pin"]), home = Vector3(q[0], 0, q[1]), p = Vector3.ZERO, v = Vector3.ZERO, b = Basis(), w = Vector3.ZERO, up = true, t = 0.0})
	for i in spots.bugs.size():
		var n := doll("bug")
		var key := doll("key", n)
		key.position = Vector3(0, 0.68, -0.12)
		bugs.append({node = n, key = key, home = Vector3(spots.bugs[i][0], 0, spots.bugs[i][1]), p = Vector3.ZERO, v = Vector3.ZERO, yaw = 0.0, state = "walk", t = 0.0, goal = Vector3.ZERO, dark = i < 5, turn = 0.0})
	for q: Array in spots.records: records.append({id = q[0], home = Vector3(q[1], q[2], q[3]), p = Vector3(q[1], q[2], q[3]), node = doll("record"), got = false, there = true, t = 0.0})
	for q: Array in spots.beats: beats.append({p = Vector3(q[0], q[1], q[2]), got = false})
	for q: Array in spots.climbs: climbs.append({a = Vector2(q[0], q[1]), b = Vector2(q[2], q[3]), y0 = float(q[4]), y1 = float(q[5]), n = Vector3(q[6], 0, q[7])})
	for q: Array in spots.poles: poles.append({x = float(q[0]), z = float(q[1]), r = float(q[2]), y0 = float(q[3]), y1 = float(q[4])})
	for q: Array in spots.cable: cable.append(Vector3(q[0], q[1], q[2]))
	cable_l.append(0.0)
	for i in range(1, cable.size()): cable_l.append(cable_l[-1] + cable[i].distance_to(cable[i - 1]))
	if DisplayServer.get_name() == "headless": return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = made.note[0][0]
	m.instance_count = beats.size()
	beat_show = MultiMeshInstance3D.new()
	beat_show.multimesh = m
	beat_show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beat_show.custom_aabb = AABB(Vector3(-22, 0, -18), Vector3(44, 28, 36))
	var q := ShaderMaterial.new()
	q.shader = NOTE
	beat_show.material_override = q
	add_child(beat_show)
func record(id: String) -> Dictionary:
	for r: Dictionary in records: if r.id == id: return r
	return {}
func reset() -> void:
	clock = 0.0
	disc_a = 0.0
	train_s = path_all * 0.62
	throws = 0
	bowl_home()
	for p: Dictionary in pins: stand(p)
	for b: Dictionary in bugs: wake(b)
	for r: Dictionary in records:
		r.got = false
		r.there = not r.id in ["strike", "dark", "beats"]
		r.t = 9.0
	for b: Dictionary in beats: b.got = false
	_train(0.0)
	for s: Shape in movers: s.move = Vector3.ZERO
	place(0.0)
# ---- bumping into it. Somebody is a pillar: feet at p, r wide, h high. `step`: what is no higher than this over the feet is no wall.
# Fills hits with [normal, shape or null].
func out_of(p: Vector3, r: float, h: float, step: float, all: Array, hits: Array) -> Vector3:
	var e: Array = info.bound
	for w: Array in [[p.x - r - float(e[0]), Vector3.RIGHT], [float(e[2]) - r - p.x, Vector3.LEFT], [p.z - r - float(e[3]), Vector3.BACK], [float(e[1]) - r - p.z, Vector3.FORWARD]]:
		if float(w[0]) < 0.0:
			p -= (w[1] as Vector3) * float(w[0])
			hits.append([w[1], null])
	for turn in 3:
		var clear := true
		for s: Shape in all:
			if p.y + step >= s.hi or p.y + h - 0.05 <= s.lo or absf(p.x - s.x) > s.far + r or absf(p.z - s.z) > s.far + r: continue
			var q := s.side(p.x, p.z, p.y + step, p.y + h)
			if q.x >= r: continue
			if s.kind == Shape.BOX and (p.y + step >= s.top_at(p.x, p.z) or p.y + h - 0.05 <= s.low_at(p.x, p.z)): continue
			var n := Vector3(q.y, 0, q.z)
			var much := r - q.x
			if s.kind == Shape.BOX and absf(s.lo1 - s.lo0) > 0.6 and q.x < 0.0:                 # under a slope: back to where it is high enough
				var u := s.loc(p.x, p.z).x
				var to := ((p.y + h - 0.05 - s.lo0) / (s.lo1 - s.lo0) * 2.0 - 1.0) * s.hx
				if absf(to - u) < much and absf(to) < s.hx:
					n = s.world(Vector2(signf(to - u), 0.0))
					much = absf(to - u) + 0.001
			p += n * much
			clear = false
			hits.append([n, s])
		if clear: break
	return p
# The highest top under the feet that is not above `most`: [height, shape or null].
func floor_at(p: Vector3, r: float, most: float, all: Array) -> Array:
	var y := 0.0
	var on: Shape = null
	for s: Shape in all:
		if s.lo > most or s.hi <= y or absf(p.x - s.x) > s.far + r or absf(p.z - s.z) > s.far + r: continue
		if s.side(p.x, p.z, s.lo, s.hi).x >= (r if s.kind < Shape.DOME else -0.06): continue
		var t := s.top_at(p.x, p.z)
		if t > y and t <= most:
			y = t
			on = s
	return [y, on]
func roof_at(p: Vector3, r: float, from: float, all: Array) -> float:
	var y: float = info.high
	for s: Shape in all:
		if s.hi < from or s.lo >= y or absf(p.x - s.x) > s.far + r or absf(p.z - s.z) > s.far + r: continue
		if s.side(p.x, p.z, s.lo, s.hi).x >= r: continue
		var l := s.low_at(p.x, p.z)
		if l < y and l >= from: y = l
	return y
func free_at(p: Vector3, r: float, h: float, all: Array) -> bool:
	var e: Array = info.bound
	if p.x - r < e[0] or p.x + r > e[2] or p.z - r < e[3] or p.z + r > e[1] or p.y + h > float(info.high): return false
	for s: Shape in all:
		if p.y + 0.02 >= s.hi or p.y + h <= s.lo or absf(p.x - s.x) > s.far + r or absf(p.z - s.z) > s.far + r: continue
		if s.side(p.x, p.z, p.y + 0.02, p.y + h).x < r and p.y + 0.02 < s.top_at(p.x, p.z) and p.y + h > s.low_at(p.x, p.z): return false
	return true
# How far a line gets, 0 to 1. For the camera: thin things do not count.
func ray(a: Vector3, b: Vector3, r: float, thin := false, out_ := 0.0) -> float:
	var best := 1.0
	var d := b - a
	var e: Array = info.bound
	for w: Array in [[0, e[0] + r - out_, -1], [0, e[2] - r + out_, 1], [2, e[3] + r - out_, -1], [2, e[1] - r + out_, 1], [1, r, -1], [1, float(info.high) - r, 1]]:
		var v := d[w[0]]
		if signf(v) == float(w[2]) and absf(v) > 0.0001: best = minf(best, maxf(0.0, (float(w[1]) - a[w[0]]) / v))
	var lx := minf(a.x, b.x) - r
	var hx := maxf(a.x, b.x) + r
	var lz := minf(a.z, b.z) - r
	var hz := maxf(a.z, b.z) + r
	var ly := minf(a.y, b.y) - r
	var hy := maxf(a.y, b.y) + r
	for s: Shape in shapes:
		if s.x - s.far > hx or s.x + s.far < lx or s.z - s.far > hz or s.z + s.far < lz or s.lo > hy or s.hi < ly: continue
		if not thin and s.thin: continue
		var from := 0.0
		var to := 1.0
		var t0 := 0.0
		var t1 := 0.0
		if s.kind == Shape.BOX:
			var p := s.loc(a.x, a.z)
			var v := s.loc(a.x + d.x, a.z + d.z) - p
			for q: Array in [[p.x, v.x, s.hx + r], [p.y, v.y, s.hz + r]]:
				if absf(q[1]) < 0.00001:
					if absf(q[0]) > float(q[2]): to = -1.0
					continue
				t0 = (-float(q[2]) - float(q[0])) / float(q[1])
				t1 = (float(q[2]) - float(q[0])) / float(q[1])
				from = maxf(from, minf(t0, t1))
				to = minf(to, maxf(t0, t1))
		else:
			var p := Vector2(a.x - s.x, a.z - s.z)
			var v := Vector2(d.x, d.z)
			var w := (minf(s.hx, s.hz) * (1.0 if s.kind == Shape.DRUM else 0.8)) + r
			var aa := v.length_squared()
			var bb := p.dot(v)
			var cc := p.length_squared() - w * w
			var dd := bb * bb - aa * cc
			if dd < 0.0 or aa < 0.000001:
				if cc > 0.0: continue
			else:
				from = maxf(from, (-bb - sqrt(dd)) / aa)
				to = minf(to, (-bb + sqrt(dd)) / aa)
		if absf(d.y) < 0.00001:
			if a.y < s.lo - r or a.y > s.hi + r: continue
		else:
			t0 = (s.lo - r - a.y) / d.y
			t1 = (s.hi + r - a.y) / d.y
			from = maxf(from, minf(t0, t1))
			to = minf(to, maxf(t0, t1))
		if from <= to and from > 0.0: best = minf(best, from)
	return best
# ---- one step of everything
func step(dt: float) -> void:
	clock += dt
	for s: Shape in movers:
		s.move = Vector3.ZERO
		s.spin = 0.0
	platter.spin = -PLATTER * dt
	disc_a += platter.spin
	cone_v += (-420.0 * cone_y - 16.0 * cone_v) * dt
	cone_y += cone_v * dt
	_train(dt)
	_bowl(dt)
	for b: Dictionary in bugs: _bug(b, dt)
	for r: Dictionary in records: r.t += dt
	place(dt)
func kick(much := 1.0) -> void: cone_v += 2.2 * much             # the bass drum: the speaker jumps
func on_path(s: float) -> Vector2:
	s = fposmod(s, path_all)
	var i := maxi(0, path_l.bsearch(s, false) - 1)
	i = mini(i, path.size() - 2)
	return path[i].lerp(path[i + 1], (s - path_l[i]) / maxf(0.0001, path_l[i + 1] - path_l[i]))
func _train(dt: float) -> void:
	var on := TRAIN * dt
	if wait_at >= 0.0: on *= clampf(fposmod(wait_at - train_s, path_all) / 1.5, 0.0, 1.0)
	train_s = fposmod(train_s + on, path_all)
	toot = maxf(0.0, toot - dt)
	for c: Dictionary in train:
		var m: float = train_s - float(c.back)
		var a := on_path(m + 0.75)
		var b := on_path(m - 0.75)
		var way := (a - b).normalized()
		var mid := (a + b) * 0.5
		var yaw := atan2(way.x, way.y)
		var was: float = c.get("yaw", yaw)
		c.yaw = yaw
		c.at = Vector3(mid.x, 0.16, mid.y)
		c.way = Vector3(way.x, 0, way.y)
		for q: Array in c.shapes:
			q[0].put(Vector3(mid.x + way.x * float(q[1]), 0.1, mid.y + way.y * float(q[1])), yaw)
			q[0].spin = wrapf(yaw - was, -PI, PI) if dt > 0.0 else 0.0
	var r := record("train")
	if not r.is_empty(): r.p = train[0].at + Vector3(0, 2.95, 0) - (train[0].way as Vector3) * 0.88
func train_on() -> Dictionary: return train[0]
# ---- ten pins and a ball
func bowl_home() -> void:
	ball.p = ball.home
	ball.v = Vector3.ZERO
	ball.shape.put(ball.p - Vector3(0, BALL, 0), 0.0)
	bowl_t = 0.0
func stand(p: Dictionary) -> void:
	p.up = true
	p.p = p.home
	p.v = Vector3.ZERO
	p.w = Vector3.ZERO
	p.b = Basis(Vector3.UP, luck.randf() * TAU)
	p.t = 0.0
	p.shape.off = false
	p.shape.put(p.home, 0.0)
func down() -> int: return pins.filter(func (p: Dictionary) -> bool: return not p.up).size()
# Sent off by his horns. A little help: it finds the first pin when he nearly aims at it.
func bowl(way: Vector3, fast: float) -> void:
	var to: Vector3 = (pins[0].home - ball.p) * Vector3(1, 0, 1)
	if to.length() > 1.5 and way.angle_to(to) < 0.38: way = way.slerp(to.normalized(), 0.75).normalized()
	ball.v = way * fast
	bowl_t = 0.001
	told.emit("bowl", ball.p)
func _bowl(dt: float) -> void:
	var v: Vector3 = ball.v
	if v.length() > 0.02:
		var hits: Array = []
		var n := clampi(ceili(v.length() * dt / 0.2), 1, 4)
		for i in n:
			var all := near(ball.p).filter(func (s: Shape) -> bool: return s != ball.shape and s.tag != "pin")
			var p := out_of(ball.p + ball.v * dt / n - Vector3(0, BALL, 0), BALL, BALL * 1.8, 0.10, all, hits) + Vector3(0, BALL, 0)
			for h: Array in hits:
				var into: float = ball.v.dot(h[0])
				if into < 0.0:
					if into < -2.0: told.emit("knock", [ball.p, -into])
					ball.v -= (h[0] as Vector3) * into * 1.5
			var go: Vector3 = p - ball.p
			ball.p = p
			if go.length() > 0.0001: ball.roll = Basis(Vector3.UP.cross(go).normalized(), go.length() / BALL) * ball.roll
			for q: Dictionary in pins:
				if q.up and Vector2(q.p.x - p.x, q.p.z - p.z).length() < BALL + 0.24: _fell(q, ((q.p - p) * Vector3(1, 0, 1)).normalized() * 0.6 + (ball.v as Vector3).normalized() * 0.6, (ball.v as Vector3).length())
		ball.v *= exp(-0.28 * dt)
		if (ball.v as Vector3).length() < 0.25: ball.v = Vector3.ZERO
		ball.roll = (ball.roll as Basis).orthonormalized()
	ball.shape.put(ball.p - Vector3(0, BALL, 0), 0.0)
	for q: Dictionary in pins: if not q.up: _pin(q, dt)
	left_ = left_ + dt if bowl_t <= 0.0 and ball.v == Vector3.ZERO and absf(ball.p.z - ball.home.z) + maxf(0.0, absf(ball.p.x - ball.home.x) - 1.5) > 0.5 else 0.0
	if left_ > 6.0:                                                   # shoved out of its lane and left there: it comes back by itself
		bowl_home()
		told.emit("home", ball.p)
	if bowl_t <= 0.0:                                                 # knocked over without the ball: they get up again
		for q: Dictionary in pins: if not q.up and q.t > 4.0: stand(q)
	if bowl_t > 0.0:
		bowl_t += dt
		var n := down()
		if n == 10 and bowl_t < 90.0:
			bowl_t = 100.0
			told.emit("strike", ball.p)
		elif bowl_t > 4.5 and bowl_t < 90.0 or bowl_t > 106.0:
			throws = throws + 1 if bowl_t < 90.0 else 0
			told.emit("again", [ball.home, n])
			bowl_home()
			if throws == 0 or throws >= 2:
				throws = 0
				for q: Dictionary in pins: stand(q)
func ram_pin(s: Shape, way: Vector3) -> void:
	for q: Dictionary in pins: if q.shape == s and q.up: _fell(q, way, 6.0)
func _fell(q: Dictionary, way: Vector3, fast: float) -> void:
	q.up = false
	q.shape.off = true
	q.t = 0.0
	q.v = way * minf(9.0, fast * 0.75) * luck.randf_range(0.7, 1.05) + Vector3(0, luck.randf_range(1.0, 3.4), 0)
	q.w = Vector3.UP.cross(way).normalized() * luck.randf_range(4.0, 9.0) + Vector3(0, luck.randf_range(-4, 4), 0)
	told.emit("pin", q.p)
func _pin(q: Dictionary, dt: float) -> void:
	q.t += dt
	if q.t > 5.0: return
	var b: Basis = q.b
	var lies := absf(b.y.y) < 0.25
	q.v.y -= FALL * dt
	var p: Vector3 = q.p + q.v * dt                                  # its foot; its middle is 0.9 further along
	var mid := p + b.y * 0.8
	var hits: Array = []
	var m := out_of(mid - Vector3(0, 0.3, 0), 0.32, 0.6, 0.05, near(mid).filter(func (s: Shape) -> bool: return s.tag != "pin" and s != ball.shape), hits) + Vector3(0, 0.3, 0)
	for h: Array in hits: if (q.v as Vector3).dot(h[0]) < 0.0: q.v -= (h[0] as Vector3) * (q.v as Vector3).dot(h[0]) * 1.4
	var low := minf(m.y - absf(b.y.y) * 0.8 - 0.28 * sqrt(maxf(0.0, 1.0 - b.y.y * b.y.y)), 99.0)
	if low < 0.0:
		m.y -= low
		if q.v.y < -1.5: told.emit("clack", [m, -q.v.y])
		q.v.y = -q.v.y * 0.32 if q.v.y < -1.0 else 0.0
		q.v.x *= exp(-5.0 * dt)
		q.v.z *= exp(-5.0 * dt)
		q.w *= exp((-3.0 if not lies else -7.0) * dt)
		if not lies:                                                  # tips over the way it leans
			var side := Vector3(b.y.x, 0, b.y.z)
			if side.length() < 0.05: side = Vector3(1, 0, 0) * 0.05
			q.w += Vector3.UP.cross(side.normalized()) * 22.0 * dt
		else: q.w = q.w.lerp(b.y * (q.w as Vector3).dot(b.y), 1.0 - exp(-14.0 * dt))
	var w: Vector3 = q.w
	if w.length() > 0.01: q.b = (Basis(w.normalized(), w.length() * dt) * b).orthonormalized()
	q.p = m - (q.b as Basis).y * 0.8
	if (q.v as Vector3).length() > 2.0:
		for o: Dictionary in pins: if o.up and Vector2(o.p.x - m.x, o.p.z - m.z).length() < 0.62 and m.y < 1.6: _fell(o, ((o.p - m) * Vector3(1, 0, 1)).normalized(), (q.v as Vector3).length() * 0.9)
# ---- tin beetles, wound up and in a bad mood
func wake(b: Dictionary) -> void:
	b.p = b.home
	b.v = Vector3.ZERO
	b.state = "walk"
	b.t = luck.randf() * 2.0
	b.yaw = luck.randf() * TAU
	b.goal = b.home
	b.node.visible = true
	b.node.scale = Vector3.ONE
func _bug(b: Dictionary, dt: float) -> void:
	b.t += dt
	var him: Vector3 = game.hero.feet if game and game.hero else Vector3(99, 0, 99)
	var to: Vector3 = (him - b.p) * Vector3(1, 0, 1)
	match b.state:
		"gone":
			if b.t > 45.0 and to.length() > 11.0 and not (b.dark and not record("dark").there): wake(b)
			return
		"hit":                                                          # flies off, spinning, and pops
			b.v.y -= FALL * dt
			b.p += b.v * dt
			b.turn += dt * 16.0
			if b.t > 0.45 and (b.p.y < 0.1 or b.t > 1.1):
				b.state = "gone"
				b.t = 0.0
				b.node.visible = false
				told.emit("pop", b)
			return
	var fast := 0.0
	var way := Vector3(sin(b.yaw), 0, cos(b.yaw))
	var sees: bool = to.length() < 5.0 and absf(him.y - b.p.y) < 1.2 and game and game.hero.can_be_hurt() and (b.home as Vector3).distance_to(him) < 6.5
	match b.state:
		"walk":
			var g: Vector3 = (b.goal - b.p) * Vector3(1, 0, 1)
			if g.length() < 0.3 or b.t > 5.0:
				b.t = 0.0
				var a := luck.randf() * TAU
				b.goal = b.home + Vector3(cos(a), 0, sin(a)) * luck.randf_range(0.6, 2.2)
				g = b.goal - b.p
			b.yaw = lerp_angle(b.yaw, atan2(g.x, g.z), minf(1.0, dt * 3.0))
			fast = 0.85
			if sees:
				b.state = "mad"
				b.t = 0.0
				told.emit("mad", b.p)
		"mad":                                                          # stops, shakes, then comes at him in a straight line
			b.yaw = lerp_angle(b.yaw, atan2(to.x, to.z), minf(1.0, dt * (9.0 if b.t < 0.55 else 1.6)))
			fast = 0.0 if b.t < 0.55 else 4.1
			if b.t > 1.9:
				b.state = "tired"
				b.t = 0.0
		"tired":
			if b.t > 0.9:
				b.state = "walk"
				b.t = 0.0
	b.key.rotation.y += dt * (2.0 + fast * 5.0 + (22.0 if b.state == "mad" and b.t < 0.55 else 0.0))
	if fast > 0.0:
		var hits: Array = []
		b.p = out_of(b.p + way * fast * dt, 0.52, 0.6, 0.05, near(b.p), hits)
		if not hits.is_empty() and b.state == "mad" and b.t > 0.55:
			b.state = "tired"
			b.t = 0.0
			told.emit("knock", [b.p, 3.0])
		if not hits.is_empty() and b.state == "walk": b.t = 9.0
	b.fast = fast
	if game and game.hero: game.hero.met(b)
func swat(b: Dictionary, way: Vector3) -> void:
	b.state = "hit"
	b.t = 0.0
	b.turn = 0.0
	b.v = way * 6.0 + Vector3(0, 6.5, 0)
	told.emit("swat", b)
	if b.dark and not record("dark").there and bugs.filter(func (q: Dictionary) -> bool: return q.dark and q.state != "gone" and q.state != "hit").is_empty(): told.emit("dark", b.p)
# ---- where it all stands
func place(dt: float) -> void:
	if DisplayServer.get_name() == "headless": return
	disc.rotation.y = disc_a
	cone.position.y = float(spots.bass[1]) + cone_y
	for c: Dictionary in train:
		c.node.position = c.at + Vector3(0, 0.05 + 0.012 * sin(clock * 21.0 + float(c.back)), 0)
		c.node.rotation = Vector3(0, c.yaw, 0.012 * sin(clock * 9.0 + float(c.back)))
	ball.node.transform = Transform3D(ball.roll, ball.p)
	for q: Dictionary in pins: q.node.transform = Transform3D(q.b, q.p)
	for b: Dictionary in bugs:
		if b.state == "gone": continue
		var f: float = b.get("fast", 0.0)
		var shake: float = 0.10 * sin(clock * 70.0) if b.state == "mad" and b.t < 0.55 else 0.0
		b.node.position = b.p + Vector3(0, absf(sin(clock * 13.0)) * 0.05 * minf(1.0, f), 0)
		b.node.rotation = Vector3(b.turn if b.state == "hit" else 0.0, b.yaw + shake, sin(clock * 13.0) * 0.07 * minf(1.5, f))
	for r: Dictionary in records:
		r.node.visible = r.there and not r.got
		if not r.node.visible: continue
		var grow := minf(1.0, r.t * 2.2)
		grow = 1.0 + 1.6 * pow(grow - 1.0, 3.0) + 0.6 * pow(grow - 1.0, 2.0)
		r.node.position = r.p + Vector3(0, 0.08 * sin(clock * 2.1 + r.home.x), 0)
		r.node.basis = Basis(Vector3.UP, clock * 2.0 + r.home.z).scaled(Vector3.ONE * maxf(0.01, grow) * 1.15)
	var m := beat_show.multimesh
	var bob := absf(sin(beat * PI))
	for i in beats.size():
		var b: Dictionary = beats[i]
		if b.got: m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), b.p))
		else: m.set_instance_transform(i, Transform3D(Basis(Vector3.UP, clock * 2.6 + (b.p.x + b.p.z) * 0.5).scaled(Vector3.ONE * (1.25 + 0.10 * bob)), b.p + Vector3(0, 0.07 * sin(clock * 3.0 + b.p.x + b.p.z), 0)))
	for q in mats: q.set_shader_parameter("clock", fmod(clock, 600.0))
	_give_way()
	var turn := Engine.get_process_frames() % 7
	for i in dolls.size():
		var d: Array = dolls[i]
		if i % 7 != turn and dt > 0.0 or not (d[0] as Node3D).is_visible_in_tree(): continue
		var c := around(d[0].global_position + Vector3(0, 0.4, 0))
		for q: ShaderMaterial in d[1]: q.set_shader_parameter("cube", c)
# The walls are thin from outside, so the eye may stand behind them; what is between it and him opens up.
func _give_way() -> void:
	var eye: Camera3D = game.cam if game and game.get("cam") else null
	var away := 0.0
	var him := Vector2.ZERO
	var foot: float = game.hero.feet.y if game and game.get("hero") else 0.0
	if eye and eye.is_current() and eye.show_.is_empty() and game.hero:
		var q: Vector3 = eye.global_transform.affine_inverse() * (game.hero.feet + Vector3(0, 0.75, 0))
		if q.z < -1.6:
			away = -q.z
			him = Vector2(q.x, q.y)
	var inner := Vector4(-1e6, 1e6, -1e6, 1e6)
	if eye and eye.is_current():
		var p := eye.global_position
		var e: Array = info.bound
		if p.x < e[0] + 0.1: inner.x = e[0] + 0.34
		if p.x > e[2] - 0.1: inner.y = e[2] - 0.34
		if p.z < e[3] + 0.1: inner.z = e[3] + 0.34
		if p.z > e[1] - 0.1: inner.w = e[1] - 0.34
	for m in mats:
		m.set_shader_parameter("inner", inner)
		m.set_shader_parameter("away", away)
		m.set_shader_parameter("him", him)
		m.set_shader_parameter("foot", foot)
	for d: Array in dolls: for m: ShaderMaterial in d[1]:
		m.set_shader_parameter("away", away)
		m.set_shader_parameter("him", him)
		m.set_shader_parameter("foot", foot)
# The light where something stands, from six sides: +x -x +y -y +z -z.
func around(p: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(6)
	var n: Dictionary = info.net
	var gx := clampf((p.x - float(n.x)) / float(n.step), 0.0, float(n.nx) - 1.001)
	var gz := clampf((float(n.z) - p.z) / float(n.step), 0.0, float(n.nz) - 1.001)
	var ys: Array = n.ys
	var iy := 0
	while iy < ys.size() - 2 and p.y > float(ys[iy + 1]): iy += 1
	var h := clampf(inverse_lerp(float(ys[iy]), float(ys[iy + 1]), p.y), 0.0, 1.0)
	var ix := int(gx)
	var iz := int(gz)
	var nx := int(n.nx)
	var many := nx * int(n.nz)
	var whole := 0.0
	for q in 8:
		var w := (gx - ix if q & 1 else 1.0 - gx + ix) * (gz - iz if q & 2 else 1.0 - gz + iz) * (h if q & 4 else 1.0 - h)
		if w < 0.01: continue
		var o := ((iy + (1 if q & 4 else 0)) * many + (iz + (1 if q & 2 else 0)) * nx + ix + (1 if q & 1 else 0)) * 36
		var sum := 0.0
		for s in 6: sum += net.decode_half(o + s * 6) + net.decode_half(o + s * 6 + 2)
		if sum < 0.02: continue                        # a point inside a cupboard knows nothing
		whole += w
		for s in 6: out[s] += Vector3(net.decode_half(o + s * 6), net.decode_half(o + s * 6 + 2), net.decode_half(o + s * 6 + 4)) * w
	for s in 6:
		if whole > 0.0: out[s] /= whole
		var l: float = maxf(out[s].x, maxf(out[s].y, out[s].z))
		if l > 0.0001: out[s] *= pow(l, -0.30) * 1.25
		out[s] += Vector3(0.075, 0.075, 0.095)
	return out
func lighter(on: bool) -> void:
	few = on
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0 if on else 26.0
	for m in mats:
		if m.has_meta("bumpy"): m.set_shader_parameter("has_bump", not on)
		m.set_shader_parameter("many", 0 if on else 10)
