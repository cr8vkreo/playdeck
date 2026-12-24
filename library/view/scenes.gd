extends RefCounted
# Scenes to judge movements by. Each sets people up; each() runs a frame.
const Who := preload("who.gd")
const Moves := preload("../play/moves.gd")
var world: Node3D
var cam: Camera3D
var frames := 90
var people := []
var do := Callable()
var eye := Vector3(2.6, 1.5, -2.6)
var see := Vector3(0, 0.95, 0)
var follow := true
func person(who: String, at := Vector3.ZERO, looks := 0.0) -> Who:
	var w := Who.new()
	world.add_child(w)
	w.dress(who)
	w.position = at
	w.rotation.y = looks
	w.carry = true
	people.append(w)
	return w
func each(dt: float, n: int) -> void:
	if do.is_valid(): do.call(n)
	for p: Who in people:
		p.step(dt * 0.5)
		p.step(dt * 0.5)
	var at := see
	if follow and not people.is_empty(): at += people[0].actor.place * people[0].actor.at[0] * Vector3(1, 0, 1)
	cam.look_at_from_position(at + eye - see + Vector3(0, 0, 0), at)
# Every clip named in CLIPS, one after the other.
func clips() -> void:
	var w := person(OS.get_environment("WHO") if OS.has_environment("WHO") else "keeper")
	for h in OS.get_environment("HOLD").split(",", false): w.arm(h.get_slice(":", 0), h.get_slice(":", 1))
	var list := OS.get_environment("CLIPS").split(" ", false)
	w.actor.play(list[0])
	var long := Moves.length(list[0])
	for k in list.slice(1):
		w.actor.then(k)
		long += Moves.length(k)
	frames = int(long * 30.0)
	if OS.has_environment("EYE"):
		var a := OS.get_environment("EYE").split_floats(",")
		eye = Vector3(a[0], a[1], a[2])
