extends Node3D
const Shade := preload("shade.gd")
# One car to look at: body, four wheels that turn, the dark patch under it. Origin on the road, middle between the axles, nose to +z.
const IDS := ["vesper", "mako", "bruiser", "wasp", "halo"]
const PAINTS := ["b3060f", "ff5a0a", "f2b705", "2f9e3a", "0a6e73", "0b4fd6", "1b1464", "6a1fd0", "d6187a", "e9ecef", "8a9099", "15171b"]
const LIVERIES := ["Plain", "Twin stripes", "Slash", "Two tone", "Shards", "Half and half"]
static var kept := {}; 
var id := ""; var info := {}; var mat: ShaderMaterial; var body: MeshInstance3D; var wheels: Array = []; var shadow: MeshInstance3D; var spin := 0.0; var steer := 0.0; var pitch := 0.0; var roll := 0.0; var heave := 0.0; var fine := true; var look := {car = "vesper", paint = 0, livery = 0, mark = 9}
var dents: Array = []; var lost := 0; var glass := 0; var bent: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; var wheels_off := 0; var damage := 0.0
static func read(what: String) -> Dictionary:
	if kept.has(what): return kept[what]
	var f := FileAccess.open(("res://cars/%s.txt" % what).simplify_path(), FileAccess.READ)          # an installed game is one closed file: "cars/../world" is a place only a folder knows
	if f == null: push_error("Missing in the game: " + what); return {}
	var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE); var out := {info = head.info}; out.info.name = head.name
	for part: String in head.parts:
		var d: Dictionary = head.parts[part]; var n := int(d.n); var lo := Vector3(d.lo[0], d.lo[1], d.lo[2]); var span := (Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo) / 65535.0; var p := PackedVector3Array(); p.resize(n); var nn := PackedVector3Array(); nn.resize(n); var c := PackedColorArray(); c.resize(n); var a := int(d.p[0]); var q := int(d.nn[0]); var s := int(d.c[0])
		for k in n:
			p[k] = lo + span * Vector3(b.decode_u16(a + k * 6), b.decode_u16(a + k * 6 + 2), b.decode_u16(a + k * 6 + 4)); nn[k] = Vector3(b.decode_s8(q + k * 3), b.decode_s8(q + k * 3 + 1), b.decode_s8(q + k * 3 + 2)).normalized(); c[k] = Color8(b[s + k * 4], b[s + k * 4 + 1], b[s + k * 4 + 2], b[s + k * 4 + 3])
		var idx := PackedInt32Array(); idx.resize(int(d.f[1])); a = int(d.f[0]); for k in idx.size(): idx[k] = b.decode_u16(a + k * 2)
		for k in range(0, idx.size(), 3): var t := idx[k + 1]; idx[k + 1] = idx[k + 2]; idx[k + 2] = t
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = p; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); out[part] = m
	kept[what] = out; return out
func dress(l: Dictionary, near := true, light_: RefCounted = null) -> void:
	look = l.duplicate(); id = l.car; for c in get_children(): c.queue_free()
	var d := read(id); info = d.info; fine = near; mat = (light_ if light_ else Shade.new()).mat(Shade.CAR, ", cull_disabled"); mat.set_shader_parameter("coat", Shade.pic("cars/%s_coat" % id)); mat.set_shader_parameter("lampmap", Shade.pic("cars/%s_lamp" % id)); body = MeshInstance3D.new(); body.mesh = d.body if near else d.far; body.material_override = mat; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(body); wheels.clear()
	for i in 4:
		var w := MeshInstance3D.new(); w.mesh = d.wheel; w.material_override = mat; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w); wheels.append(w)
	hanging.clear(); strain.clear(); dents.clear(); lost = 0; glass = 0; damage = 0.0; wheels_off = 0; bent = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; paint(l); pose()
func paint(l: Dictionary) -> void:
	look.merge(l, true); mat.set_shader_parameter("paint", lin(PAINTS[look.paint])); mat.set_shader_parameter("mark", lin(PAINTS[look.mark])); mat.set_shader_parameter("livery", look.livery); mat.set_shader_parameter("second", lin("101114") if look.paint != 11 else lin("4a4d52")); mat.set_shader_parameter("metal", 0.25 if look.paint == 9 else 0.65)
static func lin(h: String) -> Vector3: var c := Color(h).srgb_to_linear(); return Vector3(c.r, c.g, c.b)
func pose() -> void:
	body.position.y = heave; body.rotation = Vector3(pitch, 0, roll)
	for i in 4:
		var front := i < 2; var side := 1.0 if i % 2 == 0 else -1.0; var r: float = info.rim[0 if front else 1]; var wide: float = info.tyre[0 if front else 1]; var w: MeshInstance3D = wheels[i]; var k: Vector2 = bent[i]
		w.position = Vector3(side * (info.track[0 if front else 1] - 0.045 - absf(k.x) * 0.10), r - absf(k.x) * 0.05, info.axles[0 if front else 1] - k.y * 0.35); w.basis = Basis(Vector3.UP, (steer if front else 0.0) + k.y) * Basis(Vector3(0, 0, 1), k.x * side) * Basis(Vector3.RIGHT, spin) * Basis.from_scale(Vector3(side * wide * 1.05, r, r))
# ---- what a crash does to it
# Every piece takes the strain of what lands near it. First it only gets scratched; then it works loose and hangs, flaps or drags; then it is gone. num = its place in the list in tools/redline/panels.py,
# loose and gone = how much strain that takes, hinge = which edge still holds it, which way it swings, and how far.
const PIECES := {
	mirror1 = {num = 11, loose = 5.0, gone = 10.0, hinge = Vector3(-1, 0, 0), axis = Vector3(0, 0, 1), far = -1.15}, mirror2 = {num = 12, loose = 5.0, gone = 10.0, hinge = Vector3(1, 0, 0), axis = Vector3(0, 0, 1), far = 1.15},
	lip = {num = 13, loose = 8.0, gone = 16.0, hinge = Vector3(1, 0, 0), axis = Vector3(0, 0, 1), far = 0.05, drags = true}, skirt1 = {num = 14, loose = 9.0, gone = 17.0, hinge = Vector3(0, 0, 1), axis = Vector3(1, 0, 0), far = -0.06, drags = true}, skirt2 = {num = 15, loose = 9.0, gone = 17.0, hinge = Vector3(0, 0, 1), axis = Vector3(1, 0, 0), far = -0.06, drags = true},
	nose = {num = 3, loose = 14.0, gone = 27.0, hinge = Vector3(-1, 1, -1), axis = Vector3(0, 0, 1), far = -0.075, drags = true}, tail = {num = 4, loose = 14.0, gone = 27.0, hinge = Vector3(1, 1, 1), axis = Vector3(0, 0, 1), far = 0.075, drags = true},
	pipes = {num = 17, loose = 13.0, gone = 24.0, hinge = Vector3(0, 0, 1), axis = Vector3(1, 0, 0), far = -0.34, drags = true}, scoop = {num = 18, loose = 14.0, gone = 20.0, hinge = Vector3(0, -1, -1), axis = Vector3(1, 0, 0), far = -0.12}, spoiler = {num = 16, loose = 13.0, gone = 26.0, hinge = Vector3(1, -1, 0), axis = Vector3(0, 0, 1), far = 0.10},
	wing1 = {num = 7, loose = 17.0, gone = 31.0, hinge = Vector3(0, 1, -1), axis = Vector3(0, 1, 0), far = 0.10}, wing2 = {num = 8, loose = 17.0, gone = 31.0, hinge = Vector3(0, 1, -1), axis = Vector3(0, 1, 0), far = -0.10}, hip1 = {num = 9, loose = 21.0, gone = 37.0, hinge = Vector3(0, 1, 1), axis = Vector3(0, 1, 0), far = -0.09}, hip2 = {num = 10, loose = 21.0, gone = 37.0, hinge = Vector3(0, 1, 1), axis = Vector3(0, 1, 0), far = 0.09},
	bonnet = {num = 1, loose = 18.0, gone = 33.0, hinge = Vector3(0, 0, -1), axis = Vector3(1, 0, 0), far = -0.30}, boot = {num = 2, loose = 18.0, gone = 33.0, hinge = Vector3(0, 0, 1), axis = Vector3(1, 0, 0), far = 0.34}, door1 = {num = 5, loose = 20.0, gone = 36.0, hinge = Vector3(0, 0, 1), axis = Vector3(0, 1, 0), far = -0.42}, door2 = {num = 6, loose = 20.0, gone = 36.0, hinge = Vector3(0, 0, 1), axis = Vector3(0, 1, 0), far = 0.42}}
var strain := {}; var hanging := {}; var drags: Array = []; var clock := 0.0
func gone(n: String) -> bool: return lost & (1 << (int(PIECES[n].num) - 1)) != 0 and not hanging.has(n)
func has_piece(n: String) -> bool: return read(id).has(n)
# at = where on the car, way = which way it was pushed, hard = how fast that was taken in, metres a second. Gives back what came off.
func dent(at: Vector3, way: Vector3, hard: float) -> Array:
	var out: Array = []; if hard < 1.2 or info.is_empty(): return out
	var fresh := maxf(lerpf(0.36, 1.0, smoothstep(0.08, 0.60, damage)), smoothstep(9.0, 19.0, hard)); var deep := clampf((hard - 1.0) * 0.021 * fresh, 0.006, 0.42); var wide := clampf(0.26 + hard * 0.030, 0.28, 0.95); var best := -1; var near := 0.42          # good metal takes the first knocks
	for i in dents.size(): var q: float = (dents[i][0] as Vector3).distance_to(at); if q < near: near = q; best = i
	if best >= 0: var o: Array = dents[best]; o[0] = (o[0] as Vector3).lerp(at, 0.3); o[1] = ((o[1] as Vector3) * o[3] + way * deep).normalized(); o[2] = clampf(maxf(o[2], wide) * 1.04, 0.0, 1.0); o[3] = minf(0.44, o[3] + deep * 0.55)
	else:
		if dents.size() >= 10:
			var low := 0; for i in 10: if dents[i][3] < dents[low][3]: low = i
			dents.remove_at(low)
		dents.append([at, way.normalized(), wide, deep])
	damage = minf(1.0, damage + hard * hard * 0.00050 + hard * 0.0020)
	# what sits there: glass, pieces, wheels
	if at.y > 0.62 or hard > 17.0:
		var pane := 0
		if at.y > 0.62 or hard > 21.0: pane |= 1 if at.z > -0.2 else 2
		if absf(at.x) > 0.45 and hard > 5.0: pane |= 4 if at.x > 0.0 else 8
		if hard > 8.0 and glass & pane != pane: glass |= pane; out.append(["glass", at])
	if hard > 2.0:
		var d := read(id)
		for n: String in PIECES:
			if not d.has(n) or gone(n): continue
			var b: AABB = (d[n] as ArrayMesh).get_aabb(); var off := (at.clamp(b.position, b.end) - at).length(); if off > 1.5: continue
			var e: Dictionary = PIECES[n]; strain[n] = strain.get(n, 0.0) + (hard - 1.5) * exp(-off * off * 2.6)
			if strain[n] >= e.gone: tear(n); out.append([n, at])
			elif strain[n] >= e.loose and not hanging.has(n): hang(n); out.append(["loose", at, n])
	if hard > 7.0:
		for i in 4:
			var c := Vector3(info.track[0 if i < 2 else 1] * (1.0 if i % 2 == 0 else -1.0), 0.35, info.axles[0 if i < 2 else 1]); if at.distance_to(c) >= 1.0 or wheels_off & (1 << i) != 0: continue
			if hard > 21.0 and out.size() < 8: wheels_off |= 1 << i; wheels[i].visible = false; out.append(["wheel%d" % i, c])
			else: bent[i] = (bent[i] + Vector2(-0.5 if at.y < 0.6 else 0.4, signf(c.z) * 0.35) * clampf((hard - 8.0) * 0.040, 0.0, 0.5)).clamp(Vector2(-0.42, -0.3), Vector2(0.42, 0.3))
	show_hurt(); return out
func tear(n: String) -> void: lost |= 1 << (int(PIECES[n].num) - 1); if hanging.has(n): hanging[n].node.queue_free(); hanging.erase(n)
# Still on, by one edge.
func hang(n: String) -> void:
	var e: Dictionary = PIECES[n]; var m: ArrayMesh = read(id)[n]; var b := m.get_aabb(); var h: Vector3 = b.get_center() + b.size * 0.5 * (e.hinge as Vector3); var p := Node3D.new(); var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.add_child(p); p.position = h; p.add_child(i); i.position = -h
	var tip := b.get_center() - h; tip = b.get_center() + tip; tip.y = b.position.y; lost |= 1 << (int(e.num) - 1); hanging[n] = {node = p, a = 0.0, w = 0.0, off = randf() * 9.0, tip = tip - h, left = randf_range(9.0, 26.0) * (1.6 if e.has("drags") else 1.0)}
# The wind and the road shake what hangs. Gives back what they tore off; drags = where something scrapes along the ground.
func shaking(dt: float, v: float, side: float, bump: float) -> Array:
	drags.clear(); if hanging.is_empty(): return []
	clock += dt; var out: Array = []; var gust := clampf(v / 45.0, 0.0, 1.6)
	for n: String in hanging:
		var o: Dictionary = hanging[n]; var e: Dictionary = PIECES[n]; var shake := sin(clock * 21.0 + o.off) * 0.5 + sin(clock * 34.0 + o.off * 2.3) * 0.3; var to: float = e.far * (0.75 + 0.35 * shake * gust)
		if n == "bonnet" or n == "boot": to = e.far * (0.12 + gust * (0.55 + 0.45 * shake) + absf(bump) * 0.25)
		elif n.begins_with("door"): to = e.far * clampf(0.30 + 0.20 * shake * gust + side * 0.06 * (1.0 if n == "door1" else -1.0), 0.02, 1.7)
		elif n.begins_with("mirror"): to = e.far * (0.8 + 0.4 * shake * minf(gust, 1.0))
		o.w += ((to - o.a) * 260.0 - o.w * 15.0) * dt; o.a = clampf(o.a + o.w * dt, minf(0.0, e.far * 1.8), maxf(0.0, e.far * 1.8)); (o.node as Node3D).basis = Basis(e.axis, o.a); o.left -= dt * gust * gust
		if e.has("drags") and v > 6.0: drags.append((o.node as Node3D).transform * (o.tip as Vector3))
		if o.left <= 0.0 and v > 18.0: out.append(n)
	for n: String in out: tear(n)
	if not out.is_empty(): show_hurt()
	return out
func show_hurt() -> void:
	var a: Array = []; var b: Array = []; for o: Array in dents: a.append(Vector4(o[0].x, o[0].y, o[0].z, o[2])); b.append(Vector4(o[1].x, o[1].y, o[1].z, o[3]))
	while a.size() < 10: a.append(Vector4(0, 0, 0, 1)); b.append(Vector4.ZERO)
	mat.set_shader_parameter("dents", a); mat.set_shader_parameter("shoves", b); mat.set_shader_parameter("hurt", dents.size()); mat.set_shader_parameter("lost", lost); mat.set_shader_parameter("glass", glass)
func heal(k := 1.0) -> void:          # 1 = like new; less only straightens it a little: what is off stays off, but for the wheels
	if k >= 1.0:
		dents.clear(); lost = 0; glass = 0; damage = 0.0; strain.clear(); for n: String in hanging: hanging[n].node.queue_free()
		hanging.clear(); wheels_off = 0; bent = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]; for w: MeshInstance3D in wheels: w.visible = true
	else:
		damage = maxf(0.0, damage - k * 0.6); wheels_off = 0; for w: MeshInstance3D in wheels: w.visible = true
		for i in 4: bent[i] *= 1.0 - k
		for n: String in strain: if not hanging.has(n): strain[n] *= 1.0 - k * 0.5
		for o: Array in dents: o[3] = o[3] * (1.0 - k * 0.6)
	show_hurt()
# How it is, to be handed on to another car of the same kind (the next road of a run).
func state() -> Array: return [dents.duplicate(true), lost, glass, bent.duplicate(), 0, damage, strain.duplicate(), hanging.keys()]
func take_state(c: Array) -> void:
	dents = c[0]; lost = c[1]; glass = c[2]; bent = c[3]; damage = c[5]; strain = c[6]; for n: String in c[7]: hang(n)
	show_hurt()
# A piece by itself, to be thrown: same paint, same bends.
func piece(n: String) -> MeshInstance3D:
	var d := read(id); var m := MeshInstance3D.new(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.mesh = d.wheel if n.begins_with("wheel") else d.get(n); if m.mesh == null: m.free(); return null
	var q: ShaderMaterial = mat.duplicate(); q.set_shader_parameter("lost", 0); q.set_shader_parameter("solid", 1.0); q.set_shader_parameter("thin", 0.0); q.set_shader_parameter("lamps", 0.0); q.set_shader_parameter("brake", 0.0); if n.begins_with("wheel"): q.set_shader_parameter("hurt", 0)
	m.material_override = q; return m
func fine_body() -> void: if not fine: fine = true; body.mesh = read(id).body          # somebody is going to look at it closely
# where on the road it is, for what it mirrors
func stands(road: RefCounted, s: float, d: float) -> void: mat.set_shader_parameter("street", Vector4(s, d, road.half, 1.0) if not road.wide else Vector4(s, 0.0, 16.0, 1.0)); mat.set_shader_parameter("ahead", road.vec(road.T, s))
func light(k: String, v: Variant) -> void: mat.set_shader_parameter(k, v)
