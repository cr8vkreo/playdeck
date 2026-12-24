extends RefCounted
# The pages: what stands on them, where, and what a press does. hud.gd draws them.
const Doll := preload("doll.gd"); const Tiles := preload("tiles.gd"); const Games := preload("games.gd"); const Pads := preload("pads.gd")
# What the guide shows: name, on a controller, on a keyboard, what it does, and the picture sewn beside it.
const KEYS := [
	["MOVE", "Left stick or D-pad", "WASD or arrows", "Keep going and you run", "move"],
	["JUMP", "A or B", "Space", "Hold it for higher", "jump"],
	["HOVER", "A again in the air", "Space again", "A little longer up there, to steer with", "hover"],
	["WALL", "Towards it, then A", "Towards it, then Space", "Slide down slowly, and jump off", "wall"],
	["POUND", "Down in the air", "S or down in the air", "Breaks blocks and hits switches", "pound"],
	["DUCK", "Down on the ground", "S or down", "On a shelf with jump: drop through it", "duck"],
	["LIFT AND THROW", "X, Y or R1", "J or Shift", "A friend, or the yarn you carry", "lift"],
	["THROW HIGH", "Up and X", "W and J", "Sends a friend straight up", "up"],
	["PAUSE", "Start", "Esc", "Second on the keyboard? Arrows and Enter", "pause"]]
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?'-"
const SPEND := [[5, "SHORT", "About ten minutes"], [10, "MIDDLE", "About twenty minutes"], [15, "LONG", "About half an hour"]]
var ring: Node; var trail: Array = ["main"]; var rows: Array = []; var at := 0; var word := ""
func name() -> String: return trail[-1]
func open(p: String) -> void: trail = [p]; at = 0; fill()
func go(p: String) -> void:
	trail.append(p); at = 0; fill()
	if p == "worlds": at = clampi(ring.next_level(), 0, 9)
	if p == "palette": for i in rows.size(): if rows[i].key == ring.maker.hand: at = i
	if p == "who": ring.stand(); ring.curs.clear(); ring.seat_me()
	if p == "name": word = ring.maker.data.name
func back() -> void:
	ring.sounds.pick(); if name() == "who" and ring.mode == "menu": ring.attract()
	if trail.size() > 1: trail.pop_back(); at = 0; fill(); return
	match ring.mode:
		"pause": ring.resume()
		"over": ring.after_level("levels")
		"menu": go("leave")
func title() -> Array:
	var m: Variant = ring.maker; var o: Dictionary = {}
	match name():
		"worlds": return ["ADVENTURE", "Gold buttons: %d of 30" % ring.gold_count()]
		"minis": return ["SMALL GAMES", "Four of you, or the computer takes the empty places"]
		"rounds": return ["PARTY", "Roll, walk, play small games, buy golden spools. Most spools wins"]
		"mine": return ["YOUR LEVELS", "Build one, change it, give it to a friend"]
		"slot": o = ring.mine[ring.slot]; return [o.name, "%d wide, %d high%s" % [o.rows[0].length(), o.rows.size(), "" if o.by == "" else ", made by " + o.by]]
		"sure": return ["THROW IT AWAY?", ring.mine[ring.slot].name + " is gone for good then"]
		"who": return ["WHO IS PLAYING", "Press jump to join. Everybody picks at the same time"]
		"guide": return ["GUIDE", "Red is the controller, green the keyboard"]
		"options": return ["SETTINGS", ""]
		"leave": return ["LEAVE THE GAME?", ""]
		"pause": return ["PAUSED", ring.what()]
		"make": return [m.data.name, "Saved" if m.saved else "Not saved yet"]
		"palette": return ["PICK SOMETHING", ""]
		"theme": return ["LOOK", "The whole level changes with it"]
		"size": return ["SIZE", "%d wide, %d high" % [m.w(), m.h()]]
		"name": return ["NAME", "Type it, or pick the letters"]
		"drop": return ["LEAVE WITHOUT SAVING?", "What you changed since the last save is lost"]
	return ["", ""]
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
func fill() -> void:
	var s: Dictionary = ring.set_; rows = []; var m: Variant = ring.maker
	match name():
		"main": rows = [r("worlds", "ADVENTURE", "Ten levels for one to four"), r("rounds", "PARTY", "A board, a die and six small games"), r("minis", "SMALL GAMES", "Just the small games"), r("mine", "MAKE A LEVEL", "Build your own and give it away"), r("who", "PLAYERS", ring.who_text()), r("guide", "GUIDE", "Every move on one page"), r("options", "SETTINGS", "Sound, rumble, lighter graphics"), r("leave", "LEAVE", "Back to the games")]
		"worlds": for i in ring.levels.size(): rows.append({key = "lv", name = ring.levels[i].name, n = i, theme = ring.levels[i].theme})
		"minis": for q: Array in Games.LIST: rows.append({key = "mini", name = q[1], hint = q[2], id = q[0], icon = q[3]})
		"rounds": for q: Array in SPEND: rows.append({key = "rounds_", name = q[1], hint = q[2], n = q[0]})
		"mine": for i in 11: rows.append({key = "slot", name = ring.mine[i].get("name", "Empty") if ring.mine[i] else "Empty", n = i, empty = ring.mine[i].is_empty(), theme = ring.mine[i].get("theme", "")})
		"slot": rows = [r("play", "PLAY"), r("edit", "CHANGE IT"), r("copy", "COPY THE CODE", "Send it to a friend, who can paste it in"), r("sure", "THROW IT AWAY")]
		"sure", "drop": rows = [r("stay", "KEEP IT"), r("gone" if name() == "sure" else "drop_now", "THROW IT AWAY" if name() == "sure" else "LEAVE ANYWAY")]
		"who":
			for i in 4: rows.append({key = "kind", name = Doll.KINDS[i][1], hint = Doll.KINDS[i][2], n = i, icon = "kind%d" % i})
			for i in 10: rows.append({key = "tone", n = i})
			for i in Doll.HATS.size(): rows.append({key = "hat", name = Doll.HATS[i][1], n = i, icon = "hat%d" % i})
			rows.append_array([r("done", "DONE"), r("cpu", "ADD A COMPUTER"), r("less", "ONE LESS")])
		"guide": for q: Array in KEYS: rows.append({key = "", name = q[0], pad = q[1], board = q[2], hint = q[3], sewn = q[4]})
		"options": rows = [t("sound", "SOUND", "%d%%" % s.sound), t("music", "MUSIC", "%d%%" % s.music), t("rumble", "RUMBLE", onoff(s.rumble)), t("low", "LIGHTER GRAPHICS", onoff(s.low), "For a computer that gets hot: softer picture, no shadows")]
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"pause":
			rows = [r("resume", "GO ON")]; if ring.job in ["story", "own"]: rows.append(r("again", "START THE LEVEL AGAIN"))
			if ring.job == "test": rows.append(r("to_maker", "BACK TO BUILDING"))
			rows.append_array([r("guide", "GUIDE"), r("options", "SETTINGS")]); if ring.job == "story": rows.append(r("levels", "TO THE LEVELS"))
			if ring.launcher.has("feedback"): rows.append(r("feedback", "FEEDBACK"))
			if ring.job != "test": rows.append(r("quit", "TO THE MENU"))
		"over":
			rows = [r("next", "NEXT LEVEL"), r("again", "ONCE MORE"), r("levels", "TO THE LEVELS")] if ring.job == "story" else [r("again", "ONCE MORE"), r("levels", "BACK")]
			if ring.job == "story" and ring.level >= ring.levels.size() - 1: rows.remove_at(0)
		"podium": rows = [r("levels", "DONE")]
		"make": rows = [r("try", "TRY IT", "From the start"), r("try_here", "TRY IT FROM HERE"), r("save", "SAVE"), r("name", "NAME"), r("theme", "LOOK"), r("size", "SIZE"), r("resume", "GO ON BUILDING"), r("save_leave", "SAVE AND LEAVE"), r("drop" if not m.saved else "drop_now", "LEAVE")]
		"palette":
			for g: int in 5: for k: String in m.items(g): rows.append({key = k, name = Tiles.ALL[k][0] if g < 4 else Tiles.STICKERS[int(k.substr(2))].capitalize(), hint = Tiles.ALL[k][1] if g < 4 else "", group = g, icon = k})
			for i in 10: rows.append({key = "tone", n = i, group = 5})
		"theme": for q: Array in Tiles.THEMES: rows.append({key = "theme_", name = q[1], theme = q[0]})
		"size": rows = [t("wide", "LENGTH", str(m.w())), t("high", "HEIGHT", str(m.h())), r("stay", "DONE")]
		"name":
			for c: String in LETTERS: rows.append({key = "letter", name = c})
			rows.append_array([r("space", "SPACE"), r("rub", "ERASE"), r("name_done", "DONE")])
	at = clampi(at, 0, maxi(0, rows.size() - 1))
# Where everything stands, on a screen 1080 high and w wide.
func rects(w: float) -> Array:
	var o: Array = []; var n := rows.size(); var mid := w * 0.5
	match name():
		"main":      # a quilt of four, and four buttons sewn on beside it
			for i in 4: o.append(Rect2(96 + (i % 2) * 476, 300 + (i / 2) * 306, 470, 300))
			for i in n - 4: o.append(Rect2(w - 300, 250 + i * 196, 220, 184))
		"pause", "leave", "slot", "sure", "drop", "make", "over": return pegged(n, w, LINE.get(name(), 400.0))
		"options", "size":
			for i in n: o.append(Rect2(mid - 620, 236 + i * 146, 1240, 122) if rows[i].get("turns", false) else Rect2(mid - 200, 262 + i * 146, 400, 80))
		"worlds": for i in n: o.append(Rect2(mid - 795 + (i % 5) * 322, 230 + (i / 5) * 372, 300, 340))
		"minis": for i in n: o.append(Rect2(mid - 720 + (i % 3) * 490, 240 + (i / 3) * 372, 460, 340))
		"rounds": for i in n: o.append(Rect2(mid - 720 + i * 490, 330, 460, 420))
		"mine": for i in n: o.append(Rect2(mid - 720 + (i % 4) * 366, 230 + (i / 4) * 250, 340, 224))
		"theme": for i in n: o.append(Rect2(mid - 760 + i * 385, 330, 360, 380))
		"who":
			for i in 4: o.append(Rect2(mid - 610 + i * 310, 560, 290, 130))
			for i in 10: o.append(Rect2(mid - 610 + i * 122, 706, 110, 74))
			for i in 12: o.append(Rect2(mid - 610 + i * 102, 796, 92, 92))
			for i in 3: o.append(Rect2(mid - 610 + i * 410, 906, 398, 74))
		"palette":
			var x := 0; var y := 0; var g := -1
			for q: Dictionary in rows:
				if q.group != g: y = y + 1 if g >= 0 else 0; g = q.group; x = 0
				if x >= 11: x = 0; y += 1
				o.append(Rect2(mid - 500 + x * 118, 164 + y * 112, 108, 104) if q.group < 5 else Rect2(mid - 500 + x * 118, 168 + y * 112, 108, 60)); x += 1
		"name": for i in n: o.append(Rect2(mid - 595 + (i % 10) * 120, 400 + (i / 10) * 104, 108, 92) if i < 40 else Rect2(mid - 595 + (i - 40) * 400, 836, 388, 84))
		"podium": o.append(Rect2(mid - 200, 960, 400, 76))
		"guide": for i in n: o.append(Rect2(mid - 795 + (i % 3) * 540, 220 + (i / 3) * 276, 510, 256))
		_: for i in n: o.append(Rect2(mid - 330, 300 + i * 82, 660, 72))
	return o
# Cloth on a line, in one row or two. The line hangs through in the middle.
const LINE := {"over": 730.0, "make": 300.0}
static func sag(x: float, w: float) -> float: var u := (x - w * 0.5) / (w * 0.5); return 30.0 * (1.0 - u * u)
static func in_line(n: int) -> int: return n if n <= 4 else ceili(n * 0.5)
static func pegged(n: int, w: float, y: float) -> Array:
	var o: Array = []; var per := in_line(n); if n > per: y = minf(y, 290.0)
	for i in n:
		var here := per if i < per else n - per; var x := w * 0.5 + ((i % per if i < per else i - per) - (here - 1) * 0.5) * 318.0
		o.append(Rect2(x - 148.0, y + (340.0 if i >= per else 0.0) + sag(x, w), 296, 200))
	return o
# Where the answers lie on a row that has them: a tape to slide along, or two pieces to choose from.
static func tape(r: Rect2) -> Rect2: return Rect2(r.end.x - 700, r.position.y + 38, 650, 46)
static func pair(r: Rect2) -> Array: return [Rect2(r.end.x - 450, r.position.y + 22, 200, 78), Rect2(r.end.x - 240, r.position.y + 22, 200, 78)]
# From, to, step, and where it stands. Empty for yes and no.
func span(k: String) -> Array:
	match k:
		"sound", "music": return [0, 100, 10, ring.set_[k]]
		"wide": return [Tiles.LEAST_W, Tiles.MOST_W, 10, ring.maker.w()]
		"high": return [Tiles.LEAST_H, Tiles.MOST_H, 2, ring.maker.h()]
	return []
func near(from: int, d: Vector2i, w: float) -> int:
	var all := rects(w); if from >= all.size(): return 0
	var c: Vector2 = all[from].get_center(); var best := from; var low := 1e9; var v := Vector2(d); var side := Vector2(v.y, v.x).abs()
	for wrap in 2:
		for i in all.size():
			if i == from: continue
			var q: Vector2 = all[i].get_center() - c; var along := q.dot(v); var off := absf(q.dot(side)); if wrap == 1: along = 6000.0 + along
			if along < 20.0: continue
			if d.x != 0 and off >= (all[from].size.y + all[i].size.y) * 0.49: continue
			var s := along + off * 2.4; if s < low: low = s; best = i
		if best != from: break
	return best
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if d.x != 0 and rows[at].get("turns", false): turn(d.x); return
	var n := near(at, d, ring.hud.w); if n != at: at = n; ring.sounds.pick()
func turn(d: int) -> void:
	var k: String = rows[at].key; var s: Dictionary = ring.set_; ring.sounds.pick()
	match k:
		"sound", "music": s[k] = clampi(s[k] + d * 10, 0, 100)
		"wide": ring.maker.resize(ring.maker.w() + d * 10, ring.maker.h())
		"high": ring.maker.resize(ring.maker.w(), ring.maker.h() + d * 2)
		_: s[k] = d > 0
	ring.apply(); fill()
# The mouse on such a row: the place on the tape, or the piece under it.
func tap(p: Vector2) -> void:
	var r: Rect2 = rects(ring.hud.w)[at]; var k: String = rows[at].key; var q := span(k); var s: Dictionary = ring.set_
	if q.is_empty():
		var two := pair(r); if two[0].has_point(p): turn(-1)
		elif two[1].has_point(p): turn(1)
		return
	var t_ := tape(r); if not t_.grow_individual(30, 24, 30, 24).has_point(p): return
	var v := clampi(q[0] + roundi((p.x - t_.position.x) / t_.size.x * (q[1] - q[0]) / q[2]) * q[2], q[0], q[1]); ring.sounds.pick()
	match k:
		"sound", "music": s[k] = v
		"wide": ring.maker.resize(v, ring.maker.h())
		"high": ring.maker.resize(ring.maker.w(), v)
	ring.apply(); fill()
func letter(c: String) -> void: if word.length() < 28 and Tiles.words("a" + c, 2, "") != "": word += c; ring.sounds.play("put")
func rub() -> void: word = word.left(-1); ring.sounds.play("wipe")
func press() -> void:
	if at >= rows.size(): return
	var q: Dictionary = rows[at]; if q.get("turns", false): turn(1 if not span(q.key).is_empty() or not ring.set_[q.key] else -1); return
	if q.key == "": return
	var m: Variant = ring.maker; ring.sounds.pick(true)
	if name() == "palette":
		if q.key == "tone":
			m.st.tone = q.n; if not m.hand.begins_with("st"): m.take("st%d" % m.st.id)
		else: m.take(q.key)
		ring.resume(); return
	match q.key:
		"worlds", "minis", "rounds", "mine", "who", "guide", "options", "leave", "sure", "drop", "name", "theme", "size": go(q.key)
		"stay", "done": back()
		"leave_now": ring.leave()
		"lv": ring.play_level(q.n)
		"mini": ring.start_mini(q.id)
		"rounds_": ring.start_party(q.n)
		"slot":
			ring.slot = q.n; if q.empty: ring.open_maker(q.n)
			else: go("slot")
		"play": ring.play_own()
		"edit": ring.open_maker(ring.slot)
		"copy": ring.share(ring.mine[ring.slot])
		"gone": ring.mine[ring.slot] = {}; ring.keep_levels(); open("main"); go("mine")
		"resume": ring.resume()
		"again": ring.once_more()
		"next", "levels": ring.after_level(q.key)
		"quit": ring.to_menu()
		"feedback": ring.launcher.feedback.call()
		"to_maker": ring.to_maker()
		"try": ring.test_level(false)
		"try_here": ring.test_level(true)
		"save": ring.save_level(); fill()
		"save_leave": if ring.save_level(): ring.leave_maker()
		"drop_now": ring.leave_maker()
		"theme_": m.keep(); m.data.theme = q.theme; m.stale = true; back()
		"letter": letter(q.name if word == "" or word.ends_with(" ") else q.name.to_lower())
		"space": letter(" ")
		"rub": rub()
		"name_done": m.data.name = Tiles.words(word, 28, "My level"); m.saved = false; back()
