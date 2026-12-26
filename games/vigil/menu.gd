extends RefCounted
# The pages: what stands on them and what pressing does. hud.gd draws them.
const Moves := preload("moves.gd")
const Play := preload("play.gd")
const FIGHTS := [["bellward", "THE BELLWARD", "Slow, huge, and the ground rings with every blow"], ["maren", "MAREN", "Fast. She is never where you just looked"], ["king", "OSRIC, FIRST KEEPER", "Late blows, long reach, and fire when he remembers"]]
const SIDE := ["main", "rest", "over", "leave", "lost", "won", "end"]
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
	if p == "ease": at = ring.set_.ease
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
static func pips(k: String, n: String, of: int) -> Dictionary: return {key = k, name = n, value = str(of), of = of, hint = "", turns = true}
static func clock(s: float) -> String: return "%d:%04.1f" % [int(s / 60.0), fmod(s, 60.0)]
func heading() -> Array:
	var p: Node = ring.play
	match name():
		"main": return ["VIGIL", "Light the lamp again"]
		"ease": return ["HOW HARD IS THE NIGHT?", "You can change this later under Settings"]
		"fights": return ["SINGLE FIGHTS", "One foe, ready for them, as often as you like"]
		"keys": return ["GUIDE", ""]
		"options": return ["SETTINGS", ""]
		"leave": return ["LEAVE THE GAME?", "Your night is kept"]
		"over": return ["START OVER?", "The night you have kept is replaced by a new one"]
		"pause": return [ring.where() if p.trial == "" else p.boss.k.name if p.boss else "Single fight", "The night holds its breath" if p.trial == "" else "Single fight"]
		"rest": return [str(p.lamps[p.here].name).to_upper(), "Those you put down have risen again"]
		"levels": return ["GIVE LIGHT", "%d light. The next step takes %d" % [p.you.light, p.cost()]]
		"travel": return ["OTHER LANTERNS", "Close your eyes at one, open them at another"]
		"arms": return ["WEAPONS", "Change any time with %s" % (ring.Signs.b("Y") if ring.pads.by_pad else "Tab")]
		"lost": return ["YOU FELL", ""]
		"won": return ["DONE", ""]
		"end": return ["THE LAMP BURNS", "Thank you for keeping the vigil"]
	return ["", ""]
func grid() -> int: return {ease = 3, fights = 3, levels = 4, travel = 4, arms = 3}.get(name(), 1)
func fill() -> void:
	var s: Dictionary = ring.set_
	var p: Node = ring.play
	rows = []
	match name():
		"main":
			if not ring.kept.is_empty(): rows.append(r("go", "CONTINUE", "%s, %s" % [Play.EASE[s.ease][0].capitalize(), clock(ring.kept.get("time", 0.0) if ring.kept.get("time") is float else 0.0)]))
			rows.append_array([r("new", "NEW NIGHT", "From the jetty to the lamp"), r("fights", "SINGLE FIGHTS", "Straight to one of the three"), r("keys", "GUIDE", "What to press, and what the night expects"), r("options", "SETTINGS"), r("leave", "LEAVE")])
		"ease": for i in 3: rows.append({key = "ease", n = i, name = Play.EASE[i][0], hint = Play.EASE[i][1], icon = "ease%d" % i})
		"fights":
			for f: Array in FIGHTS:
				var b: Dictionary = ring.best.get(f[0], {})
				rows.append({key = "fight", id = f[0], name = f[1], hint = f[2], icon = f[0], value = ("Best %s%s" % [clock(b.time), "   Untouched" if b.clean else ""]) if not b.is_empty() else "Not beaten yet"})
		"rest": rows = [r("levels", "GIVE LIGHT", "Grow stronger. You carry %d" % p.you.light), r("arms", "WEAPONS", "Three ways to fight"), r("travel", "OTHER LANTERNS", "Go to one you have lit"), r("up", "STAND UP")]
		"levels":
			for l: Array in Play.LEVELS:
				var n: int = p.you.level[l[0]]
				rows.append({key = "raise", id = l[0], name = l[1], hint = l[2], value = "%d" % (n + 1), icon = l[0], off = p.you.light < p.cost()})
		"travel": for i in p.lamps.size(): rows.append({key = "travel", n = i, name = p.lamps[i].name if p.lamps[i].lit else "Not lit yet", hint = "You are here" if i == p.here else "", icon = "lamp", off = not p.lamps[i].lit or i == p.here})
		"arms": for a: String in Moves.ORDER: rows.append({key = "arm", id = a, name = Moves.ARMS[a].name, hint = Moves.ARMS[a].words, icon = a, value = "In hand" if p.you.arm == a else ""})
		"pause":
			rows = [r("resume", "GO ON"), r("keys", "GUIDE"), r("options", "SETTINGS")]
			if p.trial != "": rows.insert(1, r("again", "START THIS FIGHT AGAIN"))
			if ring.launcher.has("feedback"): rows.append(r("feedback", "FEEDBACK", "Tell us what is broken or what you wish for"))
			rows.append(r("quit", "BACK TO THE TITLE", "Your night is kept" if p.trial == "" else ""))
		"options": rows = [t("ease", "THE NIGHT IS", Play.EASE[s.ease][0], Play.EASE[s.ease][1]), pips("sound", "SOUND", s.sound / 10), pips("music", "MUSIC", s.music / 10), pips("stick", "STICK SPEED", s.stick), pips("mouse", "MOUSE SPEED", s.mouse), t("invert", "UPSIDE DOWN LOOK", onoff(s.invert), "Stick or mouse up looks down"), t("rumble", "RUMBLE", onoff(s.rumble)), t("shake", "SCREEN SHAKE", onoff(s.shake)), t("low", "LIGHTER GRAPHICS", onoff(s.low), "For a computer that gets hot. Softer picture, no shadows")]
		"keys": rows = [r("back", "BACK")]
		"leave": rows = [r("yes", "LEAVE"), r("back", "STAY")]
		"over": rows = [r("sure", "START OVER"), r("back", "KEEP MY NIGHT")]
		"lost": rows = [r("again", "TRY AGAIN"), r("title", "SINGLE FIGHTS"), r("quit", "BACK TO THE TITLE")]
		"won": rows = [r("again", "ONCE MORE"), r("title", "SINGLE FIGHTS"), r("quit", "BACK TO THE TITLE")]
		"end": rows = [r("stay", "STAY IN THE TOWN", "Walk around, light what is left"), r("quit", "BACK TO THE TITLE")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	var g := grid()
	if name() in SIDE:                   # words or candles beside each other: every way along goes along
		at = posmod(at + d.x + d.y, rows.size())
		ring.sounds.play("pick", -10.0)
		return
	if g == 1 and d.x != 0:
		if rows[at].get("turns", false): turn(d.x)
		return
	var n := at
	if g == 1: n = posmod(at + d.y, rows.size())
	else:
		n = at + d.x + d.y * g
		if n < 0 or n >= rows.size() or (d.x != 0 and n / g != at / g): return
	if n != at:
		at = n
		ring.sounds.play("pick", -10.0)
func turn(d: int) -> void:
	var s: Dictionary = ring.set_
	var k: String = rows[at].key
	match k:
		"sound", "music": s[k] = clampi(s[k] + d * 10, 0, 100)
		"stick", "mouse": s[k] = clampi(s[k] + d, 1, 10)
		"ease": s.ease = posmod(s.ease + d, 3)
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
		ring.sounds.play("pick", -8.0, 0.8)
		return
	match name():
		"main": go("leave")
		"pause": ring.resume()
		"rest": ring.stand_up()
		"lost", "won": ring.to_menu("fights")
		"end": stay()
func stay() -> void:
	var p: Node = ring.play
	p.ending = -1.0
	p.cam.scene = {}
	ring.resume()
func press() -> void:
	if rows.is_empty(): return
	var w: Dictionary = rows[at]
	if w.get("off", false):
		ring.sounds.play("no", -6.0)
		return
	if w.get("turns", false):
		turn(1)
		return
	ring.sounds.play("yes", -6.0)
	var p: Node = ring.play
	match w.key:
		"go": ring.go_on()
		"new": go("over" if not ring.kept.is_empty() else "ease")
		"sure": go("ease")
		"ease": ring.start(w.n)
		"fights", "keys", "options", "leave", "levels", "travel", "arms": go(w.key)
		"fight": ring.fight(w.id)
		"again": ring.fight(p.trial)
		"title": ring.to_menu("fights")
		"quit": ring.to_menu()
		"feedback": ring.launcher.feedback.call()
		"yes": ring.leave()
		"back": back()
		"resume": ring.resume()
		"up": ring.stand_up()
		"stay": stay()
		"raise":
			p.raise(w.id)
			fill()
		"travel":
			var n: int = w.n
			ring.through(func () -> void:
				p.travel(n)
				ring.areas.clear()
				ring.resume())
		"arm":
			p.you.equip(w.id)
			ring.sounds.play("draw", -8.0)
			ring.keep_night()
			fill()
