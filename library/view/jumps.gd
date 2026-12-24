extends SceneTree
const Moves := preload("../play/moves.gd")
const Actor := preload("../play/actor.gd")
func _init() -> void:
	for f in DirAccess.get_files_at("res://moves"): Moves.open("res://moves/" + f)
	seed(4)
	var names := Moves.all.keys().filter(func (k): return Moves.info(k).start in ["stand", "low"] and Moves.info(k).end in ["stand", "low"])
	var a := Actor.new()
	a.play("idle"); a.step(1.0 / 60.0)
	var count := {}
	var shown := 0
	for n in 400:
		var k: String = names[randi() % names.size()]
		var was := a.clip
		a.play(k, {flip = randf() < 0.3})
		var last: Array[Quaternion] = a.turn.duplicate()
		var lq: Array[Quaternion] = a._was.duplicate()
		var hip := a.at[0]
		for i in 20 + randi() % 40:
			a.step(1.0 / 60.0)
			for b in 22:
				if b == 9 or b == 13: continue
				var v := last[b].angle_to(a.turn[b]) * 60.0
				if v > 45.0:
					var own := lq[b].angle_to(a._was[b]) * 60.0
					var c := "%s %s" % [Moves.NAMES[b], "feet" if own < v * 0.5 else "pose"]
					count[c] = count.get(c, 0) + 1
					if shown < 40 and b in [14, 18, 0, 1, 2, 5, 6, 10]:
						shown += 1
						print(was, " > ", k, " ", i, " ", Moves.NAMES[b], " %.0f own %.0f gone %.2f/%.2f" % [v, own, a._gone, a._span])
			var h := (a.at[0] - hip).length() * 60.0
			if h > 7.0: print("HIP ", was, " > ", k, " ", i, " %.1f gone %.2f/%.2f" % [h, a._gone, a._span], a.at[0] - hip)
			last = a.turn.duplicate(); lq = a._was.duplicate(); hip = a.at[0]
	print(count)
	quit()
