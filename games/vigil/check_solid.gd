extends SceneTree
# Nobody stands in anybody else: the bodies as they are drawn, bone by bone, while somebody plays. WHAT = night or one of the three.
const Bot := preload("check_bot.gd")
const FREE := 0.05          # cloth and leather give this much
const PARTS := [["pelvis", "spine_02", 0.13], ["spine_02", "neck_01", 0.14], ["neck_01", "Head", 0.08], ["Head", "", 0.10], ["thigh_l", "calf_l", 0.075], ["thigh_r", "calf_r", 0.075], ["calf_l", "foot_l", 0.05], ["calf_r", "foot_r", 0.05], ["upperarm_l", "lowerarm_l", 0.05], ["upperarm_r", "lowerarm_r", 0.05], ["lowerarm_l", "hand_l", 0.04], ["lowerarm_r", "hand_r", 0.04]]
var ring: Node; var bot := Bot.new(); var what := OS.get_environment("WHAT"); var t := 0.0
func _initialize() -> void:
	var s := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11
	seed(s); bot.luck.seed = s; ring = load("res://Ring.tscn").instantiate(); ring.launcher = {}; root.add_child(ring); ring.pads.hands = func(dt: float) -> Dictionary: return bot.hands(dt) if bot.play else Bot.none()
	go.call_deferred()
func shapes(f: Node3D) -> Array:
	var out := []
	for p: Array in PARTS:
		var a: Vector3 = f.fig.spot(p[0]); var b: Vector3 = f.fig.spot(p[1]) if p[1] != "" else a + Vector3(0, 0.06 * f.size, 0); out.append([a, b, p[2] * f.size, p[0]])
	return out
func go() -> void:
	await process_frame
	var p: Node = ring.play; var long_ := float(OS.get_environment("LONG")) if OS.has_environment("LONG") else 100.0; var said := {}; var looks := 0; var deep := 0; var worst := {}
	if what == "night": ring.start(1); await process_frame; bot.setup(p, Bot.town(), 0.93)
	var n := 0
	while t < long_:
		if what != "night" and (ring.mode == "over" or p.boss == null or not p.boss.alive() or not p.you.alive()) and (t == 0.0 or ring.mode == "over"): ring.set_.ease = 1; ring.fight(what); bot.setup(p, [], 0.88); p.you.equip(["sword", "spear", "great"][n % 3]); n += 1
		if ring.mode == "rest": ring.stand_up()
		await process_frame; t += 1.0 / 60.0
		if not p.you.alive() and what == "night": bot.at = {-1: 0, 0: 3, 1: 10, 2: 18, 3: 28}[p.here]
		if int(t * 60.0) % 2: continue
		looks += 1; var there: Array = p.folk.filter(func(f: Node3D) -> bool: return f.alive() and f.visible and f.position.distance_to(p.you.position) < 25.0 and (f.team == 0 or f.hidden <= 0.0))
		for i in there.size():
			for j in range(i + 1, there.size()):
				var a: Node3D = there[i]; var b: Node3D = there[j]; if a.position.distance_to(b.position) > 1.4 * (a.size + b.size): continue
				var most := 0.0; var who := ""; var A := shapes(a); var B := shapes(b)
				for x: Array in A:
					for y: Array in B:
						var q := Geometry3D.get_closest_points_between_segments(x[0], x[1], y[0], y[1]); var d: float = x[2] + y[2] - q[0].distance_to(q[1])
						if d > most: most = d; who = x[3] + "/" + y[3]
				if most < FREE: continue
				var key := "%s+%s" % [a.kind if a.team else "you", b.kind if b.team else "you"]; key += " " + a.state + (" " + a.move_name if a.state == "act" else "") + "/" + b.state + (" " + b.move_name if b.state == "act" else ""); said[key] = said.get(key, 0) + 1; deep += 1
				if most > worst.get(key, [0.0])[0]: worst[key] = [snappedf(most, 0.01), who, snappedf(a.position.distance_to(b.position), 0.01), snappedf(t, 0.1)]
	var keys := said.keys(); keys.sort_custom(func(a: String, b: String) -> bool: return said[a] > said[b])
	for k: String in keys.slice(0, 18): print("solid %4d  %s  %s" % [said[k], k, worst[k]])
	print("VIGIL solid %s %s (%d of %d looks)" % [what, "ALL GOOD" if deep <= looks * 0.02 else "WRONG", deep, looks]); quit()
