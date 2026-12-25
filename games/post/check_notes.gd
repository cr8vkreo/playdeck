extends "res://check_base.gd"
# Every loose note can be had: from somewhere he can stand, on something he climbs, or on the way through the air. LIST=1 shows how
func go() -> void:
	var by := {}
	var none: Array = []
	for i in r.beats.size():
		var b: Vector3 = r.beats[i].p
		var all: Array = r.near(b)
		var how := ""
		# standing or jumping from a floor near it: three jumps in a row go 3.3 m high, a single one 1.6
		for rad: float in [0.0, 0.5, 1.0, 1.6]:
			for k in (1 if rad == 0.0 else 12):
				var q := b + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * rad
				var f: float = r.floor_at(Vector3(q.x, b.y, q.z), 0.2, b.y + 0.3, all)[0]
				var high := b.y - 0.62 - f
				if r.free_at(Vector3(q.x, f + 0.05, q.z), 0.27, 1.05, all) and high < 4.2 and high > -1.2:
					var w := "walking" if high < 0.9 else "one jump" if high < 2.4 else "three jumps"
					if how == "" or how == "three jumps": how = w
			if how in ["walking", "one jump"]: break
		if how in ["", "three jumps"]:
			for c: Dictionary in r.climbs:
				var a := Vector2(c.a.x, c.a.y)
				var z := Vector2(c.b.x, c.b.y)
				if Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.z), a, z).distance_to(Vector2(b.x, b.z)) < 1.1 and b.y < float(c.y1) + 1.0: how = "on the cloth"
			for s in r.shapes: if s.tag == "pole" and Vector2(b.x - s.x, b.z - s.z).length() < 1.3 and b.y < s.hi + 3.0: how = "on the post"
			for k in 60:
				var w: Vector3 = h._wire_at(r.cable_l[-1] * k / 59.0)[0]
				if Vector2(b.x - w.x, b.z - w.z).length() < 1.0 and absf(b.y - w.y) < 3.0: how = "on the lamps"
			if Vector2(b.x - 16.4, b.z + 1.1).length() < 2.2 and b.y < 13.8: how = "over the bass"
		if how == "": none.append([i, b])
		by[how] = int(by.get(how, 0)) + 1
	print("  ", by)
	for n: Array in none: print("     out of reach: ", n)
	yes(r.beats.size() >= p.NEED + 15, "%d notes, %d are wanted" % [r.beats.size(), p.NEED])
	yes(none.size() == 0, "every one of them can be had")
