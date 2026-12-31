extends RefCounted
# What the player has set, and his best run. ui/menu.gd changes it, everybody else only reads:   Settings.of("sound")
#   sound music 0 to 100   mouse stick: how fast the camera turns, in percent   invert shake: true / false   graphics: 0 low, 1 medium, 2 high   best: most endless foes beaten in one life
const FILE := "user://vigil2.cfg"          # inside the launcher all games share user://
const FIRST := {sound = 80, music = 50, mouse = 100, stick = 100, invert = false, shake = true, graphics = 2, best = 0}
static var now := {}
static func of(key: String) -> Variant:
	if now.is_empty():
		now = FIRST.duplicate(); var f := ConfigFile.new()
		if f.load(FILE) == OK: for k: String in now: var v: Variant = f.get_value("set", k, now[k]); if typeof(v) == typeof(now[k]): now[k] = v if v is bool else clampi(v, least(k), 1000000 if k == "best" else most(k))          # a spoilt line changes nothing
	return now[key]
static func put(key: String, v: Variant) -> void:
	if of(key) == v: return
	now[key] = v; var f := ConfigFile.new()
	for k: String in now: f.set_value("set", k, now[k])
	f.save(FILE)
static func least(key: String) -> int: return 20 if key in ["mouse", "stick"] else 0
static func most(key: String) -> int: return 300 if key in ["mouse", "stick"] else 2 if key == "graphics" else 100
static func decibel(key: String) -> float: return linear_to_db(maxf(0.0001, float(of(key)) / 100.0))
