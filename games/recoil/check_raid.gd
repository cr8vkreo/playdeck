extends "check_town.gd"
# PART=ways works out where feet can go in Halcyon Yard and writes raid/ways.json.
func go() -> void:
	var t: Node3D = load("res://raid.gd").new(); root.add_child(t); t.build(); await process_frame; await physics_frame
	if OS.get_environment("PART") == "ways": t.set_door(true); t.set_mast(true); t.set_train(60.0); t.set_slab(false); await physics_frame; ways(t)
	print("BAD ", bad); quit(1 if bad else 0)
func ways(t: Node3D) -> void:
	var n := NavigationMesh.new(); t.settings(n); n.filter_baking_aabb = AABB(Vector3(-2, -1, -164), Vector3(38, 4, 230)); var src := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(n, src, t); NavigationServer3D.bake_from_source_geometry_data(n, src)
	var v := n.vertices; var used := {}; var vs := []; var ps := []; var kept := 0
	for i in n.get_polygon_count():
		var p: Array = Array(n.get_polygon(i)); var y: float = p.reduce(func (m: float, k: int) -> float: return m + v[k].y, 0.0) / p.size(); var c: Vector3 = v[p[0]]
		if y > 0.35 and not (c.x > 24.5 and c.z < 1.0 and c.z > -23.0) and not (c.z < -119.0): continue      # nobody walks on top of the wagons
		if y > 1.6: continue
		var o := []; for k: int in p: if not used.has(k): used[k] = used.size(); vs.append_array([snappedf(v[k].x, 0.01), snappedf(v[k].y, 0.01), snappedf(v[k].z, 0.01)])
		for k: int in p: o.append(used[k])
		ps.append(o); kept += 1
	var s := JSON.stringify({v = vs, p = ps}); var f := FileAccess.open("res://raid/ways.json", FileAccess.WRITE); f.store_string(s); f.close(); print("baked: ", n.get_polygon_count(), " pieces, ", kept, " kept, ", s.length(), " bytes")
