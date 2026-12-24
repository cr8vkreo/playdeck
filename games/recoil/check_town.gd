extends SceneTree
# PART=ways works out where feet can go and writes town/ways.json; PART=town walks it.
var bad := 0
func say(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("BAD  ", what)
	elif OS.get_environment("LOUD") != "": print("ok   ", what)
func _initialize() -> void: go()
func go() -> void:
	var t: Node3D = load("res://town.gd").new(); root.add_child(t); t.build(); await process_frame; await physics_frame
	match OS.get_environment("PART"):
		"ways": ways(t)
		_: await walk(t)
	print("BAD ", bad); quit(1 if bad else 0)
func ways(t: Node3D) -> void:
	var n := NavigationMesh.new(); t.settings(n); var src := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(n, src, t); var t0 := Time.get_ticks_msec(); NavigationServer3D.bake_from_source_geometry_data(n, src)
	# only what hangs together with the street counts: no islands on roofs and cars
	var v := n.vertices; var by := {}; var polys: Array = []; for i in n.get_polygon_count(): polys.append(Array(n.get_polygon(i)))
	for i in polys.size(): for a in polys[i].size(): var p: int = polys[i][a]; var q: int = polys[i][(a + 1) % polys[i].size()]; var k := "%d_%d" % [mini(p, q), maxi(p, q)]; by[k] = by.get(k, []) + [i]
	var next := {}; for k: String in by: for i: int in by[k]: next[i] = next.get(i, []) + by[k]
	var seen := {}; var best := {}
	for i in polys.size():
		if seen.has(i): continue
		var part := {i = 1}; part.clear(); part[i] = 1; var todo := [i]
		while todo: for j: int in next.get(todo.pop_back(), []): if not part.has(j): part[j] = 1; todo.append(j)
		for j: int in part: seen[j] = 1
		if part.size() > best.size(): best = part
	var used := {}; var vs := []; var ps := []
	for i: int in best:
		var o := []; for p: int in polys[i]: if not used.has(p): used[p] = used.size(); vs.append_array([snappedf(v[p].x, 0.01), snappedf(v[p].y, 0.01), snappedf(v[p].z, 0.01)])
		for p: int in polys[i]: o.append(used[p])
		ps.append(o)
	var s := JSON.stringify({v = vs, p = ps}); var f := FileAccess.open("res://town/ways.json", FileAccess.WRITE); f.store_string(s); f.close(); print("baked in ", Time.get_ticks_msec() - t0, " ms: ", polys.size(), " pieces, ", best.size(), " joined, ", s.length(), " bytes")
func walk(t: Node3D) -> void:
	for i in 4: await physics_frame
	var map: RID = t.map; NavigationServer3D.map_force_update(map); var from: Vector3 = t.START[0][2]; var to: Array = []
	for q: Array in t.START: to.append_array(q)
	to.append_array(t.ELSE); for q: Array in t.posts: to.append(q[0])
	var space: PhysicsDirectSpaceState3D = t.get_world_3d().direct_space_state; var cap := CapsuleShape3D.new(); cap.radius = 0.32; cap.height = 1.76
	for p: Vector3 in to:
		var path := NavigationServer3D.map_get_path(map, from, p, true); var end: Vector3 = path[-1] if path.size() else Vector3.INF; var off := Vector2(end.x - p.x, end.z - p.z).length(); say(off < 0.6 and absf(end.y - p.y) < 0.35, "reach %s, ends at %s" % [p, end])
		if path.size() < 2: continue
		# the whole way: is there room to stand all along it?
		var stuck := 0; var where := Vector3.ZERO
		for i in path.size() - 1:
			var L := path[i].distance_to(path[i + 1]); for k in int(L / 0.25) + 1:
				var c := path[i].move_toward(path[i + 1], k * 0.25); var r := PhysicsRayQueryParameters3D.create(c + Vector3(0, 0.7, 0), c - Vector3(0, 0.7, 0), 16); var h := space.intersect_ray(r); if h.is_empty(): stuck += 1; where = c; continue
				var q := PhysicsShapeQueryParameters3D.new(); q.shape = cap; q.transform = Transform3D(Basis(), h.position + Vector3(0, 0.88 + 0.16, 0)); q.collision_mask = 16; if space.intersect_shape(q, 1).size(): stuck += 1; where = c
		say(stuck < 3, "room on the way to %s: %d stuck, near %s" % [p, stuck, where])
