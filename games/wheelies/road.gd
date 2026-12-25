extends RefCounted
# One track: a line through the world with a width. s runs along it in metres, d across it, right is positive.
static var all := {}
# What lies on the road. ramps: [s, length, height, from d, to d]. gaps: [from s, to s]. pads: [s, d]. boxes, coins: [s, how many or d]. movers: [kind, s, reach, seconds, size]
const LAID := {
	park = {ramps = [[372, 7, 1.5, -4, 4], [618, 6, 1.2, -3.5, 3.5]], gaps = [], pads = [[262, 0], [520, -3]], boxes = [118, 300, 470, 655], coins = [[40, 0], [200, 4], [430, -4], [575, 3], [700, -2]], movers = [["tyre", 238, 5.0, 4.6, 1.5], ["tyre", 545, 5.0, 5.4, 1.5]]},
	kitchen = {ramps = [[486, 7, 1.7, -4, 4], [690, 6, 1.0, -3, 3]], gaps = [], pads = [[60, 3.5], [474, 0], [735, 3]], boxes = [112, 330, 530, 712], coins = [[80, 0], [220, 0], [440, 4], [590, 0], [800, -2]], movers = [["skate", 380, 5.2, 4.2, 1.4], ["donut", 566, 4.8, 5.0, 1.6], ["skate", 790, 5.4, 3.8, 1.4]]},
	canyon = {ramps = [[92, 6, 1.3, -4, 4], [322, 8, 2.3, -7, 7], [560, 7, 1.7, -4, 4]], gaps = [[330, 341]], pads = [[306, -3.4], [306, 0], [306, 3.4], [546, 0]], boxes = [140, 262, 440, 640, 800], coins = [[60, 4], [215, 0], [400, -3], [500, 3], [720, 0], [850, -4]], movers = [["barrel", 480, 5.0, 4.4, 1.6], ["barrel", 690, 5.0, 5.0, 1.6], ["barrel", 770, 5.0, 4.0, 1.6]]},
	lantern = {ramps = [[72, 7, 1.6, -4, 4], [492, 8, 2.2, -8, 8], [800, 8, 2.2, -9, 9]], gaps = [[500, 510], [808, 819]], pads = [[60, 0], [330, -3], [477, -3.4], [477, 0], [477, 3.4], [785, -3.4], [785, 0], [785, 3.4], [960, 3]], boxes = [130, 300, 440, 620, 870, 1020], coins = [[30, 3], [240, -3], [390, 0], [560, 3], [700, -3], [930, 0]], movers = [["star", 660, 5.0, 5.0, 1.4], ["star", 905, 5.0, 4.4, 1.4]]},
}
const ORDER := ["park", "kitchen", "canyon", "lantern"]
var id := ""
var info := {}
var laid := {}
var n := 0
var len := 1.0
var ds := 1.5
var P := PackedVector3Array()
var T := PackedVector3Array()
var R := PackedVector3Array()
var half := PackedFloat32Array()
var reach := PackedFloat32Array()        # felt beside the road; under 0.5 the edge is open
var k := PackedFloat32Array()            # how much it turns, right is positive

static func data() -> Dictionary:
	if all.is_empty(): all = JSON.parse_string(FileAccess.get_file_as_string("res://tracks.json"))
	return all

func read(what: String) -> RefCounted:
	id = what
	info = data()[what]
	laid = LAID[what]
	n = info.p.size()
	for r: Array in info.p:
		P.append(Vector3(r[0], r[2], r[1]))
		half.append(r[3])
		reach.append(r[4])
	# The felt narrows towards an open edge instead of stopping at once.
	for q in 4:
		var was := reach.duplicate()
		for i in n: if was[i] > 0.0: reach[i] = minf(was[i], minf(was[(i + 1) % n], was[(i + n - 1) % n]) + 1.2)
	len = 0.0
	for i in n: len += P[i].distance_to(P[(i + 1) % n])
	ds = len / n
	for i in n:
		T.append((P[(i + 1) % n] - P[(i + n - 1) % n]).normalized())
		R.append(T[i].cross(Vector3.UP).normalized())
	var raw := PackedFloat32Array()
	for i in n:
		var a := T[(i + n - 2) % n]
		var b := T[(i + 2) % n]
		raw.append(wrapf(atan2(b.z, b.x) - atan2(a.z, a.x), -PI, PI) / (4.0 * ds))
	for i in n:
		var sum := 0.0
		for j in range(-2, 3): sum += raw[(i + j + n) % n]
		k.append(sum / 5.0)
	return self

func lap(s: float) -> float: return fposmod(s, len)
func gap(a: float, b: float) -> float: return fposmod(b - a + len * 0.5, len) - len * 0.5
func num(a: PackedFloat32Array, s: float) -> float:
	var i := fposmod(s, len) / ds
	var j := int(i) % n
	return lerpf(a[j], a[(j + 1) % n], i - floorf(i))
func vec(a: PackedVector3Array, s: float) -> Vector3:
	var i := fposmod(s, len) / ds
	var j := int(i) % n
	return a[j].lerp(a[(j + 1) % n], i - floorf(i))
func heading(s: float) -> float:
	var t := vec(T, s)
	return atan2(t.z, t.x)
# The mean turn over the next stretch.
func bend(s: float, far: float) -> float:
	var sum := 0.0
	for i in 6: sum += num(k, s + far * i / 5.0)
	return sum / 6.0
func open(s: float) -> bool: return reach[int(lap(s) / ds) % n] < 0.5
func side(s: float) -> float: return num(half, s) + num(reach, s)
func at(s: float, d: float, h := 0.0) -> Vector3:
	var p := vec(P, s) + vec(R, s) * d
	p.y += h + slant(s, d)
	return p
# Corners lean inwards a little.
func slant(s: float, d: float) -> float: return -d * clampf(num(k, s) * 3.2, -0.13, 0.13)
# Where on the road is this? Looks close to where it was a moment ago.
func find(p: Vector3, near: float) -> Vector2:
	var s := near
	for q in 3:
		var c := vec(P, s)
		var t := vec(T, s)
		var flat := Vector3(t.x, 0, t.z).normalized()
		var step := Vector3(p.x - c.x, 0, p.z - c.z).dot(flat)
		var d_ := Vector3(p.x - c.x, 0, p.z - c.z).dot(vec(R, s))
		s += clampf(step / maxf(0.35, 1.0 - d_ * num(k, s)), -4.0, 4.0)
	var c := vec(P, s)
	return Vector2(lap(s), Vector3(p.x - c.x, 0, p.z - c.z).dot(vec(R, s)))
func ramp(s: float, d: float) -> float:
	for r: Array in laid.ramps:
		var u: float = gap(r[0], s) / r[1]
		if u >= 0.0 and u <= 1.0 and d >= r[3] and d <= r[4]: return r[2] * pow(u, 1.5)
	return 0.0
# How high the ground is there. Very low where there is none.
func ground(s: float, d: float) -> float:
	for g: Array in laid.gaps: if gap(g[0], s) > 0.0 and gap(g[1], s) < 0.0: return -999.0
	if absf(d) > side(s) + (0.35 if open(s) else 40.0): return -999.0
	return vec(P, s).y + slant(s, d) + ramp(s, d)
func mover(m: Array, t: float) -> Vector2: return Vector2(m[1], sin(t * TAU / m[3] + m[1]) * m[2])
