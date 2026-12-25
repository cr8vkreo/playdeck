extends Node3D
# The sorting hall: what you see (built and lit in tools/post/hall.py), what you bump into, and everything in it that moves.
# Everything solid is a box: {lo, hi, tag, move (how far it went in this step), slip (what its top does to your feet), node}.
signal told(what: String, more: Variant)
const Kit := preload("res://kit.gd")
const SHOW := preload("res://shaders/room.gdshader")
const TOON := preload("res://shaders/toon.gdshader")
const LOOKS := {wood = {rough = 0.7}, metal = {rough = 0.35, metal = 0.55}, cloth = {rough = 0.95, weave = 0.12}, paper = {rough = 0.9}, paint = {rough = 0.45}, glow = {rough = 0.6}}
const BRIGHT := 0.36
const LINE_SPEED := 1.55
const BELT := 1.7
const FALL := 20.0
const SIZE := {parcel = [0.24, 0.42, 1.0], crate = [0.31, 0.58, 1.5], sack = [0.29, 0.56, 2.0]}       # half a side, height, weight
var game: Node
var info := {}
var spots := {}
var net := PackedByteArray()
var boxes: Array = []              # what never moves
var movers: Array = []             # what does
var things: Array = []             # what you can carry: {kind, node, p, v, r, h, weight, held, hook, box, spin, axis, calm, ghost}
var made := {}                     # name -> [[mesh, kind]]
var mats: Array[ShaderMaterial] = []
var dolls: Array = []              # [node, its materials, when it was lit last]
var env := Environment.new()
var world := WorldEnvironment.new()
var sun := DirectionalLight3D.new()
var few := false
var clock := 0.0
var running := false
var speed := 0.0                   # of belt, presses: comes up slowly
var slid := 0.0
var lever: Node3D
var lever_a := -0.6
var trolley := {}
var pans: Array = []               # two boxes
var pan_v := 0.0
var beam: Node3D
var chains: MeshInstance3D
var presses: Array = []            # boxes with {t, at, state}
var hooks: Array = []              # {s, node, load, a (swing), v, was}
var path := PackedVector2Array()
var path_l := PackedFloat32Array()
var path_all := 0.0
var letters: Array = []
var hands_: Array = []             # of the clock
var done := false
var ding := 0.0
var luck := RandomNumberGenerator.new()
func _ready() -> void:
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b0a0d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.tonemap_white = 5.0
	add_child(sun)
	sun.rotation_degrees = Vector3(-88, 20, 0)
	sun.light_color = Color("ffe2b0")
	sun.light_energy = 0.10
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 20.0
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
	var f := FileAccess.open("res://room/hall.txt", FileAccess.READ)
	info = JSON.parse_string(f.get_line())
	spots = info.spots
	var data := _data(f)
	net = data.slice(int(info.net.at[0]), int(info.net.at[0]) + int(info.net.at[1]) * 2)
	for b: Array in info.boxes: boxes.append({lo = Vector3(b[0], b[1], b[2]), hi = Vector3(b[3], b[4], b[5]), tag = b[6], move = Vector3.ZERO, slip = Vector3.ZERO})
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
	var lit: Texture2D = Kit.picture("res://room/hall_light.jpg")
	var hold := {}
	for m: String in info.mats:
		var d: Dictionary = info.mats[m]
		var q := ShaderMaterial.new()
		q.shader = SHOW
		q.set_shader_parameter("lit", lit)
		q.set_shader_parameter("scale", float(info.scale) * BRIGHT)
		q.set_shader_parameter("belt", m == "belt")
		q.set_shader_parameter("glow", d.get("glow", false))
		for k: String in ["rough", "metal", "dull"]: if d.has(k): q.set_shader_parameter(k, float(d[k]))
		if d.has("tint"): q.set_shader_parameter("tint", Vector3(d.tint[0], d.tint[1], d.tint[2]))
		if d.has("tex"):
			q.set_shader_parameter("has_tex", true)
			q.set_shader_parameter("even", 0.85 if d.tex in ["iron", "steel"] else 0.35)
			if d.tex == "SIGNS": q.set_shader_parameter("tex", Kit.picture("res://room/hall_signs.jpg"))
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
func _mover(tag: String, size: Vector3, n: String) -> Dictionary:
	var b := {lo = Vector3.ZERO, hi = size, tag = tag, move = Vector3.ZERO, slip = Vector3.ZERO, node = doll(n), size = size}
	movers.append(b)
	return b
static func put(b: Dictionary, lo: Vector3) -> void:
	b.move = lo - b.lo
	b.lo = lo
	b.hi = lo + b.size
func _furnish() -> void:
	trolley = _mover("trolley", Vector3(1.24, 1.05, 1.0), "trolley")
	trolley.v = 0.0
	for p: Array in spots.presses:
		var b := _mover("press", Vector3(1.32, 0.95, 1.32), "press")
		b.x = p[0]
		b.z = p[1]
		b.late = p[2]
		presses.append(b)
		b.rod = {lo = Vector3.ZERO, hi = Vector3.ONE, tag = "metal", move = Vector3.ZERO, slip = Vector3.ZERO, size = Vector3(0.4, 3.4, 0.4)}
		movers.append(b.rod)
	for i in 2:
		var b := _mover("pan", Vector3(2.04, 0.16, 2.04), "pan")
		b.c = Vector2(spots.pans[i][0], spots.pans[i][1])
		pans.append(b)
	beam = doll("beam")
	beam.position = Vector3(4.62, 8.0, -6.9)
	chains = MeshInstance3D.new()
	chains.mesh = ImmediateMesh.new()
	chains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = Color("6b4a1e")
	chains.material_override = cm
	add_child(chains)
	for p: Array in spots.path: path.append(Vector2(p[0], p[1]))
	path.append(path[0])
	path_l.append(0.0)
	for i in range(1, path.size()): path_l.append(path_l[-1] + path[i].distance_to(path[i - 1]))
	path_all = path_l[-1]
	for i in 6: hooks.append({s = path_all * i / 6.0, node = doll("hook"), load = null, a = Vector2.ZERO, v = Vector2.ZERO, was = Vector3.ZERO, go = Vector3.ZERO, rest = 0.0})
	var l := Vector3(spots.lever[0], spots.lever[1], spots.lever[2])
	doll("leverbox").position = l
	lever = doll("lever")
	lever.position = l + Vector3(0, 0.30, 0)
	boxes.append({lo = l + Vector3(-0.2, 0, -0.16), hi = l + Vector3(0.2, 0.34, 0.16), tag = "metal", move = Vector3.ZERO, slip = Vector3.ZERO})
	for i in 2:
		var h := doll("hand")
		h.position = Vector3(spots.clock[0] - 0.02 * i, spots.clock[1], spots.clock[2])
		h.scale = Vector3(1, 1.0 if i == 0 else 0.68, 1.0 if i == 0 else 1.3)
		hands_.append(h)
	for p: Array in spots.letters:
		var n := doll("letter")
		letters.append({node = n, p = Vector3(p[0], p[1] + 0.125, p[2]), got = false})
	_thing("parcel", spots.parcel)
	for p: Array in spots.crates: _thing("crate", p)
	for p: Array in spots.sacks: _thing("sack", p)
func _thing(kind: String, at: Array) -> void:
	var s: Array = SIZE[kind]
	things.append({kind = kind, node = doll(kind), home = Vector3(at[0], at[1], at[2]), p = Vector3.ZERO, v = Vector3.ZERO, r = s[0], h = s[1], weight = s[2], held = false, hook = {}, spin = 0.0, axis = Vector3.RIGHT, yaw = 0.0, calm = false, ghost = 0.0, gone = -1.0,
		box = {lo = Vector3.ZERO, hi = Vector3.ONE, tag = kind, move = Vector3.ZERO, slip = Vector3.ZERO}})
	things[-1].box.thing = things[-1]
func parcel() -> Dictionary: return things[0]
func reset() -> void:
	done = false
	running = false
	speed = 0.0
	clock = 0.0
	put(trolley, Vector3(float(spots.trolley[0]) - 0.62, 0, float(spots.trolley[2]) - 0.5))
	trolley.v = 0.0
	var y1 := top_of_belt()
	for b: Dictionary in presses:
		put(b, Vector3(b.x - 0.66, y1, b.z - 0.66))
		b.t = 0.0
		b.state = "shut"
	var mid := (float(spots.pans[2]) + float(spots.pans[3])) * 0.5
	for b: Dictionary in pans: put(b, Vector3(b.c.x - 1.02, mid - 0.16, b.c.y - 1.02))
	pan_v = 0.0
	for i in hooks.size():
		hooks[i].s = path_all * i / hooks.size()
		hooks[i].load = null
		hooks[i].a = Vector2.ZERO
		hooks[i].v = Vector2.ZERO
	for t: Dictionary in things: home(t)
	for l: Dictionary in letters: l.got = false
	for b: Dictionary in movers: b.move = Vector3.ZERO
	_place(0.0)
func home(t: Dictionary) -> void:
	if not t.hook.is_empty(): t.hook.load = null
	t.hook = {}
	t.p = t.home
	t.v = Vector3.ZERO
	t.held = false
	t.spin = 0.0
	t.gone = -1.0
	t.calm = false
	t.yaw = 0.0
	t.node.visible = true
	t.node.scale = Vector3.ONE
	_fit(t)
func top_of_belt() -> float: return float(spots.lever[1])
static func _fit(t: Dictionary) -> void:
	var lo: Vector3 = t.p - Vector3(t.r, 0, t.r)
	t.box.move = lo - t.box.lo
	t.box.lo = lo
	t.box.hi = t.p + Vector3(t.r, t.h, t.r)
# ---- bumping into it. Somebody is a pillar: feet at p, r wide, h high.
func solid(skip := {}) -> Array:
	var out := boxes + movers
	for t: Dictionary in things: if not t.held and t.gone < 0.0 and t.hook.is_empty() and t != skip and t.ghost <= 0.0: out.append(t.box)
	return out
static func over(b: Dictionary, p: Vector3, r: float) -> bool:
	var x := clampf(p.x, b.lo.x, b.hi.x) - p.x
	var z := clampf(p.z, b.lo.z, b.hi.z) - p.z
	return x * x + z * z < r * r
# Out of the walls. `step`: what is no higher than this over the feet is no wall. Fills hits with [normal, box].
func out_of(p: Vector3, r: float, h: float, step: float, all: Array, hits: Array) -> Vector3:
	var e: Array = info.bound
	for w: Array in [[p.x - r - float(e[0]), Vector3.RIGHT], [float(e[2]) - r - p.x, Vector3.LEFT], [p.z - r - float(e[3]), Vector3.BACK], [float(e[1]) - r - p.z, Vector3.FORWARD]]:
		if float(w[0]) < 0.0:
			p -= (w[1] as Vector3) * float(w[0])
			hits.append([w[1], {}])
	for turn in 2:
		for b: Dictionary in all:
			if p.y + step >= b.hi.y or p.y + h - 0.05 <= b.lo.y: continue
			var x := clampf(p.x, b.lo.x, b.hi.x)
			var z := clampf(p.z, b.lo.z, b.hi.z)
			var dx := p.x - x
			var dz := p.z - z
			var l := sqrt(dx * dx + dz * dz)
			if l >= r: continue
			var n := Vector3.ZERO
			if l > 0.0001:
				n = Vector3(dx / l, 0, dz / l)
				p.x = x + n.x * r
				p.z = z + n.z * r
			else:
				var w := [p.x - b.lo.x, b.hi.x - p.x, p.z - b.lo.z, b.hi.z - p.z]
				var i := w.find(w.min())
				n = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][i]
				if i == 0: p.x = b.lo.x - r
				elif i == 1: p.x = b.hi.x + r
				elif i == 2: p.z = b.lo.z - r
				else: p.z = b.hi.z + r
			hits.append([n, b])
	return p
# The highest top under the feet that is not above `most`.
func floor_at(p: Vector3, r: float, most: float, all: Array) -> Array:
	var y := 0.0
	var on := {}
	for b: Dictionary in all:
		if b.hi.y > y and b.hi.y <= most and over(b, p, r):
			y = b.hi.y
			on = b
	return [y, on]
func roof_at(p: Vector3, r: float, from: float, all: Array) -> float:
	var y := 9.2
	for b: Dictionary in all: if b.lo.y < y and b.lo.y >= from and over(b, p, r): y = b.lo.y
	return y
func free_at(p: Vector3, r: float, h: float, all: Array) -> bool:
	var e: Array = info.bound
	if p.x - r < e[0] or p.x + r > e[2] or p.z - r < e[3] or p.z + r > e[1]: return false
	for b: Dictionary in all: if p.y + 0.02 < b.hi.y and p.y + h > b.lo.y and over(b, p, r): return false
	return true
# How far a line gets, 0 to 1. For the camera: thin things do not count.
func ray(a: Vector3, b: Vector3, r: float, thin := false, out_ := 0.0) -> float:
	var best := 1.0
	var d := b - a
	var e: Array = info.bound
	for w: Array in [[0, e[0] + r - out_, -1], [0, e[2] - r + out_, 1], [2, e[3] + r - out_, -1], [2, e[1] - r + out_, 1], [1, r, -1], [1, 9.0 - r, 1]]:
		var v := d[w[0]]
		if signf(v) == float(w[2]) and absf(v) > 0.0001: best = minf(best, maxf(0.0, (float(w[1]) - a[w[0]]) / v))
	for q: Dictionary in boxes + movers:
		if not thin and (minf(q.hi.x - q.lo.x, q.hi.z - q.lo.z) < 0.5 or q.tag in ["press", "pan"]): continue
		var lo := 0.0
		var hi := 1.0
		for ax in 3:
			var from: float = q.lo[ax] - r
			var to: float = q.hi[ax] + r
			if absf(d[ax]) < 0.00001:
				if a[ax] < from or a[ax] > to: hi = -1.0
				continue
			var t0 := (from - a[ax]) / d[ax]
			var t1 := (to - a[ax]) / d[ax]
			lo = maxf(lo, minf(t0, t1))
			hi = minf(hi, maxf(t0, t1))
		if lo <= hi and lo > 0.0: best = minf(best, lo)
	return best
# ---- one step of the machinery
func step(dt: float) -> void:
	clock += dt
	speed = move_toward(speed, 1.0 if running else 0.0, dt * 0.9)
	slid = fmod(slid + speed * BELT * dt, 1000.0)
	for b: Dictionary in boxes: if b.tag == "belt": b.slip = Vector3(speed * BELT, 0, 0)
	_trolley(dt)
	for b: Dictionary in presses: _press(b, dt)
	_pans(dt)
	_hooks(dt)
	for t: Dictionary in things: _move(t, dt)
	_place(dt)
func _trolley(dt: float) -> void:
	var x: float = trolley.lo.x
	var to := clampf(x + float(trolley.v) * dt, float(spots.trolley[3]) - 0.62, float(spots.trolley[4]) - 0.62 + 0.0)
	var mid := Vector3(to + 0.62, 0, trolley.lo.z + 0.5)
	for t: Dictionary in things:                     # something on the rails stops it
		if t.held or t.gone >= 0.0 or not t.hook.is_empty(): continue
		if t.p.y < 1.0 and absf(t.p.x - mid.x) < 0.62 + t.r and absf(t.p.z - mid.z) < 0.5 + t.r and (t.p.x - mid.x) * trolley.v > 0.0: to = x
	if to == x: trolley.v = 0.0
	put(trolley, Vector3(to, 0, trolley.lo.z))
	trolley.v = move_toward(trolley.v, 0.0, dt * 5.0)
func _press(b: Dictionary, dt: float) -> void:
	var low := top_of_belt()
	var up := low + 1.70
	var y: float = b.lo.y
	b.t += dt
	match b.state:
		"shut":
			if running and b.t > 0.4 + float(b.late):
				b.state = "rise"
				b.t = 0.0
		"rise":
			y = move_toward(y, up, dt * 2.6)
			if y >= up:
				b.state = "wait"
				b.t = 0.0
		"wait":
			if b.t > 1.15 and running:
				b.state = "shake"
				b.t = 0.0
				told.emit("press_warn", Vector3(b.x, up, b.z))
			elif not running and b.t > 1.5:
				b.state = "slow"
		"slow":                                    # the machine was turned off: comes down gently
			y = move_toward(y, _under(b, low), dt * 0.8)
			if running or y <= low: b.state = "shut"
			b.t = 0.0
		"shake":
			if b.t > 0.38:
				b.state = "fall"
				b.t = 0.0
		"fall":
			var stop := _under(b, low)
			y = maxf(stop, y - (3.0 + b.t * 90.0) * dt)
			if y <= stop:
				b.state = "stay"
				b.t = 0.0
				told.emit("press", Vector3(b.x, y, b.z))
				for t: Dictionary in things: if absf(t.p.x - b.x) < 0.7 and absf(t.p.z - b.z) < 0.7 and absf(t.p.y + t.h - y) < 0.05: told.emit("stamped", t)
		"stay":
			if b.t > 0.32:
				b.state = "rise"
				b.t = 0.0
	put(b, Vector3(b.lo.x, y, b.lo.z))
	put(b.rod, Vector3(b.x - 0.2, y + 0.95, b.z - 0.2))
func _under(b: Dictionary, low: float) -> float:
	var y := low
	for t: Dictionary in things: if not t.held and t.gone < 0.0 and t.p.y < b.lo.y + 0.1 and t.p.y > low - 0.5 and over(b, t.p, t.r): y = maxf(y, t.p.y + t.h)
	if game and game.hero and game.hero.feet.y < b.lo.y + 0.1 and game.hero.feet.y > low - 0.5 and over(b, game.hero.feet, game.hero.R): y = maxf(y, game.hero.feet.y + game.hero.FLAT)
	return y
func load_on(b: Dictionary) -> float:
	var w := 0.0
	for t: Dictionary in things: if not t.held and t.hook.is_empty() and t.gone < 0.0 and _rests(t, b, 0): w += t.weight
	if game and game.hero and (game.hero.under.get("node", null) == b.node or game.hero.under.has("thing") and _rests(game.hero.under.thing, b, 0)): w += 2.0 + (float(game.hero.load_.weight) if not game.hero.load_.is_empty() else 0.0)
	return w
func _rests(t: Dictionary, b: Dictionary, deep: int) -> bool:
	if absf(t.p.y - b.hi.y) < 0.06 and over(b, t.p, t.r * 0.8): return true
	if deep > 2: return false
	for o: Dictionary in things: if o != t and not o.held and absf(t.p.y - o.p.y - o.h) < 0.06 and over(o.box, t.p, t.r * 0.8): return _rests(o, b, deep + 1)
	return false
func _pans(dt: float) -> void:
	var a: Dictionary = pans[0]
	var b: Dictionary = pans[1]
	var low := float(spots.pans[2])
	var high := float(spots.pans[3])
	var mid := (low + high) * 0.5
	var d := load_on(b) - load_on(a)
	var goal := mid if absf(d) < 0.1 else high if d > 0.0 else low
	var y: float = a.hi.y
	var far := goal - y
	pan_v = move_toward(pan_v, clampf(far * 2.4, -1.0, 1.0) * clampf(0.7 + absf(d) * 0.35, 0.8, 1.9), dt * 2.6)
	var go := pan_v * dt
	if absf(go) > absf(far) and signf(go) == signf(far): go = far
	if go < 0.0 and _blocked(a, go) or go > 0.0 and _blocked(b, -go):
		go = 0.0
		pan_v = 0.0
	put(a, Vector3(a.lo.x, a.lo.y + go, a.lo.z))
	put(b, Vector3(b.lo.x, high + low - a.hi.y - 0.16, b.lo.z))
func _blocked(b: Dictionary, go: float) -> bool:           # somebody or something under a pan that comes down
	var y: float = b.lo.y + go - 0.03
	for t: Dictionary in things: if not t.held and t.gone < 0.0 and t.p.y + t.h > y and t.p.y < b.lo.y - 0.05 and over(b, t.p, t.r): return true
	if game and game.hero:
		var h: Node3D = game.hero
		if h.feet.y + h.high() > y and h.feet.y < b.lo.y - 0.05 and over(b, h.feet, h.R): return true
	return false
func on_path(s: float) -> Vector3:
	s = fposmod(s, path_all)
	var i := 1
	while i < path_l.size() - 1 and path_l[i] < s: i += 1
	var p := path[i - 1].lerp(path[i], clampf(inverse_lerp(path_l[i - 1], path_l[i], s), 0.0, 1.0))
	return Vector3(p.x, float(spots.line_y), p.y)
const LONG := 1.32                 # from the line down to the bar
func bar(h: Dictionary) -> Vector3: return (h.top as Vector3) + Vector3(sin(h.a.x), -cos(h.a.x) * cos(h.a.y), sin(h.a.y)) * LONG
func _hooks(dt: float) -> void:
	for h: Dictionary in hooks:
		h.s = fposmod(h.s + LINE_SPEED * dt, path_all)
		var p := on_path(h.s)
		var v := (p - (h.get("top", p) as Vector3)) / maxf(dt, 0.0001) if h.has("top") else Vector3.ZERO
		var acc := (v - (h.go as Vector3)) / maxf(dt, 0.0001)
		h.go = v
		h.top = p
		h.rest = maxf(0.0, h.rest - dt)
		h.v += (Vector2(-acc.x, -acc.z) * 0.35 - h.a * 9.0) * dt
		h.v *= exp(-0.9 * dt)
		h.a = (h.a + h.v * dt).limit_length(0.75)
		if h.load is Dictionary and not done:                    # over the balcony the parcel is let go
			var t: Dictionary = h.load
			var d: Array = spots.drop
			if Vector2(p.x - float(d[0]), p.z - float(d[1])).length() < 0.22: unhook(h, Vector3(0, 0, 0.6))
func unhook(h: Dictionary, v: Vector3) -> void:
	var t: Variant = h.load
	h.load = null
	h.rest = 0.6
	if t is Dictionary:
		t.hook = {}
		t.v = v
		t.calm = false
		told.emit("unhooked", t)
# ---- things that fall, roll out and lie
func throw_(t: Dictionary, from: Vector3, v: Vector3) -> void:
	t.held = false
	t.p = from
	t.v = v
	t.calm = false
	t.ghost = 0.16
	var f := Vector3(v.x, 0, v.z)
	t.axis = Vector3.UP.cross(f.normalized()) if f.length() > 0.5 else Vector3.RIGHT
	t.spin = 0.0
	_fit(t)
func _move(t: Dictionary, dt: float) -> void:
	t.ghost = maxf(0.0, t.ghost - dt)
	if t.gone >= 0.0:
		t.gone += dt
		return
	if t.held: return
	if not t.hook.is_empty():
		var h: Dictionary = t.hook
		t.p = bar(h) - Vector3(0, t.h + 0.06, 0)
		t.v = h.go
		t.spin = lerp_angle(t.spin, 0.0, minf(1.0, dt * 8.0))
		_fit(t)
		return
	var all := solid(t)
	if game and game.hero: all.append(game.hero.box())
	if t.calm:                                    # lies: goes with what it lies on
		var f := floor_at(t.p, t.r * 0.8, t.p.y + 0.12, all)
		if absf(t.p.y - f[0]) < 0.10:
			var on: Dictionary = f[1]
			t.p.y = f[0]
			if not on.is_empty():
				var go: Vector3 = on.move * Vector3(1, 0, 1) + on.slip * dt
				if on.tag == "belt" and on.slip.x > 0.1: t.ran = on.slip
				elif t.get("ran", Vector3.ZERO) != Vector3.ZERO:              # off the end of the belt it slides on a little
					t.v = t.ran * 1.15
					t.ran = Vector3.ZERO
					t.calm = false
				if on.tag == "hero": t.calm = false
				if go != Vector3.ZERO: t.p = out_of(t.p + go, t.r, t.h - 0.02, 0.06, all, [])
			_right(t, dt)
			_fit(t)
			return
		t.calm = false
	var fast: float = t.v.length() * dt
	var many := clampi(ceili(fast / 0.15), 1, 8)
	for i in many: _fly(t, dt / many, all)
	_right(t, dt)
	_fit(t)
func _right(t: Dictionary, dt: float) -> void:
	if not t.calm and absf(t.v.y) > 1.5: t.spin += dt * minf(7.0, 1.5 + Vector2(t.v.x, t.v.z).length())
	else: t.spin = lerpf(wrapf(t.spin, -PI, PI), 0.0, minf(1.0, dt * 13.0))
func _fly(t: Dictionary, dt: float, all: Array) -> void:
	t.v.y -= FALL * dt
	var hits: Array = []
	var p := out_of(t.p + Vector3(t.v.x, 0, t.v.z) * dt, t.r, t.h - 0.02, 0.06, all, hits)
	for h: Array in hits:
		var n: Vector3 = h[0]
		var into: float = t.v.dot(n)
		if into < 0.0:
			if into < -1.5: told.emit("bump", [t, -into])
			t.v -= n * into * 1.25
	var was: float = t.p.y
	p.y = was + t.v.y * dt
	if t.v.y <= 0.0:
		var f := floor_at(p, t.r * 0.9, was + 0.05, all)
		if p.y <= f[0]:
			p.y = f[0]
			var hard: float = -t.v.y
			var on: Dictionary = f[1]
			if hard > 1.2: told.emit("land", [t, hard, on.get("tag", "floor")])
			t.v.y = hard * (0.55 if on.get("tag", "") == "sacks" else 0.24) if hard > 2.2 else 0.0
			if on.get("tag", "") == "hero":                  # not on his head
				t.v.y = 3.2
				var side: Vector3 = (p - game.hero.feet) * Vector3(1, 0, 1)
				t.v += (side.normalized() if side.length() > 0.05 else game.hero.ahead()) * 2.0
				told.emit("head", t)
			var drag := exp(-9.0 * dt) if hard < 1.0 else 0.62
			t.v.x *= drag
			t.v.z *= drag
			if t.v.y == 0.0 and Vector2(t.v.x, t.v.z).length() < 0.35:
				t.v = Vector3.ZERO
				t.calm = true
	else:
		var r := roof_at(p, t.r * 0.9, was + t.h - 0.05, all)
		if p.y + t.h > r:
			p.y = r - t.h
			t.v.y = 0.0
	t.p = p
	for h: Dictionary in hooks:                      # a hook that is free catches it
		if h.load == null and h.rest <= 0.0 and t.kind == "parcel" and t.ghost <= 0.0 and bar(h).distance_to(t.p + Vector3(0, t.h + 0.05, 0)) < 0.80:
			h.load = t
			t.hook = h
			h.v += Vector2(t.v.x, t.v.z) * 0.25
			told.emit("hooked", t)
			return
	if t.kind == "parcel": chute(t)
func mouth() -> Vector3: return Vector3(spots.chute[0], spots.chute[1], spots.chute[2])
func chute(t: Dictionary) -> bool:
	if done or t.gone >= 0.0: return false
	var m: Vector3 = t.p + Vector3(0, t.h * 0.5, 0) - mouth()
	if m.length() > 1.05 or m.x > 0.4: return false
	done = true
	t.held = false
	t.gone = 0.0
	t.from = t.p
	told.emit("posted", t)
	return true
# ---- where it all stands
func _place(dt: float) -> void:
	for b: Dictionary in movers:
		if not b.has("node"): continue
		var c: Vector3 = (b.lo + b.hi) * 0.5
		match b.tag:
			"pan": b.node.position = Vector3(c.x, b.hi.y, c.z)
			"press": b.node.position = Vector3(c.x, b.lo.y, c.z) + (Vector3(sin(clock * 90.0), 0, cos(clock * 77.0)) * 0.012 if b.state == "shake" else Vector3.ZERO)
			_: b.node.position = Vector3(c.x, b.lo.y, c.z)
	var tip: float = (pans[1].hi.y - pans[0].hi.y) / 4.28
	beam.rotation.z = tip * 0.42
	lever_a = lerpf(lever_a, 0.6 if running else -0.6, minf(1.0, dt * 14.0)) if dt > 0.0 else (0.6 if running else -0.6)
	lever.rotation.z = -lever_a
	for h: Dictionary in hooks:
		if not h.has("top"): h.top = on_path(h.s)
		h.node.position = bar(h)
		var way: Vector3 = h.go
		h.yaw = lerp_angle(h.get("yaw", 0.0), atan2(way.x, way.z), minf(1.0, dt * 5.0)) if way.length() > 0.1 else h.get("yaw", 0.0)
		h.node.basis = Basis(Quaternion(Vector3.UP, ((h.top as Vector3) - bar(h)).normalized())) * Basis(Vector3.UP, h.yaw)
	for t: Dictionary in things:
		if t.held: continue
		var n: Node3D = t.node
		if t.gone >= 0.0:
			var g := clampf(t.gone / 0.55, 0.0, 1.0)
			var m := mouth()
			n.position = (t.from as Vector3).lerp(m + Vector3(0, -0.2, 0), smoothstep(0.0, 0.6, g)).lerp(m + Vector3(0.75, -0.1, 0), smoothstep(0.55, 1.0, g))
			n.scale = Vector3(1.0 + g * 0.5, 1.0 - g * 0.55, 1.0 - g * 0.55)
			n.rotation = Vector3(g * 9.0, 0, 0)
			n.visible = g < 1.0
			continue
		var mid := Vector3(0, t.h * 0.5, 0)
		var b := Basis(t.axis, t.spin) * Basis(Vector3.UP, t.yaw)
		n.transform = Transform3D(b, t.p + mid - b * mid)
	for i in letters.size():
		var l: Dictionary = letters[i]
		l.node.visible = not l.got
		l.node.position = l.p
		l.node.rotation = Vector3(-0.22, [PI * 0.5, PI, -PI * 0.5][i], 0.05)
	var late: float = game.late() if game and game.has_method("late") else 0.0
	hands_[0].rotation.x = late * TAU
	hands_[1].rotation.x = -PI / 6.0 + late * TAU / 12.0
	_chains()
	if DisplayServer.get_name() == "headless": return
	for m in mats:
		m.set_shader_parameter("clock", fmod(clock, 600.0))
		m.set_shader_parameter("slide", slid)
	_give_way()
	var turn := Engine.get_process_frames() % 7
	for d: Array in dolls:
		if d[2] != turn and dt > 0.0: continue
		var c := around(d[0].global_position + Vector3(0, 0.3, 0))
		for m: ShaderMaterial in d[1]: m.set_shader_parameter("cube", c)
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
func _chains() -> void:
	if DisplayServer.get_name() == "headless": return
	var m: ImmediateMesh = chains.mesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var b: Dictionary = pans[i]
		var top := beam.transform * Vector3(-1.7 if i == 0 else 1.7, 0, 0)
		var knot := Vector3(b.c.x, minf(b.hi.y + 1.9, top.y - 0.15), b.c.y)
		_rod(m, top, knot, 0.022)
		for x: float in [-0.98, 0.98]: for z: float in [-0.98, 0.98]: _rod(m, knot, Vector3(b.c.x + x, b.hi.y + 0.08, b.c.y + z), 0.014)
	m.surface_end()
static func _rod(m: ImmediateMesh, a: Vector3, b: Vector3, r: float) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized() * r
	var y := d.cross(x)
	var c := [x, y, -x, -y]
	for i in 4:
		var p: Vector3 = c[i]
		var q: Vector3 = c[(i + 1) % 4]
		for v: Vector3 in [a + p, b + q, a + q, a + p, b + p, b + q]: m.surface_add_vertex(v)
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
	sun.directional_shadow_max_distance = 12.0 if on else 20.0
	for m in mats:
		if m.has_meta("bumpy"): m.set_shader_parameter("has_bump", not on)
		m.set_shader_parameter("many", 0 if on else 10)
