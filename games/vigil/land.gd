extends RefCounted
# The town as something to walk on and bump into. Our own, instead of the
# engine's: the same every time, and quick enough to try a hundred fights.
const CELL := 6.0
const STEP := 0.45
var head := {}
var lines: PackedStringArray = []
var boxes: Array[PackedFloat32Array] = []   # x z hx hz yaw y0 y1 slope low | hz -1: round
var cells := {}
var extra := {}                             # name -> index of a gate or fog that can be taken away
var off := {}
func open(path := "res://town.txt") -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	head = JSON.parse_string(f.get_line())
	for c: Array in head.chunks: for s in c: lines.append(f.get_line())
	for b: Array in head.solids: add(b)
func add(b: Array, name := "") -> void:
	var p := PackedFloat32Array(b)
	var i := boxes.size()
	boxes.append(p)
	if name != "": extra[name] = i
	var r := p[2] if p[3] < 0.0 else absf(cos(p[4])) * p[2] + absf(sin(p[4])) * p[3]
	var q := p[2] if p[3] < 0.0 else absf(sin(p[4])) * p[2] + absf(cos(p[4])) * p[3]
	for x in range(floori((p[0] - r) / CELL), floori((p[0] + r) / CELL) + 1):
		for z in range(floori((p[1] - q) / CELL), floori((p[1] + q) / CELL) + 1):
			var k := Vector2i(x, z)
			if not cells.has(k): cells[k] = PackedInt32Array()
			cells[k].append(i)
func shut(name: String, on: bool) -> void:
	if on: off.erase(extra[name])
	else: off[extra[name]] = true
func around(x: float, z: float) -> PackedInt32Array: return cells.get(Vector2i(floori(x / CELL), floori(z / CELL)), PackedInt32Array())
# The highest ground at or under y (with a step to spare); -99 over the sea.
func ground(x: float, z: float, y: float) -> float:
	var best := -99.0
	for i in around(x, z):
		if not off.is_empty() and off.has(i): continue
		var b := boxes[i]
		var dx := x - b[0]
		var dz := z - b[1]
		var top := b[6]
		if b[3] < 0.0:
			if dx * dx + dz * dz > b[2] * b[2]: continue
		else:
			var u := dx * cos(b[4]) - dz * sin(b[4])
			var w := dx * sin(b[4]) + dz * cos(b[4])
			if absf(u) > b[2] or absf(w) > b[3]: continue
			top += b[7] * w
		if top <= y + STEP and top > best: best = top
	return best
# Moves a round body out of whatever it is in. Returns where it may stand.
func push(p: Vector3, r: float, tall := 1.7) -> Vector3:
	for turn in 2:
		var hit := false
		for cx in [floori((p.x - r) / CELL), floori((p.x + r) / CELL)]:
			for cz in [floori((p.z - r) / CELL), floori((p.z + r) / CELL)]:
				for i in cells.get(Vector2i(cx, cz), PackedInt32Array()) as PackedInt32Array:
					if not off.is_empty() and off.has(i): continue
					var b := boxes[i]
					if b[5] > p.y + tall: continue
					var dx := p.x - b[0]
					var dz := p.z - b[1]
					if b[3] < 0.0:
						if b[6] <= p.y + STEP: continue
						var l := sqrt(dx * dx + dz * dz)
						if l < b[2] + r:
							if l < 0.001: dx = 1.0; l = 1.0
							p.x = b[0] + dx / l * (b[2] + r); p.z = b[1] + dz / l * (b[2] + r); hit = true
						continue
					var c := cos(b[4])
					var s := sin(b[4])
					var u := dx * c - dz * s
					var w := dx * s + dz * c
					var nu := clampf(u, -b[2], b[2])
					var nw := clampf(w, -b[3], b[3])
					if b[6] + b[7] * nw <= p.y + STEP: continue
					var ou := u - nu
					var ow := w - nw
					var l2 := ou * ou + ow * ow
					if l2 >= r * r: continue
					if l2 > 0.000001:
						var l := sqrt(l2)
						u = nu + ou / l * r; w = nw + ow / l * r
					else:
						var eu := b[2] - absf(u)
						var ew := b[3] - absf(w)
						if eu < ew: u = signf(u) * (b[2] + r)
						else: w = signf(w) * (b[3] + r)
					p.x = b[0] + u * c + w * s; p.z = b[1] - u * s + w * c; hit = true
		if not hit: break
	return p
func inside(x: float, y: float, z: float, all := false) -> bool:
	for i in around(x, z):
		if not off.is_empty() and off.has(i): continue
		var b := boxes[i]
		if y < b[5] or (b[8] > 0.5 and not all): continue
		var dx := x - b[0]
		var dz := z - b[1]
		if b[3] < 0.0:
			if y < b[6] and dx * dx + dz * dz < b[2] * b[2]: return true
			continue
		var u := dx * cos(b[4]) - dz * sin(b[4])
		var w := dx * sin(b[4]) + dz * cos(b[4])
		if absf(u) < b[2] and absf(w) < b[3] and y < b[6] + b[7] * w: return true
	return false
# How much of the way from a to b is free (0 to 1).
func ray(a: Vector3, b: Vector3, step := 0.22, all := false) -> float:
	var n := maxi(1, ceili(a.distance_to(b) / step))
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if inside(p.x, p.y, p.z, all): return float(i - 1) / n
	return 1.0
