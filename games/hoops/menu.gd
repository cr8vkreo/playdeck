extends RefCounted
# The pages and what a press does. Drawn by hud.gd.
const Eye = preload("eye.gd")
const Place = preload("place.gd")
const Brain = preload("brain.gd")
const H = preload("handles.gd")
const CREWS := [{name = "UPTOWN", main = Color("c21f29"), trim = Color("ffffff"), shorts = Color("15151a"), ink = Color("ffffff"), crew = 0, tone = Color("ff4a50")}, {name = "HARBOR", main = Color("ebe8e0"), trim = Color("1b3f8f"), shorts = Color("1b3f8f"), ink = Color("1b3f8f"), crew = 1, tone = Color("5f9bff")}, {name = "CROWNS", main = Color("121216"), trim = Color("f0b429"), shorts = Color("121216"), ink = Color("f0b429"), crew = 2, tone = Color("ffc23c")}, {name = "VIPERS", main = Color("0f7355"), trim = Color("c8ff4a"), shorts = Color("0a3529"), ink = Color("c8ff4a"), crew = 3, tone = Color("a6f04a")}]
const SECOND := ["NOBODY", "AGAINST ME", "WITH ME"]
const DUMMY := ["NOBODY", "STANDS THERE", "PLAYS DEFENCE"]
const KEYS := [["Left stick", "WASD", "Move. The ball goes to the hand on that side"], ["Right stick, flick", "Arrows", "Dribble moves"], ["Right stick, hold and let go", "Arrows, hold", "Shoot. Let go at the top"], ["X", "J", "Shoot (hold, let go)  /  steal"], ["A", "K", "Pass where you point  /  switch player"], ["Y", "L", "Lob, alley-oop  /  jump, block, rebound"], ["R2", "Shift", "Sprint. Hold it and shoot near the rim: DUNK"], ["L2", "Space", "Street tricks with the stick  /  defensive stance"], ["L1", "U", "Call for a pick"], ["R1", "I", "LIGHTS OUT, once the bar is full"], ["D-pad up, down", "- and +", "Camera closer, further"], ["D-pad left, right", "[ and ]", "Next camera"], ["Start", "Esc", "Pause"]]
const STICK := [["cross", "To the empty hand"], ["power", "R2 + to the empty hand"], ["legs", "Diagonal, back and to the empty hand"], ["back", "Straight back"], ["wrap", "R2 + straight back"], ["hesi", "To the ball hand"], ["hang", "R2 + to the ball hand"], ["inout", "Diagonal, forward and to the empty hand"], ["size", "At the hoop"], ["retreat", "Diagonal, back and to the ball hand"], ["half", "Quarter circle"], ["spin", "Half circle or more"], ["shamm", "L2 + at the hoop"], ["yoyo", "L2 + to the empty hand"], ["around", "L2 + straight back"], ["nutmeg", "L2 + at the hoop, defender close"]]
const HOW := [["Shooting", "Hold the shot and let go at the very top of the meter. In the green it always drops. Open, rested and in your range makes the green wider."], ["Pump fake", "Let go of the shot button straight away. Defenders who jump are out of it."], ["Stepback and floater", "On the move, hold the right stick away from the hoop. From range it is a stepback, on the drive a floater. Standing still it is a plain jump shot."], ["Euro step", "On the drive, hold the right stick to one side."], ["Dunk", "Hold sprint, run at the rim and press shoot when DUNK lights up over your player. Everybody can. Add the right stick at the hoop for two hands, or away from it to show off. Tall or springy players take off from further out."], ["The ball and the left stick", "Lean the stick left and the ball goes to the left hand, lean it right and it goes to the right hand. A light tilt walks, a full tilt jogs, sprint runs. Turning hard at full speed costs a step, so slow down first."], ["Ankle breakers", "Watch which way he leans, then go the other way. Two good moves in a row do more than six quick ones."], ["Style and LIGHTS OUT", "Every move, pass and stop adds to the pot. Score and it goes into your bar. Lose the ball and it is gone. A full bar puts the lights out: nobody can block you, baskets give one more and take one from them. Two bars at once are worth even more."], ["Defence", "Hold L2 to slide in front of him, the stick up puts your hands up. Reach only when the ball is out in the open."], ["Take it back", "After a stop, carry the ball out past the arc before you shoot."]]
var ring
var trail: Array = ["main"]
var rows: Array = []
var at := 0
func name() -> String: return trail[-1]
func open(p: String): trail = [p]; at = 0; fill()
func go(p: String): trail.append(p); at = 0; fill()
func back():
	if trail.size() > 1: trail.pop_back(); at = 0; fill(); ring.sounds.pick()
	elif ring.mode == "pause": ring.resume()
	elif ring.mode == "menu": go("leave")
func title() -> Array: return {main = ["", ""], play = ["PICK-UP GAME", "Set it up, then choose who runs"], pause = ["PAUSED", ""], camera = ["CAMERA", "Changes show behind this page"], keys = ["CONTROLS", ""], stick = ["THE STICK", "Seen from behind the ball. Flick and let it spring back"], how = ["HOW TO HOOP", ""], options = ["OPTIONS", ""], practice = ["SHOOTAROUND", "No score, no clock"], leave = ["LEAVE THE COURT?", ""], over = ["", ""]}.get(name(), ["", ""])
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
func fill():
	var s: Dictionary = ring.set_; var e: Dictionary = ring.eye.o; rows = []
	match name():
		"main": rows = [r("play", "PICK-UP GAME", "1 on 1, 2 on 2 or 3 on 3"), r("practice", "SHOOTAROUND", "Learn the stick with nobody watching"), r("stick", "THE STICK", "Every dribble move"), r("how", "HOW TO HOOP", "Greens, ankle breakers, LIGHTS OUT"), r("camera", "CAMERA", "Distance, height, angle"), r("keys", "CONTROLS"), r("options", "OPTIONS"), r("leave", "LEAVE")]
		"play": rows = [r("choose", "CHOOSE PLAYERS", "Then tip off"), t("per", "GAME", "%d ON %d" % [s.per, s.per]), t("court", "COURT", Place.ALL[s.court].name, Place.ALL[s.court].line), t("level", "COMPUTER", Brain.LEVELS[s.level]), t("to", "PLAY TO", "%d, WIN BY 2" % s.to), t("winners", "AFTER A BASKET", "MAKE IT, TAKE IT" if s.winners else "BALL CHANGES"), t("second", "SECOND PERSON", SECOND[s.second], "On the second controller, or the keyboard"), t("mine", "YOUR CREW", CREWS[s.mine].name), t("theirs", "THEIR CREW", CREWS[s.theirs].name)]
		"practice": rows = [r("practice_go", "CHOOSE A PLAYER"), t("dummy", "DEFENDER", DUMMY[s.dummy]), t("court", "COURT", Place.ALL[s.court].name, Place.ALL[s.court].line)]
		"pause": rows = [r("resume", "GO ON")] + ([t("dummy", "DEFENDER", DUMMY[s.dummy])] if ring.world.practice else []) + [r("camera", "CAMERA"), r("stick", "THE STICK"), r("how", "HOW TO HOOP"), r("keys", "CONTROLS"), r("options", "OPTIONS"), r("again", "START OVER"), r("quit", "BACK TO THE MENU")]
		"camera": rows = [t("preset", "CAMERA", e.preset if s.touched == 0 else e.preset + " *", "* means you changed it"), t("zoom", "DISTANCE", bar(e.zoom, 10)), t("height", "HEIGHT", bar(e.height, 10)), t("side", "TO THE SIDE", ("LEFT %d" % -e.side) if e.side < 0 else ("RIGHT %d" % e.side) if e.side > 0 else "MIDDLE"), t("view", "FIELD OF VIEW", "%d°" % e.view), t("swing", "FOLLOWS THE BALL", bar(e.swing, 10), "0 stays square to the hoop, 10 is always right behind the ball"), t("keyzoom", "CLOSER NEAR THE RIM", onoff(e.keyzoom)), t("behind", "ON DEFENCE", "BEHIND YOUR PLAYER" if e.behind else "SAME SIDE"), t("shake", "SHAKE", onoff(e.shake)), r("reset", "PUT IT BACK")]
		"options": rows = [t("meter", "SHOT METER", onoff(s.meter)), t("green", "GREEN WINDOW", ["TIGHT", "NORMAL", "WIDE"][s.green]), t("lock", "CONTROL", "ONE PLAYER ALL GAME" if s.lock else "WHOEVER HAS THE BALL"), t("words", "MOVE NAMES", onoff(s.words)), t("slow", "SLOW MOTION ON BIG PLAYS", onoff(s.slow)), t("rumble", "RUMBLE", onoff(s.rumble)), t("sound", "SOUND", "%d%%" % s.sound), t("music", "MUSIC", "%d%%" % s.music), t("low", "EFFECTS", "FEWER" if s.low else "ALL", "Fewer runs cooler on older computers")]
		"keys": for q in KEYS: rows.append({key = "", name = q[2], value = q[0] + "    ·    " + q[1]})
		"stick": for q in STICK: rows.append({key = "", name = H.ALL[q[0]].name, value = q[1], move = q[0]})
		"how": for q in HOW: rows.append({key = "", name = q[0].to_upper(), text = q[1]})
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"over": rows = [r("again", "RUN IT BACK"), r("choose", "CHANGE PLAYERS"), r("quit", "BACK TO THE MENU")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
static func bar(v: int, most: int) -> String: return "%d / %d" % [v, most]
func move(d: int): if not rows.is_empty(): at = posmod(at + d, rows.size()); ring.sounds.pick()
func turn(d: int):
	if at >= rows.size() or not rows[at].get("turns", false): return
	var k: String = rows[at].key; var s: Dictionary = ring.set_; var e: Dictionary = ring.eye.o; ring.sounds.pick()
	match k:
		"per": s.per = wrapi(s.per + d, 1, 4)
		"court": s.court = Place.ORDER[posmod(Place.ORDER.find(s.court) + d, Place.ORDER.size())]; ring.dress_court()
		"level": s.level = posmod(s.level + d, 4)
		"to": var l := [7, 11, 15, 21]; s.to = l[posmod(l.find(s.to) + d, 4)]
		"second": s.second = posmod(s.second + d, 3); if s.second == 2 and s.per == 1: s.second = posmod(s.second + d, 3)
		"mine": s.mine = posmod(s.mine + d, 4); if s.mine == s.theirs: s.mine = posmod(s.mine + d, 4)
		"theirs": s.theirs = posmod(s.theirs + d, 4); if s.mine == s.theirs: s.theirs = posmod(s.theirs + d, 4)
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
		"play", "practice", "stick", "how", "camera", "keys", "options": go(q.key)
		"leave": go("leave")
		"stay": back()
		"leave_now": ring.leave()
		"choose": ring.to_select(false)
		"practice_go": ring.to_select(true)
		"resume": ring.resume()
		"again": ring.begin()
		"quit": ring.to_menu()
		"reset": ring.eye.choose("BEHIND THE BALL"); ring.eye.o.merge({keyzoom = true, behind = false, shake = true}, true); ring.set_.touched = 0; ring.apply(); fill()
