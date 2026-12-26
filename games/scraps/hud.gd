extends Control
# Everything flat on the screen, cut from felt and sewn on. Drawn for a height of 1080 and scaled.
const Signs := preload("res://signs.gd")
const Kit := preload("kit.gd"); const Doll := preload("doll.gd"); const Tiles := preload("tiles.gd"); const Games := preload("games.gd"); const Pads := preload("pads.gd")
const INK := Color("33263a"); const PAPER := Color("fff6e4"); const HOT := Color("ff5d5d"); const GOLD := Color("ffc53d"); const TEAL := Color("35b8a0"); const PLUM := Color("7a5cff")
const THEMES := {"meadow": ["6cc04a", "8a5a3c", "8fd3f7"], "canyon": ["f0a04b", "a8553a", "ffd9a0"], "night": ["6f63c9", "3a3560", "2b2856"], "snow": ["f4f8ff", "6f8db5", "a9c8ee"], "": ["d9cfbd", "c9bda8", "efe6d6"]}
var ring: Node; var k := 1.0; var w := 1920.0; var clock := 0.0; var call_ := {text = "", sub = "", age = 9.0}; var note := ""; var note_age := 9.0; var slide := 0.0; var pop := 0.0; var skins := {}; var flat := Transform2D.IDENTITY
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func shout(text: String, sub := "") -> void: call_ = {text = text, sub = sub, age = 0.0}
func tell(text: String) -> void: note = text; note_age = 0.0
func tick(dt: float) -> void: size = get_viewport_rect().size; position = Vector2.ZERO; k = maxf(0.01, minf(size.y / 1080.0, size.x / 1660.0)); w = size.x / k; clock += dt; call_.age += dt; note_age += dt; slide = minf(1.0, slide + dt * 5.0); pop = maxf(0.0, pop - dt * 4.0); queue_redraw()
# ---- cloth and letters
func txt(s: String, p: Vector2, sz: int, c: Color, align := 0, f: Font = null) -> void:
	f = Kit.bold() if f == null else f; if align > 0: p.x -= f.get_string_size(s, 0, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func out(s: String, p: Vector2, sz: int, c: Color, align := 0, edge := 12) -> void:
	var f := Kit.bold(); if align > 0: p.x -= f.get_string_size(s, 0, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string_outline(f, p + Vector2(0, sz * 0.05), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, edge, Color(INK, c.a)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func flow(s: String, p: Vector2, wide: float, sz: int, c: Color, align := 1) -> void: draw_multiline_string(Kit.plain(), p, s, [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER][align], wide, sz, 4, c)
func fit(s: String, wide: float, sz: int) -> int:
	while sz > 14 and Kit.bold().get_string_size(s, 0, -1, sz).x > wide: sz -= 1
	return sz
func skin(c: Color, r: int) -> StyleBoxFlat:
	var key := "%s%d" % [c.to_html(), r]; if not skins.has(key): var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(r); b.corner_detail = 6; b.anti_aliasing_size = 0.8; skins[key] = b
	return skins[key]
func patch(r: Rect2, c: Color, thread := Color(1, 1, 1, 0.75), round_ := 22, lift := 6.0) -> void:
	if lift > 0.0: draw_style_box(skin(Color(INK, 0.32), round_), Rect2(r.position + Vector2(0, lift), r.size))
	draw_style_box(skin(c, round_), r); if thread.a <= 0.0: return
	var q := r.grow(-9.0); var e := float(round_) * 0.6; for l: Array in [[Vector2(q.position.x + e, q.position.y), Vector2(q.end.x - e, q.position.y)], [Vector2(q.end.x, q.position.y + e), Vector2(q.end.x, q.end.y - e)], [Vector2(q.end.x - e, q.end.y), Vector2(q.position.x + e, q.end.y)], [Vector2(q.position.x, q.end.y - e), Vector2(q.position.x, q.position.y + e)]]: draw_dashed_line(l[0], l[1], thread, 3.0, 11.0)
func icon(key: String, c: Vector2, s: float, m := Color.WHITE) -> void: if ring.icons.tex: draw_texture_rect_region(ring.icons.tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), ring.icons.rect(key), m)
func tone(i: int) -> Color: return Color(Doll.TONES[ring.seats[i].look.tone]) if i < ring.seats.size() else PLUM
# Turns what comes next around the middle of r.
func tip(r: Rect2, a: float, big := 1.0) -> void: var c := r.get_center(); draw_set_transform_matrix(Transform2D(a, Vector2(k, k) * big, 0.0, c * k) * Transform2D(0.0, -c))
func level() -> void: draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
func _draw() -> void:
	if ring == null or size.y < 10: return
	level(); if ring.mode == "off": return
	match ring.mode:
		"game": field()
		"maker": bench()
		"board": table()
		"over": draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.35)); done()
		"podium": podium()
		"pause": draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.55)); page()
		"menu": page()
	if call_.age < 2.4 and ring.mode in ["game", "board", "maker"]: banner()
	if note_age < 2.6: var a := minf(1.0, (2.6 - note_age) * 3.0); var wide := Kit.bold().get_string_size(note, 0, -1, 30).x + 80.0; patch(Rect2(w * 0.5 - wide * 0.5, 984, wide, 66), Color(INK, a), Color(1, 1, 1, 0.4 * a), 20, 0.0); txt(note, Vector2(w * 0.5, 1027), 30, Color(PAPER, a), 1)
	if ring.wipe > 0.0: curtain(ring.wipe)
func curtain(u: float) -> void:
	# Two sheets of cloth close over the picture and open again.
	var a := minf(1.0, u) * w * 0.52; for s: int in [0, 1]: var x := 0.0 if s == 0 else w - a; draw_rect(Rect2(x, 0, a, 1600), HOT); draw_dashed_line(Vector2(a - 22 if s == 0 else w - a + 22, 0), Vector2(a - 22 if s == 0 else w - a + 22, 1080), PAPER, 5.0, 20.0)
func banner() -> void:
	var t: float = call_.age; var s := minf(1.0, t * 5.0); s = 1.0 + 0.25 * sin(s * PI) if s < 1.0 else 1.0; var a := clampf((2.4 - t) * 3.0, 0.0, 1.0); var sz := 110 if call_.text.length() < 14 else 84; var wide := maxf(Kit.bold().get_string_size(call_.text, 0, -1, sz).x, Kit.plain().get_string_size(call_.sub, 0, -1, 32).x) + 130.0; var r := Rect2(w * 0.5 - wide * 0.5, 250, wide, 190 if call_.sub != "" else 150)
	tip(r, -0.02, s * clampf(t * 8.0, 0.0, 1.0)); patch(r, Color(HOT, a), Color(PAPER, a)); txt(call_.text, Vector2(w * 0.5, 368), sz, Color(PAPER, a), 1); if call_.sub != "": txt(call_.sub, Vector2(w * 0.5, 414), 32, Color(PAPER, a), 1, Kit.plain())
	level()
# ---- in a level
func field() -> void:
	var s: Variant = ring.stage; if s.rule: small(); return
	patch(Rect2(36, 30, 210, 80), PAPER, Color(INK, 0.25)); icon("o", Vector2(80, 70), 62.0 * (1.0 + 0.2 * pop)); txt(str(s.buttons), Vector2(122, 87), 48, INK)
	for i in s.golds.size(): icon("O", Vector2(300 + i * 76, 70), 74, Color.WHITE if s.got[i] else Color(0.12, 0.1, 0.16, 0.35))
	var keys := 0; for a: Variant in s.pals: keys += a.keys
	for i in keys: icon("k", Vector2(560 + i * 50, 70), 66)
	patch(Rect2(w - 206, 30, 170, 64), PAPER, Color(INK, 0.25)); txt(ring.clocked(s.time), Vector2(w - 121, 76), 38, INK, 1)
	for a: Variant in s.pals:
		var x = 90.0 + a.seat * 120.0; var on: bool = a.alive() or a.state == "won"; draw_circle(Vector2(x, 1000), 44, Color(INK, 0.35)); draw_circle(Vector2(x, 995), 42, tone(a.seat).lerp(PAPER, 0.55) if on else Color(0.6, 0.6, 0.65, 0.8)); icon("seat%d" % a.seat, Vector2(x, 990), 92, Color.WHITE if on else Color(1, 1, 1, 0.4)); if a.power > 0: icon("!" if a.power == 1 else "yarn_", Vector2(x + 36, 1026), 44)
	tags(s)
# Whose doll is whose, once there are two.
func tags(s: Variant) -> void:
	if s.pals.size() < 2 or ring.show_.cam == null: return
	for a: Variant in s.pals:
		if a.state == "gone" or s.rule and s.rule.id == "hot" and s.rule.bomb == a.seat: continue
		var q: Vector2 = ring.show_.cam.unproject_position(Vector3(a.p.x, a.p.y + (1.35 if a.state != "bubble" else 1.6), 0.0)) / k; if q.x < -20 or q.x > w + 20: continue
		var c := tone(a.seat); draw_colored_polygon(PackedVector2Array([q + Vector2(-11, -12), q + Vector2(11, -12), q + Vector2(0, 3)]), INK); draw_colored_polygon(PackedVector2Array([q + Vector2(-7, -10), q + Vector2(7, -10), q + Vector2(0, -1)]), c); out(("C" if ring.seats[a.seat].cpu else "") + str(a.seat + 1), q + Vector2(0, -16), 24, c.lerp(PAPER, 0.5), 1, 8)
func small() -> void:
	var s: Variant = ring.stage; var g: Variant = s.rule; var n: int = s.pals.size(); tags(s); var wide := n * 250.0; patch(Rect2(w * 0.5 - 70, 24, 140, 92), HOT if g.left < 6.0 else PAPER, Color(INK, 0.25)); txt(g.text(), Vector2(w * 0.5, 92), 62, PAPER if g.left < 6.0 else INK, 1)
	for i in n: var r := Rect2(w * 0.5 - wide * 0.5 + i * 250 + 10, 966, 230, 88); var off: bool = i in g.out; patch(r, tone(i).lerp(Color("9a94a0"), 0.8 if off else 0.0), Color(1, 1, 1, 0.6)); icon("seat%d" % i, r.position + Vector2(48, 36), 96, Color.WHITE if not off else Color(1, 1, 1, 0.45)); txt(g.shown(i), r.position + Vector2(154, 60), 42, PAPER, 1)
	if g.wait > 0.0:
		var r := Rect2(w * 0.5 - 520, 330, 1040, 250); patch(r, PLUM); txt(Games.of(g.id)[1], Vector2(w * 0.5, 424), 78, PAPER, 1); txt(Games.of(g.id)[2], Vector2(w * 0.5, 480), 32, PAPER, 1, Kit.plain()); txt(str(ceili(g.wait)) if g.wait > 0.2 else "GO!", Vector2(w * 0.5, 556), 62, GOLD, 1)
	if g.over: out("TIME!" if g.left <= 0.0 else "FINISHED!", Vector2(w * 0.5, 480), 150, GOLD, 1, 26)
func done() -> void:
	var s: Variant = ring.stage; var r := Rect2(w * 0.5 - 480, 150, 960, 530); patch(r, PAPER, Color(INK, 0.3), 34); txt("DONE!", Vector2(w * 0.5, 262), 92, HOT, 1); txt(s.data.name, Vector2(w * 0.5, 312), 36, Color(INK, 0.7), 1, Kit.plain())
	for i in s.golds.size(): var u := clampf(ring.since * 2.2 - i * 0.5, 0.0, 1.0); icon("O", Vector2(w * 0.5 + (i - (s.golds.size() - 1) * 0.5) * 170, 410), 150.0 * (1.0 + 0.4 * sin(u * PI)) if s.got[i] else 130.0, Color.WHITE if s.got[i] else Color(0.12, 0.1, 0.16, 0.25))
	var all: Array = [["Time", ring.clocked(ring.took)], ["Buttons", str(s.buttons)], ["Popped", str(s.pops)]]; for i in 3: txt(all[i][1], Vector2(w * 0.5 + (i - 1) * 280, 560), 54, INK, 1); txt(all[i][0], Vector2(w * 0.5 + (i - 1) * 280, 598), 28, Color(INK, 0.6), 1, Kit.plain())
	if ring.record != "": txt(ring.record, Vector2(w * 0.5, 650), 30, TEAL, 1)
	rows_()
# ---- the board
func table() -> void:
	var p: Variant = ring.party; var n: int = p.men.size(); patch(Rect2(w * 0.5 - 150, 24, 300, 66), PAPER, Color(INK, 0.25)); txt("Round %d of %d" % [p.round_, p.rounds], Vector2(w * 0.5, 70), 36, INK, 1)
	for i in n:
		var m: Dictionary = p.men[i]; var me: bool = i == p.now and p.state in ["roll", "rolled", "walk", "land", "offer", "bought"]; var r := Rect2(30 if i % 2 == 0 else w - 350, 30 if i < 2 else 914, 320, 136); if me: r = r.grow(8.0 + 3.0 * sin(clock * 5.0))
		patch(r, tone(i), Color(1, 1, 1, 0.7)); icon("seat%d" % i, r.position + Vector2(62, 62), 128); txt(["1st", "2nd", "3rd", "4th"][p.place(i)], Vector2(r.end.x - 22, r.end.y - 22), 30, PAPER, 2); icon("spool", r.position + Vector2(154, 44), 62); txt(str(m.spools), r.position + Vector2(190, 60), 44, PAPER); icon("o", r.position + Vector2(154, 98), 50); txt(str(m.buttons), r.position + Vector2(190, 114), 44, PAPER); txt("CPU" if ring.seats[i].cpu else "P%d" % (i + 1), Vector2(r.end.x - 22, r.position.y + 42), 28, Color(PAPER, 0.8), 2)
	var c := Vector2(w * 0.5, 0)
	match p.state:
		"intro": big("LET'S PLAY!", "Whoever has the most golden spools at the end wins")
		"roll": strip_("Player %d" % (p.now + 1) if not ring.seats[p.now].cpu else "Computer %d" % (p.now + 1), "Press jump to roll" if not ring.seats[p.now].cpu else "is rolling")
		"rolled": out(str(p.die), Vector2(c.x, 400), 220, GOLD, 1, 30)
		"walk": if p.left > 0: out(str(p.left), Vector2(c.x, 260), 130, PAPER, 1, 22)
		"land": strip_(p.line, p.sub)
		"offer":
			patch(Rect2(c.x - 420, 700, 840, 250), PLUM); icon("spool", Vector2(c.x - 320, 790), 150); txt("A golden spool for %d buttons?" % 20, Vector2(c.x + 60, 784), 40, PAPER, 1)
			for i in 2: var on: bool = p.yes == (i == 0); patch(Rect2(c.x - 200 + i * 270, 830, 240, 84), GOLD if on else Color(PAPER, 0.35), Color(INK, 0.4)); txt(["YES", "NO"][i], Vector2(c.x - 80 + i * 270, 886), 44, INK if on else PAPER, 1)
		"bought": big("GOLDEN SPOOL!", "It moves to another place now")
		"wheel":
			draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.4)); txt("SMALL GAME", Vector2(c.x, 230), 76, PAPER, 1); var u: float = p.t / 2.4; var goal := Games.LIST.find(Games.of(p.game)); var on_ := goal if u > 0.86 else posmod(goal - int((1.0 - u / 0.86) * (1.0 - u / 0.86) * 20.0) - 1, 6)
			for i in 6:
				var q: Array = Games.LIST[i]; var r := Rect2(c.x - 720 + (i % 3) * 490, 280 + (i / 3) * 300, 460, 270); if i == on_: r = r.grow(12)
				patch(r, GOLD if i == on_ else PAPER, Color(INK, 0.3)); icon(q[3], r.position + Vector2(r.size.x * 0.5, 96), 150); txt(q[1], Vector2(r.get_center().x, r.end.y - 40), 36, INK, 1)
		"card": var q: Array = Games.of(p.game); draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.4)); patch(Rect2(c.x - 480, 240, 960, 560), PAPER, Color(INK, 0.3), 34); icon(q[3], Vector2(c.x, 420), 280); txt(q[1], Vector2(c.x, 640), 80, HOT, 1); txt(q[2], Vector2(c.x, 710), 32, INK, 1, Kit.plain())
		"pay":
			patch(Rect2(c.x - 420, 220, 840, 570), PAPER, Color(INK, 0.3), 34); txt(Games.of(p.game)[1], Vector2(c.x, 306), 58, HOT, 1); var order := range(n); order.sort_custom(func (a: int, b: int) -> bool: return p.paid[a][0] < p.paid[b][0])
			for j in n: var i: int = order[j]; var y := 350.0 + j * 104; patch(Rect2(c.x - 370, y, 740, 92), tone(i), Color(1, 1, 1, 0.5), 18, 3.0); txt(["1st", "2nd", "3rd", "4th"][p.paid[i][0]], Vector2(c.x - 340, y + 62), 44, PAPER); icon("seat%d" % i, Vector2(c.x - 180, y + 40), 100); icon("o", Vector2(c.x + 210, y + 46), 56); txt("+%d" % p.paid[i][1], Vector2(c.x + 330, y + 62), 46, PAPER, 2)
		"prize": big(p.line, p.sub)
func big(a: String, b: String) -> void: var r := Rect2(w * 0.5 - 620, 240, 1240, 230); tip(r, -0.015); patch(r, HOT); txt(a, Vector2(w * 0.5, 368), fit(a, 1140, 96), PAPER, 1); txt(b, Vector2(w * 0.5, 426), 34, PAPER, 1, Kit.plain()); level()
func strip_(a: String, b: String) -> void: var r := Rect2(w * 0.5 - 420, 770, 840, 140); patch(r, PAPER, Color(INK, 0.3)); txt(a, Vector2(w * 0.5, 834 if b != "" else 858), 54, HOT, 1); if b != "": txt(b, Vector2(w * 0.5, 882), 32, INK, 1, Kit.plain())
func podium() -> void:
	var p: Variant = ring.party; draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.35)); var o: Array = p.rank(); out("PLAYER %d WINS!" % (o[0] + 1) if not ring.seats[o[0]].cpu else "COMPUTER %d WINS!" % (o[0] + 1), Vector2(w * 0.5, 190), 120, GOLD, 1, 24)
	for j in o.size(): var i: int = o[j]; var tall: float = [430.0, 330.0, 250.0, 190.0][j]; var x = w * 0.5 + [-150.0, -430.0, 150.0, 430.0][j] - 130.0; tall *= smoothstep(0.0, 1.0, clampf(ring.since * 1.4 - (o.size() - 1 - j) * 0.35, 0.0, 1.0)); patch(Rect2(x, 930 - tall, 260, tall), tone(i)); icon("seat%d" % i, Vector2(x + 130, 930 - tall - 84), 220); if tall > 150: txt(["1st", "2nd", "3rd", "4th"][j], Vector2(x + 130, 930 - tall + 66), 54, PAPER, 1); icon("spool", Vector2(x + 56, 930 - 58), 62); txt(str(p.men[i].spools), Vector2(x + 86, 930 - 42), 42, PAPER); icon("o", Vector2(x + 160, 930 - 58), 48); txt(str(p.men[i].buttons), Vector2(x + 186, 930 - 42), 42, PAPER)
	rows_()
# ---- building
func bar() -> Array:
	# [rect, what, value] for the mouse, and for drawing.
	var m: Variant = ring.maker; var o: Array = []; for i in 5: o.append([Rect2(w * 0.5 - 610 + i * 200, 896, 190, 50), "tab", i])
	var l: Array = m.items(m.tab()); var each := minf(104.0, (w - 120.0) / l.size()); for i in l.size(): o.append([Rect2(w * 0.5 - l.size() * each * 0.5 + i * each, 956, each - 8.0, 96), "item", l[i]])
	o.append([Rect2(w * 0.5 + 400, 896, 210, 50), "all", null]); return o
func bench() -> void:
	var m: Variant = ring.maker; var cam: Camera3D = ring.show_.cam; var at := func (x: float, y: float) -> Vector2: return cam.unproject_position(Vector3(x, y, 0.62)) / k
	var x0 := maxi(0, floori(m.eye.x - m.span * 0.56)); var x1 := mini(m.w(), ceili(m.eye.x + m.span * 0.56)); var tall: float = m.span / m.stage.aspect; var y0 := maxi(0, floori(m.eye.y - tall * 0.6)); var y1 := mini(m.h(), ceili(m.eye.y + tall * 0.6)); var faint := Color(1, 1, 1, 0.16)
	for x in range(x0, x1 + 1): draw_line(at.call(x, y0), at.call(x, y1), faint if x % 5 else Color(1, 1, 1, 0.34), 1.5)
	for y in range(y0, y1 + 1): draw_line(at.call(x0, y), at.call(x1, y), faint if y % 5 else Color(1, 1, 1, 0.34), 1.5)
	var a: Vector2 = at.call(m.cur.x, m.cur.y + 1); var b: Vector2 = at.call(m.cur.x + 1, m.cur.y); var r := Rect2(a, b - a)
	if m.hand.begins_with("st"): var c := r.get_center(); var s: float = r.size.x * m.st.size; draw_set_transform(c * k, -m.st.turn, Vector2(k, k)); icon(m.hand, Vector2.ZERO, s * 1.2, Color(1, 1, 1, 0.75)); level()
	else: icon(m.hand, r.get_center(), r.size.x * 1.1, Color(1, 1, 1, 0.7))
	draw_rect(r.grow(5), INK, false, 9.0); draw_rect(r.grow(4), GOLD, false, 5.0)
	patch(Rect2(30, 26, 470, 84), PAPER, Color(INK, 0.25)); txt(m.data.name, Vector2(58, 80), fit(m.data.name, 290, 40), INK); txt("" if m.saved else "not saved", Vector2(480, 78), 24, HOT, 2)
	var pad: bool = ring.lately_pad; var help := Signs.say("A  put down    X  rub out    B  undo    Y  everything    L1 R1  next    Start  menu") if pad else "Left mouse or Space  put down    Right mouse or X  rub out    Z  undo    Tab  everything    T  try it    Esc  menu"; if m.hand.begins_with("st"): help = Signs.say("A  put down    X  rub out    L2 R2  size    L1 R1  turn    Y  everything and colours") if pad else "Wheel  size    Q E  turn    Tab  everything and colours    Right mouse  rub out"
	var hw := Kit.plain().get_string_size(help, 0, -1, 24).x + 60.0; patch(Rect2(30, 122, hw, 54), Color(INK, 0.8), Color(1, 1, 1, 0.25), 18, 0.0); txt(help, Vector2(60, 157), 24, PAPER, 0, Kit.plain())
	for q: Array in bar():
		match q[1]:
			"tab": var on: bool = m.tab() == q[2]; patch(q[0], HOT if on else Color(INK, 0.8), Color(1, 1, 1, 0.4 if on else 0.15), 16, 0.0); txt(m.TABS[q[2]][1], q[0].get_center() + Vector2(0, 9), 26, PAPER, 1)
			"all": patch(q[0], TEAL, Color(1, 1, 1, 0.4), 16, 0.0); txt("EVERYTHING", q[0].get_center() + Vector2(0, 9), 26, PAPER, 1)
			"item": var on: bool = m.hand == q[2]; patch(q[0].grow(5) if on else q[0], GOLD if on else PAPER, Color(INK, 0.3), 18, 4.0); icon(q[2], q[0].get_center(), 88)
	var n: Array = m.name_(); out(n[0], Vector2(40, 874), 38, PAPER, 0, 10); out(n[1] if m.note_t <= 0.0 else m.note, Vector2(40, 1072) if false else Vector2(40 + Kit.bold().get_string_size(n[0], 0, -1, 38).x + 24, 872), 26, GOLD if m.note_t > 0.0 else PAPER, 0, 8)
	txt("%d, %d" % [int(m.cur.x) + 1, int(m.cur.y) + 1], Vector2(w - 40, 872), 28, PAPER, 2)
# ---- pages
func logo(p: Vector2, sz: float) -> void:
	var cols := ["ff5d5d", "ffc53d", "35b8a0", "7a5cff", "ff8a3c", "3fa7f0"]
	for i in 6: var r := Rect2(p.x + i * sz * 0.86, p.y - sz * 0.70, sz * 0.82, sz * 0.92); tip(r, [-0.07, 0.05, -0.03, 0.06, -0.05, 0.04][i] + 0.015 * sin(clock * 1.7 + i), 1.0); patch(r, Color(cols[i]), Color(1, 1, 1, 0.8), 20, 8.0); txt("SCRAPS"[i], Vector2(r.get_center().x, r.end.y - sz * 0.20), int(sz * 0.76), PAPER, 1)
	level()
const CLOTHS := ["ff5d5d", "35b8a0", "7a5cff", "ff8a3c", "3fa7f0", "d8589f", "6cb043", "ff5d5d", "35b8a0"]
const QUILT := {"worlds": ["3fa7f0", "O", "dots"], "rounds": ["ff5d5d", "spool", "stripes"], "minis": ["35b8a0", "bomb", "checks"], "mine": ["7a5cff", "B", "stars"]}
# Pictures sewn with thread, each a few strokes from -1 to 1.
const SEWN := {
	"move": [[-1, 0, 1, 0], [-0.6, -0.4, -1, 0, -0.6, 0.4], [0.6, -0.4, 1, 0, 0.6, 0.4]], "jump": [[0, 1, 0, -1], [-0.55, -0.45, 0, -1, 0.55, -0.45]],
	"hover": [[-1, 0.6, -0.5, 0.3, 0, 0.6, 0.5, 0.3, 1, 0.6], [-1, 1, -0.5, 0.7, 0, 1, 0.5, 0.7, 1, 1], [0, 0.1, 0, -1], [-0.45, -0.55, 0, -1, 0.45, -0.55]],
	"wall": [[-0.9, -1, -0.9, 1], [-0.65, 0.7, 0.8, -0.5], [0.2, -0.65, 0.8, -0.5, 0.65, 0.1]], "pound": [[0, -1, 0, 0.5], [-0.55, 0, 0, 0.5, 0.55, 0], [-1, 0.95, 1, 0.95]],
	"duck": [[-0.7, -0.9, 0, -0.25, 0.7, -0.9], [-0.7, -0.15, 0, 0.5, 0.7, -0.15], [-1, 0.95, 1, 0.95]], "lift": [[-0.5, -1, 0.5, -1, 0.5, -0.1, -0.5, -0.1, -0.5, -1], [-0.85, 0.95, -0.85, 0.2, 0.85, 0.2, 0.85, 0.95]],
	"up": [[-0.7, -0.2, 0, -0.9, 0.7, -0.2], [-0.7, 0.5, 0, -0.2, 0.7, 0.5]], "pause": [[-0.4, -0.8, -0.4, 0.8], [0.4, -0.8, 0.4, 0.8]]}
func sewn(key: String, c: Vector2, s: float, col: Color) -> void:
	for l: Array in SEWN[key]:
		for i in range(0, l.size() - 2, 2):
			var a := c + Vector2(l[i], l[i + 1]) * s; var b := c + Vector2(l[i + 2], l[i + 3]) * s; draw_line(a, b, Color(INK, 0.30), 15.0); draw_line(a, b, col, 8.0); draw_circle(a, 4.0, col); draw_circle(b, 4.0, col)
# Printed cloth: what is on it stays inside the seam.
func print_(r: Rect2, how: String, c: Color) -> void:
	var q := r.grow(-18.0)
	match how:
		"dots":
			for y in range(0, int(q.size.y), 44): for x in range(0, int(q.size.x) - 24, 48): draw_circle(q.position + Vector2(x + (24 if (y / 44) % 2 else 0) + 12, y + 18), 7.0, c)
		"stripes": for x in range(14, int(q.size.x), 46): draw_rect(Rect2(q.position.x + x, q.position.y, 18, q.size.y), c)
		"checks":
			for x in range(0, int(q.size.x) - 30, 64): draw_rect(Rect2(q.position.x + x, q.position.y, 32, q.size.y), Color(c, c.a * 0.6))
			for y in range(0, int(q.size.y) - 30, 64): draw_rect(Rect2(q.position.x, q.position.y + y, q.size.x, 32), Color(c, c.a * 0.6))
		"stars":
			for y in range(0, int(q.size.y), 62): for x in range(0, int(q.size.x) - 30, 72):
				var p := q.position + Vector2(x + (36 if (y / 62) % 2 else 0) + 16, y + 24); draw_line(p - Vector2(10, 0), p + Vector2(10, 0), c, 5.0); draw_line(p - Vector2(0, 10), p + Vector2(0, 10), c, 5.0)
# A real button, held by a cross of thread.
func button(c: Vector2, s: float, col: Color, turn := 0.0, on := false) -> void:
	draw_circle(c + Vector2(0, s * 0.10), s, Color(INK, 0.4)); if on: draw_circle(c, s + 7.0, PAPER)
	draw_circle(c, s, col.darkened(0.22)); draw_circle(c - Vector2(0, s * 0.04), s * 0.95, col); draw_circle(c, s * 0.70, col.darkened(0.16)); draw_circle(c + Vector2(0, s * 0.03), s * 0.66, col.lightened(0.10))
	var h: Array = []; for i in 4: h.append(c + Vector2.from_angle(turn + PI * 0.25 + i * PI * 0.5) * s * 0.30)
	for p: Vector2 in h: draw_circle(p, s * 0.115, Color(INK, 0.85))
	if s > 20.0: draw_line(h[0], h[2], PAPER, s * 0.10); draw_line(h[1], h[3], PAPER, s * 0.10)
func rope(y: float) -> void:
	var l := PackedVector2Array(); for i in 25: var x := w * i / 24.0; l.append(Vector2(x, y + ring.menu.sag(x, w)))
	draw_polyline(l, Color(INK, 0.5), 9.0); draw_polyline(l, Color("e9dcc0"), 5.0)
func peg(p: Vector2) -> void: draw_style_box(skin(Color("8a5f38"), 5), Rect2(p.x - 9, p.y - 18, 18, 52)); draw_style_box(skin(Color("d9a970"), 5), Rect2(p.x - 9, p.y - 20, 12, 50)); draw_line(p + Vector2(-9, 2), p + Vector2(9, 2), Color(INK, 0.55), 4.0)
# Words broken over lines, in the middle of a place.
func words(s: String, c: Vector2, wide: float, sz: int, col: Color) -> void:
	var l: Array = [""]
	for q: String in s.split(" "):
		if l[-1] == "": l[-1] = q
		elif Kit.bold().get_string_size(l[-1] + " " + q, 0, -1, sz).x <= wide: l[-1] += " " + q
		else: l.append(q)
	for i in l.size(): txt(l[i], c + Vector2(0, sz * 0.35 + (i - (l.size() - 1) * 0.5) * sz * 1.08), fit(l[i], wide, sz), col, 1)
func ribbon(s: String, y: float, sz: int) -> void:
	sz = fit(s, w - 340.0, sz); var wide := Kit.bold().get_string_size(s, 0, -1, sz).x + 130.0; var r := Rect2(w * 0.5 - wide * 0.5, y, wide, sz * 1.5); tip(r, -0.012)
	for e: float in [r.position.x - 34.0, r.end.x - 26.0]: draw_style_box(skin(HOT.darkened(0.3), 8), Rect2(e, y + 14, 60, r.size.y))
	patch(r, HOT, Color(1, 1, 1, 0.8), 14); txt(s, Vector2(w * 0.5, y + sz * 1.09), sz, PAPER, 1); level()
func page() -> void:
	var m: Variant = ring.menu; var p: String = m.name(); var t: Array = m.title(); var q: Dictionary = m.rows[m.at] if m.at < m.rows.size() else {}
	if ring.mode == "menu" and not p in ["main", "who"]: lining()
	if p == "main":
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1200, 0), Vector2(1200, 1600), Vector2(0, 1600)]), PackedColorArray([Color(INK, 0.62), Color(INK, 0), Color(INK, 0), Color(INK, 0.62)])); logo(Vector2(100, 190), 150.0)
		var b := Rect2(896, 56, 132, 54); tip(b, 0.10); patch(b, GOLD, Color(INK, 0.35), 14, 4.0); txt("BETA", b.get_center() + Vector2(0, 11), 32, INK, 1); level()
	else:
		if p == "who": fade_top()
		ribbon(t[0], 34.0 if p != "palette" else 20.0, 64 if p != "palette" else 48); if t[1] != "": txt(t[1], Vector2(w * 0.5, 180), 30, Color(PAPER, 0.92), 1, Kit.plain())
	if p == "name": patch(Rect2(w * 0.5 - 600, 230, 1200, 110), PAPER, Color(INK, 0.3)); txt(m.word + ("|" if fmod(clock, 1.0) < 0.5 else ""), Vector2(w * 0.5, 306), 56, INK, 1)
	if p == "who": crowd()
	rows_()
	var hint: String = q.get("hint", "")
	if p == "main" and hint != "": var wide := Kit.plain().get_string_size(hint, 0, -1, 30).x + 70.0; patch(Rect2(96, 946, wide, 66), PAPER, Color(INK, 0.28), 14, 4.0); txt(hint, Vector2(96 + wide * 0.5, 989), 30, INK, 1, Kit.plain())
	if p in ["options", "slot", "make"] and hint != "": txt(hint, Vector2(w * 0.5, 1000), 32, PAPER, 1, Kit.plain())
	if p == "palette": txt("%s   %s" % [q.get("name", "Sticker colour"), hint], Vector2(w * 0.5, 1052), 32, PAPER, 1)
# The inside of the sewing box: quilted cloth behind every page.
func lining() -> void:
	draw_rect(Rect2(0, 0, w, 1600), Color("43305c", 0.93)); var tall := size.y / k
	for i in range(-int(tall / 170.0) - 1, int(w / 170.0) + 2): var x := i * 170.0; draw_dashed_line(Vector2(x, 0), Vector2(x + tall, tall), Color(1, 1, 1, 0.10), 3.0, 15.0); draw_dashed_line(Vector2(x + tall, 0), Vector2(x, tall), Color(1, 1, 1, 0.10), 3.0, 15.0)
func quilt(i: int, q: Dictionary, r: Rect2, on: bool) -> void:
	if i > 3: return sewn_on(i, q, r, on)
	var o: Array = QUILT[q.key]; var c := Color(o[0]); tip(r, 0.012 * sin(clock * 3.0) if on else 0.004 * sin(clock * 1.3 + i), 1.05 if on else 1.0)
	patch(r, c if on else c.darkened(0.10), Color(0, 0, 0, 0), 16, 14.0 if on else 6.0); print_(r, o[2], Color(1, 1, 1, 0.16)); patch(r, Color(0, 0, 0, 0), GOLD if on else Color(1, 1, 1, 0.75), 16, 0.0)
	var a := r.position + Vector2(r.size.x * 0.5, 112); draw_circle(a + Vector2(0, 5), 84, Color(INK, 0.25)); draw_circle(a, 84, PAPER); draw_arc(a, 74, clock * 0.4 if on else 0.0, TAU + (clock * 0.4 if on else 0.0), 40, Color(INK, 0.22), 3.0); icon(o[1], a + Vector2(0, sin(clock * 5.0) * 5.0 if on else 0.0), 146)
	var l := Rect2(r.position.x + 34, r.end.y - 92, r.size.x - 68, 62); patch(l, GOLD if on else PAPER, Color(INK, 0.3), 12, 4.0); txt(q.name, l.get_center() + Vector2(0, 14), 40, INK, 1); level()
func sewn_on(i: int, q: Dictionary, r: Rect2, on: bool) -> void:
	var c := Vector2(r.get_center().x, r.position.y + 68); button(c, 66.0 if on else 58.0, Color(["ff8a3c", "35b8a0", "3fa7f0", "d8589f"][i - 4]), sin(clock * 2.2) * 0.5 if on else 0.15, on)
	var l := Rect2(r.position.x + 4, r.end.y - 48, r.size.x - 8, 46); patch(l, GOLD if on else PAPER, Color(0, 0, 0, 0), 10, 3.0); txt(q.name, l.get_center() + Vector2(0, 11), 30, INK, 1)
func tag(i: int, q: Dictionary, r: Rect2, on: bool) -> void:
	var c := Color(CLOTHS[i % CLOTHS.size()]); var a := 0.030 * sin(clock * 3.2) if on else 0.010 * sin(clock * 1.1 + i * 1.7); tip(r, a, 1.06 if on else 1.0)
	patch(r, c if on else PAPER, Color(1, 1, 1, 0.85) if on else Color(INK, 0.25), 12, 12.0 if on else 6.0)
	if not on: draw_style_box(skin(c, 6), Rect2(r.position.x + 22, r.end.y - 40, r.size.x - 44, 16))
	words(q.name, r.get_center() + Vector2(0, 6 if on else -6), r.size.x - 50, 38, PAPER if on else INK)
	for x: float in [r.position.x + 46, r.end.x - 46]: peg(Vector2(x, r.position.y + 2))
	level()
func answers(q: Dictionary, r: Rect2, on: bool) -> void:
	patch(r, GOLD if on else PAPER, Color(INK, 0.28), 20); txt(q.name, r.position + Vector2(44, 76), fit(q.name, 440, 42), INK); var v: Array = ring.menu.span(q.key)
	if v.is_empty():
		var two: Array = ring.menu.pair(r); var yes: bool = q.value == "ON"
		for i in 2: var have: bool = yes == (i == 1); patch(two[i], TEAL if have else Color(INK, 0.10), Color(1, 1, 1, 0.8) if have else Color(INK, 0.2), 14, 4.0 if have else 0.0); txt(["OFF", "ON"][i], two[i].get_center() + Vector2(0, 13), 38, PAPER if have else Color(INK, 0.55), 1)
		return
	# A measuring tape with a button on it.
	var t: Rect2 = ring.menu.tape(r); var u: float = float(v[3] - v[0]) / float(v[1] - v[0]); draw_style_box(skin(Color("fff0a8") if on else Color("ffe27a"), 6), t.grow_individual(14, 0, 14, 0)); draw_rect(Rect2(t.position, Vector2(t.size.x * u, 9)), HOT)
	for i in 21: draw_line(Vector2(t.position.x + t.size.x * i / 20.0, t.end.y), Vector2(t.position.x + t.size.x * i / 20.0, t.end.y - (20 if i % 2 == 0 else 11)), Color(INK, 0.6), 3.0)
	txt(q.value.trim_suffix("%"), Vector2(t.position.x - 34, r.position.y + 76), 42, INK, 2); button(Vector2(t.position.x + t.size.x * u, t.get_center().y), 34, HOT if on else TEAL, u * 6.0)
func move_card(q: Dictionary, r: Rect2, i: int, on: bool) -> void:
	patch(r, PAPER, Color(INK, 0.25), 18); var c := Color(CLOTHS[i]); var a := Rect2(r.position + Vector2(24, 24), Vector2(122, r.size.y - 48)); draw_style_box(skin(c, 14), a); sewn(q.sewn, a.get_center(), 40.0, PAPER); if on: draw_style_box(edge(GOLD), r)
	var x := a.end.x + 24.0; var wide := r.end.x - x - 22.0; txt(q.name, Vector2(x, r.position.y + 62), fit(q.name, wide, 38), INK); txt(Signs.say(q.pad), Vector2(x, r.position.y + 104), fit(Signs.say(q.pad), wide, 27), Color("d63c3c")); txt(q.board, Vector2(x, r.position.y + 140), fit(q.board, wide, 27), Color("1f8a76"))
	draw_multiline_string(Kit.plain(), Vector2(x, r.position.y + 178), q.hint, HORIZONTAL_ALIGNMENT_LEFT, wide, 24, 3, Color(INK, 0.8))
func crowd() -> void:
	for i in 4:
		var x := w * 0.5 - 610 + i * 310; var r := Rect2(x, 196, 290, 78)
		if i < ring.seats.size(): var s: Dictionary = ring.seats[i]; patch(r, tone(i)); txt("COMPUTER" if s.cpu else "PLAYER %d" % (i + 1), Vector2(x + 145, 234), 32, PAPER, 1); txt(Pads.named(s.dev) if not s.cpu else "Plays by itself", Vector2(x + 145, 260), 20, PAPER, 1, Kit.plain())
		else: patch(r, Color(INK, 0.45), Color(1, 1, 1, 0.35), 22, 0.0); txt("Press jump", Vector2(x + 145, 245), 30, Color(PAPER, 0.8), 1)
func rows_() -> void:
	var m: Variant = ring.menu; var p: String = m.name(); var all: Array = m.rects(w); var drop := (1.0 - slide) * (1.0 - slide)
	if p == "main":
		rope(272.0); draw_dashed_line(Vector2(w - 190, 0), Vector2(w - 190, 1080), PAPER, 5.0, 18.0)
	elif p in ["pause", "leave", "slot", "sure", "drop", "make", "over"]:
		var per: int = m.in_line(all.size()); var at: Array = [0] if all.size() <= per else [0, per]
		for i: int in at: rope(all[i].position.y - m.sag(all[i].get_center().x, w) + drop * 30.0)
	for i in all.size():
		var q: Dictionary = m.rows[i]; var r: Rect2 = all[i]; var on: bool = i == m.at and p != "who"; r.position.y += (1.0 - slide) * (1.0 - slide) * (30.0 + i * 6.0); if on and not p in ["main", "pause", "leave", "slot", "sure", "drop", "make", "over", "guide"]: r = r.grow(6.0)
		match p:
			"worlds": card(r, q, on); var got: Array = ring.gold[q.n]; out(str(q.n + 1), r.position + Vector2(r.size.x * 0.5, 148), 116, PAPER, 1, 16); txt(q.name, Vector2(r.get_center().x, r.position.y + 238), fit(q.name, r.size.x - 36, 32), INK, 1); for g in 3: icon("O", Vector2(r.get_center().x + (g - 1) * 62, r.end.y - 44), 60, Color.WHITE if got[g] else Color(0.12, 0.1, 0.16, 0.22)); if ring.best[q.n] > 0.0: txt(ring.clocked(ring.best[q.n]), r.position + Vector2(r.size.x - 20, 40), 26, PAPER, 2)
			"minis": patch(r, GOLD if on else PAPER, Color(INK, 0.3), 28); icon(q.icon, r.position + Vector2(r.size.x * 0.5, 104), 180); txt(q.name, Vector2(r.get_center().x, r.position.y + 226), fit(q.name, 420, 40), INK, 1); flow(q.hint, Vector2(r.position.x + 26, r.position.y + 266), r.size.x - 52, 25, Color(INK, 0.8))
			"rounds": patch(r, GOLD if on else PAPER, Color(INK, 0.3), 28); txt(str(q.n), Vector2(r.get_center().x, r.position.y + 210), 190, HOT, 1); txt("ROUNDS", Vector2(r.get_center().x, r.position.y + 270), 40, INK, 1); txt(q.hint, Vector2(r.get_center().x, r.position.y + 340), 30, Color(INK, 0.75), 1, Kit.plain())
			"mine": card(r, q, on); txt(q.name if not q.empty else "+", Vector2(r.get_center().x, r.position.y + (194 if not q.empty else 116)), fit(q.name, r.size.x - 40, 30) if not q.empty else 110, INK if not q.empty else Color(INK, 0.5), 1); if q.empty: txt("New level", Vector2(r.get_center().x, r.position.y + 194), 28, Color(INK, 0.6), 1)
			"theme": card(r, q, on); txt(q.name, Vector2(r.get_center().x, r.end.y - 34), 34, INK, 1)
			"palette":
				if q.key == "tone":
					patch(r, Color(ring.TONES[q.n]), Color(INK, 0.4), 16, 3.0); if on or ring.maker.st.tone == q.n: draw_style_box(edge(GOLD if on else PAPER), r.grow(3))
				else: patch(r, GOLD if on else PAPER, Color(INK, 0.25), 18, 4.0); icon(q.icon, r.get_center(), 96)
				if i == 0 or m.rows[i - 1].group != q.group: txt((ring.maker.TABS + [["", "COLOUR"]])[q.group][1], Vector2(r.position.x - 26, r.get_center().y + 10), 30, PAPER, 2)
			"who": person(i, q, r)
			"name": patch(r, GOLD if on else PAPER, Color(INK, 0.3), 18, 4.0); txt(q.name, r.get_center() + Vector2(0, 15), 44 if i < 40 else 36, INK, 1)
			"main": quilt(i, q, r, on)
			"pause", "leave", "slot", "sure", "drop", "make", "over": tag(i, q, r, on)
			"guide": move_card(q, r, i, on)
			_:
				if q.get("turns", false): answers(q, r, on)
				else: patch(r, HOT if on else PAPER, Color(1, 1, 1, 0.8) if on else Color(INK, 0.22)); txt(q.name, r.get_center() + Vector2(0, 13), 38, PAPER if on else INK, 1)
	if p == "main": for x: float in [140, 522, 616, 998]: peg(Vector2(x, 300 + drop * 32.0))
func fade_top() -> void: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, 420), Vector2(0, 420)]), PackedColorArray([Color(INK, 0.75), Color(INK, 0.75), Color(INK, 0), Color(INK, 0)]))
func edge(c: Color) -> StyleBoxFlat: var b: StyleBoxFlat = skin(Color(c, 0.0), 18).duplicate(); b.set_border_width_all(6); b.border_color = c; b.draw_center = false; return b
func card(r: Rect2, q: Dictionary, on: bool) -> void:
	var c: Array = THEMES[q.theme]; patch(r, GOLD if on else PAPER, Color(INK, 0.3), 28); var s := Rect2(r.position + Vector2(18, 18), Vector2(r.size.x - 36, r.size.y * (0.54 if ring.menu.name() != "theme" else 0.70))); draw_style_box(skin(Color(c[2]), 16), s)
	var h := s.size.y * 0.30; draw_style_box(skin(Color(c[1]), 14), Rect2(s.position.x, s.end.y - h, s.size.x, h)); draw_style_box(skin(Color(c[0]), 10), Rect2(s.position.x, s.end.y - h - 6, s.size.x, h * 0.42)); if q.theme != "": draw_dashed_line(Vector2(s.position.x + 10, s.end.y - h * 0.5), Vector2(s.end.x - 10, s.end.y - h * 0.5), PAPER, 3.0, 9.0)
func person(i: int, q: Dictionary, r: Rect2) -> void:
	match q.key:
		"kind": patch(r, PAPER, Color(INK, 0.22), 20, 4.0); icon(q.icon, r.position + Vector2(66, 62), 124); txt(q.name, r.position + Vector2(134, 58), 36, INK); draw_multiline_string(Kit.plain(), r.position + Vector2(134, 84), q.hint, HORIZONTAL_ALIGNMENT_LEFT, 146, 17, 3, Color(INK, 0.7))
		"tone": patch(r, Color(Doll.TONES[q.n]), Color(1, 1, 1, 0.5), 18, 4.0)
		"hat": patch(r, PAPER, Color(INK, 0.22), 18, 4.0); icon(q.icon, r.get_center(), 92)
		_: patch(r, HOT if q.key == "done" else TEAL, Color(1, 1, 1, 0.5), 18, 4.0); txt(q.name, r.get_center() + Vector2(0, 12), 34, PAPER, 1)
	# What each one has, and where each one points.
	for j in ring.seats.size(): var s: Dictionary = ring.seats[j]; if q.key in ["kind", "tone", "hat"] and s.look[q.key] == q.n: draw_circle(r.position + Vector2(16 + j * 24, 14), 13, INK); draw_circle(r.position + Vector2(16 + j * 24, 14), 10, tone(j)); txt(str(j + 1), r.position + Vector2(16 + j * 24, 20), 16, PAPER, 1)
	var c := 0; for d: int in ring.curs: if ring.curs[d] == i: var j: int = ring.seat_of(d); if j >= 0: draw_style_box(edge(INK), r.grow(9 + c * 6)); draw_style_box(edge(tone(j).lerp(PAPER, 0.25)), r.grow(6 + c * 6)); var z := Vector2(r.end.x - 6 - c * 40, r.position.y - 2); draw_circle(z, 20, INK); draw_circle(z, 17, tone(j)); txt(str(j + 1), z + Vector2(0, 9), 26, PAPER, 1); c += 1
