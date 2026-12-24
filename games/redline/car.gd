extends Node3D
const Shade := preload("shade.gd")
# One car to look at: body, four wheels that turn, the dark patch under it. Origin on the road, middle between the axles, nose to +z.
const IDS := ["vesper", "mako", "bruiser", "wasp", "halo"]
const PAINTS := ["b3060f", "ff5a0a", "f2b705", "2f9e3a", "0a6e73", "0b4fd6", "1b1464", "6a1fd0", "d6187a", "e9ecef", "8a9099", "15171b"]
const LIVERIES := ["Plain", "Twin stripes", "Slash", "Two tone", "Shards", "Half and half"]
static var kept := {}; 
var id := ""; var info := {}; var mat: ShaderMaterial; var body: MeshInstance3D; var wheels: Array = []; var shadow: MeshInstance3D; var spin := 0.0; var steer := 0.0; var pitch := 0.0; var roll := 0.0; var heave := 0.0; var fine := true; var look := {car = "vesper", paint = 0, livery = 0, mark = 9}
static func read(what: String) -> Dictionary:
	if kept.has(what): return kept[what]
	var f := FileAccess.open("res://cars/%s.txt" % what, FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE); var out := {info = head.info}; out.info.name = head.name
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
	var d := read(id); info = d.info; fine = near; mat = (light_ if light_ else Shade.new()).mat(Shade.CAR, ", cull_disabled"); body = MeshInstance3D.new(); body.mesh = d.body if near else d.far; body.material_override = mat; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(body); wheels.clear()
	for i in 4:
		var w := MeshInstance3D.new(); w.mesh = d.wheel; w.material_override = mat; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w); wheels.append(w)
	paint(l); pose()
func paint(l: Dictionary) -> void:
	look.merge(l, true); mat.set_shader_parameter("paint", lin(PAINTS[look.paint])); mat.set_shader_parameter("mark", lin(PAINTS[look.mark])); mat.set_shader_parameter("livery", look.livery); mat.set_shader_parameter("second", lin("101114") if look.paint != 11 else lin("4a4d52")); mat.set_shader_parameter("metal", 0.25 if look.paint == 9 else 0.65)
static func lin(h: String) -> Vector3: var c := Color(h).srgb_to_linear(); return Vector3(c.r, c.g, c.b)
func pose() -> void:
	body.position.y = heave; body.rotation = Vector3(pitch, 0, roll)
	for i in 4:
		var front := i < 2; var side := 1.0 if i % 2 == 0 else -1.0; var r: float = info.rim[0 if front else 1]; var wide: float = info.tyre[0 if front else 1]; var w: MeshInstance3D = wheels[i]
		w.position = Vector3(side * (info.track[0 if front else 1] - 0.02), r, info.axles[0 if front else 1]); w.basis = Basis(Vector3.UP, (steer if front else 0.0)) * Basis(Vector3.RIGHT, spin) * Basis.from_scale(Vector3(side * wide * 1.05, r, r))
func light(k: String, v: Variant) -> void: mat.set_shader_parameter(k, v)
