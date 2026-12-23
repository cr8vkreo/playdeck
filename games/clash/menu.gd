extends RefCounted
# The pages: what stands on them and what a press does. Drawn by hud.gd.
const Moves = preload("moves.gd")
const World = preload("world.gd")
const Guide = preload("guide.gd")
const TYPES := ["PLAYER", "COMPUTER", "OFF"]
const DUMMY := ["STANDS", "CROUCHES", "SHIELDS", "JUMPS", "FIGHTS BACK", "PLAYER 2"]
const DI := ["NONE", "TOWARD THE STAGE", "AWAY", "RANDOM"]
const TECHS := ["NEVER", "ON THE SPOT", "ROLLS", "RANDOM"]
var ring
var trail: Array = ["main"]
var rows: Array = []
var at := 0
var scroll := 0
var study_of := 0

func name() -> String: return trail[-1]

func go(to: String):
	trail.append(to)
	at = 0
	scroll = 0
	fill()
	first()

func back():
	if trail.size() > 1:
		trail.pop_back()
		at = 0
		scroll = 0
		fill()
		first()
	elif ring.mode == "pause": ring.resume()
	elif name() == "main": ring.leave()

func open(page_: String):
	trail = [page_]
	at = 0
	scroll = 0
	fill()
	first()

func first():
	if at < rows.size() and rows[at].get("head", false): move(1)

func page() -> Dictionary:
	match name():
		"main": return {title = "CR8V CLASH", sub = "EARLY BETA   ·   every mechanic, four fighters"}
		"versus": return {title = "VERSUS", sub = "Up to four, by hand or by computer", tall = 40.0}
		"train": return {title = "TRAINING", sub = "Pick two and try things"}
		"pause": return {title = "PAUSED"}
		"lab": return {title = "TRAINING", sub = "Paused"}
		"tech": return {title = "TECHNIQUES", sub = "What to press and what it is for", tall = 36.0, card = true}
		"moves": return {title = Moves.of(Moves.ORDER[study_of]).name, sub = "‹  another fighter  ›", tall = 36.0, card = true}
		"keys": return {title = "CONTROLS", wide = 760.0, tall = 44.0}
		"options": return {title = "OPTIONS"}
	return {title = ""}

static func onoff(v: bool) -> String: return "ON" if v else "OFF"

func fill():
	var s: Dictionary = ring.set_
	rows = []
	match name():
		"main":
			rows = [{key = "versus", name = "VERSUS", hint = "Stocks and a clock. Two to four fighters."}, {key = "train", name = "TRAINING", hint = "A dummy that does what you ask, the numbers of every hit, and frame by frame."},
				{key = "tech", name = "TECHNIQUES", hint = "Wavedash, L-cancel, DI, power shield and the rest: how, and what for."}, {key = "moves", name = "MOVES", hint = "Every attack of every fighter, with its frames."},
				{key = "keys", name = "CONTROLS"}, {key = "options", name = "OPTIONS"}, {key = "leave", name = "LEAVE THE GAME"}]
		"versus":
			rows = [{key = "fight", name = "FIGHT!"}]
			for i in 4:
				var q: Dictionary = s.seats[i]
				var off: bool = q.type == 2
				rows.append({key = "who%d" % i, name = "P%d" % (i + 1), value = "–" if off else Moves.of(q.who).name, turns = not off, tint = ring.hud.SEATS[i], dim = off, hint = "" if off else Moves.of(q.who).about})
				rows.append({key = "type%d" % i, name = "      played by", value = TYPES[q.type], turns = true, dim = off, hint = "A second player uses the second controller, or the keyboard when there is only one."})
			rows.append({key = "stage", name = "STAGE", value = World.STAGES[s.stage].name, turns = true, hint = World.STAGES[s.stage].line})
			rows.append({key = "stocks", name = "STOCKS", value = str(s.stocks), turns = true})
			rows.append({key = "minutes", name = "TIME", value = "%d MINUTES" % s.minutes if s.minutes else "NO LIMIT", turns = true})
			rows.append({key = "level", name = "COMPUTER LEVEL", value = str(s.level), turns = true, hint = "1 barely moves, 9 L-cancels, techs and shields on time."})
		"train":
			rows = [{key = "train_go", name = "START"}, {key = "who0", name = "YOU", value = Moves.of(s.seats[0].who).name, turns = true, tint = ring.hud.SEATS[0], hint = Moves.of(s.seats[0].who).about},
				{key = "who1", name = "THE OTHER ONE", value = Moves.of(s.seats[1].who).name, turns = true, tint = ring.hud.SEATS[1], hint = Moves.of(s.seats[1].who).about}, {key = "stage", name = "STAGE", value = World.STAGES[s.stage].name, turns = true, hint = World.STAGES[s.stage].line}]
		"pause":
			rows = [{key = "resume", name = "GO ON"}, {key = "tech", name = "TECHNIQUES"}, {key = "moves", name = "MOVES"}, {key = "keys", name = "CONTROLS"}, {key = "options", name = "OPTIONS"}, {key = "again", name = "START OVER"}, {key = "setup", name = "CHANGE FIGHTERS"}, {key = "leave", name = "BACK TO CR8V STATION" if ring.launcher else "LEAVE THE GAME"}]
		"lab":
			rows = [{key = "resume", name = "GO ON"}, {key = "dummy", name = "THE OTHER ONE", value = DUMMY[s.dummy], turns = true, hint = "What they do while you practise."},
				{key = "percent", name = "THEIR PERCENT", value = "COUNTS UP" if s.percent < 0 else "STARTS AT %d" % s.percent, turns = true, hint = "Goes back to this once a combo is over."},
				{key = "di", name = "THEIR DI", value = DI[s.di], turns = true, hint = "Which way they bend their flight."}, {key = "techs", name = "THEIR TECH", value = TECHS[s.techs], turns = true, hint = "What they do when they hit the floor."},
				{key = "boxes", name = "SHOW BOXES", value = onoff(s.boxes), turns = true, hint = "Yellow can be hit, blue cannot, red hits."}, {key = "level", name = "COMPUTER LEVEL", value = str(s.level), turns = true},
				{key = "tech", name = "TECHNIQUES"}, {key = "moves", name = "MOVES"}, {key = "keys", name = "CONTROLS"}, {key = "options", name = "OPTIONS"}, {key = "again", name = "START OVER"}, {key = "setup", name = "CHANGE FIGHTERS"}, {key = "leave", name = "BACK TO CR8V STATION" if ring.launcher else "LEAVE THE GAME"}]
		"tech":
			for q in Guide.TECH: rows.append({name = q[0], head = true} if q[1] == "" else {key = "", name = q[0], how = q[1], why = q[2]})
		"moves":
			var k: Dictionary = Moves.of(Moves.ORDER[study_of])
			for q in Guide.MOVES:
				var m: Dictionary = k.moves[q[0]]
				var called: String = m.get("name", q[2])
				rows.append({key = "", name = called, value = q[1], how = numbers(m), why = k.words.get(q[0], "")})
		"keys":
			for q in Guide.CONTROLS: rows.append({key = "", name = q[0], value = q[1] + "      " + q[2]})
		"options":
			rows = [{key = "tap", name = "JUMP WITH THE STICK", value = onoff(s.tap), turns = true, hint = "Up on the stick jumps, as well as the buttons."},
				{key = "buffer", name = "INPUT BUFFER", value = "%d FRAMES" % s.buffer if s.buffer else "NONE (STRICT)", turns = true, hint = "How early a press may come and still count. None is how the old games were."},
				{key = "callouts", name = "NAME TECHNIQUES", value = onoff(s.callouts), turns = true, hint = "Says WAVEDASH, L-CANCEL and so on over whoever did it."},
				{key = "shake", name = "SCREEN SHAKE", value = onoff(s.shake), turns = true}, {key = "rumble", name = "RUMBLE", value = onoff(s.rumble), turns = true},
				{key = "sound", name = "SOUND", value = "%d%%" % s.sound, turns = true}, {key = "music", name = "MUSIC", value = "%d%%" % s.music, turns = true}, {key = "low", name = "EFFECTS", value = "FEWER" if s.low else "ALL", turns = true, hint = "Fewer is easier on an older computer."}]
	at = clampi(at, 0, maxi(0, rows.size() - 1))

func numbers(m: Dictionary) -> String:
	var out: Array = []
	if not m.hits.is_empty() if m.has("hits") else false:
		var most := 0.0
		for q in m.hits: most = maxf(most, q.d)
		out.append("Hits from frame %d to %d" % [m.hits[0].a, m.hits[-1].b])
		out.append("up to %d%%" % int(most))
	out.append("%d frames long" % m.len)
	if m.get("land", 0) > 0 and m.has("auto"): out.append("landing %d, with an L-cancel %d" % [m.land, m.land / 2])
	return ".  ".join(out) + "."

func move(d: int):
	if rows.is_empty(): return
	for i in rows.size():
		at = posmod(at + d, rows.size())
		if not rows[at].get("head", false): break
	ring.sounds.pick()

func turn(d: int):
	if name() == "moves":
		study_of = posmod(study_of + d, 4)
		fill()
		return ring.sounds.pick()
	if at >= rows.size() or not rows[at].get("turns", false): return
	change(rows[at].key, d)

func change(key: String, d: int):
	var s: Dictionary = ring.set_
	if key.begins_with("who"):
		var q: Dictionary = s.seats[int(key.right(1))]
		q.who = Moves.ORDER[posmod(Moves.ORDER.find(q.who) + d, 4)]
	elif key.begins_with("type"):
		var i := int(key.right(1))
		s.seats[i].type = posmod(s.seats[i].type + d, 3)
	else:
		match key:
			"stage": var all := World.STAGES.keys(); s.stage = all[posmod(all.find(s.stage) + d, all.size())]
			"stocks": s.stocks = wrapi(s.stocks + d, 1, 11)
			"minutes": s.minutes = wrapi(s.minutes + d, 0, 11)
			"level": s.level = wrapi(s.level + d, 1, 10)
			"dummy": s.dummy = posmod(s.dummy + d, DUMMY.size())
			"di": s.di = posmod(s.di + d, 4)
			"techs": s.techs = posmod(s.techs + d, 4)
			"percent": var steps := [-1, 0, 20, 40, 60, 80, 100, 120, 150]; s.percent = steps[posmod(steps.find(int(s.percent)) + d, steps.size())]
			"buffer": s.buffer = wrapi(s.buffer + d, 0, 7)
			"sound", "music": s[key] = clampi(s[key] + d * 10, 0, 100)
			_: s[key] = not s[key]
	ring.sounds.pick()
	ring.changed(key)
	fill()

func choose():
	if at >= rows.size(): return
	var q: Dictionary = rows[at]
	if q.get("turns", false): return turn(1)
	ring.sounds.pick(true)
	match q.get("key", ""):
		"versus", "train", "tech", "moves", "keys", "options": go(q.key)
		"leave": ring.leave()
		"fight": ring.begin(false)
		"train_go": ring.begin(true)
		"resume": ring.resume()
		"again": ring.begin(ring.world.training)
		"setup": ring.to_menu("train" if ring.world.training else "versus")
