extends RefCounted
# One quick step of both feet: a dodge to the side, a stagger back, closing the
# last half metre before a blow. The foot on that side goes first, the other
# comes after, and neither ever slides.
#   var f := Footwork.new(); f.go(actor, Vector3(1.2, 0, 0), 0.34)
#   every frame before the body's step: position += f.step(actor, delta)
var way := Vector3.ZERO
var time := 0.0
var long := 0.0
var lift := 0.07
var first := 0
var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var on := false
var done := Vector3.ZERO
func go(a: RefCounted, by: Vector3, seconds: float, high := 0.07) -> void:
	way = by
	long = maxf(seconds, 0.05)
	time = 0.0
	lift = high
	done = Vector3.ZERO
	from = a.ankles()
	first = 0 if (from[0] - from[1]).dot(by) > 0.0 else 1
	on = by.length() > 0.01
func stop(a: RefCounted) -> void:
	on = false
	a.foot = {}
# How far the body goes in this step. `less` says how much of the last step a wall took away.
func step(a: RefCounted, dt: float, less := Vector3.ZERO) -> Vector3:
	if not on: return Vector3.ZERO
	time += dt
	var g := clampf(time / long, 0.0, 1.0)
	way += less * (1.0 if g < 1.0 else 0.0)
	var e := 1.0 - (1.0 - g) * (1.0 - g)
	for s in 2:
		var x := clampf((g / 0.62) if s == first else (g - 0.34) / 0.66, 0.0, 1.0)
		a.foot["lr"[s]] = from[s] + way * smoothstep(0.0, 1.0, x) + Vector3.UP * lift * sin(PI * x)
	var now := way * e
	var by := now - done
	done = now
	if g >= 1.0: stop(a)
	return by
