extends RefCounted
# Puts small things together into one mesh. Every corner knows its colour and what it is made of.
const FELT := 0; const PLASTIC := 1; const METAL := 2; const CARD := 3; const GLOW := 4; const THREAD := 5
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var m := PackedVector2Array(); var idx := PackedInt32Array()
static var _noise: ImageTexture
static func noise() -> ImageTexture:
	if _noise == null:
		# Two kinds of fluff: soft in red, sharp dots in green.
		var a := FastNoiseLite.new(); a.frequency = 0.035; a.fractal_octaves = 4; a.seed = 3; var b := FastNoiseLite.new(); b.frequency = 0.16; b.fractal_type = FastNoiseLite.FRACTAL_NONE; b.seed = 9; var p := a.get_seamless_image(256, 256); var q := b.get_seamless_image(256, 256); var o := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256: for x in 256: o.set_pixel(x, y, Color(p.get_pixel(x, y).r, q.get_pixel(x, y).r, 0.0))
		o.generate_mipmaps(); _noise = ImageTexture.create_from_image(o)
	return _noise
static func stuff() -> ShaderMaterial: var s := ShaderMaterial.new(); s.shader = preload("stuff.gdshader"); s.set_shader_parameter("noise", noise()); return s
func add(mesh: Mesh, t: Transform3D, col: Color, kind := FELT) -> Variant:
	var a: Array = mesh.surface_get_arrays(0) if mesh is ArrayMesh else (mesh as PrimitiveMesh).get_mesh_arrays(); var from := v.size(); var b := t.basis.inverse().transposed()
	for q: Vector3 in a[Mesh.ARRAY_VERTEX]: v.append(t * q); c.append(col); m.append(Vector2(kind, 0))
	for q: Vector3 in a[Mesh.ARRAY_NORMAL]: n.append((b * q).normalized())
	if a[Mesh.ARRAY_INDEX] == null: for i in v.size() - from: idx.append(from + i)
	else:
		var flip := t.basis.determinant() < 0.0; var q: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, q.size(), 3): idx.append(from + q[i]); idx.append(from + q[i + (2 if flip else 1)]); idx.append(from + q[i + (1 if flip else 2)])
	return self
func done() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV2] = m; a[Mesh.ARRAY_INDEX] = idx; var o := ArrayMesh.new(); if v.size() > 0: o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return o
static func at(p: Vector3, size := Vector3.ONE, turn := Vector3.ZERO) -> Transform3D: return Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), p)
static func ball(r := 0.5, k := 14) -> Mesh: var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = k; s.rings = k / 2; return s
static func rod(r0: float, r1: float, h: float, k := 20) -> Mesh: var s := CylinderMesh.new(); s.bottom_radius = r0; s.top_radius = r1; s.height = h; s.radial_segments = k; s.rings = 1; return s
static func hoop(inner: float, outer: float, k := 24) -> Mesh: var s := TorusMesh.new(); s.inner_radius = inner; s.outer_radius = outer; s.rings = k; s.ring_segments = 10; return s
static func pill(r: float, h: float) -> Mesh: var s := CapsuleMesh.new(); s.radius = r; s.height = h; s.radial_segments = 14; s.rings = 5; return s
# A box with soft edges.
static func block(size: Vector3, r := 0.06, k := 3) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); var vs := PackedVector3Array(); var ns := PackedVector3Array(); var ix := PackedInt32Array(); var core := size * 0.5 - Vector3.ONE * r; var steps := k * 2 + 2; var pts: Array = []
	for i in steps: pts.append(-1.0 + 2.0 * i / (k * 2.0) if i <= k else -1.0 + 2.0 * (i - 1.0) / (k * 2.0))
	for f in 6:
		var from := vs.size(); var ax := f / 2; var s := 1.0 if f % 2 == 0 else -1.0
		for i in steps:
			for j in steps:
				var q := Vector3.ZERO; q[ax] = s; q[(ax + 1) % 3] = pts[i]; q[(ax + 2) % 3] = pts[j]; var e := Vector3.ZERO; e[ax] = s; e[(ax + 1) % 3] = -1.0 if i <= k else 1.0; e[(ax + 2) % 3] = -1.0 if j <= k else 1.0
				# From the corner of the core outwards.
				var d := Vector3.ZERO; d[ax] = s; d[(ax + 1) % 3] = tan(pts[i] * PI / 4.0); d[(ax + 2) % 3] = tan(pts[j] * PI / 4.0)
				d = d.normalized(); vs.append(Vector3(core.x * e.x, core.y * e.y, core.z * e.z) + d * r); ns.append(d)
		for i in steps - 1: for j in steps - 1:
			var p := from + i * steps + j; var o := [p, p + steps, p + 1, p + 1, p + steps, p + steps + 1] if s < 0.0 else [p, p + 1, p + steps, p + 1, p + steps + 1, p + steps]
			for z: int in o: ix.append(z)
	a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; a[Mesh.ARRAY_INDEX] = ix; var m_ := ArrayMesh.new(); m_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m_
# A flat shape cut out of felt, a little thick.
static func cut(line: PackedVector2Array, thick := 0.1) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(line): line.reverse()
	var a := []; a.resize(Mesh.ARRAY_MAX); var vs := PackedVector3Array(); var ns := PackedVector3Array(); var ix := PackedInt32Array(); var tri := Geometry2D.triangulate_polygon(line); var k := line.size()
	for q: Vector2 in line: vs.append(Vector3(q.x, q.y, thick)); ns.append(Vector3(0, 0, 1))
	for i in range(0, tri.size(), 3): ix.append(tri[i]); ix.append(tri[i + 2]); ix.append(tri[i + 1])
	# Whichever way round it came out, the front has to look at us.
	if tri.size() >= 3: var p := line[tri[0]]; var q := line[tri[1]]; var r := line[tri[2]]; if (q - p).cross(r - p) < 0.0: ix.clear(); ix.append_array(tri)
	for i in k:
		var p := line[i]; var q := line[(i + 1) % k]; var d := (q - p).normalized(); var o := Vector3(d.y, -d.x, 0.0); var f := vs.size()
		for z: Array in [[p, thick], [q, thick], [p, 0.0], [q, 0.0]]: vs.append(Vector3(z[0].x, z[0].y, z[1])); ns.append(o)
		for z: int in [f, f + 1, f + 2, f + 1, f + 3, f + 2]: ix.append(z)
	a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; a[Mesh.ARRAY_INDEX] = ix; var m_ := ArrayMesh.new(); m_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m_
