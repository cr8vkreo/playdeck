extends RefCounted
# Plain weapons until arms/<name>.glb is there, by the same agreement: grip of the right hand at the origin, blade along +Y, edges to +X and -X, empties Grip2, Base, Tip.
static func make(what: String) -> Node3D: return axe() if what == "axe" else glaive() if what == "glaive" else bow() if what == "bow" else greatsword()
static func bow() -> Node3D:          # grip of the left hand at the origin, limbs along +Y and -Y, shoots towards +Z; the game draws the string from Top to Bottom
	var n := Node3D.new(); var wood := paint(Color("6b4a2c"), 0.6, 0.0); var dark := paint(Color("2b2623"), 0.8, 0.0); var line := [Vector3(0, 0, 0), Vector3(0, 0.12, 0.005), Vector3(0, 0.30, 0.0), Vector3(0, 0.48, -0.05), Vector3(0, 0.62, -0.135), Vector3(0, 0.68, -0.165)]
	for s: float in [1.0, -1.0]:
		for i in line.size() - 1:
			var a: Vector3 = line[i] * Vector3(1, s, 1); var b: Vector3 = line[i + 1] * Vector3(1, s, 1); var g := MeshInstance3D.new(); var c := CylinderMesh.new(); c.bottom_radius = 0.017 - i * 0.0022; c.top_radius = 0.017 - (i + 1) * 0.0022; c.height = a.distance_to(b) + 0.004; c.radial_segments = 8; g.mesh = c; var y := (b - a).normalized(); g.transform = Transform3D(Basis(Vector3.RIGHT, y, Vector3.RIGHT.cross(y)), (a + b) / 2); g.material_override = dark if i == 0 else wood; n.add_child(g)
	for e: Array in [["Top", Vector3(0, 0.665, -0.16)], ["Bottom", Vector3(0, -0.665, -0.16)], ["Rest", Vector3(-0.022, 0.045, 0)]]: var m := Marker3D.new(); m.name = e[0]; m.position = e[1]; n.add_child(m)
	return n
static func arrow() -> Node3D:          # its nock at the origin, flies towards +Y, 0.812 long
	var n := Node3D.new(); var g := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.0045; c.bottom_radius = 0.0045; c.height = 0.76; c.radial_segments = 6; g.mesh = c; g.position.y = 0.38; g.material_override = paint(Color("b08d57"), 0.7, 0.0); n.add_child(g)
	var t := MeshInstance3D.new(); var k := CylinderMesh.new(); k.top_radius = 0.0; k.bottom_radius = 0.011; k.height = 0.06; k.radial_segments = 6; t.mesh = k; t.position.y = 0.782; t.material_override = paint(Color("a9b0b6"), 0.4, 0.9); n.add_child(t)
	for i in 3: var f := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(0.002, 0.11, 0.028); f.mesh = q; f.transform = Transform3D(Basis(Vector3.UP, i * TAU / 3), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0.09, 0.016)); f.material_override = paint(Color("d8d2c2"), 0.9, 0.0); n.add_child(f)
	return n
static func axe() -> Node3D:          # shaft along +Y, its edge to +X
	var n := Node3D.new(); var steel := paint(Color("a9b0b6"), 0.4, 0.9); var wood := paint(Color("5a3f28"), 0.8, 0.0)
	var g := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.016; c.bottom_radius = 0.019; c.height = 1.0; c.radial_segments = 10; g.mesh = c; g.position.y = 0.28; g.material_override = wood; n.add_child(g)
	box(n, Vector3(0.09, 0.11, 0.05), Vector3(0.0, 0.66, 0), steel); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [1.0, -1.0]: for q: Array in [[Vector3(0.03, 0.71, 0.018 * s), Vector3(0.21, 0.82, 0), Vector3(0.03, 0.60, 0.018 * s)], [Vector3(0.03, 0.60, 0.018 * s), Vector3(0.21, 0.82, 0), Vector3(0.235, 0.66, 0)], [Vector3(0.03, 0.60, 0.018 * s), Vector3(0.235, 0.66, 0), Vector3(0.20, 0.48, 0)]]: for v: Vector3 in q: t.add_vertex(v)
	t.generate_normals(); var e := MeshInstance3D.new(); e.mesh = t.commit(); e.material_override = steel; n.add_child(e)
	for m_: Array in [["Grip2", -0.18], ["Base", 0.42], ["Tip", 0.82]]: var m := Marker3D.new(); m.name = m_[0]; m.position.y = m_[1]; n.add_child(m)
	return n
static func glaive() -> Node3D:          # Ithrane's, in the player's size: a hooked pole, 2.1 long
	var n := Node3D.new(); var steel := paint(Color("8e6b32"), 0.4, 0.8); var dark := paint(Color("2a2420"), 0.6, 0.6)
	box(n, Vector3(0.035, 1.50, 0.035), Vector3(0, 0.43, 0), dark); box(n, Vector3(0.11, 0.56, 0.016), Vector3(0.02, 1.42, 0), steel); box(n, Vector3(0.05, 0.14, 0.014), Vector3(0.0, 1.73, 0), steel); box(n, Vector3(0.20, 0.045, 0.02), Vector3(-0.10, 1.20, 0), steel); box(n, Vector3(0.05, 0.14, 0.02), Vector3(-0.19, 1.13, 0), steel)
	for e: Array in [["Grip2", -0.2], ["Base", 0.10], ["Tip", 1.80]]: var m := Marker3D.new(); m.name = e[0]; m.position.y = e[1]; n.add_child(m)
	return n
static func greatsword() -> Node3D:
	var n := Node3D.new(); var steel := paint(Color("b9c0c8"), 0.35, 0.9); var dark := paint(Color("2b2623"), 0.8, 0.0); var brass := paint(Color("8a7748"), 0.5, 0.8)
	var blade := MeshInstance3D.new(); blade.mesh = blade_mesh(0.17, 1.62, 0.055, 0.010); blade.material_override = steel; n.add_child(blade)
	box(n, Vector3(0.36, 0.045, 0.045), Vector3(0, 0.145, 0), brass)
	var g := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.017; c.bottom_radius = 0.019; c.height = 0.46; c.radial_segments = 10; g.mesh = c; g.position.y = -0.095; g.material_override = dark; n.add_child(g)
	var k := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.036; s.height = 0.06; k.mesh = s; k.position.y = -0.345; k.material_override = brass; n.add_child(k)
	for e: Array in [["Grip2", -0.2], ["Base", 0.22], ["Tip", 1.62]]: var m := Marker3D.new(); m.name = e[0]; m.position.y = e[1]; n.add_child(m)
	return n
static func blade_mesh(from: float, to: float, wide: float, thick: float) -> ArrayMesh:          # a flat diamond that runs to a point
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := [[from, wide], [to - 0.22, wide * 0.72], [to, 0.001]]
	for i in 2:
		for q: Array in [[-1, 0, 0, 1], [0, 1, 1, 0], [1, 0, 0, -1], [0, -1, -1, 0]]:
			var a := Vector3(q[0] * rows[i][1], rows[i][0], q[1] * thick); var b := Vector3(q[2] * rows[i][1], rows[i][0], q[3] * thick); var c := Vector3(q[2] * rows[i + 1][1], rows[i + 1][0], q[3] * thick * 0.8); var d := Vector3(q[0] * rows[i + 1][1], rows[i + 1][0], q[1] * thick * 0.8)
			for v: Vector3 in [a, c, b, a, d, c]: t.add_vertex(v)
	t.generate_normals(); return t.commit()
static func box(n: Node3D, size: Vector3, at: Vector3, m: Material) -> void: var i := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; i.mesh = b; i.position = at; i.material_override = m; n.add_child(i)
static func paint(c: Color, rough: float, metal: float) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; m.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
