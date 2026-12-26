extends RefCounted
# The pages: what stands on them, where, and what a press does. hud.gd draws them. Everything to choose lies open in a grid.
const Signs := preload("res://signs.gd")
const Doll := preload("doll.gd")
const Road := preload("road.gd")
const Race := preload("race.gd")
const Crew := preload("crew.gd")
const Items := preload("items.gd")
# What it does, the button, the key, and more about it.
const KEYS := [["GAS", "R2 or A", "W or up", "Press it on the second beep and you shoot off the line"], ["STEER", "Left stick", "A D or arrows", "Easy into a bend, then hold it"], ["BRAKE", "L2 or B", "S or down", "Keep holding it to go backwards"], ["LOOK BACK", "Y", "Q", "See who is about to pass you"], ["SLIPSTREAM", "Stay close behind", "Stay close behind", "Then swing out and fly past"],
	["DRIFT", "R1 and turn", "Space and turn", "Let go for a boost: blue, orange, violet. Longer is better"], ["TRICK", "R1 off a ramp", "Space off a ramp", "A boost when you land"], ["USE AN ITEM", "L1 or X", "J, F or Shift", "Whatever the box gave you"], ["THROW IT BACK", "Stick down and L1", "S and J", "The Eight Ball rolls behind you"], ["CAPS", "Drive over them", "Drive over them", "Ten bottle caps and you are at your fastest"]]
const PACES := [["GENTLE", "Slower karts, and the others take it easy", "17c3b2"], ["QUICK", "As it was meant to be", "ffb21a"], ["WILD", "Very fast, and nobody waits for you", "ff3a1c"]]
# The drivers as they stand in the grid: light, medium, heavy. -1 is whoever the dice says.
const GRID := [3, 5, 7, 4, 0, 1, 6, 2, -1]
const HEFT := ["LIGHT", "MEDIUM", "HEAVY"]
const HEFTS := ["Quick off the line, easy to push around", "A bit of everything", "Fast once they roll, and hard to move"]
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
	if p == "crew":
		at = ring.seats[0].look.kind
		ring.meet(at)
	if picks(): ring.choose()
	ring.hud.slide = 0.0
# Pages where everybody has a pointer of their own.
func picks() -> bool: return name() in ["drivers", "karts"]
# After the kart: the road, or how fast.
func onward() -> void: go("pace" if ring.job == "cup" else "tracks")
func back() -> void:
	ring.sounds.pick()
	if trail.size() > 1:
		trail.pop_back()
		at = 0
		fill()
		ring.hud.slide = 0.0
		if picks(): ring.choose()
		elif name() == "main" and ring.mode == "menu" and ring.scene != "demo": ring.attract()
		return
	match ring.mode:
		"pause": ring.resume()
		"over": pass
		"menu": go("leave")
func title() -> Array:
	match name():
		"tracks": return ["PICK A TRACK", "Beat the clock, alone with your own ghost" if ring.job == "trial" else "One race, eight karts"]
		"pace": return ["HOW FAST?", "Four tracks. Points for every place, most points take the cup" if ring.job == "cup" else ring.road_name(ring.track)]
		"drivers": return ["PICK YOUR DRIVER", "Alone against the clock" if ring.job == "trial" else "More people? Press %s on another controller, or Shift and Enter on the keyboard" % Signs.b("A")]
		"karts": return ["PICK YOUR KART", "Whoever you are, any kart will have you"]
		"crew": return ["THE CREW", "Whoever wins the Cup holds the keys to every road on the Block for a year"]
		"guide": return ["GUIDE", "Two can share a keyboard: WASD with Space and F, arrows with Enter and Shift"]
		"options": return ["SETTINGS", ""]
		"leave": return ["LEAVE THE GAME?", ""]
		"pause": return ["PAUSED", ring.what()]
	return ["", ""]
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
# A setting: every answer it has, and which one counts.
static func t(k: String, n: String, all: Array, on: int, hint := "") -> Dictionary: return {key = k, name = n, all = all, on = on, hint = hint, turns = true}
static func yes(k: String, n: String, v: bool, hint := "") -> Dictionary: return t(k, n, ["OFF", "ON"], int(v), hint)
func fill() -> void:
	var s: Dictionary = ring.set_
	rows = []
	match name():
		"main": rows = [r("cup", "CUP", "Four races, one winner"), r("race", "SINGLE RACE", "Pick a track and go"), r("trial", "TIME TRIAL", "Alone against the clock and your own ghost"), r("crew", "THE CREW", "Eight drivers, eight stories. Who they are and what they want"), r("guide", "GUIDE", "Every button and every trick on one page"), r("options", "SETTINGS", "Sound, help with driving, the split screen"), r("leave", "LEAVE", "Out of the kart")]
		"tracks": for i in Road.ORDER.size(): rows.append({key = "track", id = Road.ORDER[i], name = Road.data()[Road.ORDER[i]].name, hint = Road.data()[Road.ORDER[i]].words})
		"pace": for i in 3: rows.append({key = "pace_", n = i, name = PACES[i][0], hint = PACES[i][1]})
		"drivers": for i: int in GRID: rows.append({key = "kind", name = Crew.of(i).name if i >= 0 else "ANYBODY", n = i, icon = "who%d" % i})
		"karts":
			for i in 4: rows.append({key = "kart", name = Race.KARTS[i][0], hint = Race.KARTS[i][1], n = i, icon = "kart%d" % i})
			for i in 10: rows.append({key = "tone", n = i})
		"crew": for i in 8: rows.append({key = "mate", name = Crew.of(i).name, n = i, icon = "who%d" % i})
		"guide": for q: Array in KEYS: rows.append({key = "", name = q[0], pad = q[1], keys = q[2], hint = q[3]})
		"options": rows = [t("sound", "SOUND", [], s.sound / 10), t("music", "MUSIC", [], s.music / 10), yes("rumble", "RUMBLE", s.rumble), yes("help", "STEERING HELP", s.help, "Keeps you on the road. Off for those who trust themselves"), yes("auto", "GAS BY ITSELF", s.auto, "You only steer, drift and throw"), t("beside", "TWO PLAYERS", ["ABOVE", "BESIDE"], int(s.beside), "How two people share the screen: one above the other, or side by side"), yes("low", "LIGHTER GRAPHICS", s.low, "For a computer that gets hot: softer picture, simple shadows")]
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"pause": rows = [r("resume", "GO ON"), r("again", "START AGAIN"), r("guide", "GUIDE"), r("options", "SETTINGS"), r("quit", "TO THE MENU")]; if ring.launcher.has("feedback"): rows.insert(rows.size() - 1, r("feedback", "FEEDBACK"))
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
		"main":
			for i in 3: o.append(Rect2(mid - 790 + i * 370, 400, 350, 480))
			for i in 4: o.append(Rect2(mid + 350 + (i % 2) * 226, 420 + (i / 2) * 160, 216, 140))
		"tracks": for i in n: o.append(Rect2(mid - 740 + (i % 2) * 750, 212 + (i / 2) * 412, 730, 394))
		"pace": for i in n: o.append(Rect2(mid - 720 + i * 490, 330, 460, 420))
		"drivers": for i in n: o.append(Rect2(mid + 176 + (i % 3) * 212, 196 + (i / 3) * 226, 200, 212))
		"karts":
			for i in 4: o.append(Rect2(mid + 80 + (i % 2) * 366, 196 + (i / 2) * 262, 354, 248))
			for i in 10: o.append(Rect2(mid + 80 + (i % 5) * 146.4, 780 + (i / 5) * 78, 134, 66))
		"crew": for i in n: o.append(Rect2(mid - 780 + (i % 2) * 186, 206 + (i / 2) * 196, 176, 184))
		"guide": for i in n: o.append(Rect2(mid - 770 + (i / 5) * 780, 210 + (i % 5) * 166, 760, 152))
		"options": for i in n: o.append(Rect2(mid - 640, 196 + i * 112, 1280, 96))
		"pause", "leave": for i in n: o.append(Rect2(mid - 330 + (40 if i % 2 else -40), (262 if n <= 5 else 236) + i * (142 if n <= 5 else 132), 660, 118))
		"over":
			if ring.job == "cup": o.append(Rect2(mid - 240, 968, 480, 76))
			else: for i in n: o.append(Rect2(mid - 735 + i * 495, 968, 480, 76))
		"podium": o.append(Rect2(mid - 200, 972, 400, 76))
		_: for i in n: o.append(Rect2(mid - 420, 300 + i * 96, 840, 82))
	return o
func near(from: int, d: Vector2i, w: float) -> int:
	var all := rects(w)
	if from >= all.size(): return 0
	if name() == "main" and from < 3 and d.y != 0: return from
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
			if d.x != 0 and (absf(q.y) < all[i].size.y * 0.5 or absf(q.y) < all[from].size.y * 0.5): off = 0.0          # a big wheel is beside every small one it reaches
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
		if name() == "crew": ring.meet(at)
# One of the answers that lie open.
func pick(n: int) -> void:
	var k: String = rows[at].key
	if k in ["sound", "music"]: ring.set_[k] = clampi(n, 0, 10) * 10
	else: ring.set_[k] = n > 0
	ring.sounds.pick()
	ring.apply()
	fill()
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
			go("drivers")
		"race", "trial":
			ring.job = q.key
			go("drivers")
		"track":
			ring.track = q.id
			if ring.job == "trial": ring.start_trial()
			else: go("pace")
		"pace_":
			ring.set_.pace = q.n
			if ring.job == "cup": ring.start_cup()
			else: ring.start_race()
		"crew", "guide", "options", "leave": go(q.key)
		"mate": ring.cheer(q.n)
		"stay": back()
		"leave_now": ring.leave()
		"resume": ring.resume()
		"again": ring.once_more()
		"next": ring.next_leg()
		"other": ring.to_menu("tracks")
		"quit": ring.to_menu()
		"feedback": ring.launcher.feedback.call()
