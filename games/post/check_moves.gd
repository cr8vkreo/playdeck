extends "res://check_base.gd"
# Every movement by itself: how far, how high, and whether hands and feet are really where they seem to be.
var grip := [{}, {}, {}, {}]        # left hand, right hand, left foot, right foot: {p: what it holds, at: where it was when it took it}
var slip := {}                      # state -> the most a holding hand or foot moved
var miss := {}                      # state -> the most it is away from what it holds
var deep := {}                      # state -> [how far a hand or the head is inside a thing, where]
var slide := [0.0, 0.0]             # of the standing foot while running: way, time
var sole_was := [Vector3.ZERO, Vector3.ZERO]
var top := 0.0
func inside(q: Vector3) -> Array:
	var d := 0.0
	var tag := ""
	for s in h.near_:
		if s.off or s.tag in ["curtain", "quilt", "pole"] or q.y >= s.hi or q.y <= s.lo: continue
		if q.y >= s.top_at(q.x, q.z) or q.y <= s.low_at(q.x, q.z): continue
		var e: float = minf(-s.side(q.x, q.z, q.y, q.y).x, minf(s.top_at(q.x, q.z) - q.y, q.y - s.low_at(q.x, q.z)))
		if e > d:
			d = e
			tag = s.tag
	var b: Array = r.info.bound
	var w := maxf(maxf(float(b[0]) - q.x, q.x - float(b[2])), maxf(float(b[3]) - q.z, q.z - float(b[1])))
	if w > d: return [w, "wall"]
	return [d, tag]
func watch() -> void:
	top = maxf(top, h.feet.y)
	for i in 4:
		var o: Dictionary = h.fig.hold[i] if i < 2 else h.fig.plant[i - 2]
		var full: bool = (h.fig.hold_w[i] if i < 2 else h.fig.plant_w[i - 2]) >= 0.999
		if o.is_empty() or not full:
			grip[i] = {}
			continue
		var at_: Vector3 = h.fig.palm(i) if i < 2 else h.fig.sole_at(i - 2)
		if grip[i].is_empty() or (grip[i].p as Vector3).distance_to(o.p) > 0.002: grip[i] = {p = o.p, at = at_}
		var d: float = at_.distance_to(grip[i].at)
		if d > float(slip.get(h.state, 0.0)): slip[h.state] = d
		d = at_.distance_to(o.p)
		if d > float(miss.get(h.state, 0.0)): miss[h.state] = d
		if OS.has_environment("SAY") and d > 0.06: print("      %s %s t %.2f u %.2f: %.3f from %s, he %s yaw %.2f feet-rel %s" % [h.state, ["hand l", "hand r", "foot l", "foot r"][i], h.t, h.climb_u(), d, o.p, h.feet, h.yaw, (o.p - h.feet)])
	for q: Vector3 in [h.fig.palm(0), h.fig.palm(1), h.fig.head_at()]:
		var e := inside(q)
		if e[0] > float(deep.get(h.state, [0.0])[0]): deep[h.state] = [e[0], e[1], h.feet, ("head" if q == h.fig.head_at() else "hand") + " (%.2f %.2f %.2f)" % [q.x, q.y, q.z]]
	for i in 2:
		var s: Vector3 = h.fig.sole_at(i)
		if h.state == "stand" and s.y < h.feet.y + 0.025 and Vector2(h.v.x, h.v.z).length() > 3.0 and sole_was[i].y < h.feet.y + 0.025:
			slide[0] += Vector2(s.x - sole_was[i].x, s.z - sole_was[i].z).length()
			slide[1] += 1.0 / 60.0
		sole_was[i] = s
func until(s: Array, most: int) -> bool:
	for i in most:
		await frame()
		if h.state in s: return true
	return false
func height(row: int) -> float:       # of the last of so many jumps in a row, on the run
	await at(-4.0, 0, -10.0, PI * 0.5)
	want = Vector3(0.5, 0, 0)
	await frames(20)
	for i in row:
		top = 0.0
		await jump(30)
		await until(["stand"], 90)
	want = Vector3.ZERO
	return top
func go() -> void:
	await begin()
	for b: Dictionary in r.bugs: b.state = "gone"                     # nobody in his way while he is measured
	print("run, jump, roll")
	await at(-3.0, 0, -7.0, PI * 0.5)
	want = Vector3(1, 0, 0)
	await frames(30)
	slide = [0.0, 0.0]
	var from: Vector3 = h.feet
	await frames(60)
	var fast: float = from.distance_to(h.feet)
	yes(fast > 4.5 and fast < 6.5, "runs %.1f m a second" % fast)
	yes(slide[1] > 0.1 and slide[0] / slide[1] < fast * 0.22, "the foot on the floor stays there: slides %.2f m a second" % (slide[0] / maxf(0.01, slide[1])))
	for i in 3:
		var t: float = await height(i + 1)
		yes(absf(t - [1.6, 2.3, 3.3][i]) < 0.35, "jump %d goes %.2f m high" % [i + 1, t])
	await at(0.8, 0, 7.4, PI * 0.5)
	want = Vector3(1, 0, 0)
	once = {roll = true}
	await frames(3)
	yes(h.state == "roll", "rolls")
	await frames(12)
	from = h.feet
	await jump(30)
	await until(["stand"], 90)
	yes(from.distance_to(h.feet) > 5.0, "out of the roll %.1f m far" % from.distance_to(h.feet))
	print("edges")
	await at(12.0, 3.0, 5.3, PI * 0.5)
	want = Vector3(1, 0, 0)
	await jump(20)
	yes(await until(["hang"], 60), "catches the drawer")
	want = Vector3.ZERO
	await frames(40)
	var e: Array = h._edge()
	for i in 2: yes(absf(h.fig.palm(i).y - e[0].y) < 0.06, "%s palm on the edge: %.3f m off" % [["left", "right"][i], h.fig.palm(i).y - e[0].y])
	from = h.feet
	want = Vector3(0, 0, -1)
	await frames(30)
	yes(h.state == "hang" and h.feet.z < from.z - 0.3, "along the edge, hand over hand: %.2f m" % (from.z - h.feet.z))
	want = Vector3(1, 0, 0)
	yes(await until(["climb"], 20) and await until(["stand"], 60) and absf(h.feet.y - 5.6) < 0.05, "up and on it")
	print("cloth")
	await at(9.0, 0, -13.4, PI)
	want = Vector3(0, 0, -1)
	yes(await until(["cloth"], 90), "takes hold of the curtain")
	var y: float = h.feet.y
	await frames(120)
	yes(h.state == "cloth" and h.feet.y > y + 2.0, "climbs %.1f m in two seconds" % (h.feet.y - y))
	want = Vector3(1, 0, 0)
	y = h.feet.x
	await frames(60)
	yes(h.state == "cloth" and absf(h.feet.x - y) > 0.4, "and sideways: %.1f m" % absf(h.feet.x - y))
	want = Vector3.ZERO
	await jump(10)
	yes(h.state == "air" and h.v.z > 2.0, "kicks off")
	await at(-5.6, 0, 4.0, -PI * 0.5)
	want = Vector3(-1, 0, 0)
	yes(await until(["cloth"], 60) and await until(["stand"], 400) and h.feet.y > 6.8, "up the quilt onto the bed: %.1f m" % h.feet.y)
	print("the bed post")
	await at(-8.7, 7.4, -4.0, PI)
	want = Vector3(0.2, 0, -1)
	await frames(12)
	await jump(16)
	yes(h.state == "pole" or await until(["pole"], 40), "holds on to the post")
	y = h.feet.y
	await frames(120)
	yes(h.feet.y > y + 1.2, "climbs it: %.1f m" % (h.feet.y - y))
	want = Vector3(1, 0, 0)
	await frames(60)
	print("the lamps")
	await at(11.8, 23.9, -14.9, 0.0)
	want = Vector3(0, 0, 0.45)
	yes(await until(["grind"], 90), "lands on the cable")
	want = Vector3.ZERO
	await frames(120)
	yes(h.state == "grind" and h.feet.z > -10.0, "slides along it, without falling off by itself")
	print("walls")
	await at(19.0, 0, 13.0, PI * 0.5)
	want = Vector3(1, 0, 0)
	await jump(24)
	await frames(14)
	yes(h.on_wall, "slides down the wall")
	var n := int(news.get("kick", 0))
	once = {jump = true}
	await frames(2)
	yes(int(news.get("kick", 0)) == n + 1 and h.v.x < -3.0, "kicks off it")
	print("slam, bass, ram")
	await at(-3.0, 4.0, -7.0)
	once = {roll = true}
	await frames(4)
	yes(h.state == "slam", "slams down")
	yes(await until(["kneel"], 90) and await until(["stand"], 90), "a fist in the floor, a knee, and up again")
	await at(16.4, 7.0, -1.1)
	await frames(10)
	once = {roll = true}
	top = 0.0
	await frames(120)
	yes(top > 12.0, "the bass throws him %.1f m up" % top)
	await at(-3.0, 0, -7.0, PI * 0.5)
	once = {hand = true}
	await frames(3)
	yes(h.state == "ram", "rams")
	await until(["stand"], 90)
	await at(18.6, 0, 13.0, PI * 0.5)
	want = Vector3(1, 0, 0)
	n = int(news.get("bonk", 0)) + int(news.get("butt", 0))
	once = {hand = true}
	await frames(30)
	yes(int(news.get("bonk", 0)) + int(news.get("butt", 0)) > n, "horns against the wall: he bounces off")
	print("hearts")
	await at(-3.0, 0, -7.0)
	h.safe = 0.0
	h.hurt(Vector3(0, 0, 1))
	await frames(5)
	yes(h.state == "hurt" and h.hearts == 3, "one heart less")
	await until(["stand"], 120)
	h.hearts = 1
	h.safe = 0.0
	h.hurt(Vector3(0, 0, 1))
	await until(["out"], 90)
	yes(h.state == "out", "the last one: out")
	await frames(260)
	yes(h.state == "stand" and h.hearts == 4 and h.feet.distance_to(Vector3(8.2, 0, 3.2)) < 1.0, "wakes up at the start, with all of them")
	print("what holds, holds")
	for s: String in slip: yes(slip[s] < 0.05, "%s: a hand or foot that holds moves %.3f m" % [s, slip[s]])
	for s: String in miss: yes(miss[s] < 0.13, "%s: it is %.3f m from what it holds" % [s, miss[s]])
	for s: String in deep: yes(deep[s][0] < 0.10, "%s: %s %.3f m inside %s, he at %s" % [s, deep[s][3], deep[s][0], deep[s][1], deep[s][2]])
