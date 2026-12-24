extends RefCounted
# Captured motion (tools/clash/motion.py) and the one form every pose ends up
# in before it is drawn: where the hip is, how the trunk is turned, and where
# hands and feet are, seen as if looking right. Poses made of numbers and
# captured ones become the same thing, so either flows into the other.
static var head := {}
static var data := PackedFloat32Array()
const SIZE := 63

static func load_all():
	if not head.is_empty(): return
	var lines := FileAccess.get_file_as_string("res://motion.txt").split("\n")
	var h: Dictionary = JSON.parse_string(lines[0])
	var raw := Marshalls.base64_to_raw(lines[1]).decompress(int(h.bytes), FileAccess.COMPRESSION_DEFLATE)
	var n := int(h.frames)
	data.resize(n * SIZE)
	for c in SIZE:              # one channel after the other, as steps
		var v := 0
		for t in n:
			v += raw.decode_s16((c * n + t) * 2)
			if v > 32767: v -= 65536
			elif v < -32768: v += 65536
			data[t * SIZE + c] = v / 32767.0 * (4.0 if c < 3 else 1.0)
	for k in h.clips:
		var q: Array = h.clips[k]
		head[k] = {at = int(q[0]), n = int(q[1]), marks = q[2], step = float(q[3]), loop = q[4] > 0, stride = float(q[5])}

const Rig = preload("rig.gd")
static func turn(a: Quaternion, b_: Quaternion, k: float) -> Quaternion: return Rig.turn(a, b_, k)
static func around(a: Vector3, b_: Vector3, k: float) -> Vector3: return Rig.around(a, b_, k)

static func has(name: String) -> bool: return head.has(name)
static func last(name: String) -> float: return head[name].n - 1.0

# A clip at frame t on a body of these lengths; `far` strikes with the far side,
# `face_us` turns all of it a little to the camera.
static func rig(name: String, t: float, S: Dictionary, shoulder: float, ankle: float, far := false, face_us := 0.30, scale_x := 1.0) -> Rig:
	var c: Dictionary = head[name]
	if c.loop: t = fposmod(t, c.n - 1.0)
	t = clampf(t, 0.0, c.n - 1.0)
	var i := int(t)
	var k := t - i
	var a: int = (c.at + i) * SIZE
	var e: int = (c.at + mini(i + 1, c.n - 1)) * SIZE
	var o := Rig.new()
	var V := func (p: int) -> Vector3: return Vector3(lerpf(data[a + p], data[e + p], k), lerpf(data[a + p + 1], data[e + p + 1], k), lerpf(data[a + p + 2], data[e + p + 2], k))
	var Q := func (p: int) -> Quaternion: return turn(Quaternion(data[a + p], data[a + p + 1], data[a + p + 2], data[a + p + 3]), Quaternion(data[e + p], data[e + p + 1], data[e + p + 2], data[e + p + 3]), k)
	var leg: float = S.thigh + S.shin
	var face_ := Quaternion(Vector3.UP, -face_us)
	var m := 1.0 if not far else -1.0
	var mv := func (v: Vector3) -> Vector3: return face_ * Vector3(v.x, v.y, v.z * m)
	var mq := func (q: Quaternion) -> Quaternion: return face_ * (q if m > 0.0 else Quaternion(-q.x, -q.y, q.z, q.w))
	var h: Vector3 = V.call(0)
	o.hip = mv.call(Vector3(h.x * leg * scale_x, 0, h.z * leg * 0.6)) + Vector3(0, h.y * leg + ankle * 0.4, 0)
	for j in 5: o.b[j] = mq.call(Q.call(3 + j * 4))
	for s in 2:
		var side := s if m > 0.0 else 1 - s
		var z := 1.0 if s == 0 else -1.0
		var p := 23 + side * 10
		var u: Vector3 = mv.call(V.call(p).normalized())
		var f: Vector3 = mv.call(V.call(p + 3).normalized())
		o.hand[s] = u * S.uarm + f * S.farm
		o.elbow[s] = u * S.uarm - o.hand[s] * 0.5
		if o.elbow[s].length() < 0.02: o.elbow[s] = Vector3(-0.3, -0.7, z * 0.5)
		o.elbow[s] = o.elbow[s].normalized()
		o.palm[s] = mq.call(Q.call(p + 6))
		o.held[s] = 1.0
		o.curl[s] = 0.95
		p = 43 + side * 10
		u = mv.call(V.call(p).normalized())
		f = mv.call(V.call(p + 3).normalized())
		var root: Vector3 = o.hip + o.b[0] * Vector3(0, -0.02, z * S.legw)
		o.foot[s] = root + u * S.thigh + f * S.shin
		o.knee[s] = u * S.thigh - (u * S.thigh + f * S.shin) * 0.5
		if o.knee[s].length() < 0.02: o.knee[s] = o.b[0] * Vector3(1, 0, 0)
		o.knee[s] = o.knee[s].normalized()
		o.sole[s] = mq.call(Q.call(p + 6))
		o.set_[s] = 1.0
	return o

# Feet on the floor: the lower one touches it, whatever the legs are like.
static func stand_on(o: Rig, ankle: float, k := 1.0, jumps := false):
	var low: float = minf(o.foot[0].y - toe_drop(o.sole[0], ankle), o.foot[1].y - toe_drop(o.sole[1], ankle))
	if jumps and low > 0.0: return
	o.hip.y -= low * k
	for i in 2: o.foot[i].y -= low * k

static func toe_drop(q: Quaternion, ankle: float) -> float:
	var y := q * Vector3.UP
	var x := q * Vector3.RIGHT
	return ankle * maxf(0.0, y.y) - minf(0.0, x.y * 0.07) + minf(0.0, x.y) * 0.02
