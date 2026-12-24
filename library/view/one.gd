extends SceneTree
const Moves := preload("../play/moves.gd")
const Actor := preload("../play/actor.gd")
func _init() -> void:
	for f in DirAccess.get_files_at("res://moves"): Moves.open("res://moves/" + f)
	var a := Actor.new()
	a.play("idle"); a.step(1.0 / 60.0)
	var far := Vector3.ZERO
	for i in 60:
		a.roam(Vector3(0, 0, 6.2), "idle", ["walk", "walk_back", "jog", "run", "sprint"])
		a.step(1.0 / 60.0)
		far += a.moved
		if i % 6 == 0: print(a.clip, " ", a.time, " rate ", a.rate, " warp ", a.warp, " ", a.moved * 60, " ", Moves.info("sprint").speed)
	quit()
