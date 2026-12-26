extends RefCounted
# What stands on the screen in a chase between two people: for each their role, the car of the one who runs, how far apart they are, and their own instruments.
# The clock is one for both. Also the page where they sit down, and the result.
const Kit := preload("kit.gd"); const Signs := preload("signs.gd"); const Shop := preload("shop.gd"); const Pads := preload("pads.gd"); const Pursuit := preload("pursuit.gd"); const Menu := preload("menu.gd")
const RED := Color("ff2f3a"); const ICE := Color("eef3f8"); const DIM := Color("9aa6b5"); const DARK := Color(0.025, 0.032, 0.048, 0.72); const BLUE := Color("2fb6ff"); const GOLD := Color("ffc02e"); const GREEN := Color("3df08a")
func field(h: Control) -> void:
	var ring: Node3D = h.ring; var race: Node3D = ring.race; var p: RefCounted = ring.pair; if race == null or race.duo == null: return
	var H: float = h.size.y / h.k; for v: Dictionary in p.views: one(h, v, Rect2(v.part.position * Vector2(h.w, H), v.part.size * Vector2(h.w, H)), p.views.size() > 1)
	if p.views.size() > 1: h.draw_rect(Rect2(0, H * 0.5 - 2, h.w, 4), Color.BLACK)
	if race.go > -1.6 or p.views.size() > 1: watch(h, race.duo, p, H * 0.5 if p.views.size() > 1 else 52.0)
	if p.hold: var w := 760.0; h.slab(Rect2(h.w * 0.5 - w * 0.5, 470, w, 96), Color(0.02, 0.024, 0.034, 0.9)); h.txt("WAITING FOR %s" % p.name_(1 - p.seat()), Vector2(h.w * 0.5, 530), 38, ICE, 1, Kit.big()); return
	h.lights()
# How long the one who runs still has to last.
func watch(h: Control, duo: RefCounted, p: RefCounted, y: float) -> void:
	var left: float = duo.left(); var x: float = h.w * 0.5; h.slab(Rect2(x - 104, y - 32, 208, 64), Color(0.02, 0.024, 0.034, 0.92)); var hot: bool = left < 15.0 and not duo.over; h.rim(Rect2(x - 104, y - 32, 208, 64), Color(RED, 0.9) if hot else Color(1, 1, 1, 0.16)); h.txt("%d:%02d" % [int(ceilf(left)) / 60, int(ceilf(left)) % 60], Vector2(x, y + 17), 46, RED if hot and fmod(h.clock * 2.0, 1.0) < 0.5 else ICE, 1, Kit.big())
	if p.run == 1 and p.runs[p.badge()].has("secs"): h.slab(Rect2(x + 114, y - 22, 218, 44), Color(0.02, 0.024, 0.034, 0.85)); h.txt("TO BEAT  %s" % p.clock_(p.runs[p.badge()].secs), Vector2(x + 223, y + 8), 23, GOLD, 1)
func one(h: Control, v: Dictionary, R: Rect2, half: bool) -> void:
	var ring: Node3D = h.ring; var race: Node3D = ring.race; var duo: RefCounted = race.duo; var c: RefCounted = v.c; var cop: bool = c == race.me; var other: RefCounted = race.them if cop else race.me; var p: RefCounted = ring.pair; var q := 0.66 if half else 1.0; var col := BLUE if cop else RED
	if v.red > 0.0: h.draw_rect(R, Color(0.6, 0.0, 0.02, v.red * 0.30))
	if race.go < -1.0: role(h, v, R, cop, col, q); return
	# left above: who you are, the bodywork that counts, and the gap
	h.frame_(R.position + Vector2(40, 30) * q, 0.86 if half else 1.0); h.shade_(Rect2(-40, -30, 430, 150)); h.lean(true, 40.0); h.edge("POLICE" if cop else "ON THE RUN", Vector2(0, 40), 40, col, 0, 5); h.lean(false); h.health(race.them, Vector2(0, 58)); h.txt("THEIR CAR" if cop else "YOUR CAR", Vector2(292, 72), 20, ICE)
	var g: float = duo.gap(); var a := absf(g); var words := "%d m %s" % [int(a), ("ahead of you" if g > 0.0 else "behind you") if cop else ("behind you" if g > 0.0 else "ahead of you")]; var gone: bool = a > Pursuit.LOSE * 0.72; h.txt(words, Vector2(0, 106), 24, (RED if cop else GREEN) if gone else ICE); if gone: h.txt("LOSING THEM" if cop else "KEEP GOING", Vector2(0, 134), 20, RED if cop else GREEN)
	if cop and duo.calls > 0 and not duo.over:
		var key: String = "E" if v.box == null and not ring.lately_pad else "D-PAD UP" if v.box == null or p.seats[v.seat] >= 0 else "E" if p.seats[v.seat] == Pads.LEFT else "ENTER"; h.txt("%s  ROADBLOCK  %s" % [key, "ON ITS WAY" if not duo.due.is_empty() else "x%d" % duo.calls], Vector2(0, 168 if gone else 140), 23, BLUE)
	# right below: the dial and the bottle
	h.frame_(R.end - Vector2(622, 268) * q, q); v.needle = lerpf(v.needle, clampf(c.rpm, 0.0, 1.06) * 0.92, 0.45); v.gauge.revs(h, Vector2(468, 130), c, v.needle, int(c.v * (3.6 if ring.set_.kmh else 2.237)), "KM/H" if ring.set_.kmh else "MPH", race.go > 0.0); v.gauge.nitro(h, Vector2(0, 200), c, 1.0 / 60.0)
	h.frame_()
	over_them(h, v, R, other, g, RED if cop else BLUE); if not half: h.map(race, c)
	if c.lost_for > 4.0 and not duo.over: h.txt(back_words(ring, p, v), Vector2(R.get_center().x, R.position.y + (200 if half else 330)), 26, ICE, 1)
	if v.age < 2.6: banner(h, v, R, half)
func back_words(ring: Node3D, p: RefCounted, v: Dictionary) -> String:
	if v.box == null: return Signs.say("Hold BACK to be put on the road") if ring.lately_pad else "Hold R to be put on the road"
	return Signs.say("Hold BACK to be put on the road") if p.seats[v.seat] >= 0 else "Hold %s to be put on the road" % ("R" if p.seats[v.seat] == Pads.LEFT else "L")
func role(h: Control, v: Dictionary, R: Rect2, cop: bool, col: Color, q: float) -> void:
	var ring: Node3D = h.ring; var u := clampf((ring.race.go + 4.4) * 2.2, 0.0, 1.0); if ring.pair.hold: u = 1.0
	h.frame_(Vector2(R.position.x + lerpf(-900.0, 80.0, 1.0 - pow(1.0 - u, 3.0)), R.end.y - 270.0 * q), q); h.slab(Rect2(0, 0, 980, 190), Color(0.02, 0.024, 0.034, 0.86)); h.draw_rect(Rect2(34, 26, 8, 138), col); h.edge("YOU ARE THE POLICE" if cop else "YOU RUN", Vector2(70, 108), 74, ICE, 0, 0); h.txt("Take them out, wreck their car, or box them in until they stand still" if cop else "Stay out of their hands for two minutes, or lose them for good", Vector2(72, 152), 27, DIM, 0, Kit.plain()); if ring.pair.net == false: h.txt(ring.pair.name_(v.seat), Vector2(72, 38), 24, col)
	h.frame_()
func over_them(h: Control, v: Dictionary, R: Rect2, c: RefCounted, g: float, col: Color) -> void:
	if c.wrecked > 0.0 or absf(g) > 520.0: return
	var p: Vector3 = h.ring.race.looks[c].car.global_position + Vector3.UP * 2.1; var cam: Camera3D = v.cam; if cam.is_position_behind(p): return
	var at: Vector2 = cam.unproject_position(p) / h.k + (R.position if v.box else Vector2.ZERO); at.y = maxf(at.y, R.position.y + 40.0); if not R.grow(-12.0).has_point(at): return
	var r := clampf(13.0 - absf(g) * 0.016, 7.0, 13.0); h.draw_colored_polygon(PackedVector2Array([at, at + Vector2(-r, -r * 1.3), at + Vector2(r, -r * 1.3)]), col)
func banner(h: Control, v: Dictionary, R: Rect2, half: bool) -> void:
	var a := clampf(minf(v.age * 8.0, (2.6 - v.age) * 4.0), 0.0, 1.0); if h.ring.gone > 0.0: a = clampf(v.age * 8.0, 0.0, 1.0)
	h.frame_(Vector2(R.get_center().x, R.position.y + (84.0 if half else 158.0)), 0.8 if half else 1.0); var wide: float = maxf(h.long(v.text, 46, Kit.big()), h.long(v.sub, 22)) + 90.0; var b := Rect2(-wide * 0.5, -50, wide, 68 if v.sub == "" else 100); h.slab(b, Color(0.02, 0.024, 0.034, 0.80 * a)); h.rim(b, Color(v.tone, 0.8 * a), 2.0); h.txt(v.text, Vector2.ZERO, 46, Color(ICE.lerp(v.tone, 0.15), a), 1, Kit.big()); if v.sub != "": h.txt(v.sub, Vector2(0, 33), 22, Color(DIM, a), 1)
	h.frame_()
# ---- the page before
func sit(h: Control, all: Array) -> void:
	var ring: Node3D = h.ring; var p: RefCounted = ring.pair; var rows: Array = ring.menu.rows
	for i in all.size():
		var r: Rect2 = all[i]; var q: Dictionary = rows[i]; var on: bool = i == ring.menu.at; h.plate(r, on, false); var x := r.position.x + 34.0; var y := r.position.y
		match q.key:
			"seat":
				h.txt(q.name, Vector2(x, y + 46), 34, ICE, 0, Kit.big())
				if p.net: var me: bool = q.n == p.seat(); var there: bool = me or p.theirs.get("here", false); h.txt("READY" if (p.ready if me else p.theirs.get("ready", false)) else "HERE" if there else "NOT AT THE TABLE YET", Vector2(r.end.x - 30, y + 46), 27, GREEN if there else DIM, 2); h.txt("You" if me else "%d ms away" % int(p.room.latency) if p.room else "", Vector2(x, y + 82), 23, DIM, 0, Kit.plain())
				else: h.txt(p.hand_(q.n), Vector2(r.end.x - 30, y + 46), 27, GOLD, 2); h.txt(p.keys_(q.n), Vector2(x, y + 82), 20, DIM, 0, Kit.plain())
			"pcar":
				var l: Dictionary = p.car_of(q.n); var s: Dictionary = Pursuit.getaway(l.car); h.txt("THE GETAWAY CAR", Vector2(x, y + 48), 23, DIM); h.edge(q.name, Vector2(x, y + 128), 84, ICE, 0, 0); h.slab(Rect2(r.end.x - 118, y + 34, 84, 84), h.Car.PAINTS[l.paint])
				for j in 3: var e: Array = [["TOP SPEED", (s.top - 70.0) / 26.0, h.pace_(s.top)], ["POWER", (s.hp - 300.0) / 500.0, "%d hp" % int(s.hp)], ["WEIGHT", (s.kg - 700.0) / 1700.0, "%d kg" % int(s.kg)]][j]; var z := y + 184.0 + j * 46.0; h.txt(e[0], Vector2(x, z), 22, DIM); h.bar_(Vector2(x + 170, z - 11), 330.0, clampf(e[1], 0.06, 1.0), RED, 6.0); h.txt(e[2], Vector2(r.end.x - 34, z), 22, ICE, 2, Kit.plain())
				if on: h.txt("Press to pick another one" if not p.net or q.n == p.seat() else "Their choice", Vector2(x, y + 322), 21, Color(ICE, 0.8), 0, Kit.plain())
			"proad", "pfirst": h.txt("THE ROAD" if q.key == "proad" else "POLICE FIRST", Vector2(x, y + 40), 22, DIM); h.txt(q.name, Vector2(x, y + 88), 42, ICE if q.key == "proad" else BLUE, 0, Kit.big()); if p.net and p.seat() == 1: h.txt("%s chooses" % p.name_(0).capitalize(), Vector2(r.end.x - 30, y + 40), 21, DIM, 2, Kit.plain())
			"pgo": h.txt(q.name, r.get_center() + Vector2(0, 17), 50, GREEN if p.net and p.ready else ICE, 1, Kit.big())
	if p.note_t > 0.0: h.txt(p.note, Vector2(h.w * 0.5 + 780, 136), 28, GOLD, 2)
	elif not p.net and p.seats[0] < 0 and p.seats[1] < 0: h.txt("Press a button on a controller to take a seat with it", Vector2(h.w * 0.5 + 780, 136), 25, GOLD, 2)
# Beside the list of friends and lobbies: your own code, and what is going on.
func net_side(h: Control, n: String) -> void:
	var p: RefCounted = h.ring.pair; var x: float = h.w - 640.0
	if n == "stranger": h.plate(Rect2(x - 40, 300, 584, 330), false, false); h.flow("You are about to play somebody you do not know. The two computers connect to each other directly, so the other one can see your IP address, as in most games without servers. Your microphone starts off, and you can leave at any time.", Vector2(x, 356), 510, 27, ICE, 9); return
	if not p.can(): return
	h.plate(Rect2(x - 40, 300, 584, 250), false, false); h.txt("YOUR FRIEND CODE", Vector2(x, 350), 24, RED); h.edge(p.state.get("code", "") if p.state.get("code", "") != "" else "...", Vector2(x, 426), 64, ICE, 0, 0); h.txt("Give it to people you know" if p.state.get("online", false) else "Connecting", Vector2(x, 464), 24, DIM, 0, Kit.plain()); var info: Dictionary = h.ring.launcher.party.call() if h.ring.launcher.has("party") else {}
	var word := p.note as String if p.note_t > 0.0 else "Waiting for %s to pick" % p.clean(info.get("host", "")).capitalize() if p.waits else String(p.state.get("word", "")) if p.state.get("how", "") != "" else ""; if word != "": h.txt(word.left(52), Vector2(x, 518), 23, GOLD)
	var y := 610.0; for m: Dictionary in p.state.get("party", []).slice(0, 5): h.draw_circle(Vector2(x + 6, y - 8), 6, GREEN); h.txt(p.clean(m.name), Vector2(x + 26, y), 26, ICE); h.txt(String(m.line).left(28), Vector2(x + 280, y), 22, DIM, 0, Kit.plain()); y += 40.0
# ---- afterwards
func done(h: Control, x: float) -> void:
	var p: RefCounted = h.ring.pair; var win: int = Pursuit.winner(p.runs); var t: String = "DEAD EVEN" if win < 0 else ("YOU WIN" if win == p.seat() else "%s WINS" % p.name_(win)) if p.net else "%s WINS" % p.name_(win); h.edge(t, Vector2(x, 160), 110, ICE if win < 0 else GOLD, 0, 0)
	for i in 2:
		var r := Rect2(x + i * 790, 220, 770, 470); var q: Dictionary = p.runs[i]; h.plate(r, i == win, false); var X := r.position.x + 40.0; h.txt(p.name_(i), Vector2(X, 280), 40, ICE, 0, Kit.big()); h.txt("ran in the %s" % Menu.NAMES[p.car_of(i).car].capitalize(), Vector2(X, 318), 26, DIM, 0, Kit.plain())
		h.edge(p.clock_(q.get("secs", 0.0)), Vector2(X, 480), 150, GOLD if i == win else ICE, 0, 0); h.txt(String(q.get("why", "")), Vector2(X, 546), 36, GREEN if q.get("away", false) else RED); h.txt("Car %d%% whole" % int(round((1.0 - q.get("hurt", 0.0)) * 100.0)), Vector2(X, 592), 26, DIM, 0, Kit.plain()); h.txt("CHASES WON", Vector2(X, 656), 24, DIM); h.edge(str(p.wins[i]), Vector2(X + 180, 662), 50, ICE, 0, 0)
	if p.net: h.txt("%s wants to go again" % p.name_(1 - p.seat()).capitalize() if p.theirs.get("ready", false) else "Waiting for them" if p.ready else "", Vector2(x, 760), 32, GOLD)
	h.txt("The badge starts with the other one next time", Vector2(x, 810), 26, DIM, 0, Kit.plain())
