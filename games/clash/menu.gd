extends RefCounted
# The pages: what stands on them and what a press does. Drawn by hud.gd.
const Moves = preload("moves.gd")
const Guide = preload("guide.gd")
# Everything that can be set: name, what stands on the chips, what each chip means, what for.
const TENS := ["0", "10", "20", "30", "40", "50", "60", "70", "80", "90", "100"]
const TEN := [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
const OPT := {
	dummy = ["THE OTHER ONE", ["STANDS", "CROUCHES", "SHIELDS", "JUMPS", "FIGHTS", "PLAYER 2"], [0, 1, 2, 3, 4, 5], "What they do while you practise."],
	percent = ["THEIR PERCENT", ["COUNTS UP", "0", "20", "40", "60", "80", "100", "120", "150"], [-1, 0, 20, 40, 60, 80, 100, 120, 150], "Goes back to this once a combo is over."],
	di = ["THEIR DI", ["NONE", "TO THE STAGE", "AWAY", "RANDOM"], [0, 1, 2, 3], "Which way they bend their flight."],
	techs = ["THEIR TECH", ["NEVER", "ON THE SPOT", "ROLLS", "RANDOM"], [0, 1, 2, 3], "What they do when they hit the floor."],
	boxes = ["SHOW BOXES", ["OFF", "ON"], [false, true], "Yellow can be hit, blue cannot, red hits."],
	level = ["COMPUTER LEVEL", ["1", "2", "3", "4", "5", "6", "7", "8", "9"], [1, 2, 3, 4, 5, 6, 7, 8, 9], "For the other one when they fight."],
	tap = ["JUMP WITH THE STICK", ["OFF", "ON"], [false, true], "Up on the stick jumps, as well as the buttons."],
	buffer = ["INPUT BUFFER", ["NONE", "1", "2", "3", "4", "5", "6"], [0, 1, 2, 3, 4, 5, 6], "How many frames early a press may come and still count. None is how the old games were."],
	callouts = ["NAME TECHNIQUES", ["OFF", "ON"], [false, true], "Says WAVEDASH, TECH and so on over whoever did it."],
	shake = ["SCREEN SHAKE", ["OFF", "ON"], [false, true], ""],
	rumble = ["RUMBLE", ["OFF", "ON"], [false, true], ""],
	sound = ["SOUND", TENS, TEN, ""],
	music = ["MUSIC", TENS, TEN, ""],
	low = ["EFFECTS", ["ALL", "FEWER"], [false, true], "Fewer is easier on an older computer."]}
const TABS := ["CONTROLS", "TECHNIQUES", "MOVES"]
var ring
var trail: Array = ["main"]
var rows: Array = []
var at := 0
var scroll := 0
var study_of := 0
var tab := 0
var side := 1                    # where the right side of the first page was left

func name() -> String: return trail[-1]

func go(to: String):
	trail.append(to)
	settle()

func back():
	if trail.size() > 1:
		var from: String = trail.pop_back()
		settle()
		for i in rows.size(): if rows[i].get("key", "") == from: at = i
	elif ring.mode == "pause": ring.resume()
	elif name() == "main": ring.leave()

func open(page_: String):
	trail = [page_]
	settle()

func settle():
	at = 0
	scroll = 0
	fill()
	if at < rows.size() and rows[at].get("head", false): move(1)
	ring.hud.page_t = 0.0

static func r(key: String, name_: String, hint := "") -> Dictionary: return {key = key, name = name_, hint = hint}
func o(key: String) -> Dictionary: return {key = key, name = OPT[key][0], chips = OPT[key][1], on = OPT[key][2].find(ring.set_[key]), hint = OPT[key][3], turns = true}

func fill():
	rows = []
	var home := r("leave", "LEAVE")
	match name():
		"main":
			rows = [r("versus", "VERSUS", "Two to four fighters. Stocks and a clock."), r("train", "TRAINING", "A dummy that does what you ask, and the numbers of every hit."),
				r("guide", "GUIDE", "Controls, techniques and every move."), r("options", "SETTINGS", "Sound, buffer, rumble, effects."), r("leave", "LEAVE", "Back to CR8V Station." if ring.launcher else "Close the game.")]
		"pause": rows = [r("resume", "GO ON"), r("guide", "GUIDE"), r("options", "SETTINGS"), r("again", "START OVER"), r("setup", "OTHER FIGHTERS"), home]
		"lab": rows = [o("dummy"), o("percent"), o("di"), o("techs"), o("level"), o("boxes"), r("resume", "GO ON"), r("again", "START OVER"), r("setup", "FIGHTERS"), r("guide", "GUIDE"), r("options", "SETTINGS"), home]
		"options": rows = [o("tap"), o("buffer"), o("callouts"), o("shake"), o("rumble"), o("sound"), o("music"), o("low")]
		"guide":
			match tab:
				0: for q in Guide.CONTROLS: rows.append({key = "", name = q[0], pad = q[1], keys = q[2]})
				1: for q in Guide.TECH: rows.append({name = q[0], head = true} if q[1] == "" else {key = "", name = q[0], how = q[1], why = q[2]})
				2:
					var k: Dictionary = Moves.of(Moves.ORDER[study_of])
					rows.append({key = "faces", name = k.name, how = k.line, why = ""})
					for q in Guide.MOVES:
						var m: Dictionary = k.moves[q[0]]
						rows.append({key = "", name = m.get("name", q[2]), press = q[1], how = numbers(m), why = k.words.get(q[0], "")})
	if name() in ["pause", "lab"] and ring.launcher and ring.launcher.has("feedback"): rows.insert(rows.size() - 1, r("feedback", "FEEDBACK"))
	at = clampi(at, 0, maxi(0, rows.size() - 1))

func numbers(m: Dictionary) -> String:
	var out: Array = []
	if not m.hits.is_empty() if m.has("hits") else false:
		var most := 0.0
		for q in m.hits: most = maxf(most, q.d)
		out.append("Hits from frame %d to %d" % [m.hits[0].a, m.hits[-1].b])
		out.append("up to %d%%" % int(most))
	out.append("%d frames long" % m.len)
	if m.get("land", 0) > 0 and m.has("auto"): out.append("landing %d" % int(m.land / 2.0))
	return ".  ".join(out) + "."

# The buttons under the training settings stand beside each other.
func beside() -> int: return 6 if name() == "lab" else 999

func move(d: int):
	if rows.is_empty(): return
	var b := beside()
	if at >= b: at = b - 1 if d < 0 else 0
	elif b < 999 and at + d < 0: at = b
	else:
		for i in rows.size():
			at = posmod(at + d, rows.size())
			if not rows[at].get("head", false): break
	if name() == "main" and at > 0: side = at
	ring.sounds.pick()

func turn(d: int):
	if rows.is_empty(): return
	if name() == "main":
		var to := 0 if d < 0 else maxi(1, at) if at > 0 else side
		if to != at: at = to; ring.sounds.pick()
		return
	if name() == "guide":
		if rows[at].key == "faces": study(posmod(study_of + d, Moves.ORDER.size()))
		else: leaf(d)
		return
	if at >= beside():
		at = beside() + posmod(at - beside() + d, rows.size() - beside())
		ring.sounds.pick()
		return
	if rows[at].get("turns", false):
		var n: int = rows[at].chips.size()
		var ends: bool = rows[at].key in ["sound", "music"]
		pick(clampi(rows[at].on + d, 0, n - 1) if ends else posmod(rows[at].on + d, n))

func leaf(d: int):
	if name() != "guide": return
	show_tab(posmod(tab + d, TABS.size()))
func show_tab(n: int):
	tab = n
	at = 0
	scroll = 0
	fill()
	if rows[at].get("head", false): at = 1
	ring.hud.page_t = 0.0
	ring.sounds.pick()
func study(n: int):
	study_of = n
	fill()
	ring.sounds.pick()

func pick(n: int):
	if at >= rows.size() or not rows[at].get("turns", false): return
	var key: String = rows[at].key
	ring.set_[key] = OPT[key][2][clampi(n, 0, OPT[key][2].size() - 1)]
	ring.sounds.pick()
	ring.changed(key)
	fill()

func choose():
	if at >= rows.size(): return
	var q: Dictionary = rows[at]
	if q.get("turns", false): return turn(1)
	if q.get("key", "") in ["", "faces"]: return
	ring.sounds.pick(true)
	match q.key:
		"versus": ring.to_select(false)
		"train": ring.to_select(true)
		"guide", "options": go(q.key)
		"leave": ring.leave()
		"feedback": ring.launcher.feedback.call()
		"resume": ring.resume()
		"again": ring.begin(ring.world.training)
		"setup": ring.to_select(ring.world.training, true)
