extends Node3D
# Building things out of a few surfaces: everything of one surface becomes one mesh, everything of one hardness one body.
const Kit := preload("kit.gd")
const LAYER := 16
const SKIN := {concrete = [4.0, 4.0, 0.86, 0.0, 0.8, "stone"], ply = [4.88, 2.44, 0.80, 0.0, 0.7, "wood"], ribs = [1.6, 2.6, 0.50, 0.35, 1.0, "steel"], paint = [2.0, 2.0, 0.46, 0.25, 0.7, "steel"], bag = [0.55, 0.55, 0.94, 0.0, 1.0, "bag"], dirt = [4.0, 4.0, 0.95, 0.0, 0.6, "dirt"], deck = [2.6, 2.6, 0.82, 0.0, 1.0, "wood"],
	siding = [2.2, 2.2, 0.62, 0.0, 0.9, "wood"], asphalt = [6.0, 6.0, 0.90, 0.0, 0.7, "stone"], shingle = [2.4, 2.4, 0.92, 0.0, 1.0, "stone"], lawn = [3.4, 3.4, 0.96, 0.0, 1.0, "dirt"], boards = [2.2, 2.2, 0.48, 0.0, 0.7, "wood"], plaster = [3.0, 3.0, 0.86, 0.0, 0.7, "wood"], brick = [1.8, 1.35, 0.88, 0.0, 1.0, "stone"], tiles = [1.8, 1.8, 0.34, 0.0, 0.5, "stone"]}
class Pile:
	var p := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
	func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, nn: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, lo: Color, hi: Color) -> void:      # a b at the bottom, then round
		var k := p.size(); var tan := (b - a).normalized()
		for q: Array in [[a, ua, lo], [b, ub, lo], [cc, uc, hi], [d, ud, hi]]: p.append(q[0]); uv.append(q[1]); c.append(q[2]); n.append(nn); t.append_array([tan.x, tan.y, tan.z, 1.0])
		i.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
var piles := {}
var bodies := {}
var skirt := Pile.new()
var luck := RandomNumberGenerator.new()
var wet := false                # built for a night when it rains
var calm := false               # and has stopped raining
var grid := 0.0                 # over 0: one mesh for each patch this wide, so each gets the lamps around it and no others
var here := Vector3.ZERO
func pile(skin: String) -> Pile:
	var key := skin if grid <= 0.0 else "%s@%d_%d" % [skin, floori(here.x / grid), floori(here.z / grid)]
	if not piles.has(key): piles[key] = Pile.new()
	return piles[key]
func solid(kind: String, shape: Shape3D, at: Transform3D) -> void:
	if not bodies.has(kind): var b := StaticBody3D.new(); b.collision_layer = LAYER; b.collision_mask = 0; b.set_meta("kind", kind); add_child(b); bodies[kind] = b
	var s := CollisionShape3D.new(); s.shape = shape; s.transform = at; bodies[kind].add_child(s)
# mid is the middle of the box; how = {yaw, solid, low (dark at the foot), turn (grain sideways), roll}
func box(skin: String, mid: Vector3, size: Vector3, tint := Color.WHITE, how := {}) -> void:
	var b := Basis.from_euler(Vector3(how.get("pitch", 0.0), how.get("yaw", 0.0), how.get("roll", 0.0))); var h := size * 0.5; here = mid; var q := pile(skin); var su: float = SKIN[skin][0]; var sv: float = SKIN[skin][1]; var shift := Vector2(luck.randi() % 4 * 0.25 if skin == "ply" else luck.randf(), 0.0 if skin == "ply" else luck.randf())
	if how.get("fit", false) and skin != "ply": shift = Vector2.ZERO
	var foot: bool = how.get("low", mid.y - h.y < 0.06); var dim: float = how.get("shade", 1.0); var top := Color(tint, dim); var even: bool = how.get("world", false)
	for f: Array in [[Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(-1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, 0, 1), Vector3(-1, 0, 0)], [Vector3(0, 0, -1), Vector3(1, 0, 0)]]:
		var r: Vector3 = f[0]; var nn: Vector3 = f[1]; var hw := absf(r.dot(h)); var hd := absf(nn.dot(h)); var o := mid + b * (nn * hd); var x := b * r * hw; var rows := [-h.y, h.y]; var w := hw * 2.0 / su
		if foot and size.y > 0.5: rows = [-h.y, -h.y + minf(0.45, size.y * 0.5), h.y]
		for k in rows.size() - 1:
			var y0: float = rows[k]; var y1: float = rows[k + 1]; var lo := Color(tint * 0.52, 0.35 * dim) if foot and k == 0 else top; var v0 := (h.y - y0) / sv; var v1 := (h.y - y1) / sv
			var u := [Vector2(0, v0), Vector2(w, v0), Vector2(w, v1), Vector2(0, v1)]
			if even: var u0 := (o - x).dot(b * r) / su; v0 = -(mid.y + y0) / sv; v1 = -(mid.y + y1) / sv; u = [Vector2(u0, v0), Vector2(u0 + w, v0), Vector2(u0 + w, v1), Vector2(u0, v1)]
			else: for j in 4: u[j] = (Vector2(u[j].y, u[j].x) if how.get("turn", false) else u[j]) + shift
			q.quad(o - x + b.y * y0, o + x + b.y * y0, o + x + b.y * y1, o - x + b.y * y1, b * nn, u[0], u[1], u[2], u[3], lo, top)
	var o2 := mid + b.y * h.y; var bx := b.x * h.x; var bz := b.z * h.z; var tw := size.x / su; var td := size.z / sv; if even: shift = Vector2(o2.x - h.x, o2.z - h.z) / su
	q.quad(o2 - bx + bz, o2 + bx + bz, o2 + bx - bz, o2 - bx - bz, b.y, shift + Vector2(0, td), shift + Vector2(tw, td), shift + Vector2(tw, 0), shift, top, top)
	if mid.y - h.y > 0.3: o2 = mid - b.y * h.y; q.quad(o2 - bx - bz, o2 + bx - bz, o2 + bx + bz, o2 - bx + bz, -b.y, shift, shift + Vector2(tw, 0), shift + Vector2(tw, td), shift + Vector2(0, td), Color(tint * 0.8, 0.6), Color(tint * 0.8, 0.6))
	if how.get("solid", true): var s := BoxShape3D.new(); s.size = size; solid(how.get("kind", SKIN[skin][5]), s, Transform3D(b, mid))
	if foot and how.get("skirt", true): shade(Vector2(mid.x, mid.z), Vector2(h.x, h.z), how.get("yaw", 0.0), minf(0.7, 0.16 + size.y * 0.30))
func shade(at: Vector2, half: Vector2, yaw: float, reach: float) -> void:      # the dark that gathers where a thing meets the ground
	var b := Basis(Vector3.UP, yaw); var o := Vector3(at.x, 0.012, at.y); var a := Color(0, 0, 0, 0.62); var z := Color(0, 0, 0, 0.0)
	for f: Array in [[Vector3(1, 0, 0), Vector3(0, 0, 1), half.x, half.y], [Vector3(-1, 0, 0), Vector3(0, 0, -1), half.x, half.y], [Vector3(0, 0, 1), Vector3(-1, 0, 0), half.y, half.x], [Vector3(0, 0, -1), Vector3(1, 0, 0), half.y, half.x]]:
		var r: Vector3 = b * f[0]; var n: Vector3 = b * f[1]; var i0: Vector3 = o + n * f[3] - r * f[2]; var i1: Vector3 = o + n * f[3] + r * f[2]
		skirt.quad(i0 + n * reach - r * reach * 0.6, i1 + n * reach + r * reach * 0.6, i1, i0, Vector3.UP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, z, a)
func lathe(skin: String, at: Transform3D, shape: Array, seg: int, tint: Color, foot := true) -> void:      # shape: [radius, height, shade]
	here = at.origin; var q := pile(skin); var k := q.p.size(); var m := shape.size(); var su: float = SKIN[skin][0]; var sv: float = SKIN[skin][1]; var ring: float = shape.reduce(func (a: float, s: Array) -> float: return maxf(a, s[0]), 0.0) * TAU; var rep := maxf(1.0, roundf(ring / su)); var off := luck.randf()
	for j in m:
		var d: Vector2 = Vector2(shape[mini(j + 1, m - 1)][1] - shape[maxi(j - 1, 0)][1], shape[maxi(j - 1, 0)][0] - shape[mini(j + 1, m - 1)][0]).normalized()
		for s in seg + 1:
			var a := TAU * s / seg; var o := Vector3(cos(a), 0, sin(a)); q.p.append(at * (o * shape[j][0] + Vector3(0, shape[j][1], 0))); q.n.append((at.basis * (o * d.x + Vector3(0, d.y, 0))).normalized()); var tn := at.basis * Vector3(-sin(a), 0, cos(a)); q.t.append_array([tn.x, tn.y, tn.z, 1.0])
			q.uv.append(Vector2(rep * s / seg + off, -float(shape[j][1]) / sv)); var dim: float = shape[j][2] * (0.6 if foot and j == 0 else 1.0); q.c.append(Color(tint * dim, 0.4 if foot and j == 0 else 1.0))
	for j in m - 1: for s in seg: var a0 := k + j * (seg + 1) + s; var b0 := a0 + seg + 1; q.i.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
func barrel(at: Vector3, tint: Color) -> void:
	lathe("paint", Transform3D(Basis(Vector3.UP, luck.randf() * TAU), at), [[0.285, 0, 1], [0.292, 0.02, 0.9], [0.285, 0.05, 1], [0.285, 0.28, 1], [0.300, 0.30, 1.1], [0.285, 0.32, 0.8], [0.285, 0.57, 1], [0.300, 0.59, 1.1], [0.285, 0.61, 0.8], [0.285, 0.85, 1], [0.296, 0.87, 1.1], [0.292, 0.89, 1], [0.270, 0.885, 0.7], [0.265, 0.862, 0.5], [0.0, 0.862, 0.9]], 20, tint)
	var s := CylinderShape3D.new(); s.radius = 0.29; s.height = 0.89; solid("steel", s, Transform3D(Basis(), at + Vector3(0, 0.445, 0))); shade(Vector2(at.x, at.z), Vector2(0.20, 0.20), luck.randf(), 0.34)
func tire(at: Vector3, tilt := Basis()) -> void:
	var ring := []
	for q: Array in [[0.18, 0.03, 0.6], [0.24, 0.0, 0.9], [0.31, 0.015, 1.0], [0.335, 0.05, 1.1], [0.335, 0.15, 1.1], [0.31, 0.185, 1.0], [0.24, 0.20, 0.9], [0.18, 0.17, 0.6], [0.17, 0.10, 0.4]]: ring.append(q)
	lathe("bag", Transform3D(tilt, at), ring, 18, Color(0.075, 0.075, 0.08), at.y < 0.05)
func bag(at: Vector3, yaw: float, tint: Color) -> void:
	here = at; var q := pile("bag"); var k := q.p.size(); var b := Basis(Vector3.UP, yaw); var half := Vector3(0.275, 0.085, 0.165); var sx := 9; var sy := 7; var sag := luck.randf_range(0.9, 1.08)
	for j in sy + 1:
		var v := PI * j / sy; for i in sx * 2 + 1:
			var a := PI * i / sx; var n := Vector3(cos(a) * sin(v), cos(v), sin(a) * sin(v)); var s := Vector3(signf(n.x) * pow(absf(n.x), 0.42), signf(n.y) * pow(absf(n.y), 0.62), signf(n.z) * pow(absf(n.z), 0.55)); var pinch := 1.0 - 0.18 * pow(absf(s.x), 6.0); var pt := Vector3(s.x * half.x * sag, s.y * half.y * pinch, s.z * half.z * pinch); q.p.append(at + b * pt); var nn := (b * Vector3(n.x * 0.7, n.y * 1.3, n.z)).normalized(); q.n.append(nn); var tn := b.x; q.t.append_array([tn.x, tn.y, tn.z, 1.0]); q.uv.append(Vector2(pt.x, pt.z + pt.y) / 0.55 + Vector2(yaw, at.x)); var dim := 0.55 + 0.45 * smoothstep(-0.7, 0.5, n.y); q.c.append(Color(tint * dim, 0.3 + 0.7 * dim))
	var row := sx * 2 + 1
	for j in sy: for i in sx * 2: var a0 := k + j * row + i; q.i.append_array([a0, a0 + row, a0 + 1, a0 + 1, a0 + row, a0 + row + 1])
func bags(from: Vector2, to: Vector2, rows: int) -> void:
	var d := to - from; var n := maxi(1, int(roundf(d.length() / 0.50))); var yaw := -d.angle(); var dir := d / n
	for r in rows: for i in (n if r % 2 == 0 else n - 1): var p := from + dir * (i + (0.5 if r % 2 == 0 else 1.0)); bag(Vector3(p.x + luck.randf_range(-0.012, 0.012), 0.078 + r * 0.142, p.y + luck.randf_range(-0.02, 0.02)), yaw + luck.randf_range(-0.07, 0.07), Color(1, 0.97, 0.90) * luck.randf_range(0.82, 1.06))
	var s := BoxShape3D.new(); s.size = Vector3(d.length(), rows * 0.142 + 0.02, 0.34); var m := (from + to) * 0.5; solid("bag", s, Transform3D(Basis(Vector3.UP, yaw), Vector3(m.x, s.size.y * 0.5, m.y))); shade(m, Vector2(d.length() * 0.5, 0.12), yaw, 0.4)
func container(at: Vector3, yaw: float, tint: Color, long := 6.06) -> void:      # at: the middle of its floor
	var b := Basis(Vector3.UP, yaw); var h := 2.59; var w := 2.44; box("ribs", at + Vector3(0, h * 0.5, 0), Vector3(long - 0.10, h - 0.12, w - 0.08), tint, {yaw = yaw}); var dark := tint * 0.78
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]: box("paint", at + b * Vector3(x * (long * 0.5 - 0.08), h * 0.5, z * (w * 0.5 - 0.08)), Vector3(0.16, h, 0.16), dark, {yaw = yaw, solid = false, skirt = false})
		for y: float in [0.08, h - 0.07]: box("paint", at + b * Vector3(x * (long * 0.5 - 0.06), y, 0), Vector3(0.12, 0.14, w), dark, {yaw = yaw, solid = false, skirt = false, low = false})
		for z: float in [-0.55, -0.18, 0.18, 0.55]: box("paint", at + b * Vector3(long * 0.5 + 0.0, h * 0.5, z * w * 0.5), Vector3(0.05, h - 0.3, 0.05), Color(0.55, 0.55, 0.55), {yaw = yaw, solid = false, skirt = false, low = false}) if x > 0 else null
	for z: float in [-1.0, 1.0]: for y: float in [0.08, h - 0.07]: box("paint", at + b * Vector3(0, y, z * (w * 0.5 - 0.06)), Vector3(long, 0.14, 0.12), dark, {yaw = yaw, solid = false, skirt = false, low = false})
func crate(at: Vector3, size: Vector3, yaw := 0.0, tint := Color(0.92, 0.88, 0.80)) -> void:
	box("ply", at + Vector3(0, size.y * 0.5, 0), size, tint, {yaw = yaw, fit = true}); var b := Basis(Vector3.UP, yaw); var e := 0.045
	for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: box("ply", at + b * Vector3(x * (size.x * 0.5 - 0.03), size.y * 0.5, z * (size.z * 0.5 - 0.03)), Vector3(0.10, size.y + 0.01, 0.10), tint * 0.86, {yaw = yaw, solid = false, skirt = false})
	for y: float in [e + 0.01, size.y - e]:
		for z: float in [-1.0, 1.0]: box("ply", at + b * Vector3(0, y, z * (size.z * 0.5 - 0.03)), Vector3(size.x + 0.02, 0.09, 0.10), tint * 0.90, {yaw = yaw, solid = false, skirt = false, turn = true, low = false})
		for x: float in [-1.0, 1.0]: box("ply", at + b * Vector3(x * (size.x * 0.5 - 0.03), y, 0), Vector3(0.10, 0.09, size.z + 0.02), tint * 0.90, {yaw = yaw, solid = false, skirt = false, turn = true, low = false})
func barrier(at: Vector3, yaw: float, tint := Color(0.98, 0.96, 0.92)) -> void:      # a road block of concrete, two metres long
	here = at; var b := Basis(Vector3.UP, yaw); var q := pile("concrete"); var side := [[0.30, 0.0], [0.30, 0.08], [0.15, 0.33], [0.10, 0.82], [0.07, 0.85]]
	for z: float in [1.0, -1.0]:
		for k in side.size() - 1:
			var a: Array = side[k]; var c: Array = side[k + 1]; var x := b.x * z; var n := b.z * z; var up := Vector3(0, 1, 0); var nn: Vector3 = (n * (c[1] - a[1]) + up * (a[0] - c[0])).normalized(); var lo := Color(tint * (0.5 if k == 0 else 1.0), 0.4 if k == 0 else 1.0)
			q.quad(at - x + n * a[0] + up * a[1], at + x + n * a[0] + up * a[1], at + x + n * c[0] + up * c[1], at - x + n * c[0] + up * c[1], nn, Vector2(0.1, 0.9 - a[1] / 4.0), Vector2(0.4, 0.9 - a[1] / 4.0), Vector2(0.4, 0.9 - c[1] / 4.0), Vector2(0.1, 0.9 - c[1] / 4.0), lo, Color(tint, 1))
	for x: float in [1.0, -1.0]:
		for k in side.size() - 1: var a: Array = side[k]; var c: Array = side[k + 1]; var o := at + b.x * x; var n := b.z * -x; q.quad(o - n * a[0] + Vector3(0, a[1], 0), o + n * a[0] + Vector3(0, a[1], 0), o + n * c[0] + Vector3(0, c[1], 0), o - n * c[0] + Vector3(0, c[1], 0), b.x * x, Vector2(0.1, 0.8), Vector2(0.25, 0.8), Vector2(0.25, 0.7), Vector2(0.1, 0.7), Color(tint, 1), Color(tint, 1))
	var t := at + Vector3(0, 0.85, 0); q.quad(t - b.x + b.z * 0.07, t + b.x + b.z * 0.07, t + b.x - b.z * 0.07, t - b.x - b.z * 0.07, Vector3.UP, Vector2(0.1, 0.1), Vector2(0.6, 0.1), Vector2(0.6, 0.05), Vector2(0.1, 0.05), Color(tint, 1), Color(tint, 1))
	var s := BoxShape3D.new(); s.size = Vector3(2.0, 0.85, 0.36); solid("stone", s, Transform3D(b, at + Vector3(0, 0.425, 0))); shade(Vector2(at.x, at.z), Vector2(1.0, 0.28), yaw, 0.4)
static func bake(q: Pile) -> ArrayMesh:
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = q.p; arr[Mesh.ARRAY_NORMAL] = q.n; arr[Mesh.ARRAY_TANGENT] = q.t; arr[Mesh.ARRAY_TEX_UV] = q.uv; arr[Mesh.ARRAY_COLOR] = q.c; arr[Mesh.ARRAY_INDEX] = q.i
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
static var mats := {}
static func skin_of(skin: String, ground := 0.0, rain := false, calm := false) -> ShaderMaterial:
	var key := skin + str(ground) + str(rain) + str(calm)
	if not mats.has(key):
		var m := ShaderMaterial.new(); m.shader = preload("shaders/wet.gdshader") if rain else preload("shaders/wall.gdshader"); var s: Array = SKIN[skin]; m.set_shader_parameter("pic", Kit.picture(skin)); m.set_shader_parameter("dents", Kit.picture(skin + "_n")); m.set_shader_parameter("grain", Kit.picture("grain")); m.set_shader_parameter("rough", s[2]); m.set_shader_parameter("metal", s[3]); m.set_shader_parameter("deep", s[4]); m.set_shader_parameter("far", ground); if calm: m.set_shader_parameter("calm" if rain else "roof", 1.0 if rain else 0.62)
		mats[key] = m
	return mats[key]
func finish() -> void:
	for skin: String in piles: var m := MeshInstance3D.new(); m.mesh = bake(piles[skin]); m.material_override = skin_of(skin.get_slice("@", 0), 0.0, wet and not skin.ends_with("~"), calm); add_child(m)
	piles.clear()
	if skirt.p.size() > 0:
		var m := MeshInstance3D.new(); m.mesh = bake(skirt); var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.vertex_color_use_as_albedo = true; k.cull_mode = BaseMaterial3D.CULL_DISABLED; k.render_priority = -1; m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); skirt = Pile.new()
func sign_(text: String, at: Vector3, yaw: float, size := 0.36, tone := Color("17181c"), board := Color.TRANSPARENT) -> void:
	var b := Basis(Vector3.UP, yaw)
	if board.a > 0: box("paint", at, Vector3(text.length() * size * 0.52 + 0.22, size * 1.25, 0.03), board, {yaw = yaw, low = false, skirt = false})
	var l := Label3D.new(); l.text = text; l.font = Kit.bold(); l.font_size = 96; l.pixel_size = size / 96.0; l.modulate = tone; l.outline_size = 0; l.shaded = true; l.double_sided = false; l.position = at + b * Vector3(0, 0, 0.018); l.rotation.y = yaw; l.alpha_cut = Label3D.ALPHA_CUT_DISCARD; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; add_child(l)
