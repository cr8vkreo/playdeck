extends RefCounted
# Did the blade touch somebody between two ticks? The blade is [grip, base, tip]; it is led from the last place to the present one in small steps and
# measured against the capsules of the body. Numbers only, so it is the same at every frame rate.
const STEPS := 8
const THICK := 0.05

static func sweep(last: Array, now: Array, body: Array) -> Dictionary:
	var closest := now[2].distance_to(last[2]) as float
	for s in range(1, STEPS + 1):
		var f := s / float(STEPS); var a: Vector3 = (last[1] as Vector3).lerp(now[1], f); var hand: Vector3 = (last[0] as Vector3).lerp(now[0], f)
		var way := (last[2] - last[0] as Vector3).normalized().slerp((now[2] - now[0] as Vector3).normalized(), f); var b := hand + way * (now[2] - now[0] as Vector3).length()
		for c: Array in body:
			var p := Geometry3D.get_closest_points_between_segments(a, b, c[0], c[1])
			if p[0].distance_to(p[1]) < c[2] + THICK:
				var along: Vector3 = now[2] - last[2] if closest > 0.01 else Vector3.FORWARD
				return {part = f, place = p[1] + (p[0] - p[1]).limit_length(c[2]), direction = along.normalized(), on = c[3]}
	return {}
