extends SceneTree
# godot --headless --path app -s tools/art/emblem.gd -- in.json out.res
func _initialize():
	var a := OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	for v in d.pos: pos.append(Vector3(v[0], v[1], v[2]))
	for v in d.nor: nor.append(Vector3(v[0], v[1], v[2]))
	for v in d.col: col.append(Color(v[0], v[1], v[2]))
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	print(ResourceSaver.save(m, a[1], ResourceSaver.FLAG_COMPRESS))
	quit()
