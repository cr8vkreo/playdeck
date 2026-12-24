extends RefCounted
# What the screen shows while sliding: the angle, the chain, the next bend, and in a tandem how close and who is ahead.
const Tandem := preload("tandem.gd"); const Drift := preload("drift.gd"); const Kit := preload("kit.gd"); const Menu := preload("menu.gd"); const Car := preload("car.gd")
const PINK := Color("ff5fa2"); const RED := Color("ff2f3a"); const ICE := Color("eef3f8"); const DIM := Color("9aa6b5"); const DARK := Color(0.025, 0.032, 0.048, 0.72); const GOLD := Color("ffc02e"); const GREEN := Color("3df08a"); const BLUE := Color("2fb6ff")
var bend := {n = 0, q = 0, fresh = false, age = 9.0}; var angle := 0.0; var pop := 0.0; var gone := 0.0; var lost := 9.0; var why := ""; var shown := 0.0; var clip := 9.0; var clips := 0
func start() -> void: bend.age = 9.0; angle = 0.0; pop = 0.0; gone = 0.0; lost = 9.0; shown = 0.0; clip = 9.0; clips = 0
func tick(dt: float) -> void: bend.age += dt; lost += dt; clip += dt; pop = maxf(0.0, pop - dt * 4.0)
func heard(h: Control, what: String, more: Variant) -> void:
	match what:
		"d_link": pop = 1.0
		"d_clip": clip = 0.0; clips += 1; h.say("CLIP POINT", GOLD)
		"d_edge": h.say("TAIL AT THE WALL", PINK)
		"d_lost": lost = 0.0; why = more
		"d_bend": bend = {n = more[0], q = more[1], fresh = more[2], age = 0.0}
		"d_touch": h.say(("YOU TOUCHED THEM  -%d" if more[0] else "THEY TOUCHED YOU  +%d") % int(more[1]), RED if more[0] else GREEN)
static func grade(q: float) -> Color: return DIM if q < 40.0 else ICE if q < 60.0 else GREEN if q < 78.0 else GOLD if q < 90.0 else PINK
func field(h: Control, race: Node3D, me: RefCounted) -> void:
	var j: RefCounted = race.judge; var mid: float = h.w * 0.5; var on: bool = j.on; gone = lerpf(gone, 1.0 if on else 0.35, 0.15)
	# the angle: straight on at the top, the nose to either side
	var c := Vector2(mid, 1130); var R := 250.0; angle = lerpf(angle, clampf(me.slip if me.v > 3.0 else 0.0, -1.2, 1.2), 0.35); var up := -PI * 0.5
	h.arc(c, R, up - 1.05, up + 1.05, Color(0.02, 0.026, 0.04, 0.66 * gone + 0.1), 46.0)
	for s: float in [-1.0, 1.0]: h.arc(c, R, up + s * 0.44, up + s * 0.87, Color(GOLD, 0.34 * gone), 10.0)
	for i in 13: var a := up + (i - 6) * 0.1745; var d := Vector2(cos(a), sin(a)); h.draw_line(c + d * (R - 16), c + d * (R + (12 if i % 2 == 0 else 4)), Color(ICE, 0.75 * gone), 3.0, true)
	var hot := grade(clampf(absf(angle) / 0.62, 0.0, 1.0) * 92.0); h.arc(c, R, minf(up, up + angle), maxf(up, up + angle), Color(hot, gone), 14.0); var n := Vector2(cos(up + angle), sin(up + angle)); h.draw_line(c + n * (R - 30), c + n * (R + 34), Color(ICE, gone), 7.0, true)
	h.edge("%d°" % int(rad_to_deg(absf(angle))), Vector2(mid, 962), 64, Color(ICE, gone), 1, 6)
	# the chain
	if j.chain > 40.0 and race.go > 0.0:
		shown = lerpf(shown, j.chain, 0.4); h.edge("%d" % int(shown), Vector2(mid - 12, 190), 74, ICE, 2, 8); h.edge("x%.1f" % j.times(), Vector2(mid + 14, 190), int(74 + 26 * pop), PINK if j.links > 0 else DIM, 0, 8); var left: float = 1.0 if on else clampf(1.0 - j.idle / 1.5, 0.0, 1.0); h.draw_rect(Rect2(mid - 130, 206, 260, 5), Color(0, 0, 0, 0.5)); h.draw_rect(Rect2(mid - 130, 206, 260 * left, 5), PINK if left > 0.4 else RED)
	else: shown = 0.0
	if lost < 1.4: h.edge("CHAIN LOST  ·  " + why, Vector2(mid, 822), 44, Color(RED, clampf((1.4 - lost) * 3.0, 0.0, 1.0)), 1, 8)
	if bend.age < 2.6: var a := clampf(minf(bend.age * 8.0, (2.6 - bend.age) * 3.0), 0.0, 1.0); var col := grade(bend.q); var x: float = h.w - 330.0; h.slab(Rect2(x - 170, 330, 340, 176), Color(0.025, 0.032, 0.048, 0.72 * a)); h.txt("BEND %d" % bend.n, Vector2(x, 374), 28, Color(DIM, a), 1); h.edge(str(bend.q), Vector2(x, 470), int(100 + 40 * maxf(0.0, 1.0 - bend.age * 5.0)), Color(col, a), 1, 0); if bend.fresh: h.txt("YOUR BEST", Vector2(x, 498), 22, Color(GOLD, a), 1)
	next(h, race, me, j)
	if race.tandem: pair(h, race, me)
	else: alone(h, race, j)
func next(h: Control, race: Node3D, me: RefCounted, j: RefCounted) -> void:
	var b := {}; for q: Dictionary in race.bends: if race.road.gap(me.s, q.s1) > 0.0 and race.road.gap(me.s, q.s0) < 400.0: b = q; break
	if b.is_empty(): b = race.bends[0]
	var far: float = maxf(0.0, race.road.gap(me.s, b.s0)); var x: float = h.w * 0.5; h.slab(Rect2(x - 250, 34, 500, 78), DARK); var way: float = b.way; var p := Vector2(x + way * 200.0, 73)
	for i in 3 if b.turn > 105.0 else 2 if b.wide < 45.0 else 1: var o := p - Vector2(way * i * 20.0, 0); h.draw_polyline(PackedVector2Array([o + Vector2(-way * 9, -18), o + Vector2(way * 9, 0), o + Vector2(-way * 9, 18)]), GOLD if far < 45.0 else ICE, 6.0, true)
	h.edge("%d" % b.n, Vector2(x - way * 205.0, 92), 50, ICE, 1, 0); h.txt(Drift.shape(b), Vector2(x, 70), 28, ICE, 1); var top: int = j.best.get(b.n, 0); h.txt("%d m" % int(far) if far > 1.0 else ("best %d" % top if top > 0 else "not slid yet"), Vector2(x, 99), 23, DIM, 1, Kit.plain())
func alone(h: Control, race: Node3D, j: RefCounted) -> void:
	h.slab(Rect2(40, 36, 440, 188), DARK); h.rim(Rect2(40, 36, 440, 188), Color(PINK, 0.35)); h.edge("%d" % int(j.points), Vector2(64, 122), 84, ICE, 0, 0); h.txt("BEST CHAIN", Vector2(64, 166), 22, DIM); h.txt("%d" % int(maxf(j.top, race.get_meta("top", 0.0))), Vector2(64, 200), 30, GOLD if j.top >= race.get_meta("top", 0.0) and j.top > 0.0 else ICE)
	h.txt("CLIPS", Vector2(236, 166), 22, DIM); h.txt(str(clips), Vector2(236, 200), 30, ICE); h.txt("THIS DRIVE", Vector2(330, 166), 22, DIM); h.txt("%d / 100" % int(roundf(j.mean())), Vector2(330, 200), 30, ICE)
func pair(h: Control, race: Node3D, me: RefCounted) -> void:
	var t: RefCounted = race.tandem; var s: Array = race.scores_(); var f: bool = t.leads; h.slab(Rect2(40, 36, 470, 226), DARK); h.rim(Rect2(40, 36, 470, 226), Color(PINK, 0.35)); h.txt("RUN %d OF 2" % (1 if f else 2), Vector2(64, 74), 22, DIM); h.txt("STAY WITH THEM" if f else "SHOW THEM THE WAY", Vector2(486, 74), 22, PINK, 2)
	var had: Array = race.get_meta("had", [0.0, 0.0]); var names := ["YOU", race.guest.name]
	for i in 2: var y := 120.0 + i * 54.0; h.txt(names[i], Vector2(64, y), 34, ICE); h.edge("%.1f" % s[i], Vector2(486, y + 4), 46, GOLD if had[i] + s[i] >= had[1 - i] + s[1 - i] else ICE, 2, 0); if not f: h.txt("%.1f +" % had[i], Vector2(368, y), 26, DIM, 2)
	h.txt("CLOSE" if f else "THEY ARE", Vector2(64, 236), 22, DIM); for i in 14: h.slab(Rect2(180 + i * 22, 218, 18, 20), (GREEN if i < 5 else GOLD if i < 11 else PINK) if t.closeness > (i + 0.05) / 14.0 else Color(1, 1, 1, 0.12))
	var g: float = race.road.gap(me.s, race.guest.s); if f and g > 34.0 and race.go > 3.0 and not me.done: h.txt("%d m behind" % int(g), Vector2(h.w * 0.5, 160), 28, RED, 1)
# ---- pages
func locals_(h: Control, all: Array) -> void:
	for i in all.size():
		var r: Rect2 = all[i]; var w: Dictionary = Tandem.LOCALS[i]; var on: bool = i == h.ring.menu.at; h.plate(r, on); var p := Kit.picture("local_" + w.id); if p: h.draw_texture_rect(p, Rect2(r.position + Vector2(10, 10), Vector2(r.size.x - 20, 210)), false, Color.WHITE if on else Color(0.62, 0.64, 0.70))
		h.edge(w.name, r.position + Vector2(22, 284), 46, ICE, 0, 0); h.txt(Menu.NAMES[w.car], r.position + Vector2(24, 318), 24, DIM); for k in 5: h.slab(Rect2(r.position + Vector2(24 + k * 26, 336), Vector2(20, 10)), PINK if k <= i else Color(1, 1, 1, 0.15))
		h.flow(w.line, r.position + Vector2(24, 392), r.size.x - 44, 24, ICE if on else DIM, 4); var b: float = h.ring.beat.get(w.id, -999.0); h.txt("%+.1f POINTS" % b if b > -900.0 else w.hint, r.position + Vector2(24, 552), 22, GOLD if b > 0.0 else DIM)
func bends_page(h: Control) -> void:
	if h.ring.pass_bends.is_empty(): return
	var x: float = h.w * 0.5 - 780.0; var b: Array = h.ring.pass_bends; var sum := 0
	for i in b.size():
		var e: Dictionary = b[i]; var q: int = h.ring.slid.get(e.n, 0); sum += q; var r := Rect2(x + (i % 10) * 156.0, 236 + (i / 10) * 160.0, 146, 148); h.slab(r, Color(0.020, 0.024, 0.034, 0.93)); h.rim(r, Color(grade(q), 0.8) if q > 0 else Color(1, 1, 1, 0.10)); h.txt(str(e.n), r.position + Vector2(16, 34), 24, DIM); h.txt(Drift.shape(e) + ("  R" if e.way > 0.0 else "  L"), r.position + Vector2(73, 132), 17, DIM, 1); h.edge(str(q) if q > 0 else "-", r.position + Vector2(73, 98), 60, grade(q), 1, 0)
	h.txt("MOUNTAIN  %d / %d" % [sum, b.size() * 100], Vector2(x + 1560, 960), 40, GOLD, 2, Kit.big())
func done(h: Control, race: Node3D, x: float) -> void:
	var o: Dictionary = h.ring.duel; var a: Array = o.sums; var won: bool = a[0] > a[1]; h.edge("YOU TAKE IT" if won else race.guest.name + " TAKES IT", Vector2(x, 150), 110, GOLD if won else ICE, 0, 0); h.txt("The mountain decides by %.1f points" % absf(a[0] - a[1]), Vector2(x + 4, 206), 32, DIM)
	for i in 2:
		var y := 280.0 + i * 170.0; var mine := i == 0; h.slab(Rect2(x, y, 1560, 150), Color(RED, 0.82) if mine else Color(DARK, 0.85)); h.edge("YOU" if mine else race.guest.name, Vector2(x + 40, y + 98), 70, ICE, 0, 0); for k in 2: h.txt((["FOLLOWING", "LEADING"] if mine else ["LEADING", "FOLLOWING"])[k], Vector2(x + 760 + k * 260, y + 46), 22, ICE if mine else DIM, 1); h.edge("%.1f" % o.runs[k][i], Vector2(x + 760 + k * 260, y + 114), 62, ICE, 1, 0)
		h.edge("%.1f" % a[i], Vector2(x + 1510, y + 110), 96, GOLD if a[i] >= a[1 - i] else ICE, 2, 0)
	h.txt("Following is worth points for staying close, for the same angle at the same moment, and for not touching.", Vector2(x + 4, 690), 27, DIM, 0, Kit.plain()); h.txt("Leading is judged bend by bend, like in practice: angle, speed, the clip point, one clean slide.", Vector2(x + 4, 728), 27, DIM, 0, Kit.plain())
