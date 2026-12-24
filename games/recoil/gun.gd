extends Node3D
# A weapon as tools/recoil made it: every moving part is a node of its own.
const PAINT := preload("shaders/gun.gdshader")
const Kit := preload("kit.gd")
const LENS := preload("shaders/lens.gdshader")
static var kept := {}
var id := ""
var parts := {}                 # name -> Node3D standing at the part's own pivot
var home := {}
var points := {}
var paint := ShaderMaterial.new()
var lens := ShaderMaterial.new()

static func read(path: String) -> Dictionary:
	if kept.has(path): return kept[path]
	var f := FileAccess.open(path, FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line())
	var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE); var out := {parts = {}, points = {}, name = head.name}
	for k: String in head.points: out.points[k] = Vector3(head.points[k][0], head.points[k][1], head.points[k][2])
	for part: String in head.parts:
		var d: Dictionary = head.parts[part]; var n := int(d.n); var lo := Vector3(d.lo[0], d.lo[1], d.lo[2]); var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo
		var p := PackedVector3Array(); p.resize(n); var nn := PackedVector3Array(); nn.resize(n); var c := PackedColorArray(); c.resize(n); var a := int(d.p[0]); var q := int(d.nn[0]); var s := int(d.c[0])
		for k in n:
			p[k] = lo + span * Vector3(b.decode_u16(a + k * 6), b.decode_u16(a + k * 6 + 2), b.decode_u16(a + k * 6 + 4)) / 65535.0
			nn[k] = Vector3(b.decode_s8(q + k * 3), b.decode_s8(q + k * 3 + 1), b.decode_s8(q + k * 3 + 2)).normalized(); c[k] = Color8(b[s + k * 4], b[s + k * 4 + 1], b[s + k * 4 + 2], b[s + k * 4 + 3] if b[s + k * 4 + 3] else 255)
		var idx := PackedInt32Array(); idx.resize(int(d.f[1])); a = int(d.f[0])
		for k in idx.size(): idx[k] = b.decode_u16(a + k * 2)
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = p; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); out.parts[part] = {mesh = m, at = Vector3(d.at[0], d.at[1], d.at[2])}
	kept[path] = out
	return out

func build(which: String, look: Dictionary = {}) -> void:
	id = which; var it := read("res://guns/" + which + ".txt"); points = it.points; paint.shader = PAINT; paint.set_shader_parameter("grain", Kit.picture("grain")); lens.shader = LENS
	for k: String in look: paint.set_shader_parameter(k, look[k])
	if points.has("muzzle"): paint.set_shader_parameter("muzzle", points.muzzle.z)
	for part: String in it.parts:
		var m := MeshInstance3D.new(); m.mesh = it.parts[part].mesh; m.position = it.parts[part].at; m.material_override = lens if part == "glass" else paint; add_child(m); parts[part] = m; home[part] = m.position
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part == "glass": m.sorting_offset = 1.0
