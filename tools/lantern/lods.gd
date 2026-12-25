extends SceneTree
# Adds lighter versions of every person to their file, for when they stand further
# away or are only seen in the wet street. Run again after the people are built:
#   godot --headless --path games/lantern -s ../../tools/lantern/lods.gd -- people/ren.txt ...
func _initialize() -> void:
	for path in OS.get_cmdline_user_args(): one(path)
	quit()
func one(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_line())
	var size := int(f.get_line())
	var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	f.close()
	var end := b.size()
	for d: Dictionary in head.parts:
		if d.has("lod"): end = mini(end, int(d.lod[0][0]))
	b = b.slice(0, end)
	var told := path.get_file()
	for d: Dictionary in head.parts:
		var n := int(d.n)
		var lo := Vector3(d.lo[0], d.lo[1], d.lo[2])
		var span := Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo
		var p := PackedVector3Array(); p.resize(n)
		var nn := PackedVector3Array(); nn.resize(n)
		var uv := PackedVector2Array(); uv.resize(n)
		for i in n:
			var a := int(d.p[0]) + i * 6
			var q := int(d.nn[0]) + i * 3
			var u := int(d.uv[0]) + i * 4
			p[i] = lo + span * Vector3(b.decode_u16(a), b.decode_u16(a + 2), b.decode_u16(a + 4)) / 65535.0
			nn[i] = Vector3(b.decode_s8(q), b.decode_s8(q + 1), b.decode_s8(q + 2)).normalized()
			uv[i] = Vector2(b.decode_s16(u), b.decode_s16(u + 2)) / 16384.0
		var idx := PackedInt32Array(); idx.resize(int(d.f[1]))
		for i in idx.size(): idx[i] = b.decode_u16(int(d.f[0]) + i * 2)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ImporterMesh.new()
		m.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.generate_lods(60.0, 25.0, [])
		d.erase("lod")
		var lods := []
		var last := idx.size()
		told += "  %s %d" % [d.kind, idx.size() / 3]
		for k in m.get_surface_lod_count(0):
			var li := m.get_surface_lod_indices(0, k)
			if li.size() > last * 0.7 or li.size() < 90 or m.get_surface_lod_size(0, k) > 0.045: continue
			last = li.size()
			var at := b.size()
			b.resize(at + li.size() * 2)
			for i in li.size(): b.encode_u16(at + i * 2, li[i])
			lods.append([at, li.size(), snappedf(m.get_surface_lod_size(0, k), 0.00001)])
			told += " > %d (%.4f)" % [li.size() / 3, m.get_surface_lod_size(0, k)]
		if not lods.is_empty(): d.lod = lods
	print(told)
	var o := FileAccess.open(path, FileAccess.WRITE)
	o.store_line(JSON.stringify(head))
	o.store_line(str(b.size()))
	o.store_string(Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE)))
