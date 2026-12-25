extends RefCounted
# The pages: what stands on them and what pressing does. hud.gd draws them.
var ring: Node
var trail: Array = []
var rows: Array = []
var at := 0
func name() -> String: return trail[-1][0] if not trail.is_empty() else ""
func open(p: String) -> void:
	trail = [[p, 0]]
	at = 0
	fill()
func go(p: String) -> void:
	trail[-1][1] = at
	trail.append([p, 0])
	at = 0
	fill()
static func r(k: String, n: String) -> Dictionary: return {key = k, name = n}
static func t(k: String, n: String, v: String) -> Dictionary: return {key = k, name = n, value = v, turns = true}
static func pips(k: String, n: String, of: int) -> Dictionary: return {key = k, name = n, value = str(of), of = of, turns = true}
static func onoff(v: bool) -> String: return "On" if v else "Off"
static func clock(s: float) -> String: return "%d:%02d" % [int(s / 60.0), int(fmod(s, 60.0))]
func heading() -> String: return {main = "", options = "Options", keys = "Controls", leave = "Leave the hall?", pause = "Short break", done = "Posted!"}.get(name(), "")
func fill() -> void:
	var s: Dictionary = ring.set_
	rows = []
	match name():
		"main":
			rows = [r("play", "Play"), r("options", "Options"), r("keys", "Controls")]
			if ring.launcher.has("feedback"): rows.append(r("feedback", "Leave feedback"))
			rows.append(r("leave", "Exit"))
		"pause":
			rows = [r("resume", "Go on"), r("again", "Start the night again"), r("options", "Options"), r("keys", "Controls")]
			if ring.launcher.has("feedback"): rows.append(r("feedback", "Leave feedback"))
			rows.append(r("title", "To the title"))
		"options": rows = [pips("sound", "Sound", s.sound / 10), pips("music", "Music", s.music / 10), pips("stick", "Stick turns", s.stick), pips("mouse", "Mouse turns", s.mouse), t("invert", "Look up and down", "Turned round" if s.invert else "Normal"), t("rumble", "Vibration", onoff(s.rumble)), t("hints", "Hints", onoff(s.hints)), t("low", "Picture", "Light" if s.low else "Full")]
		"keys": rows = [r("back", "Back")]
		"leave": rows = [r("yes", "Leave"), r("back", "Stay")]
		"done": rows = [r("again", "Another night"), r("stay", "Stay and play about"), r("title", "To the title")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if name() == "leave":                 # beside each other
		at = posmod(at + d.x + d.y, rows.size())
		ring.sounds.play("pick", -10.0)
		return
	if d.x != 0:
		if rows[at].get("turns", false): turn(d.x)
		return
	if rows.size() < 2: return
	at = posmod(at + d.y, rows.size())
	ring.sounds.play("pick", -10.0)
func turn(d: int) -> void:
	var s: Dictionary = ring.set_
	var k: String = rows[at].key
	match k:
		"sound", "music": s[k] = clampi(s[k] + d * 10, 0, 100)
		"stick", "mouse": s[k] = clampi(s[k] + d, 1, 10)
		_: s[k] = not s[k]
	ring.apply()
	ring.sounds.play("pick", -8.0)
	fill()
func back() -> void:
	if name() == "options": ring.keep_save()
	if trail.size() > 1:
		trail.pop_back()
		at = trail[-1][1]
		fill()
		ring.sounds.play("page", -8.0)
		return
	match name():
		"main": go("leave")
		"pause": ring.resume()
func press() -> void:
	if rows.is_empty(): return
	var w: Dictionary = rows[at]
	if w.get("turns", false): return turn(1)
	ring.sounds.play("yes", -5.0)
	match w.key:
		"play", "again": ring.start()
		"options", "keys", "leave": go(w.key)
		"feedback": ring.launcher.feedback.call()
		"resume": ring.resume()
		"title": ring.to_menu()
		"stay": ring.stay()
		"yes": ring.leave()
		"back": back()
