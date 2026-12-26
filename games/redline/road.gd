extends RefCounted
const GRAV := 9.81
# One course: where it runs, how it leans, the fastest line round it. Places are given as s (metres along) and d (metres to the right of the middle).
var id := ""; var info := {}; var n := 0; var len := 1.0; var ds := 4.0; var half := 8.0; var lw := 10.0
var P := PackedVector3Array(); var T := PackedVector3Array(); var R := PackedVector3Array(); var bank := PackedFloat32Array(); var k := PackedFloat32Array(); var best := PackedFloat32Array(); var v := PackedFloat32Array(); var plan := PackedFloat32Array(); var kind := PackedByteArray()
var land := PackedFloat32Array(); var shade := PackedByteArray(); var hole := PackedByteArray(); var slick := 1.0; var gx := [0.0, 0]; var gz := [0.0, 0]; var cell := 10.0; var objects: Array = []; var lit: Image; var lanes: Array = []; var open := true; var flip := false; var wide := false          # wide: no road at all, see field.gd
const LANE := 1000.0          # a place on a short cut is told as LANE + metres from its middle
func read(what: String, over := false) -> RefCounted:
	id = what; flip = over; var f := FileAccess.open("res://world/%s.txt" % what, FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	info = head.info; objects = head.objects; n = int(info.n); len = info.len; ds = len / n; half = info.half; lw = info.lw; gx = info.gx; gz = info.gz; cell = info.cell; var q := b.slice(int(head.path[0]), int(head.path[0]) + n * 28).to_float32_array()
	for a: String in ["bank", "k", "best", "v"]:
		var z := PackedFloat32Array(); z.resize(n); for i in n: z[i] = q[i * 7 + 3 + ["bank", "k", "best", "v"].find(a)]
		set(a, z)
	P.resize(n); T.resize(n); R.resize(n); for i in n: P[i] = Vector3(q[i * 7], q[i * 7 + 1], q[i * 7 + 2])
	for i in n: T[i] = (P[(i + 1) % n] - P[(i - 1 + n) % n]).normalized(); R[i] = Vector3(-T[i].z, 0, T[i].x).normalized()
	var z := b.slice(int(head.lanes[0]), int(head.lanes[0]) + int(head.lanes[1]) * 4).to_float32_array(); var o := 0; lanes.clear()
	for l: Dictionary in info.lanes:
		var m := int(l.n); var e := {i0 = int(l.i0), n = m, g = int(l.g), side = float(l.side), half = float(l.half), soil = String(l.soil), P = PackedVector3Array(), T = PackedVector3Array(), R = PackedVector3Array(), k = PackedFloat32Array(), mps = PackedFloat32Array(), off = PackedFloat32Array(), light = PackedFloat32Array(), plan = PackedFloat32Array(), s0 = float(l.i0) * ds, s1 = (float(l.i0) + m - 1) * ds, sg = (float(l.i0) + l.g) * ds, sm = (float(l.i0) + m - 1 - l.g) * ds}
		for i in m: e.P.append(Vector3(z[o], z[o + 1], z[o + 2])); e.k.append(z[o + 3]); e.mps.append(z[o + 4]); e.off.append(z[o + 5]); e.light.append((z[o + 6] + z[o + 7] + z[o + 8]) / 3.0); o += 9
		for i in m: var t: Vector3 = (e.P[mini(i + 1, m - 1)] - e.P[maxi(i - 1, 0)]).normalized(); e.T.append(t); e.R.append(Vector3(-t.z, 0, t.x).normalized())
		for i in m: e.plan.append(minf(60.0, sqrt(8.8 / maxf(0.0002, absf(e.k[i])))))
		for i in range(m - 2, -1, -1): e.plan[i] = minf(e.plan[i], sqrt(e.plan[i + 1] * e.plan[i + 1] + 2.0 * 5.5 * ds * e.mps[i]))
		lanes.append(e)
	var c := int(head.land[1]); var a := int(head.land[0]); land.resize(c); for i in c: land[i] = lerpf(info.hlo, info.hhi, b.decode_u16(a + i * 2) / 65535.0)
	shade = b.slice(int(head.shade[0]), int(head.shade[0]) + int(head.shade[1])); hole = b.slice(int(head.hole[0]), int(head.hole[0]) + int(head.hole[1])); kind = b.slice(int(head.kind[0]), int(head.kind[0]) + n)
	if flip: mirror()
	slick = {neon = 0.86, snow = 0.96, works = 0.94}.get(info.theme, 1.0); think(1.30 * 0.95 * slick, 0.00011, 9.0 * slick, 84.0)
	lit = Image.new(); lit.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://world/%s_light.jpg" % what)); if flip: lit.flip_y()
	return self
# The same road the other way round, as in a mirror: every left is a right, the land, the light and all that stands there with it. Costs nothing to download.
func mirror() -> void:
	for i in n: P[i].x = -P[i].x; bank[i] = -bank[i]; k[i] = -k[i]; best[i] = -best[i]
	for i in n: T[i] = (P[(i + 1) % n] - P[(i - 1 + n) % n]).normalized(); R[i] = Vector3(-T[i].z, 0, T[i].x).normalized()
	for l: Dictionary in lanes:
		l.side = -l.side; for i in int(l.n): l.P[i].x = -l.P[i].x; l.k[i] = -l.k[i]
		for i in int(l.n): var t: Vector3 = (l.P[mini(i + 1, l.n - 1)] - l.P[maxi(i - 1, 0)]).normalized(); l.T[i] = t; l.R[i] = Vector3(-t.z, 0, t.x).normalized()
	var w := int(gx[1]); var h := int(gz[1]); gx = [-(float(gx[0]) + (w - 1) * cell), w]; var a := land.duplicate(); var b := shade.duplicate(); var c := hole.duplicate()
	for j in h: for i in w: var o := j * w + i; var q := j * w + w - 1 - i; land[o] = a[q]; for m in 3: shade[o * 3 + m] = b[q * 3 + m]
	if c.size() == (w - 1) * (h - 1): for j in h - 1: for i in w - 1: hole[j * (w - 1) + i] = c[j * (w - 1) + w - 2 - i]
	info = info.duplicate(true); info.inside = -float(info.inside); info.sun[0] = -float(info.sun[0])
	for key: String in ["events", "posts", "fuel"]: for e: Dictionary in info.get(key, []): e.side = -float(e.side)
	for q: Array in info.get("runners", []): q[2] = -float(q[2])
	if info.has("mono"): info.mono[2] = -float(info.mono[2])
	if info.has("lift_yaw"): info.lift_yaw = -float(info.lift_yaw)
	for key: String in ["signs", "boards", "cranes"]: for q: Array in info.get(key, []): q[0] = -float(q[0]); q[3] = -float(q[3])
	for key: String in ["flames", "steam", "halos", "lift"]: for q: Array in info.get(key, []): q[0] = -float(q[0])
	for run: Array in info.wires: for q: Array in run: q[0] = -float(q[0]); q[3] = -float(q[3])
	var t: Array = []; for o: Array in objects: var q := o.duplicate(); q[1] = -float(o[1]); q[4] = PI - float(o[4]) if o[0] in WORDS else -float(o[4]); t.append(q)
	objects = t
const WORDS := ["precinct", "beacon", "fuel"]          # with letters on them: these stay as they are and are only set down on the other side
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
# ---- short cuts
func lane_at(s: float, more := 0.0) -> Dictionary:
	for l: Dictionary in lanes: if fposmod(s - l.s0 + more, len) <= l.s1 - l.s0 + more * 2.0: return l
	return {}
func lane_near(s: float) -> Dictionary:
	var best := {}; var far := 1e9; for l: Dictionary in lanes: var q := absf(gap(s, (l.s0 + l.s1) * 0.5)); if q < far: far = q; best = l
	return best
func lnum(l: Dictionary, a: PackedFloat32Array, s: float) -> float: var i := clampf(gap(l.s0, s) / ds, 0.0, l.n - 1.001); var j := int(i); return lerpf(a[j], a[j + 1], i - j)
func lvec(l: Dictionary, a: PackedVector3Array, s: float) -> Vector3: var i := clampf(gap(l.s0, s) / ds, 0.0, l.n - 1.001); var j := int(i); return a[j].lerp(a[j + 1], i - j)
func lmid(l: Dictionary, s: float) -> Vector3: var i := clampf(gap(l.s0, s) / ds, 0.0, l.n - 1.001); var j := int(i); return l.P[j].cubic_interpolate(l.P[j + 1], l.P[maxi(j - 1, 0)], l.P[mini(j + 2, l.n - 1)], i - j)
func along(s: float, d: float) -> Vector3: return vec(T, s) if d < 500.0 else lvec(lane_near(s), lane_near(s).T, s)
func across(s: float, d: float) -> Vector3: return vec(R, s) if d < 500.0 else lvec(lane_near(s), lane_near(s).R, s)
func off(d: float) -> float: return d if d < 500.0 else d - LANE          # metres from the middle of whatever it is on
func bend(s: float, d: float) -> float: return num(k, s) if d < 500.0 else lnum(lane_near(s), lane_near(s).k, s)
func lean(s: float, d: float) -> float: return num(bank, s) if d < 500.0 else 0.0
func flow(s: float, d: float) -> Vector2:          # how much the way turns for a metre of s, and how many metres you have to drive for it
	if d < 500.0: var c := num(k, s); return Vector2(c, 1.0 - c * d)
	var l := lane_near(s); var c := lnum(l, l.k, s); var m := lnum(l, l.mps, s); return Vector2(c * m, m * (1.0 - c * (d - LANE)))
func tilt(_s: float, _d: float) -> Vector2: return Vector2.ZERO
func room(s: float, d: float) -> Vector2:          # from where to where the way goes, left and right
	if d > 500.0: var h: float = lane_near(s).half; return Vector2(LANE - h, LANE + h)
	var q := Vector2(-half, half); if not open: return q
	var l := lane_at(s); if l.is_empty() or gap(l.sg, s) > 0.0 and gap(s, l.sm) > 0.0: return q
	var e := maxf(half, lnum(l, l.off, s) + l.half); return Vector2(-half, e) if l.side > 0.0 else Vector2(-e, half)
func rough(s: float, d: float) -> float:          # how loose the ground is
	if d < 500.0: var l := lane_at(s); return 0.0 if l.is_empty() or d * l.side < half + 0.3 or l.soil != "dirt" else 1.0
	return 1.0 if lane_near(s).soil == "dirt" else 0.0
# Where the two ways part, a car belongs to one or the other. Gives the new s, d and how far the way ahead turned under it; nothing if it stays.
func hop(s: float, d: float) -> Array:
	if d < 500.0:
		if not open: return []
		var l := lane_at(s); if l.is_empty() or gap(l.sg, s) < 0.0 or gap(s, l.sm) < 0.0 or d * l.side < half + 1.85: return []
		var p := at(s, d); var a := s; for i in 3: a += (p - lmid(l, a)).dot(lvec(l, l.T, a)) / lnum(l, l.mps, a)
		var t := lvec(l, l.T, a); return [lap(a), LANE + (p - lmid(l, a)).dot(lvec(l, l.R, a)), atan2(t.dot(vec(R, s)), t.dot(vec(T, s)))]
	var l := lane_near(s); if gap(l.sg, s) >= 0.0 and gap(s, l.sm) >= 0.0: return []
	var p := at(s, d); var a := s; for i in 3: a += (p - mid(a)).dot(vec(T, a))
	var t := vec(T, a); return [lap(a), (p - mid(a)).dot(vec(R, a)), atan2(t.dot(lvec(l, l.R, s)), t.dot(lvec(l, l.T, s)))]
func at(s: float, d: float, h := 0.0) -> Vector3:
	if d > 500.0: var l := lane_near(s); return lmid(l, s) + lvec(l, l.R, s) * (d - LANE) + Vector3.UP * h
	var p := mid(s) + vec(R, s) * d; p.y += h - d * tan(num(bank, s)); return p
func frame(s: float, d := 0.0) -> Basis:         # x to the left, y up from the road, z along it
	var t := along(s, d).normalized(); var b := lean(s, d); var r := (across(s, d) * cos(b) - Vector3(0, sin(b), 0)).normalized(); r = (r - t * r.dot(t)).normalized(); return Basis(-r, r.cross(t), t)
func light(s: float, d: float) -> Color:
	if d > 500.0: var q := lnum(lane_near(s), lane_near(s).light, s); return Color(q, q, q)
	return lit.get_pixel(clampi(int(lap(s) / len * lit.get_width()), 0, lit.get_width() - 1), clampi(int((d + lw) / (2.0 * lw) * lit.get_height()), 0, lit.get_height() - 1))
func inside(s: float) -> bool: return kind[int(lap(s) / ds) % n] == 1
func ground(x: float, z: float) -> float:
	var a := clampf((x - gx[0]) / cell, 0.0, gx[1] - 1.001); var b := clampf((z - gz[0]) / cell, 0.0, gz[1] - 1.001); var i := int(a); var j := int(b); var w := int(gx[1]); return lerpf(lerpf(land[j * w + i], land[j * w + i + 1], a - i), lerpf(land[(j + 1) * w + i], land[(j + 1) * w + i + 1], a - i), b - j)
