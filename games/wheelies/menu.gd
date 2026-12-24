extends RefCounted
# The pages: what stands on them, where, and what a press does. hud.gd draws them. Everything to choose lies open in a grid.
const Doll := preload("doll.gd")
const Road := preload("road.gd")
const Race := preload("race.gd")
const KEYS := [["Left stick", "A D or arrows", "Steer"], ["Right trigger or A", "W or up", "Gas. Down on the second beep for a good start"], ["Left trigger or B", "S or down", "Brake, and backwards"], ["Right bumper", "Space or Enter", "Hop. Hold it while you turn to drift"], ["Let go of a drift", "", "A boost: blue, orange, pink. Longer is better"], ["Right bumper in the air", "Space or Enter", "A trick off a ramp, and a boost when you land"], ["Left bumper or X", "J, F or Shift", "Use what you carry"], ["Stick down with it", "S or down", "Throw a yarn ball behind you"], ["Y", "Q", "Look back"], ["Stay behind another kart", "", "Slipstream"]]
const PACES := [["GENTLE", "Slower karts, and the others take it easy", "58c04c"], ["QUICK", "As it was meant to be", "ff9d2e"], ["WILD", "Very fast, and nobody waits for you", "ff3d5a"]]
var ring: Node
var trail: Array = ["main"]
var rows: Array = []
var at := 0
func name() -> String: return trail[-1]
func open(p: String) -> void:
	trail = [p]
	at = 0
	fill()
func go(p: String) -> void:
	trail.append(p)
	at = 0
	fill()
	if p == "pace": at = ring.set_.pace
	if p == "tracks": at = maxi(0, Road.ORDER.find(ring.track))
	if p == "who":
		ring.stand()
		ring.curs.clear()
		ring.seat_me()
	ring.hud.slide = 0.0
func back() -> void:
	ring.sounds.pick()
	if name() == "who" and ring.mode == "menu": ring.attract()
	if trail.size() > 1:
		trail.pop_back()
		at = 0
		fill()
		return
	match ring.mode:
		"pause": ring.resume()
		"over": pass
		"menu": go("leave")
func title() -> Array:
	match name():
		"tracks": return ["PICK A TRACK", "Beat the clock, alone with your own ghost" if ring.job == "trial" else "One race, eight karts"]
		"pace": return ["HOW FAST?", "Four tracks. Points for every place, most points take the cup" if ring.job == "cup" else ring.road_name(ring.track)]
		"who": return ["WHO IS DRIVING", "Press A, Space or Enter to join. Everybody picks at the same time"]
		"keys": return ["CONTROLS", "Controller, or keyboard. Two can share a keyboard: WASD with Space and F, arrows with Enter and Shift"]
		"options": return ["OPTIONS", ""]
		"leave": return ["LEAVE THE GAME?", ""]
		"pause": return ["PAUSED", ring.what()]
	return ["", ""]
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
func fill() -> void:
	var s: Dictionary = ring.set_
	rows = []
	match name():
		"main": rows = [r("cup", "CUP", "Four races, one winner"), r("race", "SINGLE RACE", "Pick a track and go"), r("trial", "TIME TRIAL", "Alone against the clock and your own ghost"), r("who", "WHO IS DRIVING", ring.who_text()), r("keys", "CONTROLS"), r("options", "OPTIONS"), r("leave", "LEAVE")]
		"tracks": for i in Road.ORDER.size(): rows.append({key = "track", id = Road.ORDER[i], name = Road.data()[Road.ORDER[i]].name, hint = Road.data()[Road.ORDER[i]].words})
		"pace": for i in 3: rows.append({key = "pace_", n = i, name = PACES[i][0], hint = PACES[i][1]})
		"who":
			for i in 8: rows.append({key = "kind", name = Doll.KINDS[i][1], n = i, icon = "who%d" % i})
			for i in 4: rows.append({key = "kart", name = Race.KARTS[i][0], hint = Race.KARTS[i][1], n = i, icon = "kart%d" % i})
			for i in 10: rows.append({key = "tone", n = i})
			for i in Doll.HATS.size(): rows.append({key = "hat", name = Doll.HATS[i][1], n = i, icon = "hat%d" % i})
			rows.append(r("done", "DONE"))
		"keys": for q: Array in KEYS: rows.append({key = "", name = q[2], value = q[0] + ("    ·    " + q[1] if q[1] != "" else "")})
		"options": rows = [t("sound", "SOUND", "%d%%" % s.sound), t("music", "MUSIC", "%d%%" % s.music), t("rumble", "RUMBLE", onoff(s.rumble)), t("help", "STEERING HELP", onoff(s.help), "Keeps you on the road. Off for those who trust themselves"), t("auto", "GAS BY ITSELF", onoff(s.auto), "You only steer, drift and throw"), t("beside", "TWO PLAYERS", "SIDE BY SIDE" if s.beside else "ABOVE EACH OTHER", "How two people share the screen"), t("low", "LIGHTER GRAPHICS", onoff(s.low), "For a computer that gets hot: softer picture, simple shadows")]
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"pause": rows = [r("resume", "GO ON"), r("again", "START THE RACE AGAIN"), r("keys", "CONTROLS"), r("options", "OPTIONS"), r("quit", "TO THE MENU")]
		"over":
			if ring.job == "cup": rows = [r("next", "NEXT RACE" if ring.leg < 3 else "THE CUP")]
			else: rows = [r("again", "ONCE MORE"), r("other", "ANOTHER TRACK"), r("quit", "TO THE MENU")]
		"podium": rows = [r("quit", "DONE")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
# Where everything stands, on a screen 1080 high and w wide.
func rects(w: float) -> Array:
	var o: Array = []
	var n := rows.size()
	var mid := w * 0.5
	match name():
		"main": for i in n: o.append(Rect2(96, 350 + i * 88, 560, 76))
		"tracks": for i in n: o.append(Rect2(mid - 740 + (i % 2) * 750, 212 + (i / 2) * 412, 730, 394))
		"pace": for i in n: o.append(Rect2(mid - 720 + i * 490, 330, 460, 420))
		"who":
			for i in 8: o.append(Rect2(mid - 700 + i * 176, 520, 166, 150))
			for i in 4: o.append(Rect2(mid - 700 + i * 352, 684, 342, 110))
			for i in 10: o.append(Rect2(mid - 700 + i * 140.8, 808, 131, 52))
			for i in 12: o.append(Rect2(mid - 700 + i * 117.4, 874, 108, 92))
			o.append(Rect2(mid - 220, 980, 440, 72))
		"keys": for i in n: o.append(Rect2(mid - 740, 214 + i * 82, 1480, 72))
		"over":
			if ring.job == "cup": o.append(Rect2(mid - 240, 968, 480, 76))
			else: for i in n: o.append(Rect2(mid - 735 + i * 495, 968, 480, 76))
		"podium": o.append(Rect2(mid - 200, 972, 400, 76))
		_: for i in n: o.append(Rect2(mid - 420, 300 + i * 96, 840, 82))
	return o
func near(from: int, d: Vector2i, w: float) -> int:
	var all := rects(w)
	if from >= all.size(): return 0
	var c: Vector2 = all[from].get_center()
	var best := from
	var low := 1e9
	var v := Vector2(d)
	var side := Vector2(v.y, v.x).abs()
	for wrap in 2:
		for i in all.size():
			if i == from: continue
			var q: Vector2 = all[i].get_center() - c
			var along := q.dot(v)
			var off := absf(q.dot(side))
			if wrap == 1: along = 6000.0 + along
			if along < 20.0: continue
			if d.x != 0 and off > all[from].size.y * 0.6: continue
			var s := along + off * (2.4 if d.x != 0 else 0.6)
			if s < low:
				low = s
				best = i
		if best != from: break
	return best
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if d.x != 0 and rows[at].get("turns", false):
		turn(d.x)
		return
	var n := near(at, d, ring.hud.w)
	if n != at:
		at = n
		ring.sounds.pick()
func turn(d: int) -> void:
	var k: String = rows[at].key
	var s: Dictionary = ring.set_
	ring.sounds.pick()
	match k:
		"sound", "music": s[k] = clampi(s[k] + d * 10, 0, 100)
		_: s[k] = not s[k]
	ring.apply()
	fill()
func press() -> void:
	if at >= rows.size(): return
	var q: Dictionary = rows[at]
	if q.get("turns", false):
		turn(1)
		return
	if q.key == "": return
	ring.sounds.pick(true)
	match q.key:
		"cup":
			ring.job = "cup"
			go("pace")
		"race", "trial":
			ring.job = q.key
			go("tracks")
		"track":
			ring.track = q.id
			if ring.job == "trial": ring.start_trial()
			else: go("pace")
		"pace_":
			ring.set_.pace = q.n
			if ring.job == "cup": ring.start_cup()
			else: ring.start_race()
		"who", "keys", "options", "leave": go(q.key)
		"stay": back()
		"leave_now": ring.leave()
		"resume": ring.resume()
		"again": ring.once_more()
		"next": ring.next_leg()
		"other": ring.to_menu("tracks")
		"quit": ring.to_menu()
