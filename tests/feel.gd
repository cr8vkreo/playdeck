extends SceneTree
# How soon does a press show? In a quiet place: press one thing, and count the pictures until the body moves clearly more than it did while
# standing there. GAME, SETUP, WHO (where the player is), LIVE as in mash.gd. MOST=2 pictures allowed, KEYS="A B X Y L1 R1 L2 R2 LS RS" to try
const B := {A = JOY_BUTTON_A, B = JOY_BUTTON_B, X = JOY_BUTTON_X, Y = JOY_BUTTON_Y, L1 = JOY_BUTTON_LEFT_SHOULDER, R1 = JOY_BUTTON_RIGHT_SHOULDER}
const AX := {L2 = [4, 1.0], R2 = [5, 1.0], LS = [0, 1.0], LU = [1, -1.0], RS = [2, 1.0], RU = [3, -1.0]}
var g: Node; var who_ := Expression.new(); var live_: PackedStringArray; var bad := 0; var only := OS.get_environment("ONLY")          # only this joint: the head, where a ball bounces beside it
func _initialize() -> void: go.call_deferred()
func wait(n: int) -> void: for i in n: await process_frame
func give(k: String, down: bool) -> void:
	if k in B: var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = B[k]; e.pressed = down; Input.parse_input_event(e)
	else: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = AX[k][0]; e.axis_value = AX[k][1] if down else 0.0; Input.parse_input_event(e)
# Every joint and every piece near the player, in the world, and which way they look.
func points() -> PackedVector3Array:
	var out := PackedVector3Array(); var at: Variant = who_.execute([g], null, false); var here := at as Vector3 if at is Vector3 else Vector3.ZERO; var todo: Array = [g]
	while not todo.is_empty():
		var n: Node = todo.pop_back(); todo.append_array(n.get_children())
		if n is Skeleton3D and (n as Node3D).is_visible_in_tree():
			var s := n as Skeleton3D
			if at is Vector3 and s.global_position.distance_to(here) > 3.0: continue
			for i in s.get_bone_count(): if only == "" or s.get_bone_name(i).to_lower().contains(only): out.append(s.global_transform * s.get_bone_global_pose(i).origin)
		elif n is MeshInstance3D and only == "" and (n as Node3D).is_visible_in_tree():
			var m := n as Node3D
			if not at is Vector3 or m.global_position.distance_to(here) < 3.0: out.append(m.global_position); out.append(m.global_transform * Vector3(0, 0.3, 0.3))
		elif n is Camera3D and (n as Camera3D).current and OS.has_environment("EYE"): out.append((n as Node3D).global_position); out.append((n as Node3D).global_transform * Vector3(0, 0, -1)); out.append(Vector3((n as Camera3D).fov * 0.02, 0, 0))
	return out
func rate(a: PackedVector3Array, b: PackedVector3Array) -> float:
	if a.size() != b.size(): return 0.0
	var m := 0.0; for i in a.size(): m = maxf(m, a[i].distance_to(b[i]))
	return m
func go() -> void:
	Engine.max_fps = 0; seed(3); who_.parse(OS.get_environment("WHO"), ["g"]); live_ = OS.get_environment("LIVE").split(" ", false)
	g = load("res://Ring.tscn").instantiate(); root.add_child(g); await wait(12); if g.mode == "title": g.to_menu("main"); await wait(30)
	var x := Expression.new(); x.parse(OS.get_environment("SETUP"), ["g"]); x.execute([g]); await wait(5)
	for i in 400:
		if g.mode in live_: break
		await wait(1)
	await wait(int(OS.get_environment("CALM")) if OS.has_environment("CALM") else 200); var line := ""; var most := int(OS.get_environment("MOST")) if OS.has_environment("MOST") else 2
	if OS.has_environment("ALONE"): var y := Expression.new(); y.parse(OS.get_environment("ALONE"), ["g"]); y.execute([g]); await wait(20)
	for k: String in OS.get_environment("KEYS").split(" ", false):
		var quiet := 0.0; var was := points(); for i in 40: await process_frame; var now := points(); quiet = maxf(quiet, rate(was, now)); was = now
		give(k, true); var at := -1; var got := 0.0
		for i in 30:
			await process_frame; var now := points(); got = rate(was, now); was = now
			if got > quiet * 1.6 + 0.004: at = i + 1; break
		await wait(3); give(k, false); line += "  %s %s" % [k, at if at > 0 else "-"]; if at > most: bad += 1; line += "!"
		if OS.has_environment("DIAG"): line += "(quiet %.3f got %.3f n %d)" % [quiet, got, was.size()]
		await wait(130)
		if not g.mode in live_: line += " [mode %s]" % g.mode
		if g.mode == "pause": g.resume()
	print("FEEL ", OS.get_environment("GAME"), " ", OS.get_environment("PART"), ":", line, "   ", "ALL GOOD" if bad == 0 else "%d LATE" % bad); g.queue_free(); await wait(3); quit(1 if bad else 0)
