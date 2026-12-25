extends RefCounted
# Plays takes from a list of errands: ["go", x, z, run], ["use"], ["until", tick], ["tap"] taps the guard, ["hold"] stays put, ["sneak"], ["dance"], ["back"] ends the take.
var job: Node
var list: Array = []
var at := 0
var clock := 0
var done := false
var stuck := 0
func start(j: Node, l: Array) -> void:
	job = j
	list = l
	at = 0
	clock = 0
	done = false
	stuck = 0
func wish() -> Dictionary:
	if at >= list.size() or not job.you: return {}
	var y: Node3D = job.you
	var c: Array = list[at]
	clock += 1
	match c[0]:
		"go":
			if y.state != "free": return {}
			var d := Vector3(c[1] - y.position.x, 0, c[2] - y.position.z)
			if d.length() < 0.16:
				_next()
				return {}
			if y.vel.length() < 0.3 and clock > 30: stuck += 1
			return {way = d.normalized() * minf(1.0, maxf(0.35, d.length() * 1.6)), run = c.size() > 3 and c[3] and d.length() > 1.2}
		"use":
			if y.state in ["free", "hold", "dance"]:
				_next()
				return {use = true}
		"tap":                                  # up to him from behind
			if y.state != "free": return {}
			var g: Node3D = job.guard
			if not g.up():
				_next()
				return {}
			if job.near_.get("what", "") == "tap": return {use = true}
			var to: Vector3 = g.position + g.global_basis.z * 0.9 - y.position
			to.y = 0.0
			return {way = to.normalized() * clampf(to.length() * 2.0, 0.4, 1.0)}
		"sneak":
			_next()
			return {sneak = true}
		"dance":
			_next()
			return {dance = true}
		"beat": if job.tick % 40 == 0: _next()
		"wait": if clock >= c[1]: _next()
		"until": if job.tick >= c[1]: _next()
		"back": done = true
	return {}
func _next() -> void:
	at += 1
	clock = 0
