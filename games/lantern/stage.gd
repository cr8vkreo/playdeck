extends Node3D
# The place: what you see (built and lit in tools/lantern/stage.py) and what you bump into.
const NEAR := 26.0
const SHOW := preload("res://shaders/stage.gdshader")
const Kit := preload("res://kit.gd")
const RAIN := preload("res://shaders/rain.gdshader")
var net := PackedByteArray()
var drops: MultiMeshInstance3D = null
var turn_ := 0
var see := true                    # what lies in the wet
var view: SubViewport = null
var eye: Camera3D = null
var game: Node
var name_ := ""
var info := {solids = [], rounds = [], gates = [], lamps = [], floor = [], bound = [-8.0, 3.0, 8.0, -50.0]}
var wet := false
var gates: Array = []              # {node, open, now, box}
var few := false
var clock := 0.0
var env := Environment.new()
var world := WorldEnvironment.new()
var sun := DirectionalLight3D.new()
var lamps: Array = []              # real lights, moved to the ones that are near
var spots: Array = []
var body: Node3D = null
var mirror: Node3D = null
var mats: Array = []
var probe := []
func _ready() -> void:
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a0d14")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8aa0c8")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.25
	env.tonemap_white = 6.0
	add_child(sun)
	sun.rotation_degrees = Vector3(-72, 24, 0)
	sun.light_color = Color("b8c8f0")
	sun.light_energy = 0.10
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 16.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	for i in 5:
		var l := OmniLight3D.new()
		l.omni_range = 7.0
		l.light_cull_mask = 2
		l.light_energy = 0.0
		add_child(l)
		lamps.append(l)
func load_(n: String) -> void:
	if n == name_: return
	name_ = n
	if body: body.queue_free()
	body = Node3D.new()
	add_child(body)
	gates.clear()
	mats.clear()
	net = PackedByteArray()
	drops = null
	turn_ = 0
	if view:
		view.queue_free()
		view = null
	var path := "res://stages/" + n + ".txt"
	if FileAccess.file_exists(path): _read(path)
	else: _bare()
	wet = info.get("wet", false)
	for g: Dictionary in info.gates: gates.append({open = 0.0, want = false, box = g.box, node = g.get("node"), up = g.get("up", 2.9)})
func _bare() -> void:
	info = {solids = [[-5.0, -14.0, -4.0, -12.0, 2.0]], rounds = [[2.5, -20.0, 0.6, 1.0]], gates = [], lamps = [], bound = [-7.0, 3.0, 7.0, -60.0]}
	if DisplayServer.get_name() == "headless": return
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(14, 64)
	m.mesh = p
	m.position.z = -29
	body.add_child(m)
func _read(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	info = JSON.parse_string(f.get_line())
	var size := int(f.get_line())
	var data := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var n: Dictionary = info.net
	net = data.slice(int(n.at[0]), int(n.at[0]) + int(n.at[1]) * 2)
	for g: Dictionary in info.gates: g.node = null
	if DisplayServer.get_name() == "headless" and not OS.has_environment("DRAW"): return
	var base := path.trim_suffix(".txt")
	var lit: Texture2D = Kit.picture(base + "_light.jpg")
	var hold := {}
	for m: String in info.mats:
		var d: Dictionary = info.mats[m]
		var q := ShaderMaterial.new()
		q.shader = _thin(d.get("two", false)) if d.get("two", false) or m in ["iron", "black"] else SHOW
		q.set_shader_parameter("lit", lit)
		q.set_shader_parameter("scale", info.scale)
		for k: String in ["rough", "metal", "wet", "dull"]: if d.has(k): q.set_shader_parameter(k, float(d[k]))
		if d.has("tint"): q.set_shader_parameter("tint", Vector3(d.tint[0], d.tint[1], d.tint[2]))
		q.set_shader_parameter("glow", d.get("glow", false))
		if info.has("rain"): q.set_shader_parameter("dry", Vector4(info.rain[0], info.rain[1], info.rain[2], info.rain[3]))
		if d.has("tex"):
			q.set_shader_parameter("has_tex", true)
			if d.tex == "SIGNS": q.set_shader_parameter("tex", Kit.picture(base + "_signs.jpg"))
			else:
				q.set_shader_parameter("tex", Kit.picture("res://stuff/%s.jpg" % d.tex))
				q.set_shader_parameter("has_bump", not few)
				if true:
					q.set_shader_parameter("bump", Kit.picture("res://stuff/%s_n.jpg" % d.tex))
					q.set_shader_parameter("map", Kit.picture("res://stuff/%s_m.jpg" % d.tex))
		hold[m] = q
		mats.append(q)
	for c: Dictionary in info.chunks:
		var count := int(c.n)
		var lo := Vector3(c.lo[0], c.lo[1], c.lo[2])
		var k := (Vector3(c.hi[0], c.hi[1], c.hi[2]) - lo) / 65535.0
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var uv := PackedVector2Array()
		var u2 := PackedVector2Array()
		var col := PackedColorArray()
		var ix := PackedInt32Array()
		v.resize(count)
		nn.resize(count)
		uv.resize(count)
		u2.resize(count)
		col.resize(count)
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
		var o := int(c.f[0])
		ix.resize(int(c.f[1]))
		for i in ix.size(): ix[i] = data.decode_u16(o + i * 2)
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
		if (c.g as String).begins_with("gate"):
			var q := int((c.g as String).substr(4))
			if not info.gates[q].node:
				info.gates[q].node = Node3D.new()
				body.add_child(info.gates[q].node)
			info.gates[q].node.add_child(mi)
		else: body.add_child(mi)
	env.background_color = Color(info.get("sky", "0a0d14"))
	if info.has("fog"):
		env.fog_enabled = true
		env.fog_light_color = Color(info.fog[0])
		env.fog_density = info.fog[1]
		env.fog_sky_affect = 0.0
	if info.has("rain"): _rain()
# Cloth is seen from both sides, and the light behind it shines through.
static var thin := {}
# Cloth, poles and wires. Where they hang right in front of the camera you see through them.
static func _thin(two: bool) -> Shader:
	if not thin.has(two):
		thin[two] = Shader.new()
		thin[two].code = SHOW.code.replace("cull_back", "cull_disabled" if two else "cull_back").replace("void fragment() {", "void fragment() {\n\tif (smoothstep(2.1, 1.3, length(VERTEX)) * 1.01 > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;")
	return thin[two]
func _rain() -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	var q := QuadMesh.new()
	m.mesh = q
	m.instance_count = 700
	m.visible_instance_count = 220 if few else -1
	var r := RandomNumberGenerator.new()
	for i in m.instance_count: m.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	drops = MultiMeshInstance3D.new()
	drops.multimesh = m
	drops.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(1000, 200, 1000))
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.layers = 4
	var w := ShaderMaterial.new()
	w.shader = RAIN
	w.set_shader_parameter("dry", Vector4(info.rain[0], info.rain[1], info.rain[2], info.rain[3]))
	drops.material_override = w
	body.add_child(drops)
func in_rain(p: Vector3) -> bool:
	if not info.has("rain"): return false
	var r: Array = info.rain
	return (p.z < float(r[0]) and p.z > float(r[1])) or (p.z < float(r[2]) and p.z > float(r[3]))
# The light where somebody stands, from six sides: +x -x +y -y +z -z.
func around(p: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(6)
	if net.is_empty():
		out.fill(Vector3(0.25, 0.27, 0.32))
		return out
	var n: Dictionary = info.net
	var gx := clampf((p.x - float(n.x)) / float(n.step), 0.0, float(n.nx) - 1.001)
	var gz := clampf((float(n.z) - p.z) / float(n.step), 0.0, float(n.nz) - 1.001)
	var h := clampf((p.y + 0.6) / 1.1, 0.0, 1.0)
	var ix := int(gx)
	var iz := int(gz)
	var nx := int(n.nx)
	var many := nx * int(n.nz)
	for q in 8:
		var w := (gx - ix if q & 1 else 1.0 - gx + ix) * (gz - iz if q & 2 else 1.0 - gz + iz) * (h if q & 4 else 1.0 - h)
		if w < 0.01: continue
		var o := ((many if q & 4 else 0) + (iz + (1 if q & 2 else 0)) * nx + ix + (1 if q & 1 else 0)) * 36
		for s in 6: out[s] += Vector3(net.decode_half(o + s * 6), net.decode_half(o + s * 6 + 2), net.decode_half(o + s * 6 + 4)) * w
	for s in 6:                    # a little of the street from everywhere, and the night sky on top
		var l: float = maxf(out[s].x, maxf(out[s].y, out[s].z))
		if l > 0.0001: out[s] *= pow(l, -0.28) * 1.35
		out[s] += Vector3(0.050, 0.060, 0.090) * (1.8 if s == 2 else 1.0)
	return out
func gate(i: int, open: bool, at_once := false) -> void:
	if i >= gates.size(): return
	gates[i].want = open
	if at_once: gates[i].open = 1.0 if open else 0.0
	_gates(0.0)
func _gates(dt: float) -> void:
	for g: Dictionary in gates:
		g.open = move_toward(g.open, 1.0 if g.want else 0.0, dt * 0.7)
		if g.node: g.node.position.y = smoothstep(0.0, 1.0, g.open) * g.up
func step(dt: float) -> void:
	clock += dt
	_gates(dt)
	if mats.is_empty(): return
	turn_ += 1
	var c: Vector3 = game.cam.position
	if turn_ % 6 == 1: _near(c)
	for m: ShaderMaterial in mats: m.set_shader_parameter("clock", fmod(clock, 600.0))
	if drops:
		drops.material_override.set_shader_parameter("eye", c)
		drops.material_override.set_shader_parameter("clock", fmod(clock, 600.0))
	_mirror()
# The lamps close by: they show in wet ground and on metal, and light people from the side.
func _near(c: Vector3) -> void:
	var y: Vector3 = game.you.position
	var ahead: Vector3 = c - game.cam.basis.z * 5.0
	var l: Array = info.lamps.duplicate()
	l.sort_custom(func(a, b): return _far(a, ahead) < _far(b, ahead))
	var at := PackedVector4Array()
	var hue := PackedVector3Array()
	var many := 4 if few else 10
	for i in 10:
		var q: Array = l[mini(i, l.size() - 1)]
		at.append(Vector4(q[0], q[1], q[2], q[6]))
		hue.append(Vector3(q[3], q[4], q[5]))
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("lamps", at)
		m.set_shader_parameter("hues", hue)
		m.set_shader_parameter("many", mini(many, l.size()))
		m.set_shader_parameter("rain", 1.0 if info.has("rain") else 0.0)
	l.sort_custom(func(a, b): return _far(a, y) < _far(b, y))
	for i in lamps.size():
		var o: OmniLight3D = lamps[i]
		if i >= l.size() or i >= (2 if few else 5):
			o.visible = false
			continue
		o.position = Vector3(l[i][0], l[i][1], l[i][2])
		o.light_color = Color(l[i][3], l[i][4], l[i][5]).linear_to_srgb()
		o.light_energy = float(l[i][6]) * 0.030
static func _far(a: Array, p: Vector3) -> float: return (Vector3(a[0], a[1], a[2]) - p).length_squared() / maxf(1.0, float(a[6]))
# The same street seen from under the ground: what a puddle shows.
func _mirror() -> void:
	var on: bool = see and not few and info.get("wet", false)
	if not on:
		if view:
			view.queue_free()
			view = null
			for m: ShaderMaterial in mats: m.set_shader_parameter("has_mirror", false)
		return
	var big := get_viewport().get_visible_rect().size
	var want := Vector2i(big * 0.42)
	if not view:
		view = SubViewport.new()
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.positional_shadow_atlas_size = 0
		view.msaa_3d = Viewport.MSAA_DISABLED
		view.mesh_lod_threshold = 6.0
		eye = Camera3D.new()
		eye.cull_mask = 1 | 2
		add_child(view)
		view.add_child(eye)
		eye.make_current()
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("mirror", view.get_texture())
			m.set_shader_parameter("has_mirror", true)
	if view.size != want: view.size = want
	var t: Transform3D = game.cam.global_transform
	var f := Vector3(1, -1, 1)
	eye.global_transform = Transform3D(Basis(t.basis.x * f, -(t.basis.y * f), t.basis.z * f), t.origin * f)
	eye.fov = game.cam.fov
# For a computer that gets hot: no mirror in the wet, no fine grain, no shadows, less rain.
func lighter(on: bool) -> void:
	few = on
	see = not on
	sun.shadow_enabled = not on
	for m: ShaderMaterial in mats: m.set_shader_parameter("has_bump", not on and m.get_shader_parameter("bump") != null)
	if drops: drops.multimesh.visible_instance_count = 220 if on else -1
func boxes() -> Array:
	var out: Array = info.solids.duplicate()
	for g: Dictionary in gates: if g.open < 0.6: out.append(g.box)
	return out
func keep_in(p: Vector3, r: float) -> Vector3:
	var b: Array = info.bound
	p.x = clampf(p.x, b[0] + r, b[2] - r)
	p.z = clampf(p.z, b[3] + r, b[1] - r)
	for turn in 2:
		for q: Array in boxes():
			if p.y > float(q[4]) - 0.05: continue
			var x := clampf(p.x, q[0], q[2])
			var z := clampf(p.z, q[1], q[3])
			var d := Vector2(p.x - x, p.z - z)
			var l := d.length()
			if l >= r: continue
			if l > 0.0001:
				p.x = x + d.x / l * r
				p.z = z + d.y / l * r
			else:                       # inside: out by the nearest side
				var w := [p.x - q[0], q[2] - p.x, p.z - q[1], q[3] - p.z]
				var i := w.find(w.min())
				if i == 0: p.x = q[0] - r
				elif i == 1: p.x = q[2] + r
				elif i == 2: p.z = q[1] - r
				else: p.z = q[3] + r
		for q: Array in info.rounds:
			if p.y > float(q[3]) - 0.05: continue
			var d := Vector2(p.x - q[0], p.z - q[1])
			var l := d.length()
			var need: float = q[2] + r
			if l < need:
				d = d / l if l > 0.0001 else Vector2.RIGHT
				p.x = q[0] + d.x * need
				p.z = q[1] + d.y * need
	return p
func floor_at(_p: Vector3) -> float: return 0.0
# How far a line gets before a wall, 0 to 1.
func ray(a: Vector3, b: Vector3, r: float) -> float:      # for the camera: it never goes in under an awning, so what stands along a wall counts as tall
	var best := 1.0
	var d := b - a
	var all := boxes()
	var e: Array = info.bound
	for w: Array in [[0, e[0] + r, -1], [0, e[2] - r, 1], [2, e[3] + r, -1], [2, e[1] - r, 1]]:
		var v := d[w[0]]
		if signf(v) == float(w[2]) and absf(v) > 0.0001: best = minf(best, maxf(0.0, (float(w[1]) - a[w[0]]) / v))
	for q: Array in all:
		var tall: float = 3.4 if float(q[4]) > 0.9 and minf(absf(q[0] - e[0]), absf(q[2] - e[2])) < 0.4 else float(q[4])
		var lo := 0.0
		var hi := 1.0
		for ax: Array in [[a.x, d.x, q[0] - r, q[2] + r], [a.z, d.z, q[1] - r, q[3] + r], [a.y, d.y, -1.0, tall + r]]:
			if absf(ax[1]) < 0.00001:
				if ax[0] < ax[2] or ax[0] > ax[3]: hi = -1.0
				continue
			var t0: float = (ax[2] - ax[0]) / ax[1]
			var t1: float = (ax[3] - ax[0]) / ax[1]
			lo = maxf(lo, minf(t0, t1))
			hi = minf(hi, maxf(t0, t1))
		if lo <= hi and lo > 0.0: best = minf(best, lo)
	return best
