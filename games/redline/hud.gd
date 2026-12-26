extends Control
# Everything flat on the screen: instruments. Dark dials, lit numbers, a red needle. Drawn for a height of 1080 and scaled.
const Kit := preload("kit.gd"); const Signs := preload("signs.gd"); const Chrome := preload("chrome.gd"); const ShopHud := preload("shop_hud.gd"); const Car := preload("car.gd"); const Racer := preload("racer.gd"); const Menu := preload("menu.gd"); const School := preload("school.gd"); const Shop := preload("shop.gd"); const Slide := preload("slide_hud.gd")
const RED := Color("ff2f3a"); const ICE := Color("eef3f8"); const DIM := Color("9aa6b5"); const DARK := Color(0.025, 0.032, 0.048, 0.72); const BLUE := Color("2fb6ff"); const GOLD := Color("ffc02e"); const GREEN := Color("3df08a");
var ring: Node; var k := 1.0; var w := 1920.0; var clock := 0.0; var big_ := {text = "", sub = "", age = 9.0, c = RED}; var path := PackedVector2Array(); var path_of := ""; var box := Rect2(); var show_nitro := 0.0; var flash_ := 0.0; var needle := 0.0; var count := 0; var count_age := 9.0; var red_ := 0.0; var feed: Array = []; var place_seen := 0; var place_age := 9.0; var split := {text = "", age = 9.0, good = true}; var swing_ := 0.0; var plate_ := StyleBoxFlat.new(); var gone_ := 0.0; var slide := Slide.new()
var shop_ := ShopHud.new(); var tally := preload("tally.gd").new(); var isle := preload("isle_hud.gd").new(); var two := preload("two_hud.gd").new(); var base_ := Transform2D.IDENTITY
var chrome := Chrome.new(); var picked := 9.0; var page_t := 9.0; var was_page := ""; var was_at := -1
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; add_child(chrome)
func start() -> void: slide.start(); isle.start(); gone_ = 0.0; cut_t = -9.0; tally.start(ring.race.score if ring.race else 0.0); feed.clear(); big_.age = 9.0; count_age = 9.0; split.age = 9.0; place_seen = 0
func tick(dt: float) -> void:
	size = get_viewport_rect().size; position = Vector2.ZERO; k = maxf(0.01, minf(size.y / 1080.0, size.x / 1660.0)); w = size.x / k; clock += dt; big_.age += dt; count_age += dt; slide.tick(dt); place_age += dt; split.age += dt; red_ = maxf(0.0, red_ - dt * 1.6); flash_ = maxf(0.0, flash_ - dt * 6.0)
	for c: Dictionary in feed: c.age += dt
	if ring.mode == "race": tally.tick(ring, dt)
	while not feed.is_empty() and feed[0].age > 4.5: feed.pop_front()
	picked += dt; page_t += dt; if ring.mode != "race": var n: String = ring.mode + ring.menu.name(); if n != was_page: was_page = n; page_t = 0.0; picked = 0.0; was_at = ring.menu.at; swing_ = was_at
	if ring.menu.at != was_at: was_at = ring.menu.at; picked = 0.0
	queue_redraw(); chrome.tick(dt, k)
func say(t: String, c := ICE) -> void: tally.line(t, 0.0, c)
func shout(t: String, sub := "", c := RED) -> void: big_ = {text = t, sub = sub, age = 0.0, c = c}
func heard(what: String, more: Variant) -> void:
	var me: RefCounted = ring.race.me; if what.begins_with("d_"): slide.heard(self, what, more)
	if what.begins_with("r_") or what == "dive": isle.heard(self, what, more); return
	match what:
		"count": count = more; count_age = 0.0
		"go": count = 0; count_age = 0.0
		"launch": say("PERFECT START", GOLD)
		"snap": if more[1] > 1.1 and ring.street: say("DRIFT  %.1f s" % more[1], BLUE)
		"rolled": pay("OVER AND ON", 500.0)
		"close": pay("ONCOMING" if more[0] else "NEAR MISS", more[1])
		"squeeze": pay("SQUEEZED PAST", more)
		"all_cones": pay("EVERY CONE", more)
		"caught": flash_ = 1.0; pay("CAMERA  " + pace_(more[0]), more[1])
		"oil": say("OIL", RED)
		"knocked": say("INTO A BARREL", RED)
		"drama": shout(more[2], more[3], GOLD)
		"load": shout("LOOSE LOAD", "That lorry is losing its barrels", GOLD)
		"chain_lost": say("CHAIN LOST", DIM)
		"cut": if cut_t < clock - 8.0: cut_t = clock; say("SHORT CUT", GREEN)
		"saved": pay("STILL DRIVING", 500.0)
		"gate": shout("KILOMETRE %d" % (more - 1), "It gets harder", GOLD)
		"fix_near": shout("SERVICE ON THE %s" % ("RIGHT" if more > 0.0 else "LEFT"), "Drive slowly under the lamps and they repair you", GREEN)
		"fix_in": say("REPAIRING", GREEN)
		"fix_done": shout("REPAIRED", "", GREEN)
		"fix_fast": say("TOO FAST FOR THE SERVICE LANE", GOLD)
		"spent": shout("THE CAR IS DONE", "%.1f km" % (me.total * 0.001), RED)
		"sprint": shout(more.to_upper(), "wants to race you to the next gate", ICE)
		"sprint_won":
			if more: pay("FIRST TO THE GATE", 3000.0)
			else: say("BEATEN TO THE GATE", DIM)
		"slag": shout("SPUN OUT", "Slag under the wheels", RED)
		"spiked": shout("SPIKES", "Hold on until they are out", RED)
		"wreck": red_ = 0.7; say(String(more[1]).to_upper(), RED)
		"felled":
			var c: RefCounted = more[0]; var by: RefCounted = more[1]
			if race_hunt() and c.who == "cop": return
			if by == me and c != me: shout("TAKEDOWN" if c.who == "rival" else "PATROL CAR DOWN", c.name + "  ·  " + c.crash.why if c.who == "rival" else "", GOLD)
			elif by != null and by != c: feed.append({a = by.name, b = c.name, age = 0.0, cop = by.who == "cop", me = c == me})
			else: feed.append({a = "", b = c.name, age = 0.0, cop = false, me = c == me})
			while feed.size() > 4: feed.pop_front()
		"chase": shout("POLICE", "They are pulling out", BLUE)
		"clear": shout("YOU LOST THEM", "Time to straighten the worst of it" if ring.kind == "run" and me.hurt > 0.05 else "", GREEN)
		"block": shout("ROADBLOCK AHEAD", "Find the gap", BLUE)
		"h_call": shout("SPEEDERS AHEAD" if more[1].begins_with("Crew") else "SPEEDER AHEAD", "%s, %d m up the road" % [more[1], more[2]], GOLD)
		"h_rob": shout("GAS STATION ROBBED", "%s at the pumps, straight ahead" % more[1], GOLD)
		"h_flee": shout("THERE THEY GO", "Foot down. Run them off the road", BLUE)
		"h_go": shout("GO GET THEM", "Clocked at %s" % pace_(more[1]), BLUE)
		"h_got": shout("TAKEN DOWN" if more[3] == 0 else "%d STILL RUNNING" % more[3], "%s   +%d" % [more[1], more[2]], GREEN if more[3] == 0 else GOLD)
		"h_gone": shout("GOT AWAY", ("Out of time. " if more[1] else "") + ("%d more and the shift is over" % more[0] if more[0] > 0 else "That was the third"), RED)
		"h_down": shout("PARTNER DOWN", "The next patrol waits at the police post" + (", %d m on" % more if more < 9000 else ""), RED)
		"h_mate": say("PARTNER BESIDE YOU", BLUE)
		"h_show": say("THEY THINK YOU ARE GONE", GOLD)
		"h_block": say("ROADBLOCK IN %d m" % more, BLUE)
		"h_no": say(more, DIM)
		"busted": shout("BUSTED", "%.1f km" % (me.total * 0.001) if ring.kind == "run" else "", BLUE); red_ = 1.0
		"lap":
			if ring.test_on(): return
			var b: float = ring.best.get("%s_%s" % [ring.key_(), ring.track], 0.0); split = {text = "LAP  " + ring.clocked(more[1]), age = 0.0, good = b <= 0.0 or more[1] < b}
			if ring.kind == "race" and more[0] == ring.race.laps - 1: shout("LAST LAP", "", ICE)
		"finish": shout(["WINNER", "SECOND", "THIRD"][more - 1] if more < 4 else "FINISHED", "" if ring.kind != "race" else "Place %d of %d" % [more, ring.race.racers.size()], GOLD if more == 1 else ICE)
func race_hunt() -> bool: return ring.race != null and ring.race.hunt != null
func pay(t: String, p: float) -> void: tally.earn(ring, t, p if ring.kind in ["run", "hunt"] else 0.0)
# ---- letters and glass
func txt(s: String, p: Vector2, sz: int, c: Color, align := 0, f: Font = null) -> void:
	f = Kit.bold() if f == null else f; if align > 0: p.x -= f.get_string_size(s, 0, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func edge(s: String, p: Vector2, sz: int, c: Color, align := 0, thick := 8, f: Font = null) -> void:
	f = Kit.big() if f == null else f; if align > 0: p.x -= f.get_string_size(s, 0, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, thick, Color(0, 0, 0, 0.45 * c.a)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func long(s: String, sz: int, f: Font = null) -> float: return (Kit.bold() if f == null else f).get_string_size(s, 0, -1, sz).x
func flow(s: String, p: Vector2, wide: float, sz: int, c: Color, lines := 3) -> void: draw_multiline_string(Kit.plain(), p, s, HORIZONTAL_ALIGNMENT_LEFT, wide, sz, lines, c)
func lean(on: bool, y := 540.0) -> void:            # everything after this leans, round the height y
	draw_set_transform_matrix(Transform2D(Vector2(k, 0), Vector2(0, k), Vector2.ZERO) * base_ * (Transform2D(Vector2(1, 0), Vector2(-0.22, 1), Vector2(0.22 * y, 0)) if on else Transform2D.IDENTITY))
# From here on p is the corner above left, and everything is q times as big.
func frame_(p := Vector2.ZERO, q := 1.0) -> void: base_ = Transform2D(Vector2(q, 0), Vector2(0, q), p); lean(false)
var cut_t := -9.0
func slab(r: Rect2, c: Color) -> void: plate_.bg_color = c; plate_.border_color = Color(0, 0, 0, 0); plate_.set_border_width_all(0); plate_.set_corner_radius_all(int(minf(12.0, r.size.y * 0.24))); plate_.shadow_size = 0; draw_style_box(plate_, r)
func rim(r: Rect2, c: Color, t := 2.0) -> void: plate_.bg_color = Color(0, 0, 0, 0); plate_.border_color = c; plate_.set_border_width_all(int(t)); plate_.set_corner_radius_all(int(minf(12.0, r.size.y * 0.24))); draw_style_box(plate_, r)
# A plate of the instrument board: dark glass, a thin edge, scale marks along the bottom; the chosen one is lit from behind.
func plate(r: Rect2, on: bool, marks := true) -> void:
	if ring.mode != "race" or ring.stage:
		draw_rect(r, Color(0.0, 0.0, 0.008, 0.80)); if on: fade_(r, Color(RED, 0.62), Color(RED, 0.10)); draw_rect(Rect2(r.position, Vector2(8, r.size.y)), ICE)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(1, 1, 1, 0.75 if on else 0.20)); draw_rect(Rect2(r.position.x, r.end.y - 2, r.size.x, 2), Color(RED, 0.95) if on else Color(1, 1, 1, 0.08)); return
	slab(r, Color(0.020, 0.024, 0.034, 0.93)); if on: slab(Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6)), Color(RED, 0.20)); draw_rect(Rect2(r.position + Vector2(9, 12), Vector2(5, r.size.y - 24)), RED)
	rim(r, Color(RED, 0.95) if on else Color(1, 1, 1, 0.13), 3.0 if on else 2.0); if marks: for i in int(r.size.x / 15.0) - 2: draw_rect(Rect2(r.position.x + 20 + i * 15.0, r.end.y - (13 if i % 5 == 0 else 9), 2, 9 if i % 5 == 0 else 5), Color(RED, 0.9) if on else Color(1, 1, 1, 0.13))
func fade_(r: Rect2, a: Color, b: Color, flat := true) -> void: draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, b, a] if flat else [a, a, b, b]))
func _draw() -> void:
	chrome.items.clear()
	if ring == null or size.y < 10: return
	lean(false)
	match ring.mode:
		"race": field()
		"menu": page()
		"pause": draw_rect(Rect2(0, 0, w, 1600), Color(0.01, 0.015, 0.03, 0.66)); page()
		"over": draw_rect(Rect2(0, 0, w, 1600), Color(0.01, 0.015, 0.03, 0.42)); done()
	if ring.wipe > 0.0: var u: float = ring.wipe; for i in 3: var x := lerpf(-w * 1.5, 0.0, clampf(u * 1.5 - i * 0.18, 0.0, 1.0)); draw_colored_polygon(PackedVector2Array([Vector2(x - 300, 0), Vector2(x + w + 300, 0), Vector2(x + w, 1600), Vector2(x - 500, 1600)]), [RED, Color("7a0f1c"), Color("07090e")][i])
	if ring.wipe > 0.6 and ring.mode == "race" and ring.moved: edge(ring.where_text().to_upper(), Vector2(w * 0.5, 560), 96, Color(ICE, clampf(ring.wipe * 4.0 - 2.6, 0.0, 1.0)), 1, 0)
# ---- racing
func field() -> void:
	var race: Node3D = ring.race; var me: RefCounted = race.me; if me == null: return
	if race.duo: two.field(self); return
	var hot: float = race.tinted; if race.chase and hot > 0.02: var b := fmod(clock * 2.4, 1.0) < 0.5; fade_(Rect2(0, 0, 260, 1600), Color(RED if b else BLUE, 0.30 * hot), Color(0, 0, 0, 0)); fade_(Rect2(w - 260, 0, 260, 1600), Color(0, 0, 0, 0), Color(BLUE if b else RED, 0.30 * hot))
	if flash_ > 0.0: draw_rect(Rect2(0, 0, w, 1600), Color(1, 1, 1, flash_ * 0.30))
	if red_ > 0.0: draw_rect(Rect2(0, 0, w, 1600), Color(0.6, 0.0, 0.02, red_ * 0.30))
	streaks(me)
	if ring.watch: draw_rect(Rect2(0, 0, w, 92), Color(0, 0, 0, 0.92)); draw_rect(Rect2(0, 988, w, 640), Color(0, 0, 0, 0.92)); banner(); return
	if race.go < -3.6: film(race.go + 3.6 + ring.cam.SHOT * 3.0); return
	if race.go < -1.7: intro(); return
	if ring.gone > 0.0: banner(); return
	if race.play: isle.field(self, race, me)
	elif race.judge: slide.field(self, race, me)
	else: corner(race, me); board(race, me); law(race)
	dial(me); if race.play == null: map(race, me); prompt(race, me)
	banner(); lights()
	if ring.kind in ["run", "hunt"]: tally.draw(self, Vector2(48, 172 if ring.kind == "run" else 206), true)
	elif ring.kind == "race": tally.draw(self, Vector2(w - 48, 190), false, -1.0)
	else: tally.draw(self, Vector2(48, 306 if race.tandem else 268), false)
func streaks(me: RefCounted) -> void:
	var a := clampf((me.v - 58.0) / 80.0, 0.0, 0.22) + 0.30 * float(me.burn); if a < 0.03 or me.wrecked > 0.0: return
	var c := Vector2(w * 0.5, 470); for i in 26: var q := fmod(i * 0.618 + floorf(clock * 24.0) * 0.377, 1.0); var t := q * TAU; var d := Vector2(cos(t) * w * 0.62, sin(t) * 640.0); var u := 0.80 + 0.25 * fmod(i * 0.37 + clock * 3.0, 1.0); draw_line(c + d * u, c + d * (u + 0.20), Color(1, 1, 1, a * 0.22), 2.0 + 2.0 * fmod(i * 0.71, 1.0), true)
func lights() -> void:
	if count_age > 1.0: return
	var a := clampf((1.0 - count_age) * 2.5, 0.0, 1.0); var s := int(lerpf(330, 210, clampf(count_age * 5.0, 0.0, 1.0))); edge("GO" if count == 0 else str(count), Vector2(w * 0.5, 470), s, Color(GREEN if count == 0 else ICE, a), 1, 18)
func film(t: float) -> void:
	var shot: float = ring.cam.SHOT; var q := fmod(t, shot); var dark := maxf(clampf(1.0 - q * 3.0, 0.0, 1.0), clampf(1.0 - (shot - q) * 3.5, 0.0, 1.0)); draw_rect(Rect2(0, 0, w, 1600), Color(0, 0, 0, dark)); draw_rect(Rect2(0, 0, w, 118), Color.BLACK); draw_rect(Rect2(0, 962, w, 640), Color.BLACK)
	var a := clampf(t * 0.9 - 0.5, 0.0, 1.0) * clampf((shot * 2.0 - 0.3 - t) * 1.5, 0.0, 1.0); var x := 120.0; for c in "KUROMORI PASS": txt(c, Vector2(x, 900), 54, Color(ICE, a * 0.95)); x += long(c, 54) + 15.0 + t * 0.8
	draw_rect(Rect2(122, 922, (x - 137) * clampf(t * 0.5 - 0.3, 0.0, 1.0), 2), Color(RED, a)); txt("GAS TO DRIVE", Vector2(w - 120, 1030), 26, Color(DIM, clampf(t - 0.8, 0.0, 0.8)), 2)
func intro() -> void:
	var u := clampf((ring.race.go + 3.6) * 2.2, 0.0, 1.0); var x := lerpf(-900.0, 90.0, 1.0 - pow(1.0 - u, 3.0)); draw_rect(Rect2(0, 0, w, 76), Color(0, 0, 0, 0.9)); draw_rect(Rect2(0, 1004, w, 640), Color(0, 0, 0, 0.9)); slab(Rect2(x, 700, 860, 190), DARK); draw_rect(Rect2(x + 40, 726, 8, 140), RED); edge(ring.where_text().to_upper(), Vector2(x + 76, 806), 92, ICE, 0, 0); txt({race = "STREET RACE  ·  %d LAPS  ·  %s" % [ring.race.laps, Menu.LEVELS[ring.level][0]], clean = "CIRCUIT RACE  ·  %d LAPS  ·  %s" % [ring.race.laps, Menu.LEVELS[ring.level][0]], run = "THE RUN  ·  AS FAR AS IT GOES", versus = "ONE AGAINST ONE  ·  %s" % ("" if ring.foe < 0 else Shop.RIVALS[ring.foe].name), hunt = "ON PATROL", time = "TIME TRIAL", drift = "PRACTICE  ·  40 BENDS, NO CLOCK", tandem = ("YOU FOLLOW " if ring.duel.run == 0 else "YOU LEAD, BEHIND YOU ") + Slide.Tandem.LOCALS[ring.duel.local].name}[ring.key_()], Vector2(x + 80, 858), 34, DIM)
func shade_(r: Rect2) -> void: draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - 90, r.end.y), Vector2(r.position.x, r.end.y + 40)]), PackedColorArray([Color(0, 0, 0, 0.72), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
func bar_(p: Vector2, long_: float, u: float, c: Color, t := 5.0) -> void: draw_rect(Rect2(p, Vector2(long_, t)), Color(1, 1, 1, 0.20)); draw_rect(Rect2(p, Vector2(long_ * clampf(u, 0.0, 1.0), t)), c)
# What is left of the car: a little car and ten slanted cells.
func health(me: RefCounted, p: Vector2) -> void:
	var good: float = 1.0 - me.hurt; var c := GREEN if good > 0.55 else GOLD if good > 0.28 else RED; if good < 0.28 and fmod(clock * 3.0, 1.0) < 0.4: c = Color(c, 0.35)
	var a := PackedVector2Array(); for q: Vector2 in [Vector2(0, 10), Vector2(1, 6), Vector2(8, 5), Vector2(13, 0), Vector2(23, 0), Vector2(29, 5), Vector2(34, 7), Vector2(34, 11)]: a.append(p + q)
	draw_colored_polygon(a, c); draw_circle(p + Vector2(8, 11), 3.6, c); draw_circle(p + Vector2(27, 11), 3.6, c)
	for i in 10: var x := p.x + 48 + i * 23.6; draw_colored_polygon(PackedVector2Array([Vector2(x + 3, p.y + 2), Vector2(x + 23, p.y + 2), Vector2(x + 20, p.y + 11), Vector2(x, p.y + 11)]), c if good > (i + 0.05) / 10.0 else Color(1, 1, 1, 0.17))
# From here on everything is smaller, seen from the point p.
func small(p := Vector2.ZERO, q := 1.0) -> void: draw_set_transform(p * k * (1.0 - q), 0, Vector2(k, k) * q)
func corner(race: Node3D, me: RefCounted) -> void:
	if ring.kind == "run":          # how far, how far to the next gate, what is left of the car
		var km: float = maxf(0.0, me.total) * 0.001; var whole := "%.2f" % km; shade_(Rect2(0, 0, 470, 150)); lean(true, 90.0); edge(whole, Vector2(48, 90), 58, GOLD if ring.record_ > 0.0 and me.total > ring.record_ else ICE, 0, 4); lean(false); txt("KM", Vector2(60 + long(whole, 58, Kit.big()), 90), 22, Color(ICE, 0.8));
		bar_(Vector2(48, 104), 282.0, fmod(maxf(0.0, me.total), 1000.0) / 1000.0, GOLD, 3.0); health(me, Vector2(48, 118))
		return
	if race.hunt: beat(race, me); small(); return
	small(Vector2(36, 28), 0.72); instruments(race, me); small()
func instruments(race: Node3D, me: RefCounted) -> void:
	if ring.test_on():
		var e: Dictionary = race.test; var i: int = ring.test; slab(Rect2(40, 36, 620, 180), DARK); txt("TEST %d  ·  %s" % [i + 1, e.name], Vector2(84, 82), 30, GOLD); edge(ring.clocked(maxf(0.0, me.time) if race.go > 0.0 else 0.001), Vector2(72, 150), 62, ICE, 0, 0); txt("%d m" % int(maxf(0.0, e.run - me.total)), Vector2(610, 148), 44, ICE, 2)
		for q in 3: draw_circle(Vector2(86 + q * 185, 186), 10, Color(School.COLOURS[3 - q])); txt(ring.clocked(e.times[2 - q]), Vector2(104 + q * 185, 196), 26, ICE if me.time < e.times[2 - q] else Color(DIM, 0.5))
		return
	slab(Rect2(40, 36, 470, 132), DARK)
	if ring.kind == "race":
		if place_seen != me.place:
			if place_seen > 0: place_age = 0.0
			place_seen = me.place
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - place_age * 4.0); edge(str(me.place), Vector2(118, 146), int(122 * pop), ICE if me.place > 1 else GOLD, 1, 0); txt("/%d" % race.racers.size(), Vector2(166, 146), 44, DIM)
	else: edge(str(clampi(me.lap + 1, 1, race.laps)), Vector2(118, 146), 122, ICE, 1, 0); txt("/%d" % race.laps, Vector2(166, 146), 44, DIM)
	txt("LAP" if ring.kind == "race" else "BEST", Vector2(262, 84), 26, DIM); txt("%d/%d" % [clampi(me.lap + 1, 1, race.laps), race.laps] if ring.kind == "race" else ring.clocked(ring.best.get("time_" + ring.track, 0.0)), Vector2(338, 86), 34, ICE); txt("TIME", Vector2(254, 138), 26, DIM); txt(ring.clocked(maxf(0.0, race.clock if ring.kind == "race" else race.clock - me.lap_from) if race.go > 0.0 else 0.001), Vector2(332, 140), 34, ICE)
	if ring.kind == "time" and ring.old.size() > 20 and race.go > 1.0 and not me.done: var g: float = ring.gap_; slab(Rect2(580, 36, 180, 62), DARK); txt("%+.2f" % g, Vector2(670, 82), 44, GREEN if g <= 0.0 else RED, 1)
	small(); if split.age < 3.0: edge(split.text, Vector2(w * 0.5, 250), 36, Color(GREEN if split.good else GOLD, clampf((3.0 - split.age) * 2.0, 0.0, 1.0)), 1)
func pace_(v: float) -> String: return "%d km/h" % int(v * 3.6) if ring.set_.kmh else "%d mph" % int(v * 2.237)
# On patrol: your shift on the left, the one you are after in the middle.
func beat(race: Node3D, me: RefCounted) -> void:
	var q: RefCounted = race.hunt; var whole := str(q.got.size()); shade_(Rect2(0, 0, 470, 150)); lean(true, 90.0); edge(whole, Vector2(48, 90), 58, ICE, 0, 4); lean(false); txt("TAKEN DOWN", Vector2(62 + long(whole, 58, Kit.big()), 90), 19, Color(ICE, 0.85)); for i in 3: draw_rect(Rect2(270 + i * 21, 80, 17, 6), RED if i < q.gone else Color(1, 1, 1, 0.22))
	bar_(Vector2(48, 104), 282.0, 1.0 if q.state != "chase" else q.left / 90.0, GOLD if q.left > 15.0 or q.state != "chase" else RED, 3.0); health(me, Vector2(48, 118))
	var p: RefCounted = q.mate(); var g: float = q.next_post() if p == null else 0.0; txt("PARTNER" if p else "NEXT PARTNER", Vector2(48, 154), 16, BLUE if p else DIM)
	if p: for i in 10: draw_rect(Rect2(132 + i * 19.8, 144, 16, 6), BLUE if 1.0 - p.hurt > (i + 0.05) / 10.0 else Color(1, 1, 1, 0.17))
	else: txt("at the police post" + (", %d m" % int(maxf(0.0, g)) if g < 9000.0 else ""), Vector2(166, 154), 16, ICE, 0, Kit.plain())
	for c: RefCounted in q.gang if q.state in ["chase", "coming"] else []:
		point(c, q.gap(c), RED if c == q.sus else GOLD); if q.showing(c): showing(c, q.of[c].get("flair", 0.0))
	small(Vector2(w * 0.5, 22), 0.72); target(race, q); small()
func point(c: RefCounted, g: float, col: Color) -> void:          # over the roof of everybody who runs
	if c.wrecked > 0.0 or absf(g) > 420.0: return
	var p: Vector3 = ring.race.looks[c].car.global_position + Vector3.UP * 2.1; var cam: Camera3D = ring.cam; if cam.is_position_behind(p): return
	var v: Vector2 = cam.unproject_position(p) / k * (size / get_viewport_rect().size); var r := clampf(13.0 - absf(g) * 0.016, 7.0, 13.0); draw_colored_polygon(PackedVector2Array([v, v + Vector2(-r, -r * 1.3), v + Vector2(r, -r * 1.3)]), col); if g > 60.0 and col == RED: txt("%d m" % int(g), v + Vector2(0, -r * 1.3 - 6), 16, Color(ICE, 0.85), 1)
func showing(c: RefCounted, n: float) -> void:          # they think you are gone; what their show adds to the price on their head
	var p: Vector3 = ring.race.looks[c].car.global_position + Vector3.UP * 2.1; if ring.cam.is_position_behind(p): return
	var v: Vector2 = ring.cam.unproject_position(p) / k; edge("SHOWING OFF  +%s" % tally.big(n), v + Vector2(0, -52), 20, GOLD, 1, 4, Kit.bold())
func target(race: Node3D, q: RefCounted) -> void:
	var x := w * 0.5; var s: RefCounted = q.sus
	if q.state == "wait" and q.gone < 3: txt("RADAR ON  ·  ROAD CLEAR", Vector2(x, 66), 26, Color(GREEN, 0.6 + 0.4 * sin(clock * 3.0)), 1); return
	if s == null: return
	var name_: String = "%s %s" % [s.get_meta("tone"), s.get_meta("car").capitalize()]
	if q.state == "coming": slab(Rect2(x - 270, 30, 540, 74), DARK); txt(("ROBBERY AHEAD" if not q.away_ else "PULLING OUT") if not q.pump.is_empty() else "AHEAD OF YOU", Vector2(x - 246, 58), 19, RED); txt(name_ if q.crew == 1 else "Crew of %d" % q.crew, Vector2(x - 246, 92), 30, ICE); edge("%d m" % int(maxf(0.0, q.gap())), Vector2(x + 246, 86), 48, GOLD if fmod(clock * 3.0, 1.0) < 0.7 else ICE, 2, 0); return
	if q.state != "chase": return
	var b := fmod(clock * 2.4, 1.0) < 0.5; slab(Rect2(x - 300, 30, 600, 98), DARK); fade_(Rect2(x - 288, 122, 288, 4), RED if b else Color(RED, 0.2), RED if b else Color(RED, 0.2)); fade_(Rect2(x, 122, 288, 4), BLUE if not b else Color(BLUE, 0.2), BLUE if not b else Color(BLUE, 0.2)); txt(name_, Vector2(x - 276, 68), 30, ICE); var g: float = q.gap(); txt("%d m %s" % [int(absf(g)), "ahead" if g > 0.0 else "behind you"], Vector2(x + 276, 68), 27, RED if g > 340.0 and b else ICE, 2)
	var h_: float = q.good(); for i in 20: slab(Rect2(x - 276 + i * 23.6, 82, 20, 12), (GOLD if h_ > 0.35 else RED) if h_ > (i + 0.05) / 20.0 else Color(1, 1, 1, 0.14))
	txt("%d s" % ceili(q.left), Vector2(x + 276, 98), 26, RED if q.left < 15.0 else GOLD, 2); txt("THE CAR IS DONE FOR" if s.hurt >= 1.0 else "They think you are gone. Close in while they play" if q.showing(s) else "THEY ARE GETTING AWAY" if g > 340.0 else "Ram them, wreck them, or spin them to a dead stop", Vector2(x - 276, 116), 18, DIM, 0, Kit.plain())
	if q.crew > 1: for i in q.crew: var c := GREEN if i < q.down else Color(1, 1, 1, 0.25) if i < q.down + q.fled else RED; draw_colored_polygon(PackedVector2Array([Vector2(x + 312 + i * 30, 52), Vector2(x + 334 + i * 30, 52), Vector2(x + 326 + i * 30, 76), Vector2(x + 304 + i * 30, 76)]), c)
	var on: bool = q.calls > 0 and q.due.is_empty(); txt("%s  ROADBLOCK  %s" % ["D-PAD UP" if ring.lately_pad else "E", "ON ITS WAY" if not q.due.is_empty() else "x%d" % q.calls], Vector2(x, 156), 22, BLUE if not on else ICE, 1)
func board(race: Node3D, me: RefCounted) -> void:
	small(Vector2(36, 28), 0.74)
	if ring.kind == "race":
		for i in race.order.size():
			var c: RefCounted = race.order[i]; var y = 186.0 + i * 37.0; var mine := c == me; slab(Rect2(36 - i * 0.0, y, 300 if not mine else 330, 34), Color(RED, 0.88) if mine else DARK); txt(str(i + 1), Vector2(62, y + 26), 23, ICE if mine else DIM, 1); txt(c.name, Vector2(88, y + 26), 23, ICE)
			var g: float = (c.total - me.total) / maxf(20.0, me.v); txt("OUT" if c.wrecked > 0.0 else "" if mine else "%+.1f" % -g, Vector2(322 if mine else 300, y + 26), 21, DIM if c.wrecked <= 0.0 else GOLD, 2, Kit.plain())
	small(Vector2(w - 40, 420), 0.82)
	for i in feed.size():
		var f: Dictionary = feed[feed.size() - 1 - i]; var a := clampf((4.5 - f.age) * 2.0, 0.0, 1.0); var x := w - 50.0; var y := 420.0 + i * 38.0; txt(f.b, Vector2(x, y), 25, Color(RED if f.me else ICE, a), 2); x -= long(f.b, 25) + 12.0; txt("wrecked" if f.a != "" else "", Vector2(x, y), 22, Color(DIM, a), 2, Kit.plain()); x -= long("wrecked", 22, Kit.plain()) + 12.0 if f.a != "" else 0.0; txt(f.a if f.a != "" else "crashed:", Vector2(x, y), 25 if f.a != "" else 22, Color(BLUE if f.cop else ICE if f.a != "" else DIM, a), 2, Kit.bold() if f.a != "" else Kit.plain())
	small()
func arc(c: Vector2, r: float, a0: float, a1: float, col: Color, t: float) -> void: draw_arc(c, r, a0, a1, maxi(3, int(absf(a1 - a0) * 16.0)), col, t, true)
# The rev counter and the bottle are drawn in gauge.gd.
const Gauge := preload("gauge.gd"); var gauge := Gauge.new()
func dial(me: RefCounted) -> void:
	var v: float = me.v * (3.6 if ring.set_.kmh else 2.237); needle = lerpf(needle, clampf(ring.sounds.rpm, 0.0, 1.06) * 0.92, 0.45); gauge.revs(self, Vector2(w - 172, 914), me, needle, int(v), "KM/H" if ring.set_.kmh else "MPH", ring.race.go > 0.0)
	if ring.street or ring.race.play: gauge.nitro(self, Vector2(w - 640, 984), me, 1.0 / 60.0)
	if ring.wrong > 1.0 and big_.age > 2.3 and fmod(clock * 2.0, 1.0) < 0.7: edge("WRONG WAY", Vector2(w * 0.5, 330), 80, RED, 1, 12)
	elif me.lost_for > 4.0: txt(Signs.say("Hold BACK to be put on the road") if ring.lately_pad else "Hold R to be put on the road", Vector2(w * 0.5, 330), 32, ICE, 1)
func map(race: Node3D, me: RefCounted) -> void:
	var road: RefCounted = race.road
	if path_of != road.id + str(road.flip):
		path_of = road.id + str(road.flip); path = PackedVector2Array(); var i := 0; while i < road.n: path.append(Vector2(road.P[i].x, road.P[i].z) * Vector2(-1, -1)); i += 4
		path.append(path[0]); box = Rect2(path[0], Vector2.ZERO); for p: Vector2 in path: box = box.expand(p)
	var s := 168.0 / maxf(box.size.x, box.size.y); var o := Vector2(136, 944) - box.get_center() * s; var t := PackedVector2Array(); for p: Vector2 in path: t.append(p * s + o)
	for l: Dictionary in road.lanes if ring.street else []:
		var z := PackedVector2Array(); for j in range(0, l.n, 3): z.append(Vector2(-l.P[j].x, -l.P[j].z) * s + o)
		draw_polyline(z, Color(GREEN, 0.75), 2.5, true)
	draw_polyline(t, Color(0, 0, 0, 0.50), 8.0, true); draw_polyline(t, Color(1, 1, 1, 0.85), 3.0, true)
	if race.police and ring.street: for e: Dictionary in road.info.posts: var q: Vector3 = road.at(e.s, e.side * 40.0); draw_circle(Vector2(-q.x, -q.z) * s + o, 5.0, BLUE)
	for c: RefCounted in race.cops + race.racers: if c != me and c.wrecked <= 0.0: var q: Vector3 = road.at(c.s, c.d); var p := Vector2(-q.x, -q.z) * s + o; draw_circle(p, 7.0, Color(0, 0, 0, 0.6)); draw_circle(p, 5.5, (BLUE if fmod(clock * 4.0, 1.0) < 0.5 else RED) if c.who == "cop" else Color("c9d2dc"))
	var m: Vector3 = road.at(me.s, me.d); var h: Vector3 = road.along(me.s, me.d); var d := Vector2(-h.x, -h.z).normalized(); var p := Vector2(-m.x, -m.z) * s + o; var n := Vector2(-d.y, d.x); draw_colored_polygon(PackedVector2Array([p + d * 17, p - d * 10 + n * 11, p - d * 10 - n * 11]), Color.BLACK); draw_colored_polygon(PackedVector2Array([p + d * 13, p - d * 7 + n * 8, p - d * 7 - n * 8]), RED)
func law(race: Node3D) -> void:
	if not race.chase: return
	small(Vector2(w * 0.5, 20), 0.66); var b := fmod(clock * 2.4, 1.0) < 0.5; var x := w * 0.5; slab(Rect2(x - 230, 34, 460, 74), DARK); fade_(Rect2(x - 214, 98, 214, 5), RED if b else Color(RED, 0.2), RED if b else Color(RED, 0.2)); fade_(Rect2(x, 98, 200, 5), BLUE if not b else Color(BLUE, 0.2), BLUE if not b else Color(BLUE, 0.2)); txt("PURSUIT", Vector2(x - 190, 84), 40, ICE, 0, Kit.big())
	for i in 3: star(Vector2(x + 96 + i * 46, 70), 19, GOLD if race.heat >= i + 0.98 or i == 0 else Color(1, 1, 1, 0.18))
	if race.busted > 0.8: slab(Rect2(x - 160, 122, 320, 26), DARK); slab(Rect2(x - 160, 122, 320 * clampf(race.busted / race.law_.HOLD, 0.03, 1.0), 26), BLUE); txt("THEY HAVE YOU. DRIVE!", Vector2(x, 180), 28, ICE, 1)
	elif race.lost > 0.2: slab(Rect2(x - 160, 122, 320, 26), DARK); slab(Rect2(x - 160, 122, 320 * clampf(race.lost / (5.0 if ring.kind == "race" else 7.0), 0.03, 1.0), 26), GREEN); txt("LOSING THEM", Vector2(x, 180), 28, ICE, 1)
	small()
func star(p: Vector2, r: float, c: Color) -> void:
	var a := PackedVector2Array(); for i in 10: var q := r if i % 2 == 0 else r * 0.45; a.append(p + Vector2(sin(i * PI / 5.0), -cos(i * PI / 5.0)) * q)
	draw_colored_polygon(a, c)
func prompt(race: Node3D, me: RefCounted) -> void:
	if race.chase or big_.age < 2.3 or race.go < 1.0 or me.wrecked > 0.0: return
	var i := int(race.clock / 5.5); var a: Array = []
	if race.hunt: return
	if ring.kind == "run" and ring.record_ <= 0.0: a = ["Red lamps that blink beside the road: something is about to move", "Near misses, cones and speed cameras pay. One after the other multiplies it", "Every kilometre repairs the car a little. Keep it in one piece"]
	elif ring.kind == "race" and ring.wins == 0: a = ["Sliding, near misses and driving close behind others fill the nitro"] if ring.street else ["Brake in a straight line, then turn. Full brakes and full lock together push the nose wide"]
	if i < a.size(): txt(a[i], Vector2(w * 0.5, 262), 23, ICE, 1)
func banner() -> void:
	if big_.age > 2.3: return
	var a := clampf(minf(big_.age * 8.0, (2.3 - big_.age) * 4.0), 0.0, 1.0); var y := 206.0 if ring.kind == "hunt" else 214.0 if ring.race and ring.race.judge else 158.0; var wide := maxf(long(big_.text, 46, Kit.big()), long(big_.sub, 21)) + 90.0; var grow := lerpf(0.4, 1.0, 1.0 - pow(1.0 - clampf(big_.age * 5.0, 0.0, 1.0), 3.0)); var r := Rect2(w * 0.5 - wide * 0.5 * grow, y - 50, wide * grow, 68 if big_.sub == "" else 98)
	slab(r, Color(0.02, 0.024, 0.034, 0.80 * a)); rim(r, Color(big_.c, 0.8 * a), 2.0); txt(big_.text, Vector2(w * 0.5, y), 46, Color(ICE.lerp(big_.c, 0.12), a), 1, Kit.big()); if big_.sub != "": txt(big_.sub, Vector2(w * 0.5, y + 32), 21, Color(DIM, a), 1)
# ---- the pages
func logo(p: Vector2, s: float) -> void: var x := p.x; edge("RED", Vector2(x, p.y), int(120 * s), RED, 0, 0); x += long("RED", int(120 * s), Kit.big()); edge("LINE", Vector2(x, p.y), int(120 * s), ICE, 0, 0)
# The menu is a film with credits. What you can choose stands on the left, the chosen line in chrome on a red cut, its name huge and hollow behind everything, and
# below on the right what it is, like the line under a music video.
func reel(all: Array) -> void:
	var rows: Array = ring.menu.rows; var on_: int = clampi(ring.menu.at, 0, rows.size() - 1); var q: Dictionary = rows[on_]
	if ring.mode == "menu" and not ring.set_.low: ghost(q.name)
	swing_ = lerpf(swing_, on_, 1.0 - exp(-get_process_delta_time() * 22.0)); if absf(swing_ - on_) > 6.0: swing_ = on_
	var y0: float = Menu.REEL.y + swing_ * Menu.REEL.z; var wide := long(q.name, 78, Kit.big()) + 92.0; var hit := clampf(1.0 - picked * 5.0, 0.0, 1.0)
	cut_(Rect2(Menu.REEL.x - 36, y0 + 5, wide * (1.0 - 0.35 * hit * hit) + 20, 78), Color(RED, 0.96)); cut_(Rect2(Menu.REEL.x - 60, y0 + 5, 14, 78), ICE); if hit > 0.0: cut_(Rect2(Menu.REEL.x - 36, y0 + 5, wide + 20, 78), Color(1, 1, 1, hit * 0.55))
	for i in all.size():
		var r: Rect2 = all[i]; var late := clampf(page_t * 5.0 - i * 0.22, 0.0, 1.0); var x := r.position.x - (1.0 - late) * (1.0 - late) * 260.0; var on := i == on_
		if on: chrome.add(rows[i].name, Vector2(x + 10, r.position.y + 71), 78, late)
		else: edge(rows[i].name, Vector2(x + 4, r.position.y + 62), 48, Color(ICE, 0.62 * late), 0, 6)
	credit(q)
# A slanted cut of colour, the shape of everything here.
func cut_(r: Rect2, c: Color) -> void: var s := r.size.y * 0.20; draw_colored_polygon(PackedVector2Array([r.position + Vector2(s, 0), Vector2(r.end.x + s, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), c)
func ghost(name: String) -> void: var wide := long(name, 400, Kit.big()); var x := w * 0.5 - fmod(clock * 46.0, wide + 220.0); for i in 1 + int(ceil(w / wide)): draw_string_outline(Kit.big(), Vector2(x + i * (wide + 220.0), 900), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 400, 3, Color(1, 1, 1, 0.13))
func credit(q: Dictionary) -> void:
	if q.hint == "" or ring.box.found != "" and ring.menu.name() == "main": return
	var u := 1.0 - pow(1.0 - clampf(picked * 3.0, 0.0, 1.0), 3.0); var x := w - 96.0; var y := 880.0; draw_rect(Rect2(x - 640.0 * u, y - 62, 640.0 * u, 3), RED); txt(q.name, Vector2(x, y - 16), 44, Color(ICE, u), 2, Kit.big()); txt(q.hint, Vector2(x, y + 22), 27, Color(0.86, 0.89, 0.94, u), 2, Kit.plain()); var b: String = {run = "BEST RUN  " + ring.far_text(ring.best.get("run", 0.0)) if ring.best.get("run", 0.0) > 0.0 else "", roam = "%d OF 11 RECORDS SET" % ring.ROAM.filter(func(k: String) -> bool: return ring.best.get(k, 0.0) > 0.0).size() if ring.ROAM.any(func(k: String) -> bool: return ring.best.get(k, 0.0) > 0.0) else "", hunt = "BEST SHIFT  %d ARRESTS" % int(ring.best.get("hunt", 0.0)) if ring.best.get("hunt", 0.0) > 0.0 else "", garage = Shop.money(ring.shop.cash)}.get(q.key, ""); if b != "": txt(b, Vector2(x, y + 60), 26, Color(GOLD, u), 2)
func bars(title: String) -> void:          # the black of a wide film, and what is written on it
	draw_rect(Rect2(0, 0, w, 76), Color.BLACK); draw_rect(Rect2(0, 990, w, 640), Color.BLACK); draw_rect(Rect2(0, 76, w, 2), Color(1, 1, 1, 0.10)); draw_rect(Rect2(0, 988, w, 2), Color(1, 1, 1, 0.10))
	if title != "": txt("RED", Vector2(96, 50), 34, RED, 0, Kit.big()); txt("LINE", Vector2(96 + long("RED", 34, Kit.big()), 50), 34, ICE, 0, Kit.big())
	var t := Time.get_time_dict_from_system(); txt("%d:%02d %s" % [(int(t.hour) + 11) % 12 + 1, t.minute, "AM" if t.hour < 12 else "PM"], Vector2(w - 96, 48), 27, DIM, 2); txt("%s   /   %s" % [Menu.NAMES[ring.look.car], Shop.money(ring.shop.cash)], Vector2(w - 260, 48), 27, ICE, 2)
func page() -> void:
	var n: String = ring.menu.name(); var all: Array = ring.menu.rects(w); var t: Array = ring.menu.title(); var turn: bool = ring.menu.dial()
	if ring.mode == "menu":
		if n in Menu.DEN: shop_.draw(self, n, all); hint(); return
		if turn: fade_(Rect2(0, 0, 1000, 1600), Color(0.0, 0.0, 0.01, 0.88), Color(0.0, 0.0, 0.01, 0.0)); fade_(Rect2(w - 820, 0, 820, 1600), Color(0, 0, 0, 0), Color(0.0, 0.0, 0.01, 0.55))
		else: draw_rect(Rect2(0, 0, w, 1600), Color(0.005, 0.006, 0.012, 0.66))
		if ring.stage and ring.stage.cut < 0.07: draw_rect(Rect2(0, 0, w, 1600), Color(1, 1, 1, 0.10) if ring.stage.cut < 0.03 else Color(0, 0, 0, 0.35))
	bars("" if n == "main" else "RED")
	if turn:
		if n == "main": chrome.logo(Vector2(92, 232), 150); txt("BETA", Vector2(96, 48), 27, DIM); notice()
		else: chrome.add(t[0], Vector2(96, 212), 92, 1.0); txt(t[1], Vector2(100, 262), 29, DIM, 0, Kit.plain())
		if n in ["net", "mates", "lobbies", "stranger"]: two.net_side(self, n)
		reel(all); hint(); return
	if t[0] != "": chrome.add(t[0], Vector2(w * 0.5 - 780, 164), 84, 1.0); txt(t[1], Vector2(w * 0.5 - 774, 204), 32, DIM, 0, Kit.plain())
	if n == "guide": guide()
	if n == "pair": two.sit(self, all); hint(); return
	if n == "spots": isle.spots(self, all); hint(); return
	if n == "rides": shop_.draw(self, n, all); hint(); return
	if n == "bends": slide.bends_page(self)
	if n == "locals": slide.locals_(self, all); hint(); return
	for i in all.size():
		var r: Rect2 = all[i]; var q: Dictionary = ring.menu.rows[i]; var on: bool = i == ring.menu.at
		match q.key:
			"track": card(r, q, on)
			"test": plate(r, on); var c := Color(School.COLOURS[q.medal]); draw_circle(r.position + Vector2(418, 84), 48, Color("0b0d12")); arc(r.position + Vector2(418, 84), 46, 0, TAU, Color(c, 1.0 if q.medal > 0 else 0.3), 6.0); txt(str(q.n + 1), r.position + Vector2(418, 102), 50, c if q.medal > 0 else DIM, 1, Kit.big()); flow(q.name, r.position + Vector2(40, 84), 310, 42, ICE, 2); flow(q.hint, r.position + Vector2(40, 184), 420, 25, ICE if on else DIM, 2); txt(ring.clocked(q.best) if q.best > 0.0 else "not done yet", r.position + Vector2(40, 270), 28, GOLD)
			"level", "beat": plate(r, on); edge(q.name, r.position + Vector2(44, 110), 66 if q.key == "level" else 50, ICE, 0, 0); flow(q.hint, r.position + Vector2(46, 160), 400, 30, ICE if on else DIM)
			_:
				plate(r, on, false); if q.has("value"): txt(q.name, r.position + Vector2(36, 36 if q.hint != "" else 50), 30, ICE); txt(q.value, Vector2(r.end.x - 34, r.position.y + (36 if q.hint != "" else 50)), 28, GOLD, 2); txt(q.hint, r.position + Vector2(36, 65), 21, Color(ICE, 0.85) if on else DIM, 0, Kit.plain())
				else: txt(q.name, r.get_center() + Vector2(0, 14), 38, ICE, 1, Kit.big())
	hint()
# One page for everything somebody has to know: the buttons of whatever is in their hands, and five short notes.
func guide() -> void:
	var x := w * 0.5 - 780.0; plate(Rect2(x, 200, 780, 706), false); txt("CONTROLLER" if ring.lately_pad else "KEYBOARD", Vector2(x + 34, 250), 28, RED)
	for i in Menu.KEYS.size(): var q: Array = Menu.KEYS[i]; var y := 304.0 + i * 54.0; txt(Signs.say(q[0]) if ring.lately_pad else q[1], Vector2(x + 34, y), 27, GOLD); txt(q[2], Vector2(x + 262, y), 23, ICE, 0, Kit.plain()); draw_rect(Rect2(x + 34, y + 16, 712, 1), Color(1, 1, 1, 0.10))
	plate(Rect2(x + 800, 200, 760, 706), false); for i in Menu.TIPS.size(): var y := 244.0 + i * 135.0; txt(Menu.TIPS[i][0], Vector2(x + 832, y), 26, RED); flow(Menu.TIPS[i][1], Vector2(x + 832, y + 31), 704, 23, ICE, 4)
func notice() -> void:
	if ring.box.found == "": return
	var x := w - 798.0; slab(Rect2(w - 830, 846, 760, 156), DARK); draw_rect(Rect2(w - 830, 846, 8, 156), GOLD); txt("The computer closed Redline during your last drive", Vector2(x, 888), 30, ICE); txt("It now draws a simpler picture (see SETTINGS). If it happens again, send this:", Vector2(x, 922), 20, DIM, 0, Kit.plain()); txt(ring.box.found.left(80), Vector2(x, 954), 22, GOLD, 0, Kit.plain()); txt(ring.card.left(80), Vector2(x, 982), 18, DIM, 0, Kit.plain())
func hint() -> void: var a := [Signs.b("A"), Signs.b("B")] if ring.lately_pad else ["ENTER", "ESC"]; var y := 1046.0; txt("%s  Choose      %s  Back" % a, Vector2(w - 70, y), 26, DIM, 2, Kit.plain())
func card(r: Rect2, q: Dictionary, on: bool) -> void:
	var p := Kit.picture("track_" + q.id); plate(r, on); if p: draw_texture_rect(p, Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, 208)), false, Color.WHITE if on else Color(0.62, 0.64, 0.70), false)
	edge(q.name, r.position + Vector2(26, 270), 42, ICE, 0, 0); flow(q.hint, r.position + Vector2(26, 304), 448, 24, DIM, 2); txt(q.best, r.position + Vector2(474, 268), 25, GOLD, 2)
# ---- afterwards
func done() -> void:
	var race: Node3D = ring.race; var me: RefCounted = race.me; var x := w * 0.5 - 780.0; var all: Array = ring.menu.rects(w)
	if ring.test_on():
		var i: int = ring.test; var e: Dictionary = race.test; var m := School.medal(i, me.time) if ring.why_lost == "" else 0; edge("NOT THIS TIME" if ring.why_lost != "" else School.MEDALS[m] if m > 0 else "TOO SLOW", Vector2(x, 150), 110, Color(School.COLOURS[m]) if m > 0 else ICE, 0, 0); if ring.why_lost != "": txt(ring.why_lost, Vector2(x + 4, 206), 34, DIM)
		facts(Vector2(x, 260), [["YOUR TIME", ring.clocked(me.time) if ring.why_lost == "" else "--:--"], ["YOUR BEST", ring.clocked(ring.medals.get(e.id, 0.0))]]); for q in 3: slab(Rect2(x + 700, 260 + q * 122, 550, 110), DARK); draw_circle(Vector2(x + 780, 315 + q * 122), 30, Color(School.COLOURS[3 - q])); edge(ring.clocked(e.times[2 - q]), Vector2(x + 840, 335 + q * 122), 54, ICE, 0, 0)
	elif ring.kind == "tandem": slide.done(self, race, x)
	elif race.duo: two.done(self, x)
	elif ring.kind == "race":
		edge(["YOU WON", "SECOND", "THIRD"][me.place - 1] if me.place < 4 else "PLACE %d" % me.place, Vector2(x, 150), 110, GOLD if me.place == 1 else ICE, 0, 0)
		for i in race.order.size():
			var c: RefCounted = race.order[i]; var y = 210.0 + i * 74.0; var a := clampf(ring.since * 6.0 - i * 0.5, 0.0, 1.0); var mine := c == me; slab(Rect2(x - 60.0 * (1.0 - a), y, 960, 66), Color(RED, 0.9 * a) if mine else Color(DARK, 0.82 * a)); edge(str(i + 1), Vector2(x + 70, y + 50), 46, Color(ICE, a), 1, 0); draw_rect(Rect2(x + 120, y + 17, 32, 32), Color(Car.PAINTS[race.looks[c].car.look.paint], a)); txt(c.name, Vector2(x + 180, y + 46), 36, Color(ICE, a)); txt(Menu.NAMES[race.looks[c].car.look.car], Vector2(x + 440, y + 45), 27, Color(ICE if mine else DIM, a), 0, Kit.plain()); txt(ring.clocked(c.time) if c.done else "still driving", Vector2(x + 900, y + 46), 32 if c.done else 26, Color(ICE, a), 2)
		facts(Vector2(x + 1010, 210), ([["TAKEDOWNS", str(race.felled)], ["PATROL CARS", str(race.cop_felled)]] if ring.street else []) + [["BEST LAP", ring.clocked(me.laps_t.min() if not me.laps_t.is_empty() else 0.0)], ["RACES WON", str(ring.wins)]])
	elif race.hunt:
		var q: RefCounted = race.hunt; edge("CAR IN THE WORKSHOP" if me.hurt >= 1.0 else "END OF SHIFT", Vector2(x, 150), 96, BLUE, 0, 0); facts(Vector2(x + 1010, 210), [["TAKEN DOWN", str(q.got.size())], ["GOT AWAY", str(q.gone)], ["POINTS", str(int(race.score))], ["BEST SHIFT", "%d down" % int(ring.best.get("hunt", 0.0))]])
		if q.got.is_empty(): plate(Rect2(x, 210, 960, 120), false, false); txt("Nobody in the cells tonight", Vector2(x + 40, 282), 34, DIM, 0, Kit.plain())
		for i in mini(8, q.got.size()): var o: Dictionary = q.got[q.got.size() - mini(8, q.got.size()) + i]; var y := 210.0 + i * 78.0; slab(Rect2(x, y, 960, 70), DARK); txt(o.name, Vector2(x + 34, y + 46), 34, ICE); txt("%s %s" % [o.tone, o.car.capitalize()], Vector2(x + 230, y + 45), 26, DIM, 0, Kit.plain()); txt(o.why, Vector2(x + 500, y + 45), 25, ICE, 0, Kit.plain()); txt(pace_(o.fast), Vector2(x + 926, y + 46), 28, GOLD, 2)
	elif ring.kind == "run":
		var by := "BUSTED" if race.busts > 0 else "THE CAR IS DONE"; edge(by, Vector2(x, 150), 110, BLUE if race.busts > 0 else RED, 0, 0); var c := Vector2(x + 330, 560); draw_circle(c, 330, Color(0.008, 0.010, 0.015, 0.94)); arc(c, 318, 0, TAU, Color(0.10, 0.11, 0.14), 14.0); var top: float = maxf(5000.0, maxf(me.total, ring.record_) * 1.12); var a0 := PI * 0.75; var a1 := PI * 2.25; gone_ = lerpf(gone_, clampf(ring.since * 0.7, 0.0, 1.0), 0.2)
		for i in 51: var q := lerpf(a0, a1, i / 50.0); var d := Vector2(cos(q), sin(q)); var big := i % 10 == 0; draw_line(c + d * (270 if big else 286), c + d * 304, Color(ICE, 0.8 if big else 0.35), 5.0 if big else 2.5, true); if big: txt("%d" % int(roundf(top * i / 50000.0)) if top > 9000.0 else "%.1f" % (top * i / 50000.0), c + d * 236 + Vector2(0, 11), 30, DIM, 1)
		if ring.record_ > 0.0: var q := lerpf(a0, a1, ring.record_ / top); var d := Vector2(cos(q), sin(q)); draw_line(c + d * 262, c + d * 322, GOLD, 8.0, true)
		var u := lerpf(a0, a1, clampf(me.total / top, 0.0, 1.0) * (1.0 - pow(1.0 - gone_, 3.0))); var d := Vector2(cos(u), sin(u)); var n := Vector2(-d.y, d.x); draw_colored_polygon(PackedVector2Array([c - d * 50 + n * 8, c + d * 292 + n * 1.5, c + d * 292 - n * 1.5, c - d * 50 - n * 8]), RED); draw_circle(c, 34, Color("14171d")); edge("%.2f" % (me.total * 0.001), c + Vector2(0, 170), 92, ICE, 1, 0); txt("KILOMETRES", c + Vector2(0, 206), 24, DIM, 1)
		facts(Vector2(x + 720, 210), [["POINTS", str(int(race.score))], ["TIME", ring.clocked(race.ran())], ["NEAR MISSES", str(race.near_miss)], ["CRASHES", str(ring.wrecks)], ["PATROL CARS WRECKED", str(race.cop_felled)], ["LONGEST SLIDE", "%.1f s" % race.best_drift]], 2)
	else:
		edge("THREE LAPS", Vector2(x, 150), 110, ICE, 0, 0); var a: Array = []; for i in me.laps_t.size(): a.append(["LAP %d" % (i + 1), ring.clocked(me.laps_t[i])])
		a.append(["BEST ON THIS ROAD", ring.clocked(ring.best.get("time_" + ring.track, 0.0))]); facts(Vector2(x, 260), a)
	if ring.kind == "run": shop_.strip(self, x + 720.0, 835.0)
	elif (ring.kind != "tandem" or ring.duel.run > 1) and race.duo == null: shop_.strip(self, x, 1560.0)
	if ring.prize_car != "": txt("THE %s IS YOURS" % Menu.NAMES[ring.prize_car], Vector2(w * 0.5 + 780, 150), 60, GOLD, 2, Kit.big())
	elif ring.fresh_best: txt("NEW BEST", Vector2(w * 0.5 + 780, 150), 54, GOLD, 2, Kit.big())
	for i in all.size(): var r: Rect2 = all[i]; var on: bool = i == ring.menu.at; plate(r, on, false); txt(ring.menu.rows[i].name, r.get_center() + Vector2(0, 14), 38, ICE, 1, Kit.big())
func facts(p: Vector2, a: Array, cols := 1) -> void: for i in a.size(): var r := Rect2(p.x + (i % cols) * 425.0, p.y + (i / cols) * 122.0, 550 if cols == 1 else 410, 110); plate(r, false); txt(a[i][0], r.position + Vector2(30, 38), 25, DIM); edge(a[i][1], r.position + Vector2(29, 88), 48, ICE, 0, 0)
