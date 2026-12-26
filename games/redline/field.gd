extends "road.gd"
# Not a road but a piece of country: anywhere is as good as anywhere else. It answers the same questions as a road does, so that the same cars drive on it.
# s = metres up the map (z), d = metres to the right of its middle (-x). Nothing turns and nothing ends; where the land stops there is the sea.
var w := 0; var h := 0; var fine := 2.0; var wide_ := 480.0; var lie := PackedFloat32Array(); var map: Image; var solids: Array = []; var rails: Array = []; var cones: Array = []; var paint: Array = []; var grid := {}; var small := Vector2i.ZERO
const WET := -0.75          # lower than this you are in the water
const SQUARE := 16.0
func read(what: String, _over := false) -> RefCounted:
	id = what; wide = true; var f := FileAccess.open("res://world/%s.txt" % what, FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE); info = head.info
	for k: String in ["tunnels", "events", "posts", "fuel", "wires", "boards", "lanes"]: info[k] = []
	w = int(info.w); h = int(info.h); fine = info.fine; wide_ = info.half; len = info.len; half = 1e5; lw = 1e5; lie.resize(w * h); var lo: float = info.lo; var k: float = (float(info.hi) - lo) / 65535.0; for i in w * h: lie[i] = lo + b.decode_u16(i * 2) * k
	n = 2; ds = len * 0.5; P = PackedVector3Array([Vector3.ZERO, Vector3(0, 0, ds)]); T = PackedVector3Array([Vector3.BACK, Vector3.BACK]); R = PackedVector3Array([Vector3.LEFT, Vector3.LEFT]); bank = PackedFloat32Array([0, 0]); self.k = PackedFloat32Array([0, 0]); best = PackedFloat32Array([0, 0]); v = PackedFloat32Array([99, 99]); plan = PackedFloat32Array([99, 99]); kind = PackedByteArray([0, 0]); open = false
	objects = head.objects; solids = head.solids; rails = head.rails; cones = head.cones; paint = head.paint; lit = Image.new(); lit.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://world/%s_light.jpg" % what)); map = Image.new(); map.load_png_from_buffer(FileAccess.get_file_as_bytes("res://world/%s_map.png" % what)); small = map.get_size()
	for r: Array in rails:          # a rail is a row of thin boxes
		for i in r[1].size() - 1:
			var a := Vector2(r[1][i][1], r[1][i][0]); var c := Vector2(r[1][i + 1][1], r[1][i + 1][0]); var m := (a + c) * 0.5; var y := tall(m.x, m.y); solids.append([m.x, m.y, (c - a).angle(), a.distance_to(c) * 0.5 + 0.05, 0.16, y - 1.0, y + 0.95])
	for i in solids.size():
		var q: Array = solids[i]; var far := Vector2(q[3], q[4]).length(); for x in range(int(floorf((q[0] - far) / SQUARE)), int(floorf((q[0] + far) / SQUARE)) + 1): for y in range(int(floorf((q[1] - far) / SQUARE)), int(floorf((q[1] + far) / SQUARE)) + 1): var c := Vector2i(x, y); if not grid.has(c): grid[c] = PackedInt32Array()
		for x in range(int(floorf((q[0] - far) / SQUARE)), int(floorf((q[0] + far) / SQUARE)) + 1): for y in range(int(floorf((q[1] - far) / SQUARE)), int(floorf((q[1] + far) / SQUARE)) + 1): grid[Vector2i(x, y)].append(i)
	return self
func near(s: float, d: float, far := 3.0) -> Array:          # what stands round here
	var o: Array = []; var seen := {}
	for x in range(int(floorf((s - far) / SQUARE)), int(floorf((s + far) / SQUARE)) + 1): for y in range(int(floorf((d - far) / SQUARE)), int(floorf((d + far) / SQUARE)) + 1):
		for i: int in grid.get(Vector2i(x, y), PackedInt32Array()):
			if not seen.has(i): seen[i] = true; o.append(solids[i])
	return o
func tall(s: float, d: float) -> float:          # how high the land is
	var a := clampf((d + wide_) / fine, 0.0, w - 1.001); var b := clampf(s / fine, 0.0, h - 1.001); var i := int(a); var j := int(b); var o := j * w + i; a -= i; b -= j; return (lie[o] * (1.0 - a) + lie[o + 1] * a) * (1.0 - b) + (lie[o + w] * (1.0 - a) + lie[o + w + 1] * a) * b
func tilt(s: float, d: float) -> Vector2: return Vector2(tall(s + 1.2, d) - tall(s - 1.2, d), tall(s, d + 1.2) - tall(s, d - 1.2)) / 2.4          # how steep: up the map, and to the right
func lap(s: float) -> float: return clampf(s, 0.0, len)
func gap(a: float, b: float) -> float: return b - a
func mid(s: float) -> Vector3: return Vector3(0.0, tall(s, 0.0), s)
func lane_at(_s: float, _more := 0.0) -> Dictionary: return {}
func along(_s: float, _d: float) -> Vector3: return Vector3.BACK
func across(_s: float, _d: float) -> Vector3: return Vector3.LEFT
func off(_d: float) -> float: return 0.0
func bend(_s: float, _d: float) -> float: return 0.0
func lean(_s: float, _d: float) -> float: return 0.0
func flow(_s: float, _d: float) -> Vector2: return Vector2(0.0, 1.0)
func room(_s: float, _d: float) -> Vector2: return Vector2(-9e4, 9e4)
func hop(_s: float, _d: float) -> Array: return []
func inside(_s: float) -> bool: return false
func ground(x: float, z: float) -> float: return tall(z, -x)
func at(s: float, d: float, h_ := 0.0) -> Vector3: return Vector3(-d, tall(s, d) + h_, s)
func frame(s: float, d := 0.0) -> Basis: var t := tilt(s, d); var z := Vector3(0, t.x, 1).normalized(); var u := Vector3(1, -t.y, 0); u = (u - z * u.dot(z)).normalized(); return Basis(u, z.cross(u), z)
func dot_(s: float, d: float) -> Color: return map.get_pixel(clampi(int(d + wide_), 0, small.x - 1), clampi(int(s), 0, small.y - 1))
func rough(s: float, d: float) -> float: var c := dot_(s, d); return 0.0 if c.r > 0.47 else 0.5 if c.a > 0.47 else 1.0
func paved(s: float, d: float) -> bool: return dot_(s, d).r > 0.47
func light(s: float, d: float) -> Color: var q := minf(1.0, lit.get_pixel(clampi(int(d + wide_), 0, small.x - 1), clampi(int(s), 0, small.y - 1)).r * 2.4); return Color(q, q, q)
