extends "res://check_base.gd"
# Can every record be had? A robot with a controller goes after each of them, through the whole game: ROUTE=shelf,bass,... (all without it)
const ROUTES := {
	bass = [["up", 13.2, 1.5, 0.3], ["up", 14.9, 3.4, -0.6], ["bass", 16.4, -1.1], ["got", "bass"]],
	shelf = [["up", 13.2, 1.5, 0.3], ["up", 14.9, 3.4, -0.6], ["bass", 16.6, -5.6], ["up", 18.0, 12.6, -7.4], ["to", 17.5, -11.4], ["up", 17.4, 14.2, -13.0], ["up", 19.0, 16.8, -13.4], ["got", "shelf"]],
	spin = [["to", 11.0, 5.2], ["up", 12.0, 3.0, 5.0], ["up", 12.95, 5.6, 5.0], ["up", 13.7, 8.7, 5.0], ["up", 15.6, 10.3, 5.0], ["to", 17.0, 5.7], ["got", "spin"]],
	strike = [["to", -7.8, 11.3], ["bowl"], ["got", "strike"]],
	train = [["train"], ["got", "train"]],
	dark = [["bugs"], ["got", "dark"]],
	wire = [["to", 9.0, -13.4], ["cloth", 9.0, -15.0], ["top", 23.8], ["to", 12.0, -15.1], ["wire"], ["up", -8.6, 12.2, 15.1], ["leap", -4.0, 12.6, 15.0], ["to", 1.0, 15.0], ["got", "wire"]],
}
var fail := ""
func watch() -> void:
	var f: Vector3 = h.feet
	if not (is_finite(f.x) and absf(f.x) < 20.3 and absf(f.z) < 16.3 and f.y > -0.1): fail = "he is out of the room at %s" % f
func heard(w: String, m: Variant) -> void:
	if OS.has_environment("SAY") and not w in ["foot", "cloth", "grip", "dust", "sparks", "scrape"]: print("        . ", w, " ", m if not m is Dictionary else "", "  at ", h.feet)
func step(q: Array) -> bool:
	match q[0]:
		"to": return await to(q[1], q[2])
		"up": return await up(q[1], q[2], q[3], 14.0)
		"leap":
			var d: Vector3 = off(q[1], q[3]).normalized()
			want = d
			for i in 90:
				await frame()
				if h.state == "stand" and float(r.floor_at(h.feet + d * 0.45, 0.1, h.feet.y + 0.2, r.near(h.feet))[0]) < h.feet.y - 1.0: break
			await jump(26)
			return await up(q[1], q[2], q[3], 6.0)
		"bass":                              # onto the cone, up, slam, and wherever he wants to go from up there
			await step(["to", 16.4, -1.1])
			var n := 0
			for i in 900:
				want = off(16.4, -1.1).limit_length(1.0)
				if h.state == "stand": await jump(20)
				if h.state == "air" and h.v.y < 1.0 and h.feet.y > 5.0 and n == 0:
					n = 1
					once = {roll = true}
				await frame()
				if n == 1 and h.v.y > 18.0: break
			for i in 90:
				want = off(q[1], q[2]).limit_length(1.0) if h.feet.y > 9.0 else Vector3.ZERO
				await frame()
				if h.state != "air": break
			return true
		"bowl":
			for k in 9:
				await step(["to", r.ball.p.x - 2.4, r.ball.p.z])
				if absf(r.ball.p.z - 11.3) > 1.2:                     # shoved away: waits until it is back
					want = Vector3.ZERO
					await frames(420)
					continue
				want = Vector3(1, 0, 0)
				for i in 14: await frame()
				once = {hand = true}
				for i in 420:
					want = Vector3.ZERO
					await frame()
					if r.record("strike").there: return true
			return false
		"train":
			for i in 2400:
				var e: Vector3 = r.record("train").p
				var d: Vector3 = e - h.feet
				d.y = 0.0
				want = d.normalized() if d.length() < 3.0 or r.record("train").got else Vector3.ZERO
				if h.state == "stand" and d.length() < 2.6 and h.feet.y < 1.9: await jump(26)
				await frame()
				if r.record("train").got: return true
				if d.length() > 3.0 and h.state == "stand":       # waits beside the line where it comes
					var a: Vector2 = r.on_path(r.train_s + 9.0)
					var c := off(a.x, a.y)
					want = c.normalized() if c.length() > 1.3 else (-c.normalized() * 0.5 if c.length() < 1.0 else Vector3.ZERO)
			return false
		"bugs":
			await step(["to", -9.4, 9.0])
			for i in 5400:
				var b: Dictionary = {}
				for c: Dictionary in r.bugs: if c.dark and c.state in ["walk", "mad", "tired"] and (b.is_empty() or (c.p as Vector3).distance_to(h.feet) < (b.p as Vector3).distance_to(h.feet)): b = c
				if r.record("dark").there: return true
				if b.is_empty(): 
					await frame()
					continue
				var d: Vector3 = (b.p - h.feet) * Vector3(1, 0, 1)
				want = d.normalized()
				if h.state == "stand" and d.length() < 2.2 and h.ahead().dot(want) > 0.9: once = {hand = true}
				await frame()
			return false
		"cloth":
			for i in 240:
				want = off(q[1], q[2] - 1.0).normalized()
				if h.state == "stand" and i % 40 == 30: await jump(12)
				await frame()
				if h.state == "cloth": return true
			return false
		"top":
			for i in 1200:
				want = Vector3(0, 0, -1)
				await frame()
				if h.state == "stand": return absf(h.feet.y - q[1]) < 0.5
			return false
		"wire":
			for i in 240:
				want = Vector3(11.8 - h.feet.x, 0, 0.9).limit_length(0.5)
				await frame()
				if h.state == "grind": break
			if h.state != "grind": return false
			want = Vector3.ZERO
			for i in 1500:
				await frame()
				if h.state == "stand": return h.feet.y > 11.0
				if h.state == "air": want = Vector3(-0.4, 0, 0.2)
			return false
		"got":
			for i in 420:
				var rec: Dictionary = r.record(q[1])
				if rec.got: break
				if rec.there:
					var d: Vector3 = rec.p - h.feet
					want = Vector3(d.x, 0, d.z).limit_length(1.0)
					if h.state == "stand" and d.y > 1.7 and Vector2(d.x, d.z).length() < 1.6: await jump(24)
				await frame()
			return r.record(q[1]).got
	return false
func go() -> void:
	var all: PackedStringArray = OS.get_environment("ROUTE").split(",", false) if OS.has_environment("ROUTE") else PackedStringArray(ROUTES.keys())
	await begin()
	for id: String in all:
		var ok := false
		var t0: float = p.time
		for go_ in 3:
			await skip()
			p.home()
			h.hearts = 4
			want = Vector3.ZERO
			for i in 10: await frame()
			ok = true
			for q: Array in ROUTES[id]:
				if OS.has_environment("SAY"): print("   -> ", q, " from ", h.feet, " ", h.state)
				if not await step(q):
					print("    %s: stopped at %s, he was at %s %s" % [id, q, h.feet, h.state])
					ok = false
					break
			if ok: break
		var found: bool = r.record(id).got
		if not found: bad += 1
		print("%s  %-7s %.0f s, %d notes on the way" % ["ok  " if found else "BAD ", id, p.time - t0, p.count])
		await frames(200)
	if fail != "":
		bad += 1
		print("BAD  ", fail)
