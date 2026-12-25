extends "check_town.gd"
# PART=ways works out where feet can go on the pier and writes pier/ways.json; without it: every room, stand, window and climb can be reached.
func go() -> void:
	var t: Node3D = load("res://pier.gd").new(); root.add_child(t); t.build(); await process_frame; await physics_frame
	for i in t.gates.size(): t.open_gate(i)
	await physics_frame; await physics_frame
	if OS.get_environment("PART") == "ways": ways(t)
	else: await look(t)
	print("BAD ", bad); quit(1 if bad else 0)
func ways(t: Node3D) -> void:
	var n := NavigationMesh.new(); t.settings(n); n.geometry_collision_mask = 16 | 64; n.filter_baking_aabb = AABB(Vector3(-17, -1, -78), Vector3(34, 4, 104)); var src := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(n, src, t); NavigationServer3D.bake_from_source_geometry_data(n, src)
	var v := n.vertices; var polys: Array = []; var by := {}
	for i in n.get_polygon_count():
		var p: Array = Array(n.get_polygon(i)); var c: Vector3 = p.reduce(func (m: Vector3, k: int) -> Vector3: return m + v[k], Vector3.ZERO) / p.size(); if c.y > 0.95: continue      # nobody walks on counters and tables
		polys.append(p)
	for i in polys.size(): for a in polys[i].size(): var p: int = polys[i][a]; var q: int = polys[i][(a + 1) % polys[i].size()]; var k := "%d_%d" % [mini(p, q), maxi(p, q)]; by[k] = by.get(k, []) + [i]
	var next := {}; for k: String in by: for i: int in by[k]: next[i] = next.get(i, []) + by[k]
	var seen := {}; var best := {}
	for i in polys.size():
		if seen.has(i): continue
		var part := {}; part[i] = 1; var todo := [i]
		while todo: for j: int in next.get(todo.pop_back(), []): if not part.has(j): part[j] = 1; todo.append(j)
		for j: int in part: seen[j] = 1
		if part.size() > best.size(): best = part
	var used := {}; var vs := []; var ps := []
	for i: int in best:
		var o := []; for p: int in polys[i]: if not used.has(p): used[p] = used.size(); vs.append_array([snappedf(v[p].x, 0.01), snappedf(v[p].y, 0.01), snappedf(v[p].z, 0.01)])
		for p: int in polys[i]: o.append(used[p])
		ps.append(o)
	var s := JSON.stringify({v = vs, p = ps}); var f := FileAccess.open("res://pier/ways.json", FileAccess.WRITE); f.store_string(s); f.close(); print("baked: ", polys.size(), " pieces, ", best.size(), " joined, ", s.length(), " bytes")
func look(t: Node3D) -> void:
	for i in 4: await physics_frame
	NavigationServer3D.map_force_update(t.map); var home: Vector3 = t.home(); var to := {}
	for q: Dictionary in t.stands: if q.kind != "gate": to[q.kind + " " + q.id] = q.at
	for q: Dictionary in t.windows: to["window %s %s" % [q.zone, q.at]] = q.at - q.n * 1.0
	for q: Dictionary in t.climbs: to["climb %s %s" % [q.zone, q.at]] = q.at - q.n * 1.0 + (Vector3(1.3, 0, 0) if q.n == Vector3.ZERO else Vector3.ZERO)
	var space: PhysicsDirectSpaceState3D = t.get_world_3d().direct_space_state; var cap := CapsuleShape3D.new(); cap.radius = 0.32; cap.height = 1.76
	for name: String in to:
		var p: Vector3 = to[name]; var path: PackedVector3Array = t.way(home, p); var end: Vector3 = path[-1] if path.size() else Vector3.INF; say(Vector2(end.x - p.x, end.z - p.z).length() < 0.6, "reach %s, ends at %s" % [name, end])
		var back: PackedVector3Array = t.way(p, home); say(back.size() > 1, "back from " + name)
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = cap; q.transform = Transform3D(Basis(), p + Vector3(0, 1.04, 0)); q.collision_mask = 16 | 32; say(space.intersect_shape(q, 1).is_empty(), "room to stand at " + name)
		var stuck := 0; var where := Vector3.ZERO
		for i in path.size() - 1: for k in int(path[i].distance_to(path[i + 1]) / 0.25) + 1: q.transform = Transform3D(Basis(), path[i].move_toward(path[i + 1], k * 0.25) + Vector3(0, 1.10, 0)); if space.intersect_shape(q, 1).size(): stuck += 1; where = path[i].move_toward(path[i + 1], k * 0.25)
		say(stuck < 3, "room on the way to %s: %d stuck, near %s" % [name, stuck, where])
	t.shut_all(); await physics_frame; say(t.way(home, Vector3(-14, 0, -4)).is_empty(), "a shut door shuts"); say(t.reached().size() == 1, "only the arcade at first")
	t.open_gate(0); t.open_gate(2); t.open_gate(4); var r: Dictionary = t.reached(); say(r.has("head") and not r.has("ballroom"), "through the dodgems to the head"); say(t.way(home, Vector3(0, 0, -57)).size() > 3, "a way through the dodgems")
