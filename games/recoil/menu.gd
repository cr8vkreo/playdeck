extends RefCounted
# The pages and what a press does. Drawn by hud.gd.
const Arsenal := preload("arsenal.gd")
const KEYS := [["R2", "Left mouse", "Fire"], ["L2", "Right mouse", "Aim"], ["X", "R", "Reload  /  take the weapon you look at"], ["Y", "Q, 1, 2", "Switch weapon"], ["A", "Space", "Jump. Against something low: climb over"], ["B", "C", "Crouch. While running: slide"], ["Left stick, all the way", "Shift", "Run"], ["L1", "Shift twice", "Flat out for two seconds"], ["L1 in the scope", "Shift", "Hold your breath"], ["R1", "V", "Hit with the weapon"], ["D-pad up", "T", "Look the weapon over"], ["Back, held", "Tab, held", "Who is ahead"], ["Start", "Esc", "Pause"]]
const HOW := [["In the town", "Nobody sees through walls, and everybody hears shots. The little map shows whoever fired in the last second. Move after you shoot."], ["When it hurts", "The red marks point at whoever hit you. Get out of sight for four or five seconds and you are whole again."], ["Out of a run", "A weapon needs a moment to come down when you were running, and a longer one when you ran flat out. Slow down before the corner, not after it."], ["Aim or not", "From the hip the shots spread, more so on the move and in the air. Aimed, they go where the dot is. Up close the hip is quicker."], ["Recoil", "The first shots climb. Pull down gently against it, or fire in short bursts and let it settle."], ["Reload", "With rounds left it is quicker. When it runs dry the bolt has to be worked as well. Switching to the pistol is faster than either."], ["Slide", "Run, then crouch. You can aim and fire the whole way. A jump ends it early and keeps the speed."], ["The course", "Walk through the yellow gate and the clock starts. Every figure with an orange visor has to fall. A missed one costs two seconds, a blue one you hit costs five."]]
var ring: Node
var trail: Array = ["main"]
var rows: Array = []
var at := 0
func name() -> String: return trail[-1]
func open(p: String) -> void: trail = [p]; at = 0; fill()
func go(p: String) -> void:
	trail.append(p); at = 0; fill()
	if p == "guns": at = maxi(0, Arsenal.ORDER.find(ring.man.id()))
func back() -> void:
	if trail.size() > 1: trail.pop_back(); at = 0; fill(); ring.sounds.pick()
	elif ring.mode == "pause": ring.resume()
	elif ring.mode == "over" and ring.fight: ring.to_menu()
	elif ring.mode == "over": ring.to_line()
	elif ring.mode == "menu": go("leave")
func title() -> Array: return {main = ["", ""], pause = ["PAUSED", ring.tally()], guns = ["WEAPONS", "Goes into your hand in place of the " + Arsenal.ALL[ring.man.id()].name], keys = ["CONTROLS", ""], how = ["HOW TO SHOOT", ""], options = ["OPTIONS", ""], feel = ["AIM AND CONTROL", ""], leave = ["LEAVE THE GAME?", ""], set = ["THE FIGHT", "Halcyon Lane. Two houses, one street, a filling station and a trailer court"], training = ["TRAINING", "Nobody shoots back out here"], over = ["", ""]}[name()]
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
func fill() -> void:
	var s: Dictionary = ring.set_; rows = []
	match name():
		"main": rows = [r("fight", "FIGHT", "%s, %s.  Straight in" % [ring.sides(), ring.War.LEVELS[s.level].to_lower()]), r("set", "SET UP THE FIGHT", "Sides, how many, how good, how long"), r("training", "TRAINING", "The range and the course.  " + ring.best_text()), r("guns", "WEAPONS", "Five of them. You carry two"), r("keys", "CONTROLS"), r("how", "HOW TO SHOOT"), r("feel", "AIM AND CONTROL", "Sensitivity, aim assist, field of view"), r("options", "OPTIONS"), r("leave", "LEAVE")]
		"set": rows = [r("fight", "START"), t("teams", "WHO AGAINST WHOM", "TWO TEAMS" if s.teams else "EVERYBODY ALONE"), t("many", "HOW MANY", ("%d AGAINST %d" % [s.many, s.many]) if s.teams else "%d IN ALL" % (s.many * 2), "You are one of them"), t("level", "HOW GOOD ARE THEY", ring.War.LEVELS[s.level], ["They take their time and miss a lot", "They hit what stands still", "Quick, and they work together with their ears", "As good as it gets. Bring cover"][s.level]), t("goal", "FIRST TO", "%d DOWN" % ring.GOALS[s.teams][s.goal]), t("minutes", "TIME", "%d MINUTES" % s.minutes), r("guns", "WEAPONS", "You carry %s and %s" % [Arsenal.ALL[ring.man.slots[0]].name, Arsenal.ALL[ring.man.slots[1]].name])]
		"training": rows = [r("line", "THE RANGE", "Targets from ten to a hundred meters, and nobody in a hurry"), r("gate", "THE COURSE", "Rooms, corners and a clock.  " + ring.best_text()), r("guns", "WEAPONS")]
		"pause": rows = [r("resume", "GO ON"), r("guns", "WEAPONS"), r("fight", "START THIS FIGHT AGAIN"), r("feel", "AIM AND CONTROL"), r("keys", "CONTROLS"), r("how", "HOW TO SHOOT"), r("options", "OPTIONS"), r("quit", "END IT AND GO BACK")] if ring.fight else [r("resume", "GO ON"), r("guns", "WEAPONS"), r("gate", "START THE COURSE" if ring.run.state != "on" else "START THE COURSE AGAIN"), r("line", "TO THE FIRING LINE", "Fresh targets, fresh count"), r("feel", "AIM AND CONTROL"), r("keys", "CONTROLS"), r("how", "HOW TO SHOOT"), r("options", "OPTIONS"), r("quit", "BACK TO THE MENU")]
		"guns": for g: String in Arsenal.ORDER: rows.append({key = g, name = Arsenal.ALL[g].name})
		"feel": rows = [t("stick", "STICK SPEED", "%d" % s.stick, "How fast the right stick turns you"), t("mouse", "MOUSE SPEED", "%d" % s.mouse), t("ads", "SPEED WHILE AIMING", "%d%%" % s.ads), t("assist", "AIM ASSIST", onoff(s.assist), "Controller only. The crosshair gets heavier near a target"), t("fov", "FIELD OF VIEW", "%d°" % s.fov, "Wider shows more and makes everything smaller"), t("invert", "INVERT LOOK", onoff(s.invert)), t("bob", "CAMERA MOVEMENT", "%d%%" % (s.bob * 10), "Turn it down if moving pictures bother you"), t("auto_run", "RUN BY ITSELF", onoff(s.auto_run), "Controller: push the stick all the way. No click needed"), t("hold_low", "CROUCH", "WHILE HELD" if s.hold_low else "PRESS ONCE"), t("toggle_aim", "MOUSE AIM", "PRESS ONCE" if s.toggle_aim else "WHILE HELD")]
		"options": rows = [t("rumble", "RUMBLE", onoff(s.rumble)), t("sound", "SOUND", "%d%%" % s.sound), t("music", "MENU MUSIC", "%d%%" % s.music), t("low", "LIGHTER GRAPHICS", onoff(s.low), "For a computer that gets hot. Softer picture, fewer shadows"), t("cross", "CROSSHAIR", ["WHITE", "YELLOW", "GREEN", "PINK"][s.cross]), t("words", "WORDS ON HITS", onoff(s.words)), r("clear", "CLEAR BEST TIMES", "Best run and best plates start over")]
		"keys": for q: Array in KEYS: rows.append({key = "", name = q[2], value = q[0] + "    ·    " + q[1]})
		"how": for q: Array in HOW: rows.append({key = "", name = q[0].to_upper(), text = q[1]})
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"over": rows = [r("fight", "AGAIN"), r("set", "CHANGE THE FIGHT"), r("guns", "WEAPONS"), r("quit", "BACK TO THE MENU")] if ring.fight else [r("gate", "RUN IT AGAIN"), r("guns", "CHANGE WEAPONS"), r("line", "TO THE RANGE"), r("quit", "BACK TO THE MENU")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if name() == "guns":               # three over two
		var x := at % 3; var y := at / 3; x = posmod(x + d.x, 3 if y == 0 else 2); if d.y != 0: y = 1 - y; x = mini(x, 1) if y == 1 else x
		at = y * 3 + x; ring.sounds.pick(); return
	if d.y != 0: at = posmod(at + d.y, rows.size()); ring.sounds.pick()
	else: turn(d.x)
func turn(d: int) -> void:
	if at >= rows.size() or not rows[at].get("turns", false): return
	var k: String = rows[at].key; var s: Dictionary = ring.set_; ring.sounds.pick()
	match k:
		"stick", "mouse": s[k] = clampi(s[k] + d, 1, 20)
		"ads": s.ads = clampi(s.ads + d * 5, 30, 150)
		"fov": s.fov = clampi(s.fov + d * 2, 64, 110)
		"bob": s.bob = clampi(s.bob + d, 0, 10)
		"sound", "music": s[k] = clampi(s[k] + d * 10, 0, 100)
		"cross": s.cross = posmod(s.cross + d, 4)
		"many": s.many = 2 + posmod(s.many - 2 + d, 5)
		"level": s.level = posmod(s.level + d, 4)
		"goal": s.goal = posmod(s.goal + d, 3)
		"minutes": s.minutes = clampi(s.minutes + d, 3, 15)
		_: s[k] = not s[k]
	ring.apply(); fill()
func press() -> void:
	if at >= rows.size(): return
	var q: Dictionary = rows[at]; if q.get("turns", false): turn(1); return
	if q.key == "": return
	ring.sounds.pick(true)
	if name() == "guns": ring.choose(q.key); return
	match q.key:
		"guns", "keys", "how", "options", "feel", "leave", "set", "training": go(q.key)
		"fight": ring.to_fight()
		"stay": back()
		"leave_now": ring.leave()
		"line": ring.to_line()
		"gate": ring.to_gate()
		"resume": ring.resume()
		"quit": ring.to_menu()
		"clear": ring.clear_best(); fill()
