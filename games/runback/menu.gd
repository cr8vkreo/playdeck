extends RefCounted
# The pages: what stands on them and what pressing does. hud.gd draws them.
const Story := preload("story.gd")
var ring: Node
var trail: Array = []
var rows: Array = []
var at := 0
func name() -> String: return trail[-1][0] if not trail.is_empty() else ""
func open(p: String) -> void:
	trail = [[p, 0]]
	at = 0
	ring.hud.page_t = 0.0
	fill()
func go(p: String) -> void:
	trail[-1][1] = at
	trail.append([p, 0])
	at = 0
	ring.hud.page_t = 0.0
	fill()
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
static func pips(k: String, n: String, v: int) -> Dictionary: return {key = k, name = n, value = str(v), of = v, hint = "", turns = true}
func heading() -> Array:
	match name():
		"keys": return ["GUIDE", ""]
		"options": return ["SETTINGS", ""]
		"leave": return ["LEAVE THE STUDIO?", "What you have won is kept."]
		"over": return ["WIPE ALL FOUR TRACKS?", "The job starts again with an empty tape."]
		"pause": return ["PAUSED", ""]
	return ["", ""]
func fill() -> void:
	var s: Dictionary = ring.set_
	rows = []
	match name():
		"main":
			if ring.has_kept(): rows.append(r("on", "BACK TO THE JOB", "Your tracks are still on the desk"))
			rows.append(r("new", "START THE JOB", "Break in, record, run it back"))
			if ring.seen_open: rows.append(r("scene", "WATCH THE OPENING", "What Goldtooth did"))
			rows.append_array([r("keys", "GUIDE", "How it works, and every button"), r("options", "SETTINGS", "Sound, sticks, picture")])
			if ring.launcher.has("feedback"): rows.append(r("feedback", "FEEDBACK", "Tell us what is broken or what you wish for"))
			rows.append(r("leave", "LEAVE", ""))
		"pause":
			rows = [r("resume", "GO ON")]
			if ring.paused_ in ["rec", "count"]: rows.append(r("top", "THIS TAKE FROM THE TOP"))
			rows.append_array([r("keys", "GUIDE"), r("options", "SETTINGS"), r("over", "WIPE ALL TRACKS")])
			if ring.launcher.has("feedback"): rows.append(r("feedback", "FEEDBACK"))
			rows.append(r("quit", "TO THE TITLE"))
		"arm":
			for i in 4: rows.append({key = "track", n = i, name = "", hint = ""})
			rows.append({key = "master", name = "MASTER IT", hint = "", off = not ring.won})
		"options": rows = [pips("sound", "SOUND", s.sound / 10), pips("music", "MUSIC", s.music / 10), pips("stick", "CAMERA STICK", s.stick), pips("mouse", "MOUSE", s.mouse), t("invert", "CAMERA UP AND DOWN", "TURNED ROUND" if s.invert else "NORMAL"), t("rumble", "RUMBLE", onoff(s.rumble)), t("hints", "WHERE TO GO", onoff(s.hints), "A mark on the next thing the job needs"), t("low", "LOW GRAPHICS", onoff(s.low), "For a computer that gets hot"), r("back", "BACK")]
		"keys": rows = [r("back", "BACK")]
		"leave": rows = [r("yes", "LEAVE"), r("back", "STAY")]
		"over": rows = [r("sure", "WIPE THEM"), r("back", "KEEP THEM")]
		"result": rows = [r("fresh", "NEW JOB", "An empty tape"), r("tracks", "BACK TO THE TRACKS", "Better takes, more gold"), r("watch", "PLAY THE RECORD", "See it once more"), r("quit", "TO THE TITLE", "")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if name() == "keys":
		if d.x != 0:
			ring.hud.leaf = 1 - ring.hud.leaf
			ring.band.play("page", -8.0)
		return
	var n := at
	if name() in ["leave", "over", "result"]: n = posmod(at + d.x + d.y, rows.size())
	elif d.x != 0:
		if rows[at].get("turns", false): turn(d.x)
		return
	else: n = posmod(at + d.y, rows.size())
	if n != at:
		at = n
		ring.band.play("pick", -10.0)
func turn(d: int) -> void:
	var s: Dictionary = ring.set_
	var k: String = rows[at].key
	match k:
		"sound", "music": s[k] = clampi(s[k] + d * 10, 0, 100)
		"stick", "mouse": s[k] = clampi(s[k] + d, 1, 10)
		_: s[k] = not s[k]
	ring.apply()
	ring.band.play("pick", -8.0)
	fill()
func back() -> void:
	if name() == "options": ring.save()
	if trail.size() > 1:
		trail.pop_back()
		at = trail[-1][1]
		ring.hud.page_t = 0.0
		fill()
		ring.band.play("page", -10.0)
		return
	match name():
		"main": go("leave")
		"pause": ring.resume()
		"arm": ring.pause()
		"result": ring.to_menu()
# X on a track: what lay on it before comes back, or it is emptied.
func other() -> void:
	if name() == "arm" and at < 4: ring.swap(at)
func press() -> void:
	if rows.is_empty(): return
	var w: Dictionary = rows[at]
	if w.get("off", false):
		ring.band.play("no", -4.0)
		return
	if w.get("turns", false):
		turn(1)
		return
	ring.band.play("yes", -5.0)
	match w.key:
		"new", "fresh": ring.new_job(not ring.seen_open)
		"scene": ring.new_job(true)
		"on": ring.go_on()
		"sure": ring.new_job(false)
		"top": ring.arm(ring.job.armed, false)
		"track": ring.arm(w.n)
		"master", "watch": ring.master()
		"tracks": ring.back_to_tracks()
		"keys", "options", "leave", "over": go(w.key)
		"quit": ring.to_menu()
		"feedback": ring.launcher.feedback.call()
		"yes": ring.leave()
		"back": back()
		"resume": ring.resume()
