extends "res://check_base.gd"
# A robot delivers the parcel, the way the hall is meant to be used. It only ever presses buttons.
func say(ok: bool, what: String) -> bool:
	yes(ok, "%5.1f s  %s" % [g.time, what])
	return ok
func up_cabinet() -> bool:
	walk(-7.4, -2.4)
	for k in 3:
		run(1, {way = Vector3(0, 0, -1), jump = true, held = {jump = true}})
		for i in 80:
			run(1, {way = Vector3(0, 0, -1), held = {jump = true}})
			if h.state == "stand" and h.feet.y > 2.2: return true
		run(30)
	return false
func fetch(o: Dictionary) -> bool:
	for k in 4:
		var d: Vector3 = o.p - h.feet
		d.y = 0.0
		if d.length() > 0.85: walk(o.p.x - d.normalized().x * 0.72, o.p.z - d.normalized().z * 0.72, 0.1, 5.0)
		turn_to(o.p)
		hand()
		run(20)
		if h.load_ == o: return true
	return false
func hook_up() -> bool:
	for i in 1500:
		var best := {}
		for q: Dictionary in room.hooks: if q.load == null and q.rest <= 0.0 and (best.is_empty() or room.bar(q).distance_to(h.feet) < room.bar(best).distance_to(h.feet)): best = q
		if best.is_empty(): run(1); continue
		var w: Vector3 = room.bar(best)
		var flat := Vector3(w.x - h.feet.x, 0, w.z - h.feet.z)
		if h.state == "stand" and flat.length() < 1.4: run(1, {way = flat.normalized(), jump = true, held = {jump = true}})
		elif h.state == "air": run(1, {way = flat.normalized() * minf(1.0, flat.length() * 3.0), held = {jump = true}})
		else: run(1)
		if h.state == "hook": return true
	return false
func go() -> void:
	var o: Dictionary = room.parcel()
	g.begin()
	run(30)
	# first the scale: two sacks on the far pan
	var sacks: Array = room.things.filter(func (q: Dictionary) -> bool: return q.kind == "sack")
	walk(-6.4, 1.6)
	walk(3.5, -2.2, 0.2, 5.0)
	for i in 2:
		say(fetch(sacks[i]), "has a sack")
		walk(6.0 + i * 0.6, -2.6 - i * 0.8, 0.15, 5.0)
		turn_to(Vector3(h.feet.x, 0, -6.9))
		hurl(40)
		run(200)
		print("        sack at ", sacks[i].p.snappedf(0.1), " pans ", snappedf(room.pans[0].hi.y, 0.01), " ", snappedf(room.pans[1].hi.y, 0.01))
	say(room.pans[0].hi.y > 4.3, "two sacks on the far pan, the near one is up")
	walk(1.0, -2.6); walk(-1.2, 2.5); walk(-3.3, 3.05)
	say(fetch(o), "has the parcel")
	walk(-6.0, 0.5); walk(-7.4, -1.2)
	turn_to(Vector3(-7.4, 0, -6))
	hurl(45)
	run(90)
	say(o.p.y > 2.25, "it lies on the cabinet %s" % o.p.snappedf(0.1))
	say(up_cabinet(), "climbed after it")
	walk(-7.75, -4.9)
	if not h.reach_for().is_empty() and h.reach_for()[0] == "lever": hand()
	run(30)
	say(room.running, "the belt runs")
	say(fetch(o), "has the parcel again")
	walk(-7.4, -7.2, 0.15, 5.0)
	# with the parcel past the presses, each time it goes up
	news.clear()
	for p: float in [-4.6, -1.5]:
		var b: Dictionary = room.presses[0 if p < -4.0 else 1]
		for i in 500:
			run(1, {way = Vector3(clampf((p - 1.35 - h.feet.x) * 2.0 - 0.45, -1, 1), 0, clampf((-7.2 - h.feet.z) * 2.0, -0.5, 0.5))})
			if absf(h.feet.x - p + 1.35) < 0.3 and b.lo.y > 3.75 and b.move.y > -0.0001: break
		for i in 200:
			run(1, {way = Vector3(1, 0, clampf((-7.2 - h.feet.z) * 2.0, -0.5, 0.5)).normalized()})
			if h.feet.x > p + 1.2: break
	say(h.feet.x > -0.5 and not news.has("flat") and h.load_ == o, "past both presses with it")
	for i in 60: run(1, {way = Vector3(clampf((0.0 - h.feet.x) * 3.0 - 0.45, -1, 1), 0, clampf((-6.9 - h.feet.z) * 2.0, -0.5, 0.5))})
	turn_to(Vector3(2.92, 0, -6.9))
	run(1, {hand = true, held = {hand = true}})
	run(26, {held = {hand = true}})
	for i in 80: run(1, {way = Vector3(clampf((0.9 - h.feet.x) * 3.0 - 0.34, -1, 1), 0, 0)})
	var by_hook: bool = not o.hook.is_empty()
	say(by_hook or o.p.y > 4.3, "threw it up %s %s" % ["at a hook, which took it" if by_hook else "onto the near pan", o.p.snappedf(0.1)])
	var up := false
	for k in 3:
		for i in 60: run(1, {way = Vector3(clampf((1.1 - h.feet.x) * 3.0 - 0.34, -1, 1), 0, 0)})
		run(1, {way = Vector3(1, 0, 0), jump = true, held = {jump = true}})
		for i in 90:
			run(1, {way = Vector3(1, 0, 0), held = {jump = true}})
			if h.state == "stand": break
		if h.feet.y > 4.2: up = true; break
	say(up, "climbed onto it")
	if not by_hook: say(fetch(o), "has the parcel")
	walk(2.92, -6.2, 0.15, 3.0)
	var hung := by_hook
	for i in 1200:
		run(1)
		if h.load_ != o: break
		h.wind = 0.4
		var a: Dictionary = h.aim()
		h.wind = -1.0
		for q: Dictionary in room.hooks:
			var d: Vector3 = room.bar(q) - h.feet
			if q.load == null and d.x > -0.6 and d.x < 1.2 and d.z > 0.5 and d.z < 2.2:
				turn_to(room.on_path(q.s + room.LINE_SPEED * 1.0))
				hurl(12)
				for j in 60:
					run(1)
					if not o.hook.is_empty(): hung = true; break
				break
		if hung or h.load_ != o: break
	say(hung, "the parcel hangs on a hook")
	say(hook_up(), "hangs on another")
	for i in 1500:
		run(1)
		if h.feet.x > 7.9 and h.feet.z > 2.6: break
	run(1, {jump = true})
	run(60)
	say(absf(h.feet.y - 4.4) < 0.02, "on the balcony %s" % h.feet.snappedf(0.1))
	for i in 1200:
		if o.hook.is_empty(): break
		run(1)
	run(60)
	say(o.p.y > 4.3 and fetch(o), "the parcel came too %s" % o.p.snappedf(0.1))
	walk(8.9, 4.6, 0.2, 4.0)
	turn_to(room.mouth())
	hurl(20)
	run(400)
	say(news.has("posted") and news.has("done"), "posted")
