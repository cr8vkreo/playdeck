extends RefCounted
const GRAV := 9.81
# One course: where it runs, how it leans, the fastest line round it. Places are given as s (metres along) and d (metres to the right of the middle).
var id := ""; var info := {}; var n := 0; var len := 1.0; var ds := 4.0; var half := 8.0; var lw := 10.0
var P := PackedVector3Array(); var T := PackedVector3Array(); var R := PackedVector3Array(); var bank := PackedFloat32Array(); var k := PackedFloat32Array(); var best := PackedFloat32Array(); var v := PackedFloat32Array(); var plan := PackedFloat32Array(); var kind := PackedByteArray()
var land := PackedFloat32Array(); var shade := PackedByteArray(); var hole := PackedByteArray(); var slick := 1.0; var gx := [0.0, 0]; var gz := [0.0, 0]; var cell := 10.0; var objects: Array = []; var lit: Image
func read(what: String) -> RefCounted:
	id = what; var f := FileAccess.open("res://world/%s.txt" % what, FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	info = head.info; objects = head.objects; n = int(info.n); len = info.len; ds = len / n; half = info.half; lw = info.lw; gx = info.gx; gz = info.gz; cell = info.cell; var q := b.slice(int(head.path[0]), int(head.path[0]) + n * 28).to_float32_array()
	for a: String in ["bank", "k", "best", "v"]:
		var z := PackedFloat32Array(); z.resize(n); for i in n: z[i] = q[i * 7 + 3 + ["bank", "k", "best", "v"].find(a)]
		set(a, z)
	P.resize(n); T.resize(n); R.resize(n); for i in n: P[i] = Vector3(q[i * 7], q[i * 7 + 1], q[i * 7 + 2])
	for i in n: T[i] = (P[(i + 1) % n] - P[(i - 1 + n) % n]).normalized(); R[i] = Vector3(-T[i].z, 0, T[i].x).normalized()
	var c := int(head.land[1]); var a := int(head.land[0]); land.resize(c); for i in c: land[i] = lerpf(info.hlo, info.hhi, b.decode_u16(a + i * 2) / 65535.0)
	shade = b.slice(int(head.shade[0]), int(head.shade[0]) + int(head.shade[1])); hole = b.slice(int(head.hole[0]), int(head.hole[0]) + int(head.hole[1])); kind = b.slice(int(head.kind[0]), int(head.kind[0]) + n)
	slick = 0.86 if info.theme == "neon" else 1.0; think(1.30 * 0.95 * slick, 0.00011, 9.0 * slick, 84.0)
	lit = Image.new(); lit.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://world/%s_light.jpg" % what)); return self
# How fast each place can be taken with tyres like these, braking for what comes: the colours on the road and everybody's plan come from here.
func think(grip: float, press: float, slow: float, top: float) -> void:
	var q: Array = []; var c := PackedFloat32Array(); c.resize(n); plan.resize(n); for i in n: var p := P[i] + R[i] * best[i]; q.append(Vector2(p.x, p.z))
	var len_ := PackedFloat32Array(); len_.resize(n); for i in n: len_[i] = maxf(0.5, q[i].distance_to(q[(i + 1) % n]))
	for i in n: var a: Vector2 = q[(i - 3 + n) % n]; var b: Vector2 = q[i]; var e: Vector2 = q[(i + 3) % n]; c[i] = 2.0 * absf((b - a).cross(e - a)) / maxf(0.01, a.distance_to(b) * b.distance_to(e) * a.distance_to(e))
	for t in 2: var o := c.duplicate(); for i in n: c[i] = o[i] * 0.4 + (o[(i + 1) % n] + o[(i - 1 + n) % n]) * 0.3
	for i in n: plan[i] = minf(top, sqrt(grip * GRAV / maxf(0.0002, c[i] - grip * press * GRAV)))
	for t in 2:
		for j in n: var i := n - 1 - j; var m := (i + 1) % n; var side := clampf(plan[m] * plan[m] * c[m] / (grip * GRAV * (1.0 + press * plan[m] * plan[m])), 0.0, 1.0); plan[i] = minf(plan[i], sqrt(plan[m] * plan[m] + 2.0 * slow * maxf(0.25, sqrt(1.0 - side * side)) * len_[i]))
func lap(s: float) -> float: return fposmod(s, len)
func gap(a: float, b: float) -> float: return fposmod(b - a + len * 0.5, len) - len * 0.5        # from a to b, the short way
func num(a: PackedFloat32Array, s: float) -> float: var i := fposmod(s, len) / ds; var j := int(i) % n; return lerpf(a[j], a[(j + 1) % n], i - floorf(i))
func vec(a: PackedVector3Array, s: float) -> Vector3: var i := fposmod(s, len) / ds; var j := int(i) % n; return a[j].lerp(a[(j + 1) % n], i - floorf(i))
func mid(s: float) -> Vector3:         # rounder than straight pieces between the points
	var i := fposmod(s, len) / ds; var j := int(i) % n; return P[j].cubic_interpolate(P[(j + 1) % n], P[(j - 1 + n) % n], P[(j + 2) % n], i - floorf(i))
func at(s: float, d: float, h := 0.0) -> Vector3: var p := mid(s) + vec(R, s) * d; p.y += h - d * tan(num(bank, s)); return p
func frame(s: float) -> Basis:         # x to the left, y up from the road, z along it
	var t := vec(T, s).normalized(); var b := num(bank, s); var r := (vec(R, s) * cos(b) - Vector3(0, sin(b), 0)).normalized(); r = (r - t * r.dot(t)).normalized(); return Basis(-r, r.cross(t), t)
func light(s: float, d: float) -> Color: return lit.get_pixel(clampi(int(lap(s) / len * lit.get_width()), 0, lit.get_width() - 1), clampi(int((d + lw) / (2.0 * lw) * lit.get_height()), 0, lit.get_height() - 1))
func inside(s: float) -> bool: return kind[int(lap(s) / ds) % n] == 1
func ground(x: float, z: float) -> float:
	var a := clampf((x - gx[0]) / cell, 0.0, gx[1] - 1.001); var b := clampf((z - gz[0]) / cell, 0.0, gz[1] - 1.001); var i := int(a); var j := int(b); var w := int(gx[1]); return lerpf(lerpf(land[j * w + i], land[j * w + i + 1], a - i), lerpf(land[(j + 1) * w + i], land[(j + 1) * w + i + 1], a - i), b - j)
