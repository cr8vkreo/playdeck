extends "res://check_base.gd"
# Every move by itself, measured.
func top_of(n: int, w := {}) -> float:
	var t: float = h.feet.y
	for i in n:
		run(1, w)
		t = maxf(t, h.feet.y)
	return t
const F := Vector3(0, 0, -1)
const HOLD := {held = {jump = true}}
func go() -> void:
	print("-- on his feet")
	at(-7.3, 0, 4)
	run(1, {way = F})
	yes(h.v.length() > 0.3, "he starts in the same moment (%.2f m/s)" % h.v.length())
	run(20, {way = F})
	yes(h.v.length() > 4.5, "full speed after a third of a second (%.1f)" % h.v.length())
	var z: float = h.feet.z
	run(20)
	yes(z - h.feet.z < 0.55 and h.v.length() < 0.05, "stops within half a metre (%.2f)" % (z - h.feet.z))
	at(-3, 0, 0)
	run(1, {jump = true, held = {jump = true}})
	yes(h.v.y > 5.0, "jumps in the same moment")
	var a := top_of(70, HOLD)
	run(1, {jump = true})
	var b := top_of(60)
	yes(a > 1.4 and a < 1.7 and b > 0.45 and b < 0.85, "a held jump %.2f m, a tapped one %.2f m" % [a, b])
	run(60)
	run(1, {way = F, jump = true, held = {jump = true}})
	var second := false
	for i in 80:
		run(1, {way = F, held = {jump = true}})
		if h.state == "stand":
			run(1, {way = F, jump = true, held = {jump = true}})
			second = true
			break
	var c := top_of(60, {way = F, held = {jump = true}})
	yes(second and c > a + 0.4, "the second in a row goes higher: %.2f m" % c)
	at(-3, 0, 0)
	run(1, {jump = true, held = {jump = true}})
	run(22, HOLD)
	run(1, {roll = true})
	run(12)
	var y: float = h.feet.y
	run(30)
	yes(news.has("slam") and y > 0.0 and h.feet.y < 0.01, "drops hard out of the air")
	at(-3, 0, 2)
	z = h.feet.z
	run(1, {roll = true, way = F})
	var seen: bool = h.state == "roll"
	run(40, {way = F})
	yes(seen and z - h.feet.z > 2.5, "rolls %.1f m" % (z - h.feet.z))
	print("-- edges and walls")
	at(-9, 0, -2.0)
	run(1, {way = F, jump = true, held = {jump = true}})
	var hung := false
	for i in 50:
		run(1, {way = F, held = {jump = true}})
		if h.state == "hang": hung = true; break
	yes(hung, "catches the edge of the big cabinet")
	var x: float = h.feet.x
	run(40, {way = Vector3(1, 0, 0)})
	yes(h.state == "hang" and h.feet.x > x + 0.3, "goes along it hand over hand (%.2f m)" % (h.feet.x - x))
	run(50, {way = F})
	yes(h.state == "stand" and absf(h.feet.y - 2.3) < 0.02, "climbs up (%.2f)" % h.feet.y)
	at(0.3, 0, 6.8)
	run(1, {way = Vector3(1, 0, 0), jump = true, held = {jump = true}})
	var d := 1.0
	var t := 0.0
	for i in 200:
		var j: bool = h.wall_t < 0.02 and h.v.y < 3.0 and h.state == "air"
		if j: d = signf(h.wall_n.x)
		run(1, {way = Vector3(d, 0, 0), jump = j, held = {jump = true}})
		t = maxf(t, h.feet.y)
	yes(t > 3.8, "kicks off the two shelves up to %.2f m" % t)
	at(-9.7, 3.0, 0.7)
	var u := top_of(90, HOLD)
	run(60)
	at(-9.7, 2.2, 0.7)
	t = 0.0
	for i in 90:
		run(1, HOLD)
		if i > 25: t = maxf(t, h.feet.y)
	yes(t > 2.6, "the sacks throw him up to %.2f m" % t)
	print("-- ladder")
	at(6.6, 0, 3.55, -PI / 2)
	yes(not h.reach_for().is_empty() and h.reach_for()[0] == "ladder", "the ladder is offered")
	hand()
	run(150, {up = 1.0})
	yes(absf(h.feet.y - 4.4) < 0.02 and h.state == "stand", "up the ladder to %.2f" % h.feet.y)
	walk(7.6, 3.55)
	turn_to(Vector3(6.5, 0, 3.55))
	var way_down: bool = not h.reach_for().is_empty() and h.reach_for()[0] == "ladder"
	hand()
	run(200, {up = -1.0})
	yes(way_down and h.feet.y < 0.02, "and down again (%.2f)" % h.feet.y)
	print("-- things")
	room.reset()
	at(-3.3, 0, 3.2, PI)
	hand()
	run(20)
	yes(h.load_.get("kind", "") == "parcel", "picks up the parcel")
	run(30, {way = Vector3(-1, 0, 0)})
	yes(h.v.length() > 3.0 and h.v.length() < 4.2, "carries it, a little slower (%.1f)" % h.v.length())
	run(1, {roll = true})
	run(20)
	yes(h.load_.is_empty() and room.parcel().p.y < 0.01, "puts it down")
	walk(-6, 1.0)
	walk(room.parcel().p.x + 0.7, room.parcel().p.z + 0.1)
	turn_to(room.parcel().p)
	hand(); run(20)
	at(-6, 0, 0, 0)
	hand(); run(12)
	room.reset()
	var o: Dictionary = room.things.filter(func (q: Dictionary) -> bool: return q.kind == "crate")[0]
	walk(o.p.x - 0.75, o.p.z)
	turn_to(o.p)
	hand(); run(20)
	yes(h.load_.get("kind", "") == "crate", "picks up a crate")
	h.feet = Vector3(-4, 0, 0)
	h.yaw = 0.0
	run(3)
	var p: Vector3 = h.feet
	hurl(45)
	t = 0.0
	for i in 120:
		run(1)
		t = maxf(t, o.p.y)
	yes(o.p.distance_to(p) > 4.0 and t > 2.3 and o.calm, "throws it %.1f m far and %.1f m high" % [o.p.distance_to(p), t])
	walk(-2, 1.2)
	room.reset()
	at(-0.8, 0, -4.4, PI / 2)
	var car: float = room.trolley.lo.x
	run(1, {hand = true, held = {hand = true}})
	run(100, {way = Vector3(1, 0, 0), held = {hand = true}})
	var pulled: float = room.trolley.lo.x - car
	yes(h.feet.x < -0.45, "the buffer behind him stops the pull, nothing squeezes him (%.2f)" % h.feet.x)
	run(90, {way = Vector3(-1, 0, 0), held = {hand = true}})
	yes(room.trolley.lo.x < car + pulled - 0.5, "pushes the trolley (%.2f, pulled %.2f)" % [room.trolley.lo.x, pulled])
	at(room.trolley.lo.x - 0.4, 0, -4.4, -PI / 2)
	car = room.trolley.lo.x
	run(1, {hand = true, held = {hand = true}})
	run(100, {way = Vector3(-1, 0, 0), held = {hand = true}})
	yes(room.trolley.lo.x < car - 0.8, "pulls it from the other side (%.2f m)" % (car - room.trolley.lo.x))
	run(2)
	print("-- machines")
	at(-7.75, 2.3, -4.7, 0.0)
	hand(); run(40)
	yes(room.running, "the lever starts the belt")
	at(-6.6, 2.3, -7.2, -PI / 2)
	news.clear()
	var low := 99.0
	for i in 700:
		run(1)
		low = minf(low, h.feet.y)
	yes(news.has("flat"), "standing still he gets pressed flat, pops up again and rides on (at x %.1f)" % h.feet.x)
	yes(h.state != "flat" and h.feet.x > 1.3, "and leaves the belt by himself")
	room.reset()
	var pan: Dictionary = room.pans[0]
	at((pan.lo.x + pan.hi.x) * 0.5, pan.hi.y + 0.01, -6.9)
	run(240)
	yes(h.feet.y < 0.3, "his weight brings a pan down (%.2f)" % h.feet.y)
	var sacks: Array = room.things.filter(func (q: Dictionary) -> bool: return q.kind == "sack")
	for i in 2:
		room.throw_(sacks[i], Vector3(6.0 + i * 0.65, 5.0, -6.9), Vector3.ZERO)
		run(60)
	run(300)
	yes(h.feet.y > 4.2, "two sacks on the other pan lift him to %.2f" % h.feet.y)
	news.clear()
	walk(2.92, -6.05)
	var got := false
	for i in 1500:
		var best := {}
		for q: Dictionary in room.hooks:
			if q.load == null and q.rest <= 0.0 and (best.is_empty() or room.bar(q).distance_to(h.feet) < room.bar(best).distance_to(h.feet)): best = q
		var soon: Vector3 = room.on_path(best.s + (room.LINE_SPEED * 0.35 if h.state == "stand" else 0.0))
		var w: Vector3 = Vector3(soon.x, room.bar(best).y, soon.z)
		var flat := Vector3(w.x - h.feet.x, 0, w.z - h.feet.z)
		if h.state == "stand" and h.feet.y > 4.0 and flat.length() < 1.3: run(1, {way = flat.normalized(), jump = true, held = {jump = true}})
		elif h.state == "air": run(1, {way = flat.normalized() * minf(1.0, flat.length() * 3.0), held = {jump = true}})
		else: run(1)
		if h.state == "hook":
			got = true
			break
	yes(got, "catches a hook from there")
	var there := false
	for i in 1500:
		run(1)
		if h.feet.x > 7.6 and h.feet.z > 2.6: there = true; break
	run(1, {jump = true}); run(60)
	yes(there and absf(h.feet.y - 4.4) < 0.02, "rides it to the balcony (%s)" % h.feet.snappedf(0.1))
	room.reset()
	at(8.8, 4.4, 4.2, PI)
	o = room.parcel()
	h.take(o); run(20)
	turn_to(room.mouth())
	news.clear()
	hurl(22)
	for i in 160:
		run(1)
	yes(news.has("posted") or o.gone >= 0.0 or g.end_t >= 0.0, "into the chute with it")
	run(500)
	yes(news.has("done"), "and the night is done")
