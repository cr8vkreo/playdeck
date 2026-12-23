extends RefCounted
# Captured motion (motion.txt): how every bone is turned, thirty times a second.
# The data used in this project was obtained from mocap.cs.cmu.edu. The database
# was created with funding from NSF EIA-0196217.
static var all := {}
static var bones: Array = []
static var other: PackedInt32Array = []     # the same bone on the other side
static func ready():
	if not all.is_empty(): return
	var f := FileAccess.open("res://motion.txt", FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var size := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	bones = head.bones
	for n: String in bones: other.append(bones.find(n.substr(0, n.length() - 1) + ("R" if n.ends_with("L") else "L")) if n.ends_with("L") or n.ends_with("R") else bones.find(n))
	var m := bones.size()
	for name: String in head.clips:
		var d: Dictionary = head.clips[name]; var n := int(d.n); var at := int(d.at); var q: Array[Quaternion] = []; q.resize(n * m); var o := PackedVector3Array(); o.resize(n)
		for k in n * m: q[k] = Quaternion(b.decode_s16(at + k * 8), b.decode_s16(at + k * 8 + 2), b.decode_s16(at + k * 8 + 4), b.decode_s16(at + k * 8 + 6)).normalized()
		at += n * m * 8
		for k in n: o[k] = Vector3(b.decode_s16(at + k * 6), b.decode_s16(at + k * 6 + 2), b.decode_s16(at + k * 6 + 4)) / 8192.0
		at += n * 6; var touch := b.slice(at, at + n)
		all[name] = {n = n, q = q, o = o, touch = touch, loop = int(d.loop) == 1, speed = Vector2(d.speed[0], d.speed[1]).length(), len = n / 30.0}
# Adds a clip at a moment (0..n for one-shots, 0..1 for cycles) to a sum.
static func add(sum: Array[Quaternion], hip: Array, name: String, at: float, w: float, mirror := false):
	if w <= 0.001: return
	var c: Dictionary = all[name]; var n: int = c.n; var m := bones.size(); var x := fposmod(at, 1.0) * n if c.loop else clampf(at, 0, n - 1.001); var i := int(x) % n; var j := (i + 1) % n if c.loop else mini(i + 1, n - 1); var s := x - floorf(x); var q: Array[Quaternion] = c.q
	for k in m:
		var g := q[i * m + k].slerp(q[j * m + k], s); var to := k
		if mirror: g = Quaternion(g.x, -g.y, -g.z, g.w); to = other[k]
		var a := sum[to]; var sign_ := -w if a.x * g.x + a.y * g.y + a.z * g.z + a.w * g.w < 0.0 else w
		sum[to] = Quaternion(a.x + g.x * sign_, a.y + g.y * sign_, a.z + g.z * sign_, a.w + g.w * sign_)
	var o: Vector3 = c.o[i].lerp(c.o[j], s); hip[0] += (Vector3(-o.x, o.y, o.z) if mirror else o) * w
	var u: int = c.touch[i]; hip[1] += w * float(u >> 1 & 1 if mirror else u & 1); hip[2] += w * float(u & 1 if mirror else u >> 1 & 1)
