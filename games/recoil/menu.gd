extends RefCounted
# The pages and what a press does. Drawn by hud.gd.
const Arsenal := preload("arsenal.gd")
const Roles := preload("roles.gd")
const KEYS := [["R2", "Left mouse", "Fire"], ["L2", "Right mouse", "Aim"], ["X", "R", "Reload  /  take the weapon you look at"], ["Y", "Q, 1, 2", "Switch weapon"], ["A", "Space", "Jump. Against a wall, a fence, a window: over it"], ["B", "C", "Crouch. While running: slide"], ["Left stick, all the way", "Shift", "Run"], ["L1", "Shift twice", "Flat out for two seconds"], ["L1 in the scope", "Shift", "Hold your breath"], ["R1", "V", "Knife. From behind, unseen: the quiet way"], ["D-pad up", "T", "Look the weapon over"], ["Back, held", "Tab, held", "Who is ahead"], ["Start", "Esc", "Pause"]]
const TIPS := [["Move after you shoot", "Everybody hears shots, and the small map shows whoever fired in the last second."], ["When it hurts", "The red marks point at whoever hit you. A few seconds out of sight and you are whole again."], ["Short bursts", "The first shots climb. Pull down gently, or let it settle. Aimed, a shot goes where the dot is."], ["Slow down first", "A weapon needs a moment to come up out of a run. Slow down before the corner, not after it."], ["Reload early", "With rounds left it is quicker. Switching to the pistol is faster than either."], ["Slide", "Run, then crouch. You can fire the whole way."], ["The course", "Through the yellow gate the clock starts. Orange visors have to fall, blue ones have to stand."]]
var ring: Node
var trail: Array = ["main"]
var rows: Array = []
var at := 0
var after := -1                # the class page was opened on the way into the story, at this beat
func name() -> String: return trail[-1]
func open(p: String) -> void: after = -1; trail = [p]; at = 0; fill()
func go(p: String) -> void:
	trail.append(p); at = 0; fill()
	if p == "role": at = maxi(0, Roles.ORDER.find(ring.set_.role))
	if p == "guns": at = maxi(0, Arsenal.ORDER.find(ring.man.id()))
func back() -> void:
	if name() == "role": after = -1
	if trail.size() > 1: trail.pop_back(); at = 0; fill(); ring.sounds.pick()
	elif ring.mode == "pause": ring.resume()
	elif ring.mode == "over" and (ring.fight or ring.tale.on or ring.nightly()): ring.to_menu()
	elif ring.mode == "over": ring.to_line()
	elif ring.mode == "menu": go("leave")
func title() -> Array: return {main = ["", ""], pause = ["PAUSED", ""], role = ["CLASS", "Two weapons, and one thing you do better than the rest" if after < 0 else "Who goes in tonight? You can change it from the pause menu"], tale = ["NIGHT FREIGHT", ""], night = ["LAST FERRY", ""], guns = ["YOUR OWN TWO", "Goes into your hand in place of the " + Arsenal.ALL[ring.man.id()].name], guide = ["GUIDE", ""], settings = ["SETTINGS", ""], leave = ["LEAVE THE GAME?", ""], set = ["THE FIGHT", "Halcyon Lane"], training = ["TRAINING", "Nobody shoots back out here"], over = ["", ""]}[name()]
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
func fill() -> void:
	var s: Dictionary = ring.set_; rows = []
	match name():
		"main": rows = [r("tale", "NIGHT FREIGHT", "The story, first night" if s.tale == 0 else "Go on: " + ring.Mission.BEATS[s.tale].to_lower()), r("night", "LAST FERRY", "Survive the pier. Round after round" if s.night_best == 0 else "Your best: round %d" % s.night_best), r("fight", "FIGHT", "%s  ·  %s  ·  first to %d" % [ring.sides(), ring.War.LEVELS[s.level].to_lower(), ring.GOALS[s.teams][s.goal]]), r("set", "SET UP", "Sides and numbers"), r("training", "TRAINING", "Range and course"), r("role", "CLASS", Roles.ALL[s.role].name.capitalize()), r("guide", "GUIDE"), r("settings", "SETTINGS"), r("leave", "LEAVE")]
		"set": rows = [few("teams", "SIDES", ["TWO TEAMS", "EVERYBODY ALONE"], 0 if s.teams else 1), few("many", "HOW MANY", range(2, 7).map(func (n: int) -> String: return "%d V %d" % [n, n] if s.teams else str(n * 2)), s.many - 2, "You are one of them"), few("level", "HOW GOOD", ring.War.LEVELS, s.level, ["They take their time and miss a lot", "They hit what stands still", "Quick, and they use their ears", "As good as it gets. Bring cover"][s.level]), few("goal", "FIRST TO", ring.GOALS[s.teams].map(func (n: int) -> String: return str(n)), s.goal), much("minutes", "MINUTES", s.minutes, 3, 15, 1, str(s.minutes)), r("role", "CLASS", carried()), r("fight", "START")]
		"tale":
			rows = [r("go_in", "START", "")] if s.tale == 0 else [r("go_on", "GO ON", "From where you were: " + ring.Mission.BEATS[s.tale].to_lower()), r("go_in", "FROM THE BEGINNING", "")]
			rows.append(few("level", "HOW GOOD THEY ARE", ring.War.LEVELS, s.level, "")); rows.append(r("stay", "BACK"))
		"night": rows = [r("night_in", "START", ""), r("stay", "BACK")]
		"training": rows = [r("line", "THE RANGE", "Targets from ten to a hundred meters, and nobody in a hurry"), r("gate", "THE COURSE", "Rooms, corners and a clock.  " + ring.best_text()), r("role", "CLASS", "Take what you want to try")]
		"pause": rows = [r("resume", "GO ON"), r("role", "CLASS"), r("fight", "START AGAIN"), r("guide", "GUIDE"), r("settings", "SETTINGS"), r("quit", "END IT")] if ring.fight else [r("resume", "GO ON"), r("role", "CLASS"), r("again", "LAST CHECKPOINT"), r("guide", "GUIDE"), r("settings", "SETTINGS"), r("quit", "END IT")] if ring.tale.on else [r("resume", "GO ON"), r("night_in", "START AGAIN"), r("guide", "GUIDE"), r("settings", "SETTINGS"), r("quit", "END THE NIGHT")] if ring.nightly() else [r("resume", "GO ON"), r("role", "CLASS"), r("gate", "THE COURSE" if ring.run.state != "on" else "START AGAIN"), r("line", "FIRING LINE"), r("guide", "GUIDE"), r("settings", "SETTINGS"), r("quit", "END IT")]; tell(rows)
		"role": for g: String in Roles.ORDER: rows.append({key = g, name = Roles.ALL[g].name})
		"guns": for g: String in Arsenal.ORDER: rows.append({key = g, name = Arsenal.ALL[g].name})
		"settings": rows = [much("stick", "STICK SPEED", s.stick, 1, 20, 1, str(s.stick), "How fast the right stick turns you"), much("mouse", "MOUSE SPEED", s.mouse, 1, 20, 1, str(s.mouse)), much("ads", "SPEED WHILE AIMING", s.ads, 30, 150, 5, "%d%%" % s.ads), much("scope", "SPEED IN THE SCOPE", s.scope, 20, 200, 5, "%d%%" % s.scope, "The Longhorn only. Lower is steadier, higher gets there sooner"), few("assist", "AIM ASSIST", ["ON", "OFF"], 0 if s.assist else 1, "Controller only. The crosshair gets heavier near a target"), few("invert", "INVERT LOOK", ["ON", "OFF"], 0 if s.invert else 1), few("auto_run", "RUN BY ITSELF", ["ON", "OFF"], 0 if s.auto_run else 1, "Controller: push the stick all the way. No click needed"), few("stand_up", "AFTER A SLIDE", ["STAND UP", "STAY LOW"], 0 if s.stand_up else 1, "Stand up: on your feet and running again by yourself"), few("hold_low", "CROUCH", ["HOLD", "PRESS"], 0 if s.hold_low else 1), few("toggle_aim", "MOUSE AIM", ["PRESS", "HOLD"], 0 if s.toggle_aim else 1),
			much("fov", "FIELD OF VIEW", s.fov, 64, 110, 2, "%d°" % s.fov, "Wider shows more and makes everything smaller"), much("sound", "SOUND", s.sound, 0, 100, 10, "%d%%" % s.sound), much("music", "MENU MUSIC", s.music, 0, 100, 10, "%d%%" % s.music), much("bob", "CAMERA MOVEMENT", s.bob, 0, 10, 1, "%d%%" % (s.bob * 10), "Turn it down if moving pictures bother you"), few("rumble", "RUMBLE", ["ON", "OFF"], 0 if s.rumble else 1), few("low", "LIGHTER GRAPHICS", ["ON", "OFF"], 0 if s.low else 1, "For a computer that gets hot. Softer picture, fewer shadows"), few("cross", "CROSSHAIR", ["WHITE", "YELLOW", "GREEN", "PINK"], s.cross), few("words", "WORDS ON HITS", ["ON", "OFF"], 0 if s.words else 1), r("clear", "CLEAR BEST TIMES", "Best run and best plates start over")]
		"guide": rows = [r("stay", "BACK")]
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"over": rows = [r("fight", "AGAIN"), r("set", "CHANGE THE FIGHT"), r("role", "CLASS"), r("quit", "BACK TO THE MENU")] if ring.fight else [r("go_in", "PLAY IT AGAIN"), r("quit", "BACK TO THE MENU")] if ring.tale.on else [r("night_in", "ONE MORE NIGHT"), r("quit", "BACK TO THE MENU")] if ring.nightly() else [r("gate", "RUN IT AGAIN"), r("role", "CHANGE CLASS"), r("line", "TO THE RANGE"), r("quit", "BACK TO THE MENU")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
static func few(k: String, n: String, all: Array, on: int, hint := "") -> Dictionary: return {key = k, name = n, value = all[on], hint = hint, turns = true, opts = all, on = on}
static func much(k: String, n: String, v: int, from: int, to: int, step: int, says: String, hint := "") -> Dictionary: return {key = k, name = n, value = says, hint = hint, turns = true, v = v, from = from, to = to, step = step}
# Where everything lies on the page, for the eyes and for the stick: w is the width of a screen 1080 high.
func places(w: float) -> Array:
	var l: Array = []; var x := 72.0; var W := w - 144.0; var gap := 18.0
	match name():
		"main":
			var u := (W - gap * 5) / 12.6; var X := x; for k in 6: var wide: float = u * [3.0, 3.0, 2.4, 1.4, 1.4, 1.4][k]; l.append(Rect2(X, 560, wide, 330)); X += wide + gap
			for k in 3: l.append(Rect2(x + k * ((W - gap * 2) / 3.0 + gap), 912, (W - gap * 2) / 3.0, 76))
		"pause": var n := rows.size(); for k in n: l.append(Rect2(x + k * ((W - gap * (n - 1)) / n + gap), 912, (W - gap * (n - 1)) / n, 76))
		"tale", "night": for k in rows.size(): l.append(Rect2(x, 1080 - 96 - (rows.size() - k) * 92, minf(W, 1120.0 if name() == "tale" else 620.0), 78))
		"training": for k in 3: l.append(Rect2(x + k * ((W - gap * 2) / 3.0 + gap), 560, (W - gap * 2) / 3.0, 330))
		"set": for k in rows.size(): l.append(Rect2(x, 262 + k * 92, minf(W, 1500.0), 78))
		"settings": for k in rows.size(): l.append(Rect2(x + (0.0 if k < 10 else W / 2 + 14), 236 + (k if k < 10 else k - 10) * 71, W / 2 - 14, 63))
		"leave": for k in 2: l.append(Rect2(x + k * 420, 560, 400, 110))
		"guide": l.append(Rect2(w - 72 - 300, 912, 300, 76))
	return l
# What the player wants to tell us, when CR8V Station is there to take it.
func tell(l: Array) -> void: if ring.launcher.has("feedback"): l.insert(l.size() - 1, r("feedback", "FEEDBACK"))
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if name() == "role":               # four side by side, your own underneath
		if at == 4: at = 1 if d.y < 0 else 4
		elif d.y != 0: at = 4
		else: at = posmod(at + d.x, 4)
		ring.sounds.pick(); return
	if name() == "guns":               # three over two
		var x := at % 3; var y := at / 3; x = posmod(x + d.x, 3 if y == 0 else 2); if d.y != 0: y = 1 - y; x = mini(x, 1) if y == 1 else x
		at = y * 3 + x; ring.sounds.pick(); return
	if d.x != 0 and rows[at].get("turns", false): turn(d.x); return
	if name() in ["main", "pause", "training", "leave"]:      # the one that lies that way
		var l := places(1920.0); var from: Rect2 = l[at]; var c := from.get_center(); var best := -1; var score := INF
		for i in l.size():
			var q: Rect2 = l[i]; var to := q.get_center() - c; if i == at or to.dot(Vector2(d)) < 20.0: continue
			var aside := maxf(0.0, maxf(from.position.x - q.end.x, q.position.x - from.end.x)) if d.y != 0 else absf(to.y) * 9.0; var s := absf(to.dot(Vector2(d))) + aside * 3.0 + (absf(to.x) * 0.2 if d.y != 0 else 0.0); if s < score: score = s; best = i
		if best >= 0: at = best; ring.sounds.pick()
		elif d.x != 0: at = posmod(at + d.x, rows.size()); ring.sounds.pick()
	elif d.y != 0: at = posmod(at + d.y, rows.size()); ring.sounds.pick()
	elif name() == "settings": at = clampi(at + 10 * d.x, 0, rows.size() - 1)
func carried() -> String: return "%s  ·  %s and %s" % [Roles.ALL[ring.set_.role].name.capitalize(), Arsenal.ALL[ring.man.slots[0]].name, Arsenal.ALL[ring.man.slots[1]].name]
func turn(d: int) -> void:              # one step, or as many as it takes to get to what was clicked
	if at >= rows.size() or d == 0 or not rows[at].get("turns", false): return
	var q: Dictionary = rows[at]; var s: Dictionary = ring.set_; ring.sounds.pick()
	if q.has("step"): s[q.key] = clampi(int(s[q.key]) + d * int(q.step), q.from, q.to)
	elif s[q.key] is bool: s[q.key] = not s[q.key] if d % 2 != 0 else s[q.key]
	elif q.key == "many": s.many = 2 + posmod(s.many - 2 + d, 5)
	else: s[q.key] = posmod(int(s[q.key]) + d, q.opts.size())
	ring.apply(); fill()
func touch(i: int, part: float) -> void:      # a click at that part of the row's answers
	at = i; var q: Dictionary = rows[i]
	if q.has("opts"): turn(int(part * q.opts.size()) - int(q.on))
	else: turn(roundi((q.from + part * (q.to - q.from) - q.v) / float(q.step)))
func press() -> void:
	if at >= rows.size(): return
	var q: Dictionary = rows[at]; if q.get("turns", false): turn(1); return
	if q.key == "": return
	ring.sounds.pick(true)
	if name() == "role":
		if q.key == "own": ring.take_role("own"); go("guns"); return
		ring.take_role(q.key); if after >= 0: ring.to_tale(after); return
		if ring.mode == "pause": ring.into()
		else: back()
		return
	if name() == "guns": ring.choose(q.key); return
	match q.key:
		"role", "guns", "guide", "settings", "leave", "set", "training", "tale", "night": go(q.key)
		"night_in": ring.to_night()
		"go_in": after = 0; go("role")
		"go_on": after = ring.set_.tale; go("role")
		"again": ring.tale.start(ring.tale.beat); ring.into()
		"fight": ring.to_fight()
		"stay": back()
		"leave_now": ring.leave()
		"line": ring.to_line()
		"gate": ring.to_gate()
		"resume": ring.resume()
		"feedback": ring.launcher.feedback.call()
		"quit": ring.to_menu()
		"clear": ring.clear_best(); fill()
