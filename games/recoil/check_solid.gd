extends SceneTree
# Nobody stands in anybody else or in a wall: every body as it is drawn, limb by limb, during a fight with somebody at
# the controls. Counts what an eye would see: limbs in another body, an arm, a leg or a gun on the far side of a wall. SEED, SECS, MANY.
const DT := 1.0 / 60.0
const Fig := preload("figure.gd")
const FREE := 0.04          # cloth gives this much
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func _initialize() -> void: go()
func shapes(b: Node3D) -> Array:
	var out := []; var t: Transform3D = b.fig.global_transform
	for p: Array in Fig.PARTS: out.append([t * b.fig.P[p[0]], t * b.fig.P[p[1]], p[2], p[3]])
	var h: Vector3 = t * b.fig.P[Fig.HEAD]; out.append([h, h + Vector3(0, 0.08, 0), 0.10, "head"]); return out
func go() -> void:
	seed(int(env("SEED", "3"))); var g: Node3D = load("res://Ring.tscn").instantiate(); root.add_child(g); await process_frame; g.set_process(false); g.sounds.loud = 0.0
	var war: Node3D = g.war; var man: Node3D = g.man; g.set_.level = 1; g.set_.many = int(env("MANY", "5")); g.set_.goal = 0; g.set_.minutes = 20; g.set_.seen = true; g.to_fight(); war.luck.seed = 5
	for b: Node3D in war.bots: b.luck.seed = hash(b.tag)
	var pi: RefCounted = preload("check_pilot.gd").new(); pi.g = g; pi.skill = 0.35; var Pads: GDScript = load("res://pads.gd"); var t := 0.0; var looks := 0; var pairs := {}; var walls := {}; var worst := {}; var n := {body = 0, wall = 0}; var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	while t < float(env("SECS", "60")) and g.mode == "game":
		var w: Dictionary = Pads.blank(); w.merge(pi.wish(DT), true); g.sounds.later.clear(); g.play(DT, w); await process_frame; t += DT
		if war.me.live: war.me.hp = maxf(war.me.hp, 60.0)
		if int(t * 60.0) % 3: continue
		var there: Array = war.bots.filter(func(b: Node3D) -> bool: return b.live and b.fresh > 0.3); var S := {}
		for b: Node3D in there: S[b] = shapes(b)
		if war.me.live: var f: Vector3 = man.position; S[man] = [[f + Vector3(0, 0.3, 0), f + Vector3(0, man.eye - 0.15, 0), 0.22, "you"]]
		var all: Array = S.keys(); looks += all.size()
		for i in all.size():
			for j in range(i + 1, all.size()):
				var a: Node3D = all[i]; var b: Node3D = all[j]; if a.position.distance_to(b.position) > 2.0: continue
				var most := 0.0; var who := ""
				for x: Array in S[a]:
					for y: Array in S[b]:
						var q := Geometry3D.get_closest_points_between_segments(x[0], x[1], y[0], y[1]); var d: float = x[2] + y[2] - q[0].distance_to(q[1]); if d > most: most = d; who = x[3] + "/" + y[3]
				if most > FREE: n.body += 1; var key: String = who + (" with you" if b == man else ""); pairs[key] = pairs.get(key, 0) + 1; if most > worst.get(key, [0.0])[0]: worst[key] = [snappedf(most, 0.01), snappedf(a.position.distance_to(b.position), 0.01), snappedf(t, 0.1)]
		for b: Node3D in there:
			var F: Transform3D = b.fig.global_transform; var c: Vector3 = F * b.fig.P[Fig.CHEST]; var hip: Vector3 = F * b.fig.P[Fig.PELVIS]
			for e: Array in [["hand_l", c, F * b.fig.P[Fig.HL]], ["hand_r", c, F * b.fig.P[Fig.HR]], ["gun", c, b.fig.muzzle()], ["foot_l", hip, F * b.fig.P[Fig.FL]], ["foot_r", hip, F * b.fig.P[Fig.FR]], ["head", hip, F * b.fig.P[Fig.HEAD]], ["elbow_l", c, F * b.fig.P[Fig.LL]], ["elbow_r", c, F * b.fig.P[Fig.LR]]]:
				var q := PhysicsRayQueryParameters3D.create(e[1], e[2], 16); var h := space.intersect_ray(q)
				if h: var deep: float = (h.position as Vector3).distance_to(e[2]); if deep > 0.05: n.wall += 1; var key: String = "%s %s" % [e[0], b.plan if b.foe == null else "fight"]; walls[key] = walls.get(key, 0) + 1; if deep > worst.get(key, [0.0])[0]: worst[key] = [snappedf(deep, 0.01), b.position.snapped(Vector3.ONE * 0.1), snappedf(t, 0.1), b.gun]
	for d: Dictionary in [pairs, walls]:
		var k := d.keys(); k.sort_custom(func(a: String, b: String) -> bool: return d[a] > d[b]); for x: String in k.slice(0, 14): print("solid %5d  %-26s %s" % [d[x], x, worst[x]])
	var good: bool = n.body <= looks * 0.004 and n.wall <= looks * 0.006; print("RECOIL solid %s  %d looks at a body: %d in another body, %d through a wall" % ["ALL GOOD" if good else "WRONG", looks, n.body, n.wall]); quit(0 if good else 1)
