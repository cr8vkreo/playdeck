extends RefCounted
# The movements themselves: reads the files tools/library/compile.py or pick.py
# writes, finds a movement by what it is, and finds the way from one posture to
# another. A frame is where the hips are (leg lengths), the path of the whole
# body, and how every bone is turned as seen from the bone above it. The body
# stands in a T, looks down +z and has its left on +x; see GUIDE.md.
const N := 22
const FPS := 30.0
const UP := [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]
const NAMES := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const SWAP := [0, 1, 2, 3, 4, 5, 10, 11, 12, 13, 6, 7, 8, 9, 18, 19, 20, 21, 14, 15, 16, 17]
static var all := {}            # name -> what is known about it
static var from := {}           # name -> [the file's numbers, first one]
static var ready_made := {}     # name -> [hips and path, turns], once it was used
static func open(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return 0
	var head: Dictionary = JSON.parse_string(f.get_line())
	var raw := Marshalls.base64_to_raw(f.get_line())
	var wide := int(head.width)
	var many := 0
	for k: String in head.clips: many = maxi(many, int(head.clips[k].at) + int(head.clips[k].n))
	raw = raw.decompress(many * wide * 2, FileAccess.COMPRESSION_DEFLATE)
	for k: String in head.clips:
		var e: Dictionary = head.clips[k]
		e.name = k
		e.family = head.family
		if e.has("feet"): e.feet = Marshalls.base64_to_raw(e.feet)
		all[k] = e
		from[k] = [raw, int(e.at) * wide]
		ready_made.erase(k)
	return head.clips.size()
static func has(k: String) -> bool: return all.has(k)
static func info(k: String) -> Dictionary: return all[k]
static func length(k: String) -> float: return (float(all[k].n) - 1.0) / FPS
static func frames(k: String) -> Array:
	if ready_made.has(k): return ready_made[k]
	var raw: PackedByteArray = from[k][0]
	var o: int = from[k][1] * 2
	var many := int(all[k].n)
	var sum := PackedInt32Array(); sum.resize(72)
	var hips := PackedVector3Array(); hips.resize(many * 2)
	var turns := PackedVector4Array(); turns.resize(many * N)
	var last := PackedVector4Array(); last.resize(N)
	for i in many:
		for j in 72: sum[j] = wrapi(sum[j] + raw.decode_s16(o + j * 2), -32768, 32768)
		o += 144
		hips[i * 2] = Vector3(sum[0], sum[1], sum[2]) / 3000.0
		hips[i * 2 + 1] = Vector3(sum[3] / 3000.0, sum[4] / 3000.0, sum[5] / 5000.0)
		for b in N:
			var x := sum[6 + b * 3] / 32767.0
			var y := sum[7 + b * 3] / 32767.0
			var z := sum[8 + b * 3] / 32767.0
			var v := Vector4(x, y, z, sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z)))
			if v.dot(last[b]) < 0.0: v = -v
			last[b] = v
			turns[i * N + b] = v
	ready_made[k] = [hips, turns]
	return ready_made[k]
# The pose at a time, seen from the path of the body: turns into q, back come
# the hips. `flip` swaps left and right.
static func sample(k: String, t: float, flip: bool, q: Array[Quaternion]) -> Vector3:
	var f := frames(k)
	var hips: PackedVector3Array = f[0]
	var turns: PackedVector4Array = f[1]
	var e: Dictionary = all[k]
	var last := int(e.n) - 1
	var at := t * FPS
	at = fposmod(at, float(last)) if e.loop else clampf(at, 0.0, float(last))
	var i := int(at)
	var g := at - i
	var a := i * N
	var b := mini(i + 1, last) * N
	for j in N:
		var v := turns[a + j].lerp(turns[b + j], g)
		if flip: q[SWAP[j]] = Quaternion(v.x, -v.y, -v.z, v.w).normalized()
		else: q[j] = Quaternion(v.x, v.y, v.z, v.w).normalized()
	var hip := hips[i * 2].lerp(hips[mini(i + 1, last) * 2], g)
	var way := hips[i * 2 + 1].lerp(hips[mini(i + 1, last) * 2 + 1], g)
	hip -= Vector3(way.x, 0, way.y)
	if e.has("rise"): hip.y -= float(e.rise) / 0.9 * at / last
	if flip:
		hip.x = -hip.x
		way.z = -way.z
	if way.z != 0.0:
		q[0] = (Quaternion(Vector3.UP, -way.z) * q[0]).normalized()
		hip = hip.rotated(Vector3.UP, -way.z)
	return hip
# Where the path of the body is after a while: x, z in leg lengths, turn. Loops go on.
static func hip_at(k: String, t: float) -> float:
	var hips: PackedVector3Array = frames(k)[0]
	return hips[clampi(int(t * FPS), 0, int(all[k].n) - 1) * 2].y
static func path_at(k: String, t: float, flip: bool) -> Vector3:
	var hips: PackedVector3Array = frames(k)[0]
	var e: Dictionary = all[k]
	var last := int(e.n) - 1
	var at := t * FPS
	var rounds := 0.0
	if e.loop:
		rounds = floorf(at / last)
		at -= rounds * last
	at = clampf(at, 0.0, float(last))
	var i := int(at)
	var p := hips[i * 2 + 1].lerp(hips[mini(i + 1, last) * 2 + 1], at - i)
	if rounds != 0.0:
		var whole := hips[last * 2 + 1] - hips[1]
		if absf(whole.z) < 0.001: p += whole * rounds
		else:
			var goes := Vector3.ZERO
			var turn := 0.0
			for r in absi(int(rounds)) if absf(rounds) < 9.0 else 0:
				goes += Vector3(whole.x, 0, whole.y).rotated(Vector3.UP, turn)
				turn += whole.z
			var w := Vector3(p.x, 0, p.y).rotated(Vector3.UP, turn) + goes
			p = Vector3(w.x, w.z, p.z + turn)
	return Vector3(-p.x, p.y, -p.z) if flip else p
# Both feet under the body in one frame, in metres of the 1.80 m body.
static func feet(k: String, frame: int, flip: bool) -> Array:
	var d: PackedByteArray = all[k].feet
	var o := clampi(frame, 0, int(all[k].n) - 1) * 6
	var l := Vector3(d.decode_s8(o), d.decode_s8(o + 1), d.decode_s8(o + 2)) * 0.02
	var r := Vector3(d.decode_s8(o + 3), d.decode_s8(o + 4), d.decode_s8(o + 5)) * 0.02
	return [r * Vector3(-1, 1, 1), l * Vector3(-1, 1, 1)] if flip else [l, r]
# Every movement that has all of these words, the closest description first.
static func find(words: String) -> Array:
	var want := words.split(" ", false)
	var out := []
	for k: String in all:
		var hit := 0
		for w in want: if w in all[k].tags or w in k: hit += 1
		if hit == want.size(): out.append(k)
	out.sort_custom(func (a, b): return all[a].tags.size() < all[b].tags.size() or (all[a].tags.size() == all[b].tags.size() and a < b))
	return out
# What has to be done first to get from one posture to another: the shortest
# row of movements there is for it, or nothing if there is no way.
static func bridge(a: String, b: String) -> Array:
	if a == "low": a = "stand"      # a crouch and a stand join by themselves
	if b == "low": b = "stand"
	if a == b or b == "air": return []
	var best := {a: [0.0, []]}
	var open_ := [a]
	while not open_.is_empty():
		open_.sort_custom(func (x, y): return best[x][0] < best[y][0])
		var here: String = open_.pop_front()
		if here == b: break
		for k: String in all:
			var e: Dictionary = all[k]
			if e.loop or e.start != here or e.end == here or not e.get("bridge", false): continue
			var cost: float = best[here][0] + e.sec
			if not best.has(e.end) or cost < best[e.end][0]:
				best[e.end] = [cost, best[here][1] + [k]]
				if not e.end in open_: open_.append(e.end)
	return best[b][1] if best.has(b) else []
