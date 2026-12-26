extends "res://check_wheelies.gd"
# Karts are solid things: measures the karts you see, on the road, in a full race. TRACK says which one, SEED, LONG.
func go() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	var long := float(OS.get_environment("LONG")) if OS.has_environment("LONG") else 90.0
	await open_()
	g.set_process(false)
	pick("cup")
	choose_()
	pick("pace_", 2)
	if OS.has_environment("TRACK") and OS.get_environment("TRACK") != g.track:
		g.track = OS.get_environment("TRACK")
		g.job = "race"
		g.begin(g.track)
	hands()
	var race = g.show_.race
	var karts: Array = g.show_.karts
	var shape := []
	for i in karts.size():          # wheels and all, the driver not
		var b := AABB()
		var first := true
		var parts: Array = karts[i].frame.find_children("*", "MeshInstance3D", true, false)
		for w: Array in karts[i].wheels: parts += w[0].find_children("*", "MeshInstance3D", true, false)
		for m: MeshInstance3D in parts:
			if karts[i].doll.is_ancestor_of(m) or karts[i].shell == m or m.mesh == null: continue
			var x: AABB = karts[i].global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			b = x if first else b.merge(x)
			first = false
		shape.append(b)
	beside()
	print("shape ", race.racers[0].kart, " ", shape[0])
	var pairs := {}
	var worst := 0.0
	var looks_ := 0
	var hit := 0
	var in_a_row := {}
	var longest := 0
	var t := 0.0
	var told := 0
	while g.mode == "race" and t < long:
		t += 1.0 / 30.0
		g.play(1.0 / 30.0)
		if int(t * 30.0) % 300 == 0: await process_frame
		for i in karts.size(): for j in range(i + 1, karts.size()):
			var a: RefCounted = race.racers[i]
			var b: RefCounted = race.racers[j]
			if a.rescue > 0.0 or b.rescue > 0.0 or a.p.distance_to(b.p) > 4.0: continue
			looks_ += 1
			var deep := overlap(karts[i], shape[i], karts[j], shape[j])
			if deep > 0.08:
				hit += 1
				in_a_row[Vector2i(i, j)] = in_a_row.get(Vector2i(i, j), 0) + 1
				longest = maxi(longest, in_a_row[Vector2i(i, j)])
				if told < 6 and deep > 0.15:
					told += 1
					print("  t %.1f %d and %d in each other %.2f, spin %.1f %.1f size %.2f %.2f air %s %s d %.1f %.1f side %.1f open %s" % [t, i, j, deep, a.spin, b.spin, a.size, b.size, a.air, b.air, a.d, b.d, race.road.side(a.s), race.road.open(a.s)])
			else: in_a_row.erase(Vector2i(i, j))
			worst = maxf(worst, deep)
	print("solid %s: %d looks at karts close together, %d with one in another, worst %.2f m, longest %d pictures" % [g.track, looks_, hit, worst, longest])
	ok(looks_ > 200, "karts were hardly ever close")
	ok(hit <= looks_ * 0.004, "karts in each other")
	ok(worst < 0.35, "a kart deep in another")
	print("WHEELIES solid ALL GOOD" if bad == 0 else "WHEELIES solid HAS %d WRONG" % bad)
	quit()
# How deep two boxes are in each other, whichever way they stand. 0 when there is air between them.
static func overlap(a: Node3D, sa: AABB, b: Node3D, sb: AABB) -> float:
	var A := a.global_transform
	var B := b.global_transform
	var ea := [A.basis.x * sa.size.x * 0.5, A.basis.y * sa.size.y * 0.5, A.basis.z * sa.size.z * 0.5]
	var eb := [B.basis.x * sb.size.x * 0.5, B.basis.y * sb.size.y * 0.5, B.basis.z * sb.size.z * 0.5]
	var c: Vector3 = B * sb.get_center() - A * sa.get_center()
	var axes := []
	for v: Vector3 in ea + eb: axes.append(v.normalized())
	for i in 3: for j in 3: axes.append(axes[i].cross(axes[3 + j]))
	var least := 1e9
	for n: Vector3 in axes:
		if n.length() < 0.05: continue
		n = n.normalized()
		var far := -absf(c.dot(n))
		for v: Vector3 in ea + eb: far += absf(v.dot(n))
		if far <= 0.0: return 0.0
		least = minf(least, far)
	return least
# Nothing that stands beside the road may reach into it, up to well over a driver's head.
func beside() -> void:
	var w: Node3D = g.show_.world
	var skip := [w.dome, w.coins, w.boxes]
	for q: Array in w.movers: skip.append(q[0])
	var told := 0
	for n: Node in w.root.find_children("*", "GeometryInstance3D", true, false):
		if n in skip: continue
		var m: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D else n.mesh
		if m == null or m is PlaneMesh or n.material_override == null or n.material_override is ShaderMaterial and n.material_override.shader.resource_path.get_file() == "ground.gdshader": continue
		if n is MeshInstance3D and n.position == Vector3.ZERO: continue          # the road itself, and its ramps
		var where: Array = [n.global_transform]
		if n is MultiMeshInstance3D: where = n.get_meta("where")
		var points := {}
		for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: points[(v * 2.0).round() * 0.5] = true
		for t: Transform3D in where:
			for v: Vector3 in points:
				var p := t * v
				var c: Vector2 = w.near(p.x, p.z, true)
				if c.x < -0.6 and p.y > c.y + 0.35 and p.y < c.y + 4.5 and not on_road(w, t.origin):
					told += 1
					if told < 9: print("  in the road: ", m.get_aabb().size.snappedf(0.1), " at ", t.origin.snappedf(0.1), " by ", snappedf(c.x, 0.1))
					break
	ok(told == 0, "%d things stand in the road" % told)
func on_road(w: Node3D, p: Vector3) -> bool: return w.near(p.x, p.z, true).x < 0.3
