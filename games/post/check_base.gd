extends SceneTree
# What all checks share: the hall without picture or sound, steps of 1/60 s, his wishes written by hand.
class Ears extends Node:
	func play(_k: String, _d := 0.0, _p := 1.0) -> void: pass
	func at(_k: String, _w: Vector3, _d := 0.0, _p := 1.0, _q := 0.0) -> void: pass
	func hum(_n: String, _m: float, _w: Vector3) -> void: pass
	func buzz(_a: float, _b: float, _c: float) -> void: pass
var g: Node3D
var h: Node3D
var room: Node3D
var bad := 0
var news: Array = []
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	g = load("res://play.gd").new()
	var e := Ears.new()
	g.ring = e
	g.sounds = e
	root.add_child(g)
	g.build()
	h = g.hero
	room = g.room
	g.told.connect(func (w: String, _m: Variant) -> void: news.append(w))
	await process_frame
	await go()
	print("FAILURES ", bad)
	quit(1 if bad > 0 else 0)
func go() -> void: pass
func yes(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  WRONG ", what)
	if not ok: bad += 1
func run(n: int, w := {}) -> void:
	for i in n:
		var q := {way = Vector3.ZERO, up = 0.0, jump = false, hand = false, roll = false, held = {}}
		q.merge(w, true)
		if i > 0: for k: String in ["jump", "hand", "roll"]: q[k] = false
		h.wish = q
		g.tick(1.0 / 60.0, Vector2.ZERO)
		watch()
func watch() -> void: pass
func at(x: float, y: float, z: float, yaw := 0.0) -> void:
	h.put_(Vector3(x, y, z), yaw)
	run(3)
# Walks to a spot on the floor plan. True when he got there.
func walk(x: float, z: float, near := 0.12, most := 6.0) -> bool:
	for i in int(most * 60):
		var d := Vector3(x - h.feet.x, 0, z - h.feet.z)
		if d.length() < near:
			run(8)
			return true
		run(1, {way = d.normalized() * clampf(d.length() * 1.6, 0.35, 1.0)})
	return false
func turn_to(p: Vector3) -> void:
	var d := Vector3(p.x - h.feet.x, 0, p.z - h.feet.z).normalized()
	h.yaw = atan2(-d.x, -d.z)
	run(2)
func hand() -> void: run(1, {hand = true})
func hurl(ticks: int) -> void:
	run(1, {hand = true, held = {hand = true}})
	run(ticks, {held = {hand = true}})
	run(2)
