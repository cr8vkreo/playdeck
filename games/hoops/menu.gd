extends RefCounted
# The pages and what a press does. Drawn by hud.gd: strips of tape with marker on them, answers painted out in full.
const Eye = preload("eye.gd")
const Place = preload("place.gd")
const Brain = preload("brain.gd")
const H = preload("handles.gd")
const CREWS := [{name = "UPTOWN", main = Color("c21f29"), trim = Color("ffffff"), shorts = Color("15151a"), ink = Color("ffffff"), crew = 0, tone = Color("ff4a50")}, {name = "HARBOR", main = Color("ebe8e0"), trim = Color("1b3f8f"), shorts = Color("1b3f8f"), ink = Color("1b3f8f"), crew = 1, tone = Color("5f9bff")}, {name = "CROWNS", main = Color("121216"), trim = Color("f0b429"), shorts = Color("121216"), ink = Color("f0b429"), crew = 2, tone = Color("ffc23c")}, {name = "VIPERS", main = Color("0f7355"), trim = Color("c8ff4a"), shorts = Color("0a3529"), ink = Color("c8ff4a"), crew = 3, tone = Color("a6f04a")}]
const KEYS := [["Left stick", "W A S D", "Move. The ball goes to the hand on that side"], ["Right stick", "Arrows", "Flick to dribble. Hold: down shoots, up sizes up, sides escape"], ["X", "J", "Shoot: hold, let go at the top.  On defence: steal"], ["A", "K", "Pass where you point.  On defence: switch player"], ["Y", "L", "Lob, alley-oop.  On defence: jump, block"], ["R2", "Shift", "Sprint. With a flick: the quick version of the move"], ["L2", "Space", "Street tricks with the stick.  On defence: get low"], ["L1", "U", "Call for a pick"], ["R1", "I", "LIGHTS OUT, once the bar is full"], ["D-pad", "-  +  [  ]", "Camera: closer, further, next one"], ["Start", "Esc", "Pause"]]
const STICK := [["cross", "To the empty hand"], ["power", "The same with R2, on the move"], ["hesi", "To the ball hand"], ["hang", "The same with R2, on the move"], ["legs", "To the empty hand and back"], ["wrap", "The same with R2, on the move"], ["back", "Straight back"], ["retreat", "Straight back with R2"], ["inout", "Forward and to the empty hand"], ["size", "At the hoop. Hold: he goes on, down shoots"], ["half", "Quarter circle"], ["spin", "Half circle or more"], ["shamm", "L2 and at the hoop"], ["yoyo", "L2 and to the empty hand"], ["around", "L2 and straight back"], ["nutmeg", "L2 and at the hoop, defender close"], ["jab", "To a side, before the first dribble"], ["escape", "Hold it to a side, either one"]]
# where the stick is held, seen from behind the ball: x to the right, y at the hoop
const FINISH := [[Vector2(-0.7, 0.7), "LEFT HAND", "Lays it in with the left"], [Vector2(0.7, 0.7), "RIGHT HAND", "Lays it in with the right"], [Vector2(0, -1), "FLOATER", "Away from the hoop, on the drive"], [Vector2(-0.7, -0.7), "EURO STEP", "Away and to a side: that side first, then across"], [Vector2(1, 0), "HOP STEP", "R2 and flat to a side"], [Vector2(-0.3, 1), "REVERSE", "Along the baseline, hold it under the hoop"], [Vector2(0.95, 0.1), "DOUBLE CLUTCH", "Up in the air: let go, push to the other side"], [Vector2(0, 1), "TWO HAND DUNK", "R2 and at the hoop, close enough"], [Vector2(0, -1), "SHOW OFF DUNK", "R2 and away from the hoop, close enough"], [Vector2(0, -1), "STEP BACK", "R2, left stick away from the hoop, then shoot", "L"], [Vector2(1, 0), "SIDE HOP", "R2, left stick to a side, then shoot", "L"], [Vector2(0, 0), "PUMP FAKE", "Tap the shot and let go straight away"]]
const TIPS := [["SHOOTING", "Hold {X}, or pull the right stick down, and let go at the top of the meter. Green always drops. Open, rested and in your range makes the green wider."], ["SLOW IS FAST", "Size him up, wait until he leans, then go the other way. Two good moves beat six quick ones. A flick with the left stick left alone stays on the spot; lean the left stick and the move carries you that way."], ["THE OPEN HAND", "Finish on the side he is not on. With the stick left alone your player picks the hand away from him."], ["TAKE IT BACK", "After a stop, carry the ball out past the arc before you shoot."], ["LIGHTS OUT", "Moves, passes and stops add to the pot, a basket puts it in your bar. Full bar: nobody can block you, baskets give one more and take one from them."], ["DEFENCE", "Hold {L2} to slide in front of him, stick up for hands up. Reach only when the ball is out in the open."]]
const TABS := {guide = ["THE STICK", "FINISHING", "BUTTONS", "THE GAME"], settings = ["GAME", "CAMERA", "PICTURE AND SOUND"]}
var ring
var trail: Array = ["main"]
var rows: Array = []
var at := 0
var tab := {guide = 0, settings = 0}
func name() -> String: return trail[-1]
func open(p: String): trail = [p]; at = 0; fill()
func go(p: String): trail.append(p); at = 0; fill()
func back():
	if trail.size() > 1: trail.pop_back(); at = 0; fill(); ring.sounds.pick()
	elif ring.mode == "pause": ring.resume()
	elif ring.mode == "menu": go("leave")
func title() -> String: return {play = "PICK-UP GAME", practice = "SHOOTAROUND", guide = "GUIDE", settings = "SETTINGS", leave = "LEAVE THE COURT?"}.get(name(), "")
static func r(k: String, n: String) -> Dictionary: return {key = k, name = n}
# A handful of answers, all of them to be seen, or a number on a line.
static func few(k: String, n: String, all: Array, on: int, hint := "") -> Dictionary: return {key = k, name = n, value = all[on], hint = hint, turns = true, opts = all, on = on}
static func yes(k: String, n: String, v: bool, hint := "") -> Dictionary: return few(k, n, ["OFF", "ON"], int(v), hint)
static func much(k: String, n: String, v: int, from: int, to: int, step: int, says: String, hint := "") -> Dictionary: return {key = k, name = n, value = says, hint = hint, turns = true, v = v, from = from, to = to, step = step}
func fill():
	var s: Dictionary = ring.set_; var e: Dictionary = ring.eye.o; rows = []; var n := name()
	if TABS.has(n): rows.append({key = "tab", name = "", turns = true, opts = TABS[n], on = tab[n], value = TABS[n][tab[n]]})
	match n:
		"main": rows = [r("play", "PICK-UP GAME"), r("practice", "SHOOTAROUND"), r("guide", "GUIDE"), r("settings", "SETTINGS"), r("leave", "LEAVE")]
		"play":
			rows = [r("choose", "CHOOSE PLAYERS"), few("per", "GAME", ["1 ON 1", "2 ON 2", "3 ON 3"], s.per - 1), few("court", "COURT", Place.ORDER.map(func (k): return Place.ALL[k].name), Place.ORDER.find(s.court)), few("level", "COMPUTER", Brain.LEVELS, s.level), few("to", "PLAY TO", ["7", "11", "15", "21"], [7, 11, 15, 21].find(s.to), "Win by two"), few("winners", "AFTER A BASKET", ["BALL CHANGES", "MAKE IT, TAKE IT"], int(s.winners)),
				few("second", "SECOND PERSON", ["NOBODY", "AGAINST ME", "WITH ME"] if s.per > 1 else ["NOBODY", "AGAINST ME"], s.second, "On the second controller, or the keyboard"), few("mine", "YOUR CREW", CREWS.map(func (c): return c.name), s.mine), few("theirs", "THEIR CREW", CREWS.map(func (c): return c.name), s.theirs)]
		"practice": rows = [r("practice_go", "CHOOSE A PLAYER"), few("dummy", "DEFENDER", ["NOBODY", "STANDS THERE", "PLAYS DEFENCE"], s.dummy), few("court", "COURT", Place.ORDER.map(func (k): return Place.ALL[k].name), Place.ORDER.find(s.court))]
		"pause": rows = [r("resume", "GO ON"), r("again", "START OVER"), r("guide", "GUIDE"), r("settings", "SETTINGS"), r("quit", "BACK TO THE TITLE")]; if ring.launcher.has("feedback"): rows.insert(4, r("feedback", "FEEDBACK"))
		"settings":
			match int(tab.settings):
				0:
					if ring.world and ring.world.practice and ring.mode == "pause": rows.append(few("dummy", "DEFENDER", ["NOBODY", "STANDS THERE", "PLAYS DEFENCE"], s.dummy))
					rows.append_array([yes("meter", "SHOT METER", s.meter), few("green", "GREEN WINDOW", ["TIGHT", "NORMAL", "WIDE"], s.green), yes("aim", "AIM WITH THE STICK", s.aim, "Shooting with the right stick: keep the mark in the middle"), few("lock", "YOU PLAY", ["WHOEVER HAS THE BALL", "ONE PLAYER ALL GAME"], int(s.lock)), yes("words", "MOVE NAMES", s.words), yes("slow", "SLOW MOTION ON BIG PLAYS", s.slow), yes("rumble", "RUMBLE", s.rumble)])
				1: rows.append_array([few("preset", "CAMERA", Eye.ORDER, Eye.ORDER.find(e.preset), "Changed by hand" if s.touched else ""), much("zoom", "DISTANCE", e.zoom, 0, 10, 1, str(e.zoom)), much("height", "HEIGHT", e.height, 0, 10, 1, str(e.height)), much("side", "TO THE SIDE", e.side, -5, 5, 1, str(e.side)), much("view", "FIELD OF VIEW", e.view, 30, 70, 2, "%d°" % e.view), much("swing", "FOLLOWS THE BALL", e.swing, 0, 10, 1, str(e.swing)), yes("keyzoom", "CLOSER NEAR THE RIM", e.keyzoom), few("behind", "ON DEFENCE", ["SAME SIDE", "BEHIND YOUR PLAYER"], int(e.behind)), yes("shake", "SHAKE", e.shake), r("reset", "PUT IT BACK")])
				2: rows.append_array([much("sound", "SOUND", s.sound, 0, 100, 10, str(s.sound)), much("music", "MUSIC", s.music, 0, 100, 10, str(s.music)), few("low", "PICTURE", ["FULL", "LIGHT"], int(s.low), "Light is made for older computers and runs cooler")])
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"over": rows = [r("again", "RUN IT BACK"), r("choose", "CHANGE PLAYERS"), r("quit", "BACK TO THE TITLE")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
# Where everything lies, for the eyes and for the mouse. w is the width of a screen 1080 high.
func places(w: float) -> Array:
	var l: Array = []; var n := rows.size()
	match name():
		"main": for i in n: l.append(Rect2(w - 760 + [0, 46, 110, 90, 150][i], 330 + i * 118, 600 - [0, 0, 190, 130, 270][i], 88))
		"pause": for i in n: l.append(Rect2(110 + [0, 30, 10, 44, 20, 36][i], 360 + i * (112 if n < 6 else 104), 640 if i == n - 1 else [420, 480, 340, 410, 430][i], 84))
		"leave": for i in n: l.append(Rect2(w / 2 - 430 + i * 450, 560, 410, 100))
		"over": for i in n: l.append(Rect2(96 + i * 470, 930, 445, 78))
		"play", "practice", "settings":
			var y := 236.0
			for i in n:
				var tabs: bool = rows[i].key == "tab"; var plain: bool = not rows[i].has("turns")
				var step := 65.0 if n > 10 else 84.0; l.append(Rect2(110, y, w - 220.0 if not plain else 620.0, 70 if tabs else step - 9.0)); y += 98.0 if tabs or (plain and i == 0) else step
		"guide": l.append(Rect2(110, 236, w - 220.0, 70))
	return l
func move(d: int): if not rows.is_empty(): at = posmod(at + d, rows.size()); ring.sounds.pick()
# What lies beside each other is reached sideways; there up and down do nothing.
const ACROSS := ["leave", "over"]
func go_way(d: Vector2i):
	if rows.is_empty(): return
	if name() in ACROSS:
		if d.x != 0: at = clampi(at + d.x, 0, rows.size() - 1); ring.sounds.pick()
	elif d.y != 0: move(d.y)
	else: turn(d.x)
# To an answer the finger or the mouse is on.
func touch(i: int, part: float):
	at = i; var q: Dictionary = rows[i]
	if q.has("opts"): turn(clampi(int(part * q.opts.size()), 0, q.opts.size() - 1) - int(q.on))
	else: turn(roundi((q.from + part * (q.to - q.from) - q.v) / float(q.step)))
func leaf(d: int):
	if not TABS.has(name()): return
	tab[name()] = posmod(int(tab[name()]) + d, TABS[name()].size()); at = 0; ring.sounds.pick(); fill()
func turn(d: int):
	if d == 0: return
	if at >= rows.size() or not rows[at].get("turns", false):
		return
	var k: String = rows[at].key; var s: Dictionary = ring.set_; var e: Dictionary = ring.eye.o
	if k == "tab": return leaf(d)
	ring.sounds.pick()
	match k:
		"per": s.per = wrapi(s.per + d, 1, 4)
		"court": s.court = Place.ORDER[posmod(Place.ORDER.find(s.court) + d, Place.ORDER.size())]; ring.dress_court()
		"level": s.level = posmod(s.level + d, 4)
		"to": var l := [7, 11, 15, 21]; s.to = l[posmod(l.find(s.to) + d, 4)]
		"second": s.second = posmod(s.second + d, 3 if s.per > 1 else 2)
		"mine", "theirs":
			var other: int = s.theirs if k == "mine" else s.mine; s[k] = posmod(s[k] + d, 4)
			if s[k] == other: s[k] = posmod(s[k] + signi(d), 4)
		"dummy": s.dummy = posmod(s.dummy + d, 3); ring.dummy_changed()
		"green": s.green = posmod(s.green + d, 3)
		"sound", "music": s[k] = clampi(s[k] + d * 10, 0, 100)
		"preset": ring.eye.choose(Eye.ORDER[posmod(Eye.ORDER.find(e.preset) + d, Eye.ORDER.size())]); s.touched = 0
		"zoom", "height", "swing": e[k] = clampi(e[k] + d, 0, 10); s.touched = 1
		"side": e.side = clampi(e.side + d, -5, 5); s.touched = 1
		"view": e.view = clampi(e.view + d * 2, 30, 70); s.touched = 1
		"keyzoom", "behind", "shake": e[k] = not e[k]
		_: s[k] = not s[k]
	if s.per == 1 and s.second == 2: s.second = 0
	ring.apply(); fill()
func press():
	if at >= rows.size(): return
	var q: Dictionary = rows[at]; if q.get("turns", false): return turn(1)
	if q.key == "": return
	ring.sounds.pick(true)
	match q.key:
		"play", "practice", "guide", "settings", "leave": go(q.key)
		"stay": back()
		"leave_now": ring.leave()
		"choose": ring.to_select(false)
		"practice_go": ring.to_select(true)
		"resume": ring.resume()
		"again": ring.begin()
		"quit": ring.to_menu()
		"feedback": ring.launcher.feedback.call()
		"reset": ring.eye.choose("BEHIND THE BALL"); ring.eye.o.merge({keyzoom = true, behind = false, shake = true}, true); ring.set_.touched = 0; ring.apply(); fill()
