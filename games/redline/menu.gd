extends RefCounted
# The pages: what stands on them, where, and what a press does. hud.gd draws them.
const Shop := preload("shop.gd"); const Hunt := preload("hunt.gd"); const Car := preload("car.gd"); const Racer := preload("racer.gd"); const School := preload("school.gd"); const Tandem := preload("tandem.gd"); const Play := preload("play.gd")
const TRACKS := [["coast", "CAPE SOLANO", "Sunset on the island road. One long tunnel, open bends"], ["canyon", "RED MESA RUN", "Midday heat. Arches, long bends, falling rock"], ["neon", "NEON QUAY", "Night rain in the harbour. Tight corners, wet road"], ["hollow", "WHITE HOLLOW", "First light over the snow. A frozen lake, long bends, avalanches"], ["works", "IRONWORKS", "Night shift. Long straights, square corners, liquid steel beside the road"]]
const LEVELS := [["ROOKIE", "They wait for you when you fall back"], ["STREET", "A fair fight to the line"], ["OUTLAW", "Quick, rude, and they lean on you"]]
const NAMES := {vesper = "VESPER", mako = "MAKO", bruiser = "BRUISER", wasp = "WASP", halo = "HALO", comet = "COMET", rogue = "ROGUE", baron = "BARON", onyx = "ONYX", kite = "KITE", heron = "HERON", ronin = "RONIN", kaito = "KAITO", regent = "REGENT", cassius = "CASSIUS", mammoth = "MAMMOTH", lumen = "LUMEN"}
const DEN := ["garage", "cars", "parts", "colours", "rivals", "rides"]          # the pages that stand in the garage
const KEYS := [["Left stick", "A D or arrows", "Steer"], ["R2", "W or up", "Gas. Press it on ONE for a fast start"], ["L2", "S or down", "Brake. Standing still, it backs up"], ["B or X", "Space", "Hand brake: the back lets go"], ["A or R1", "Shift", "Nitro. On the pass: kick the clutch"], ["R1 and L1", "X and Z", "Gear up and down, when you shift yourself"], ["L1", "Q", "Look behind you"], ["Back, held", "R, held", "Back on the road, or before the last bend"], ["Y", "C", "Change the view"], ["D-pad up", "E", "Police: roadblock. Island: grip or slide"], ["Start", "Esc", "Pause"]]
const TIPS := [
	["THE RUN", "No finish line, and harder each kilometre. A service lane, taken slowly, repairs the car."],
	["WATCH THE ROADSIDE", "Blinking red lamps: something will move. Orange signs and a lit arrow: roadworks close the outside lane. There is always a way past."],
	["THE POLICE", "They wait at their stations and beside blue lamps. Out of their sight they lose you, and they turn back where a road ends."],
	["NITRO AND POINTS", "Near misses fill the nitro and build a chain that multiplies your points. Tight gaps, cones and speed cameras pay too."],
	["SLIDING", "Turn in, tap the hand brake, then gas. The stick asks for the angle, the gas pushes you wide. Hand brake and full stick held: a 360."]]
var ring: Node; var trail: Array = ["main"]; var rows: Array = []; var at := 0; var kind := "clean"; var pick_for := -1          # whose getaway car is being picked
func name() -> String: return trail[-1]
func open(p: String) -> void: trail = [p]; at = 0; fill()
func go(p: String) -> void:
	trail.append(p); at = 0; fill(); if p == "school": at = ring.test
	if p == "tracks": for i in TRACKS.size(): if TRACKS[i][0] == ring.track: at = i
	if p == "cars": at = maxi(0, Shop.ALL.find(ring.look.car))
	if p == "rides": at = maxi(0, Shop.ALL.find(ring.pair.car_of(pick_for).car if pick_for >= 0 else ring.ride if ring.ride != "" else ring.look.car))
	if p == "spots": at = ring.spot
	if p == "rivals": at = mini(3, ring.shop.beaten.size())
	if p == "beats": at = maxi(0, ["interceptor", "heavy", "own"].find(ring.beat_))
	if p == "levels": at = ring.level
	if p == "bends": ring.know_bends()
func back() -> void:
	ring.sounds.pick(); if trail.size() > 1: ring.pair.left(name()); trail.pop_back(); at = 0; fill(); ring.keep_save(); return
	match ring.mode:
		"pause": ring.resume()
		"over": ring.to_menu()
		"menu": go("leave")
# Pages that are a list beside the film; the others are plates.
func dial() -> bool: return name() in ["main", "drives", "slide", "pause", "leave", "police", "net", "mates", "lobbies", "stranger"]
func title() -> Array:
	match name():
		"tracks": return [{clean = "CIRCUIT RACE", race = "STREET RACE", run = "THE RUN", time = "TIME TRIAL", hunt = "ON PATROL", pursuit = "THE ROAD"}[kind], {clean = "Eight cars, three laps, clean road", race = "Eight cars, two laps, everything goes", run = "Where does it start? The other roads follow", time = "Three laps, empty road", hunt = "Which road is yours tonight?", pursuit = "Where does the chase go?"}[kind]]
		"police": return ["POLICE", "Alone, or against somebody you know"]
		"net": return ["ONLINE CHASE", "Somewhere out there somebody has the same car running"]
		"mates": return ["YOUR FRIENDS", ""]
		"lobbies": return ["OPEN LOBBIES", ""]
		"stranger": return ["ONE THING FIRST", ""]
		"pair": return ["THE CHASE", "One runs, one wears the badge. Then you change places. Longer on the run wins"]
		"slide": return ["KUROMORI PASS", "At night the road belongs to whoever is sideways"]
		"spots": return ["SOLANO ISLAND", "Where do you want to drive?"]
		"locals": return ["TANDEM", "First you follow, then you lead. Who do you drive with?"]
		"bends": return ["EVERY BEND", "Your best slide through each one, out of 100"]
		"beats": return ["YOUR CAR", "Three may get away. Then the shift is over"]
		"levels": return ["HOW GOOD ARE THEY", ""]
		"school": return ["DRIVING SCHOOL", "Six short tests. Gold is hard"]
		"guide": return ["GUIDE", ""]
		"options": return ["SETTINGS", ""]
		"drives": return ["RACES", ""]
		"leave": return ["LEAVE THE GAME?", ""]
		"pause": return ["PAUSED", ring.where_text()]
	return ["", ""]
static func onoff(v: bool) -> String: return "ON" if v else "OFF"
static func r(k: String, n: String, hint := "") -> Dictionary: return {key = k, name = n, hint = hint}
static func t(k: String, n: String, v: String, hint := "") -> Dictionary: return {key = k, name = n, value = v, hint = hint, turns = true}
func fill() -> void:
	var s: Dictionary = ring.set_; rows = []
	match name():
		"main": rows = [r("run", "THE RUN", "One road after another, for as long as the car holds"), r("roam", "FREE ROAM", "An island to yourself. Slide, slalom, top speed. Every car is open"), r("police", "POLICE", "You wear the badge. Alone, or two of you on one screen or online"), r("slide", "DRIFT", "A mountain pass at dusk. Alone, or door to door"), r("drives", "RACES", "Street, circuit, against the clock, and a driving school"), r("garage", "GARAGE", "Your cars, upgrades, paint, and rivals to beat"), r("guide", "GUIDE", "The controls and what to look out for"), r("options", "SETTINGS", "Help, view, sound"), r("leave", "LEAVE", "")]
		"police": rows = [r("hunt", "ON PATROL", "Alone with a partner car. Crews of up to four are running"), r("couch", "TWO PLAYERS", "One runs, one chases, on this screen"), r("net", "ONLINE CHASE", "The same with somebody at another computer")]
		"net", "mates", "lobbies", "stranger": rows = ring.pair.rows(name())
		"pair":
			var p: RefCounted = ring.pair; p.dress(); for i in 2: rows.append({key = "seat", n = i, name = p.name_(i)})
			for i in 2: rows.append({key = "pcar", n = i, name = NAMES[p.car_of(i).car]})
			rows.append_array([{key = "proad", name = ring.where_text().to_upper()}, {key = "pfirst", name = p.name_(p.first)}, {key = "pgo", name = "START" if not p.net else "READY. WAITING FOR THEM" if p.ready else "I AM READY"}])
		"drives": rows = [r("race", "STREET RACE", "Eight cars, traffic, nitro and police"), r("rivals", "RIVALS", "One against one. Beat them and their car is yours"), r("clean", "CIRCUIT RACE", "Eight cars, three laps. Only driving counts"), r("time", "TIME TRIAL", "You, the clock and the ghost of your best lap"), r("school", "DRIVING SCHOOL", "Six short tests with a medal each")]
		"slide": rows = [r("drift", "PRACTICE", "Link the bends. No clock"), r("tandem", "TANDEM", "You and one of the locals. Follow, then lead"), r("bends", "EVERY BEND", "Forty bends and your best slide in each")]
		"spots": for i in Play.SPOTS.size(): rows.append({key = "spot", n = i, name = Play.SPOTS[i][0], hint = Play.SPOTS[i][1]})
		"rides": for id: String in Shop.ALL: rows.append({key = "ride", name = NAMES[id], id = id, hint = ""})
		"locals": for i in 5: rows.append({key = "local", n = i, name = Tandem.LOCALS[i].name, hint = ""})
		"bends": rows = [r("done", "BACK")]
		"tracks": for q: Array in TRACKS: rows.append({key = "track", name = q[1], hint = q[2], id = q[0], best = ring.record_text(kind, q[0]) if not kind in ["run", "hunt"] else ""})
		"school": for i in 6: var e: Dictionary = School.TESTS[i]; rows.append({key = "test", name = e.name, hint = e.hint, n = i, best = ring.medals.get(e.id, 0.0), medal = School.medal(i, ring.medals.get(e.id, 0.0))})
		"beats": rows = [{key = "beat", id = "interceptor", name = Hunt.BEATS.interceptor.name, hint = Hunt.BEATS.interceptor.hint}, {key = "beat", id = "heavy", name = Hunt.BEATS.heavy.name, hint = Hunt.BEATS.heavy.hint}, {key = "beat", id = "own", name = "YOUR " + NAMES[ring.look.car], hint = "Your car and its parts, in patrol colours"}]
		"levels": for i in 3: rows.append({key = "level", name = LEVELS[i][0], hint = LEVELS[i][1], n = i})
		"garage":
			rows = [r("cars", "CARS", "%d of %d are yours" % [ring.shop.cars.size(), Shop.ALL.size()]), r("parts", "UPGRADES", "Seven things to build on"), r("colours", "PAINT", "Colour and pattern"), r("rivals", "RIVALS", "%d of 4 beaten" % ring.shop.beaten.size()), r("back_out", "DRIVE OUT", "Back to the start")]
		"cars":
			for id: String in Shop.ALL: rows.append({key = "car", name = NAMES[id], id = id, hint = ""})
			rows.append(r("done", "BACK"))
		"parts":
			for p: Array in Shop.PARTS: rows.append({key = "part", id = p[0], name = p[1], hint = ""})
			rows.append(r("done", "BACK"))
		"rivals":
			for i in 4: rows.append({key = "rival", n = i, name = Shop.RIVALS[i].name, hint = ""})
			rows.append(r("done", "BACK"))
		"colours":
			for i in 12: rows.append({key = "paint", n = i})
			for i in 6: rows.append({key = "livery", n = i, name = Car.LIVERIES[i].to_upper()})
			for i in 12: rows.append({key = "mark", n = i})
			rows.append(r("done", "BACK"))
		"guide": rows = [r("done", "BACK")]
		"options": rows = [t("line", "RACING LINE", ["OFF", "WHERE TO BRAKE", "ALWAYS"][s.line], "The colours on the road: green go, yellow lift, red brake"), t("assist", "STEERING HELP", ["OFF", "A LITTLE", "A LOT"][s.assist], "Catches slides for you. A LOT also follows the road"), t("manual", "GEARS", "YOU SHIFT" if s.manual else "AUTOMATIC"), t("tcs", "TRACTION CONTROL", ["OFF", "A LITTLE", "A LOT"][s.tcs], "Takes gas away when the back wheels spin"), t("esc", "STABILITY CONTROL", onoff(s.esc), "Brakes single wheels before the car turns round"), t("stops", "BRAKING HELP", onoff(s.stops), "Brakes for bends when you do not"), t("ghost", "GHOST CAR", onoff(s.ghost), "Your best lap drives along in a time trial"), t("auto", "AUTOMATIC GAS", onoff(s.auto), "You steer and brake"), t("police", "POLICE", onoff(s.police), "In street races. In the run they are always there"), t("traffic", "TRAFFIC", onoff(s.traffic), "In street races"), t("view", "VIEW", ["BEHIND, FAR", "BEHIND, NEAR", "BONNET"][s.view]), t("cuts", "SHOW TAKEDOWNS", onoff(s.cuts), "The camera follows a car that you wreck, and yours drives on"), t("kmh", "SPEED IN", "KM/H" if s.kmh else "MPH"), t("sound", "SOUND", "%d%%" % s.sound), t("music", "MUSIC", "%d%%" % s.music), t("rumble", "RUMBLE", onoff(s.rumble)), t("low", "LIGHTER GRAPHICS", onoff(s.low), "For a computer that gets hot: softer picture, no glow"), t("safe", "SAFE PICTURE", ["OFF", "ON", "PLAINEST"][s.safe], "Turns itself up when the computer closed the game. From the next race")]
		"leave": rows = [r("stay", "STAY"), r("leave_now", "LEAVE")]
		"pause": rows = [r("resume", "GO ON")] + ([] if ring.pair.net else [r("again", "START AGAIN"), r("change", "CHANGE SOMETHING")]) + [r("guide", "GUIDE"), r("options", "SETTINGS"), r("quit", "TO THE MENU")] if ring.kind == "pursuit" else [r("resume", "GO ON"), r("spots", "GO TO ..."), r("rides", "CHANGE CAR"), r("loose", "SET-UP: " + ("SLIDE" if s.loose else "GRIP")), r("guide", "GUIDE"), r("options", "SETTINGS"), r("quit", "TO THE MENU")] if ring.kind == "roam" else [r("resume", "GO ON"), r("again", "START AGAIN"), r("guide", "GUIDE"), r("options", "SETTINGS"), r("quit", "TO THE MENU")]; if ring.launcher.has("feedback"): rows.insert(rows.size() - 1, r("feedback", "FEEDBACK"))
		"over": rows = [r("again", "ONCE MORE" if not ring.pair.net else "WAITING FOR THEM" if ring.pair.ready else "ONCE MORE"), r("change", "CHANGE SOMETHING"), r("quit", "TO THE MENU")] if ring.kind == "pursuit" else [r("again", "ONCE MORE"), r("garage", "GARAGE") if ring.kind in ["run", "hunt"] or ring.foe >= 0 else r("locals", "SOMEBODY ELSE") if ring.kind == "tandem" else r("next", "NEXT TEST" if ring.test_on() else "NEXT TRACK"), r("quit", "TO THE MENU")]
	at = clampi(at, 0, maxi(0, rows.size() - 1))
# Where everything stands, on a screen 1080 high and w wide.
func rects(w: float) -> Array:
	var o: Array = []; var n := rows.size(); var mid := w * 0.5
	match name():
		"main", "drives", "pause", "leave", "slide", "police", "net", "mates", "lobbies", "stranger": for i in n: o.append(Rect2(REEL.x, REEL.y + i * REEL.z, 700, REEL.z))
		"tracks": for i in n: o.append(Rect2(mid - 780 + (i % 3) * 530, 232 + (i / 3) * 374, 500, 362))
		"spots": for i in n: o.append(Rect2(mid - 460 + (i % 4) * 312, 224 + (i / 4) * 252, 300, 238))
		"school": for i in n: o.append(Rect2(mid - 780 + (i % 3) * 530, 260 + (i / 3) * 330, 500, 306))
		"locals": for i in n: o.append(Rect2(mid - 780 + i * 315, 270, 300, 580))
		"bends": o.append(Rect2(mid - 780, 914, 300, 64))
		"pair": for i in n: o.append(Rect2(mid - 780 + (i % 2) * 790, [224, 340, 690][i / 2], 770, [104, 338, 112][i / 2]) if i < 6 else Rect2(mid - 780, 816, 1560, 96))
		"levels", "beats": for i in n: o.append(Rect2(mid - 780 + i * 530, 380, 500, 260))
		"garage":
			var q := (w - 140.0 - 72.0) / 5.0; for i in n: o.append(Rect2(70 + i * (q + 18.0), 880, q, 118))
		"cars", "rides": for i in n: o.append(Rect2(70 + (i % 3) * 226, 214 + (i / 3) * 118, 216, 108) if i < Shop.ALL.size() else Rect2(70, 962, 210, 60))
		"parts": for i in n: o.append(Rect2(70, 206 + i * 104, 470, 94) if i < 7 else Rect2(70, 962, 210, 60))
		"rivals": for i in n: o.append(Rect2(70, 222 + i * 158, 540, 144) if i < 4 else Rect2(70, 962, 210, 60))
		"colours":
			for i in 12: o.append(Rect2(70 + (i % 6) * 79, 252 + (i / 6) * 79, 70, 70))
			for i in 6: o.append(Rect2(70 + (i % 2) * 237, 466 + (i / 2) * 68, 228, 60))
			for i in 12: o.append(Rect2(70 + (i % 6) * 79, 726 + (i / 6) * 79, 70, 70))
			o.append(Rect2(70, 962, 210, 60))
		"guide": o.append(Rect2(mid - 780, 914, 300, 64))
		"options": for i in n: o.append(Rect2(mid - 780 + (i / 9) * 790, 228 + (i % 9) * 83, 770, 76))
		"over": for i in n: o.append(Rect2(mid - 780 + i * 526, 960, 508, 70))
		_: for i in n: o.append(Rect2(mid - 300, 380 + i * 84, 600, 72))
	return o
const REEL := Vector3(96, 286, 77)          # the lines of the menu: left, top, how far apart
func near(from: int, d: Vector2i, w: float) -> int:
	var all := rects(w); if from >= all.size(): return 0
	var c: Vector2 = all[from].get_center(); var best := from; var low := 1e9; var v := Vector2(d); var side := Vector2(v.y, v.x).abs()
	for again in 2:
		for i in all.size():
			if i == from: continue
			var q: Vector2 = all[i].get_center() - c; var along := q.dot(v); var off := absf(q.dot(side)); if again == 1: along = 6000.0 + along
			if along < 20.0 or d.x != 0 and off > maxf(all[from].size.y, all[i].size.y) * 0.62: continue
			var s := along + off * 2.4; if s < low: low = s; best = i
		if best != from: break
	return best
func move(d: Vector2i) -> void:
	if rows.is_empty(): return
	if d.x != 0 and rows[at].get("turns", false) and name() != "options": turn(d.x); return
	var n := near(at, d, ring.hud.w); if n != at: at = n; ring.sounds.pick()
func turn(d: int) -> void:
	var k: String = rows[at].key; var s: Dictionary = ring.set_; ring.sounds.pick()
	match k:
		"sound", "music": s[k] = posmod(s[k] + d * 10, 110)
		"line", "assist", "view", "tcs", "safe": s[k] = posmod(s[k] + d, 3)
		_: s[k] = not s[k]
	ring.apply(); fill()
func press() -> void:
	if at >= rows.size(): return
	var q: Dictionary = rows[at]; if q.get("turns", false): turn(1); return
	if q.key == "": return
	if q.key in ["quick", "look", "host", "known", "relook", "lobby", "mate", "add", "off", "ask"]: ring.sounds.pick(true); ring.pair.press(q); return
	ring.sounds.pick(true)
	match q.key:
		"race", "clean", "run", "time", "hunt": kind = q.key; go("tracks")
		"test": ring.test = q.n; ring.start("test")
		"drift": ring.start("drift")
		"tandem": go("locals")
		"local": ring.new_duel(q.n); ring.start("tandem")
		"rivals", "cars", "parts", "colours", "garage", "guide", "options", "leave", "school", "drives", "slide", "bends", "locals":
			if ring.mode == "over": ring.back_now(); go(q.key)
			else: go(q.key)
		"police", "mates": go(q.key)
		"couch", "net": ring.pair.enter(q.key)
		"pair": ring.pair.go_pair()
		"seat":
			if ring.pair.net: ring.sounds.play("no", 2.0)
			else: ring.pair.next_hand(q.n); fill()
		"pcar":
			if ring.pair.net and q.n != ring.pair.seat(): ring.sounds.play("no", 2.0)
			else: pick_for = q.n; go("rides")
		"proad":
			if ring.pair.net and ring.pair.seat() == 1: ring.sounds.play("no", 2.0)
			else: kind = "pursuit"; go("tracks")
		"pfirst":
			if ring.pair.net and ring.pair.seat() == 1: ring.sounds.play("no", 2.0)
			else: ring.pair.first = 1 - ring.pair.first; ring.pair.ready = false; fill(); ring.pair.send()
		"pgo":
			if not ring.pair.net: ring.pair.set_out()
			else: ring.pair.ready = not ring.pair.ready; fill(); ring.pair.send(); ring.pair.start_()
		"change":
			if ring.mode == "pause": ring.pair.quit()
			ring.back_now(); trail = ["main", "police"] + (["net"] if ring.pair.net else []) + ["pair"]; at = 0; fill(); ring.pair.send()
		"roam": pick_for = -1; go("rides")
		"spots", "rides": pick_for = -1; go(q.key)
		"spot": ring.go_to(q.n)
		"ride":
			if pick_for < 0: ring.take_ride(q.id)
			else: ring.pair.looks[0 if ring.pair.net else pick_for] = ring.pair.take(q.id); ring.pair.ready = false; ring.sounds.play("shift", 3.0); back(); ring.pair.send()
		"loose": ring.set_up_(); fill()
		"track":
			ring.track = q.id; if kind in ["race", "clean"]: go("levels")
			elif kind == "hunt": go("beats")
			elif kind == "pursuit": ring.pair.ready = false; back(); ring.pair.send()
			else: ring.start(kind)
		"beat": ring.beat_ = q.id; ring.start("hunt")
		"level": ring.level = q.n; ring.start(kind)
		"car":
			if ring.shop.has(q.id): ring.look.car = q.id; ring.sounds.play("shift", 3.0); ring.keep_save()
			elif Shop.PRICES.has(q.id):
				if ring.shop.buy_car(q.id): ring.look.car = q.id; ring.sounds.play("shift", 3.0); ring.sounds.play("gain", -2.0); ring.hud.shop_.flash = 1.0; ring.keep_save()
				else: ring.sounds.play("no", 2.0)
			else: ring.sounds.play("no", 2.0); trail = ["main", "garage", "rivals"]; fill(); for i in 4: if Shop.RIVALS[i].car == q.id: at = i
		"part":
			if ring.shop.buy(ring.look.car, q.id): ring.sounds.play("metal", 0.0, 1.1); ring.sounds.play("gain", -4.0); ring.hud.shop_.flash = 1.0; ring.keep_save(); ring.fitted()
			else: ring.sounds.play("no", 2.0)
		"rival":
			if ring.shop.open_(q.n): ring.versus(q.n)
			else: ring.sounds.play("no", 2.0)
		"paint", "livery", "mark": ring.look[q.key] = q.n
		"stay", "done", "back_out": back()
		"leave_now": ring.leave()
		"resume": ring.resume()
		"again":
			if ring.kind == "pursuit":
				if ring.pair.net: ring.pair.ready = not ring.pair.ready; fill(); ring.pair.send(); ring.pair.start_()
				else: ring.pair.first = 1 - ring.pair.first if ring.mode == "over" else ring.pair.first; ring.pair.set_out()
				return
			if ring.kind == "tandem": ring.new_duel(ring.duel.local)
			ring.start("test" if ring.test_on() else ring.key_())
		"next":
			if ring.test_on(): ring.test = (ring.test + 1) % 6; ring.start("test")
			else: ring.next_track()
		"quit": ring.pair.quit(); ring.to_menu()
		"feedback": ring.launcher.feedback.call()
