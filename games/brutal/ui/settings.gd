extends RefCounted
# What the players have set. ui/menu.gd changes and saves it; everybody else only reads:   Settings.of("rumble")
#   sound music voice   0 to 100          rumble blood    true / false          shake   0 off, 1 half, 2 full
#   auto_1 auto_2       the one-button combo for that player (sim rules.auto)    level   1 to 4, the computer player
#   boxes meter dummy   training room     pad keys1 keys2  which button does what: action -> button or key (see PAD and KEYS)
# Actions: L M H S T D and, on the keyboard, also left right up down. Sim.BIT has the same letters.
const FILE := "user://brutal.cfg"
const FIRST := {sound = 80, music = 50, voice = 80, rumble = true, blood = true, shake = 2, auto_1 = true, auto_2 = true, level = 2, boxes = false, meter = 1, dummy = 0}
const PAD := {L = "X", M = "Y", H = "B", S = "A", T = "R2", D = "R1"}
const KEYS := [{left = KEY_A, right = KEY_D, up = KEY_W, down = KEY_S, L = KEY_F, M = KEY_G, H = KEY_H, S = KEY_V, T = KEY_B, D = KEY_C},
	{left = KEY_LEFT, right = KEY_RIGHT, up = KEY_UP, down = KEY_DOWN, L = KEY_KP_4, M = KEY_KP_5, H = KEY_KP_6, S = KEY_KP_2, T = KEY_KP_3, D = KEY_KP_1}]
# Buttons of a controller by the names in signs.gd. L2 and R2 are axes: JOY_AXIS_TRIGGER_LEFT and _RIGHT over 0.4.
const JOY := {A = JOY_BUTTON_A, B = JOY_BUTTON_B, X = JOY_BUTTON_X, Y = JOY_BUTTON_Y, L1 = JOY_BUTTON_LEFT_SHOULDER, R1 = JOY_BUTTON_RIGHT_SHOULDER}
static var now := {}
static func ready_() -> void:
	if not now.is_empty(): return
	now = FIRST.duplicate(); now.pad = PAD.duplicate(); now.keys1 = KEYS[0].duplicate(); now.keys2 = KEYS[1].duplicate()
	var f := ConfigFile.new()
	if f.load(FILE) != OK: return
	for k: String in now:
		var v: Variant = f.get_value("set", k, now[k])
		if typeof(v) != typeof(now[k]): continue          # a spoilt line changes nothing
		if v is Dictionary: for q in v: if now[k].has(q) and typeof(v[q]) == typeof(now[k][q]): now[k][q] = v[q]
		if not v is Dictionary: now[k] = v
static func of(key: String) -> Variant: ready_(); return now.get(key)
static func put(key: String, v: Variant) -> void:
	ready_(); now[key] = v; var f := ConfigFile.new()
	for k: String in now: f.set_value("set", k, now[k])
	f.save(FILE)
static func key_name(code: int) -> String:          # short, and what is printed on this keyboard
	if code >= KEY_KP_0 and code <= KEY_KP_9: return "NUM " + str(code - KEY_KP_0)
	var shown := DisplayServer.keyboard_get_keycode_from_physical(code as Key) if DisplayServer.get_name() != "headless" else code
	return OS.get_keycode_string(shown if shown != 0 else code).to_upper().replace("KP ", "NUM ")
