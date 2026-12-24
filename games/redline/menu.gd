extends RefCounted
# The pages: what stands on them, where, and what a press does. hud.gd draws them.
const Car := preload("car.gd"); const Racer := preload("racer.gd")
const TRACKS := [["coast", "CAPE SOLANO", "Sunset on the island road. One long tunnel, open bends"], ["canyon", "RED MESA RUN", "Midday heat. Arches, three ramps, falling rock"], ["neon", "NEON QUAY", "Night rain in the harbour. Tight corners, wet road"]]
const LEVELS := [["ROOKIE", "They wait for you when you fall back"], ["STREET", "A fair fight to the line"], ["OUTLAW", "Quick, rude, and they use the track against you"]]
const NAMES := {vesper = "VESPER", mako = "MAKO", bruiser = "BRUISER", wasp = "WASP", halo = "HALO"}
const KEYS := [["Left stick", "A D or arrows", "Steer"], ["R2", "W or up", "Gas. Press it on ONE for a fast start"], ["L2 or B, while turning", "Space or S", "Throw the car into a slide. Straighten up to leave it"], ["A or R1", "Shift", "Nitro. Tap, then hold: hot burn, wrecks who you hit"], ["X", "E", "Set off what is marked ahead: cranes, towers, ramps"], ["Brake in the air", "Space or S", "Flat spin. With the stick to a side: barrel roll"], ["L1", "Q", "Look behind you"], ["Y", "C", "Change the view"], ["Start", "Esc", "Pause"]]
var ring: Node; var trail: Array = ["main"]; var rows: Array = []; var at := 0; var kind := "race"
func name() -> String: return trail[-1]
func open(p: String) -> void: trail = [p]; at = 0; fill()
func go(p: String) -> void:
	trail.append(p); at = 0; fill(); if p == "tracks": for i in 3: if TRACKS[i][0] == ring.track: at = i
	if p == "levels": at = ring.level
func back() -> void:
	ring.sounds.pick(); if trail.size() > 1: trail.pop_back(); at = 0; fill(); ring.keep_save(); return
	match ring.mode:
		"pause": ring.resume()
		"over": ring.to_menu()
		"menu": go("leave")
func title() -> Array:
	match name():
		"tracks": return [{race = "RACE", chase = "PURSUIT", time = "TIME TRIAL"}[kind], {race = "Eight cars, two laps", chase = "No finish line. Outrun them until they have stopped you three times", time = "Three laps, empty road"}[kind]]
		"levels": return ["HOW GOOD ARE THEY", ""]
		"garage": return ["GARAGE", ""]
		"keys": return ["CONTROLS", "Controller, or keyboard"]
		"options": return ["OPTIONS", ""]
		"leave": return ["LEAVE THE GAME?", ""]
		"pause": return ["PAUSED", ring.where_text()]
	return ["", ""]
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
func fill() -> void:
	var s: Dictionary = ring.set_; rows = []
	match name():
		"main": rows = [r("race", "RACE", "Eight cars. Slides, wrecks, a road that falls on you"), r("chase", "PURSUIT", "You against every patrol car on the coast"), r("time", "TIME TRIAL", "Just you and the clock"), r("garage", "GARAGE", "Five cars, your colours"), r("keys", "CONTROLS"), r("options", "OPTIONS"), r("leave", "LEAVE")]
		"tracks": for q: Array in TRACKS: rows.append({key = "track", name = q[1], hint = q[2], id = q[0], best = ring.record_text(kind, q[0])})
		"levels": for i in 3: rows.append({key = "level", name = LEVELS[i][0], hint = LEVELS[i][1], n = i})
		"garage":
			for id: String in Car.IDS: rows.append({key = "car", name = NAMES[id], id = id, hint = Racer.SPECS[id].line})
			for i in 12: rows.append({key = "paint", n = i})
			for i in 6: rows.append({key = "livery", n = i, name = Car.LIVERIES[i].to_upper()})
			for i in 12: rows.append({key = "mark", n = i})
			rows.append(r("done", "DONE"))
		"keys": for q: Array in KEYS: rows.append({key = "", name = q[2], pad = q[0], board = q[1]})
		"options": rows = [t("line", "RACING LINE", ["OFF", "WHERE TO BRAKE", "ALWAYS"][s.line], "The colours on the road: green go, yellow lift, red brake"), t("assist", "STEERING HELP", ["OFF", "A LITTLE", "A LOT"][s.assist], "How much the car follows the road by itself"), t("auto", "AUTOMATIC GAS", onoff(s.auto), "You only steer, slide and boost"), t("police", "POLICE IN RACES", onoff(s.police), "They turn up when you drive like that"), t("traffic", "TRAFFIC", onoff(s.traffic)), t("view", "VIEW", ["BEHIND, FAR", "BEHIND, NEAR", "BONNET"][s.view]), t("cuts", "SHOW TAKEDOWNS", onoff(s.cuts), "The camera follows a car that you wreck, and yours drives on"), t("kmh", "SPEED IN", "KM/H" if s.kmh else "MPH"), t("sound", "SOUND", "%d%%" % s.sound), t("music", "MUSIC", "%d%%" % s.music), t("rumble", "RUMBLE", onoff(s.rumble)), t("low", "LIGHTER GRAPHICS", onoff(s.low), "For a computer that gets hot: softer picture, no glow")]
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"pause": rows = [r("resume", "GO ON"), r("again", "START AGAIN"), r("keys", "CONTROLS"), r("options", "OPTIONS"), r("quit", "TO THE MENU")]
		"over": rows = [r("again", "ONCE MORE"), r("next", "NEXT TRACK"), r("quit", "TO THE MENU")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
# Where everything stands, on a screen 1080 high and w wide.
func rects(w: float) -> Array:
	var o: Array = []; var n := rows.size(); var mid := w * 0.5; var R := w - 70.0 - 474.0
	match name():
		"main": for i in n: o.append(Rect2(96, 400 + i * 82, 520, 70))
		"tracks": for i in n: o.append(Rect2(mid - 780 + i * 530, 260, 500, 560))
		"levels": for i in n: o.append(Rect2(mid - 780 + i * 530, 380, 500, 260))
		"garage":
			for i in 5: o.append(Rect2(70, 210 + i * 112, 400, 98))
			for i in 12: o.append(Rect2(R + (i % 6) * 79, 252 + (i / 6) * 79, 70, 70))
			for i in 6: o.append(Rect2(R + (i % 2) * 237, 466 + (i / 2) * 68, 228, 60))
			for i in 12: o.append(Rect2(R + (i % 6) * 79, 726 + (i / 6) * 79, 70, 70))
			o.append(Rect2(R, 912, 465, 72))
		"keys": for i in n: o.append(Rect2(mid - 780, 240 + i * 78, 1560, 68))
		"options": for i in n: o.append(Rect2(mid - 780 + (i / 6) * 790, 250 + (i % 6) * 112, 770, 100))
		"over": for i in n: o.append(Rect2(mid - 780 + i * 526, 960, 508, 70))
		_: for i in n: o.append(Rect2(mid - 300, 380 + i * 84, 600, 72))
	return o
func near(from: int, d: Vector2i, w: float) -> int:
	var all := rects(w); if from >= all.size(): return 0
	var c: Vector2 = all[from].get_center(); var best := from; var low := 1e9; var v := Vector2(d); var side := Vector2(v.y, v.x).abs()
	for again in 2:
		for i in all.size():
			if i == from: continue
			var q: Vector2 = all[i].get_center() - c; var along := q.dot(v); var off := absf(q.dot(side)); if again == 1: along = 6000.0 + along
			if along < 20.0 or d.x != 0 and off > maxf(all[from].size.y, all[i].size.y) * 0.62: continue
			var s := along + off * 2.4; if s < low: low = s; best = i
		if best != from: break
	return best
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if d.x != 0 and rows[at].get("turns", false) and name() != "options": turn(d.x); return
	var n := near(at, d, ring.hud.w); if n != at: at = n; ring.sounds.pick()
func turn(d: int) -> void:
	var k: String = rows[at].key; var s: Dictionary = ring.set_; ring.sounds.pick()
	match k:
		"sound", "music": s[k] = posmod(s[k] + d * 10, 110)
		"line", "assist", "view": s[k] = posmod(s[k] + d, 3)
		_: s[k] = not s[k]
	ring.apply(); fill()
func press() -> void:
	if at >= rows.size(): return
	var q: Dictionary = rows[at]; if q.get("turns", false): turn(1); return
	if q.key == "": return
	ring.sounds.pick(true)
	match q.key:
		"race", "chase", "time": kind = q.key; go("tracks")
		"garage", "keys", "options", "leave": go(q.key)
		"track":
			ring.track = q.id; if kind == "race": go("levels")
			else: ring.start(kind)
		"level": ring.level = q.n; ring.start("race")
		"car": ring.look.car = q.id; ring.redress()
		"paint", "livery", "mark": ring.look[q.key] = q.n; ring.redress()
		"stay", "done": back()
		"leave_now": ring.leave()
		"resume": ring.resume()
		"again": ring.start(ring.kind)
		"next": ring.next_track()
		"quit": ring.to_menu()
