extends SceneTree
# Every weapon, every move: how far the wrists are bent, and how far the forearm is turned. A wrist that is asked for more than a person has looks broken.
const Arsenal := preload("arsenal.gd")
const MOST := {flex = 62.0, back = 62.0, thumb = 24.0, little = 40.0, turn = 110.0}          # degrees a living wrist gives
const EASY := {flex = 28.0, back = 38.0, thumb = 14.0, little = 34.0, turn = 85.0}          # what looks at rest
const CLIPS := ["draw", "away", "inspect", "melee", "reload", "empty", "cycle"]
var V: Node3D; var bad := 0
func _initialize() -> void: go.call_deferred()
func note(worst: Dictionary, what: String) -> void:
	for s: String in ["R", "L"]:
		var w: Dictionary = V.arms.wrist[s]; var q := {flex = maxf(0.0, w.flex), back = maxf(0.0, -w.flex), thumb = maxf(0.0, w.side), little = maxf(0.0, -w.side), turn = absf(w.turn)}
		for k: String in q: if q[k] > worst.get(s + " " + k, [0.0])[0]: worst[s + " " + k] = [q[k], what]
func go() -> void:
	seed(3); V = load("res://viewmodel.gd").new(); root.add_child(V); V.build(); var jump := [0.0, ""]
	for id: String in (OS.get_environment("GUNS").split(",") if OS.has_environment("GUNS") else Arsenal.ALL.keys()):
		var still := {}; var moving := {}; V.take(id)
		for state: String in ["hip", "ads", "run", "dash", "slide"]:
			V.stop(); V.ads = float(state == "ads"); V.run = float(state in ["run", "dash"]); V.dash = float(state == "dash"); V.glide = float(state == "slide"); V.pace = V.run
			for k in 60: V.step(1.0 / 60); V.stride += 0.05 * V.pace
			for k in 40: V.step(1.0 / 60); V.stride += 0.05 * V.pace; note(still if state in ["hip", "ads"] else moving, state)
			if state in ["hip", "ads"]: print("wrist %-8s %-4s " % [id, state], " ".join(["R", "L"].map(func(s: String) -> String: var w: Dictionary = V.arms.wrist[s]; return "%s bend %4.0f side %4.0f turn %4.0f |" % [s, w.flex, w.side, w.turn])))
		V.ads = 0.0; V.run = 0.0; V.dash = 0.0; V.glide = 0.0; V.pace = 0.0
		for what: String in OS.get_environment("CLIPS").split(",") if OS.has_environment("CLIPS") else CLIPS:
			if Arsenal.clip(id, what).is_empty(): continue
			V.stop(); for k in 30: V.step(1.0 / 60)
			V.play(what); var t := 0.0; var was := {}
			while V.clip != "" and t < 9.0:
				V.step(1.0 / 60); t += 1.0 / 60; note(moving, "%s %.2f" % [V.clip, V.at])
				if V.clip == "": break
				for s: String in ["R", "L"]:
					var e: Vector3 = V.arms.elbow_at[s]; if was.has(s) and e.distance_to(was[s]) > jump[0]: jump = [e.distance_to(was[s]), "%s %s %s %.2f" % [id, s, V.clip, V.at]]
					was[s] = e
		for q: Array in [[still, EASY, "at rest"], [moving, MOST, "moving"]]:
			for k: String in q[0]: if q[0][k][0] > q[1][k.split(" ")[1]] + 0.5: bad += 1; print("WRONG %s %s: %s %.0f degrees (%s)" % [id, q[2], k, q[0][k][0], q[0][k][1]])
	print("elbow biggest step %.3f m (%s)" % jump); if jump[0] > 0.09: bad += 1; print("WRONG an elbow jumps")
	print("RECOIL wrists ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(bad)
