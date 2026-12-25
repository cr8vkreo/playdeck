extends RefCounted
# The pages: what stands on them and what pressing does. hud.gd draws them.
const Play := preload("play.gd")
const Story := preload("story.gd")
const ROW := ["leave", "over", "lost", "end", "result"]       # choices beside each other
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
static func onoff(v: bool) -> String: return "On" if v else "Off"
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
static func pips(k: String, n: String, of: int) -> Dictionary: return {key = k, name = n, value = str(of), of = of, hint = "", turns = true}
static func clock(s: float) -> String: return "%d:%04.1f" % [int(s / 60.0), fmod(s, 60.0)]
func heading() -> Array:
	var p: Node = ring.play
	match name():
		"main": return ["Lantern Row", ""]
		"ease": return ["How do you fight?", "You can change this later under Settings"]
		"chapters": return ["Chapters", "Go back to any part of the night"]
		"keys": return ["Guide", ""]
		"options": return ["Settings", ""]
		"leave": return ["Leave the street?", "Your night is kept"]
		"over": return ["Start again?", "The night you have kept is replaced by a new one"]
		"pause": return [Story.CHAPTERS[p.chapter].name, "Wave %d" % p.tide if Story.CHAPTERS[p.chapter].has("endless") else Story.CHAPTERS[p.chapter].under]
		"lost": return ["The light went out", "You stood for %d waves" % maxi(0, p.tide - 1) if Story.CHAPTERS[p.chapter].has("endless") else "The last flame is gone"]
		"result": return [Story.CHAPTERS[p.chapter].name, ["One lantern home", "Three lanterns home", "All five are home"][mini(p.chapter, 2)]]
		"gift": return ["The shrine by the gate", "Take one with you"]
		"end": return ["The Row is lit", "Thank you for walking it"]
	return ["", ""]
func grid() -> int: return {ease = 3, chapters = 4, gift = 3}.get(name(), 1)
func fill() -> void:
	var s: Dictionary = ring.set_
	var p: Node = ring.play
	rows = []
	match name():
		"main":
			if not ring.run.is_empty(): rows.append(r("go", "Continue", Story.CHAPTERS[ring.run.at].name))
			rows.append_array([r("new", "Story", "One night, three chapters"), r("night", "The Long Night", "Wave after wave" + (". Your best: %d" % ring.best.night if ring.best.has("night") else "")), r("chapters", "Chapters", "Go back to any part of it"), r("keys", "Guide", "What to press and how to fight"), r("options", "Settings"), r("leave", "Leave")])
		"ease": for i in 3: rows.append({key = "ease", n = i, name = Play.EASE[i][0].capitalize(), hint = Play.EASE[i][1], icon = "ease%d" % i})
		"chapters":
			for i in 4:
				var c: Dictionary = Story.CHAPTERS[i]
				var b: Variant = ring.best.get(i if i < 3 else "night")
				var off: bool = i < 3 and i > ring.reach
				rows.append({key = "chapter", n = i, name = c.name, hint = "Finish the one before" if off else c.under, icon = ["row", "dye", "ledger", "night"][i], off = off, marks = b.marks if b is Dictionary else 0, value = clock(b.time) if b is Dictionary else "Best wave %d" % b if b is int else ""})
		"gift": for g: String in ring.offer: rows.append({key = "gift", id = g, name = Story.GIFTS[g][0].capitalize(), hint = Story.GIFTS[g][1], icon = g})
		"pause":
			rows = [r("resume", "Go on"), r("keys", "Guide"), r("options", "Settings"), r("again", "Start again", "From the beginning of this chapter")]
			if ring.launcher.has("feedback"): rows.append(r("feedback", "Feedback", "Tell us what is broken or what you wish for"))
			rows.append(r("quit", "To the title", "You go on from the last open gate"))
		"options": rows = [t("ease", "They fight like", Play.EASE[s.ease][0].capitalize(), Play.EASE[s.ease][1]), pips("sound", "Sound", s.sound / 10), pips("music", "Music", s.music / 10), t("strikes", "Right stick", "Strikes" if s.strikes else "Looks round", "Strikes: in a fight a flick hits whoever stands that way. Hold cover to look round" if s.strikes else "The stick only turns the view, the buttons do the hitting"), pips("stick", "Stick speed", s.stick), pips("mouse", "Mouse speed", s.mouse), t("invert", "Upside down look", onoff(s.invert), "Stick or mouse up looks down"), t("rumble", "Rumble", onoff(s.rumble)), t("shake", "Screen shake", onoff(s.shake)), t("hints", "Help while you play", onoff(s.hints), "Says which button when it matters"), t("low", "Lighter graphics", onoff(s.low), "For a computer that gets hot. Softer picture, no wet mirror, no shadows")]
		"keys": rows = [r("back", "Back")]
		"leave": rows = [r("yes", "Leave"), r("back", "Stay")]
		"over": rows = [r("sure", "Start again"), r("back", "Keep my night")]
		"lost":
			if p.done > 0 and not Story.CHAPTERS[p.chapter].has("endless"): rows.append(r("gate", "From the last gate"))
			rows.append_array([r("again", "Start again"), r("quit", "To the title")])
		"result": rows = [r("next", "Go on" if ring.telling else "Chapters"), r("again", "Once more")]
		"end": rows = [r("quit", "To the title")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	var g := grid()
	if name() in ROW:                     # beside each other: every way along goes along
		if rows.size() > 1:
			at = posmod(at + d.x + d.y, rows.size())
			ring.sounds.play("pick", -10.0)
		return
	if name() == "keys":                  # two sheets
		if d.x != 0:
			ring.hud.leaf = 1 - ring.hud.leaf
			ring.sounds.play("page", -8.0)
		return
	if g == 1 and d.x != 0:
		if rows[at].get("turns", false): turn(d.x)
		return
	var n := at
	if g == 1: n = posmod(at + d.y, rows.size())
	else:
		n = at + d.x
		if d.x == 0 or n < 0 or n >= rows.size(): return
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
		ring.sounds.play("page", -10.0)
		return
	match name():
		"main": go("leave")
		"pause": ring.resume()
		"lost", "end": ring.to_menu()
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
	match w.key:
		"go": ring.go_on()
		"new": go("over" if not ring.run.is_empty() else "ease")
		"sure": go("ease")
		"ease": ring.start(w.n)
		"night": ring.only(3)
		"chapters", "keys", "options", "leave": go(w.key)
		"chapter": ring.only(w.n)
		"gift": ring.take_gift(w.id)
		"again": ring.again()
		"gate": ring.again(ring.play.done)
		"next": ring.after_result()
		"quit": ring.to_menu()
		"feedback": ring.launcher.feedback.call()
		"yes": ring.leave()
		"back": back()
		"resume": ring.resume()
