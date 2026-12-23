extends Control
# Everything flat: percents, stocks, the clock, words over the fighters, the
# menus and the training sheet. Knows nothing about rules; ring.gd fills it.
const F = preload("fighter.gd")
const Kit = preload("kit.gd")
const SEATS := [Color("ff5a5f"), Color("4aa8ff"), Color("ffd23f"), Color("54d98c")]
const INK := Color("10122b")
const PAPER := Color("f6f4ff")
const HOT := Color("ffcf3f")
var ring
var shaken := [0.0, 0.0, 0.0, 0.0]
var words: Array = []         # {text, seat, age}
var banner := ""
var banner_age := 0
var hits: Array = []          # [Rect2, row] for the mouse
var t := 0.0

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func say(text: String, seat: int):
	for w in words:
		if w.seat == seat: w.lift += 24.0
	words.append({text = text, seat = seat, age = 0, lift = 0.0})
	if words.size() > 10: words.pop_front()

func shout(text: String):
	banner = text
	banner_age = 0

func tick():
	t += 1.0 / 60.0
	banner_age += 1
	for w in words: w.age += 1
	words = words.filter(func (w): return w.age < 55)
	for i in 4: shaken[i] = maxf(0.0, shaken[i] - 0.06)
	queue_redraw()

# ---- Tools -----------------------------------------------------------------
func text(p: Vector2, s: String, px: int, c: Color, font: Font = null, how := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0, edge := 0, edge_colour := INK):
	var f: Font = font if font else Kit.bold()
	if edge: draw_string_outline(f, p, s, how, wide, px, edge, edge_colour)
	draw_string(f, p, s, how, wide, px, c)

func plate(r: Rect2, c: Color, lean := 0.0):
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(lean, 0), Vector2(r.end.x + lean, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), c)

func round_box(r: Rect2, c: Color, corner := 12):
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(corner)
	draw_style_box(s, r)

static func heat(p: float) -> Color:
	var stops := [[0.0, Color("ffffff")], [40.0, Color("ffe27a")], [80.0, Color("ff9a3a")], [120.0, Color("ff4a3a")], [180.0, Color("c0204a")]]
	for i in stops.size() - 1:
		if p <= stops[i + 1][0]: return stops[i][1].lerp(stops[i + 1][1], clampf((p - stops[i][0]) / (stops[i + 1][0] - stops[i][0]), 0, 1))
	return stops[-1][1]

func _draw():
	hits.clear()
	if not ring or not ring.world: return
	if ring.mode == "title": return title()
	if ring.mode in ["fight", "pause", "over"]: fight()
	if ring.mode == "over" and ring.over_for > 110: results()
	elif ring.mode in ["menu", "pause"]: menu()

# ---- The fight -------------------------------------------------------------
func fight():
	var w = ring.world
	var n: int = w.fighters.size()
	var wide := 262.0
	var left := size.x / 2.0 - n * wide / 2.0
	if ring.mode == "over" and ring.over_for >= 110: return
	var who: int = ring.face_of()
	if who >= 0: return presented(w.fighters[who])
	for i in n: panel(w.fighters[i], Vector2(left + i * wide + 12, size.y - 126))
	if w.clock > 0 and not w.training:
		var sec := int(ceilf(w.clock / 60.0))
		text(Vector2(size.x / 2.0 - 100, 52), "%d:%02d" % [sec / 60, sec % 60], 40, PAPER if sec > 10 else Color("ff5a5f"), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, 200, 8)
	for f in w.fighters:
		if f.state == F.DEAD: continue
		var at: Vector2 = ring.on_screen(Vector3(f.pos.x, f.pos.y + f.kit.h + 5.0, 0))
		var c: Color = SEATS[f.seat]
		var inside := Rect2(30, 30, size.x - 60, size.y - 170)
		if inside.has_point(at):
			var name_: String = ring.tag(f.seat)
			var bob := sin(t * 4.0 + f.seat) * 2.0
			draw_colored_polygon(PackedVector2Array([at + Vector2(-8, -10 + bob), at + Vector2(8, -10 + bob), at + Vector2(0, bob)]), c)
			text(at + Vector2(-40, -14 + bob), name_, 17, c, Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, 80, 6)
		else:
			# Off the picture: a glass at the edge shows who and how far.
			var mid: Vector2 = ring.on_screen(Vector3(f.pos.x, f.pos.y + f.kit.h * 0.5, 0))
			var p := Vector2(clampf(mid.x, 62, size.x - 62), clampf(mid.y, 118, size.y - 200))
			if p.distance_to(mid) > 30:
				draw_circle(p, 34, Color(INK, 0.75))
				draw_arc(p, 34, 0, TAU, 32, c, 4)
				var d := (mid - p).normalized()
				draw_colored_polygon(PackedVector2Array([p + d * 52, p + d * 38 + d.orthogonal() * 9, p + d * 38 - d.orthogonal() * 9]), c)
				text(p + Vector2(-34, 7), f.kit.name, 16, PAPER, Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, 68)
	if ring.callouts:
		for q in words:
			var f = w.fighters[q.seat]
			var at: Vector2 = ring.on_screen(Vector3(f.pos.x, f.pos.y + f.kit.h + 8.0, 0))
			var k: float = q.age / 55.0
			var a := 1.0 - smoothstep(0.65, 1.0, k)
			text(Vector2(clampf(at.x, 120, size.x - 120) - 120, clampf(at.y, 90, size.y - 180) - 26 - k * 16 - q.lift), q.text, 22, Color(HOT, a), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, 240, 7, Color(INK, a))
	if banner != "" and banner_age < 70: shouted()
	if w.training: sheet()

# Big words: a band rips open, the letters slam in and shake a little.
func shouted():
	var k := 1.0 - pow(1.0 - clampf(banner_age / 9.0, 0, 1), 3.0)
	var a := 1.0 - smoothstep(46, 66, banner_age)
	var mid := Vector2(size.x * 0.5, size.y * 0.40)
	var big := banner.length() < 3
	var px := 230 if big else 150
	var tall := (118.0 if not big else 0.0) * k
	draw_set_transform(mid, -0.055, Vector2.ONE)
	if tall > 0.0:
		draw_rect(Rect2(-size.x, -tall * 0.62, size.x * 2.0, tall * 1.24), Color(INK, 0.62 * a))
		draw_rect(Rect2(-size.x, -tall * 0.62 - 8, size.x * 2.0, 5), Color(HOT, a))
		draw_rect(Rect2(-size.x, tall * 0.62 + 3, size.x * 2.0, 5), Color(HOT, a))
	var grow := lerpf(2.3, 1.0, k) + 0.0015 * banner_age
	draw_set_transform(mid, -0.055, Vector2.ONE * grow)
	var wide := Kit.big().get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	solid(Vector2(-wide * 0.5, px * 0.35), banner, px, Color("fff4c8"), HOT, a * k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Letters with a side to them.
func solid(p: Vector2, s: String, px: int, light_: Color, deep: Color, a := 1.0, thick := 9):
	var f := Kit.big()
	for i in range(thick, 0, -3): draw_string_outline(f, p + Vector2(i, i) * 0.9, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 20, Color(INK, a))
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 18, Color(INK, a))
	for i in range(thick, 0, -1): draw_string(f, p + Vector2(i, i) * 0.9, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(deep.darkened(0.45), a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(deep, a))
	draw_string(f, p + Vector2(-1.5, -3.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(light_, a))

func logo(mid: Vector2, k: float, a := 1.0):
	draw_set_transform(mid, -0.07, Vector2.ONE * k)
	# A slash behind the letters.
	draw_colored_polygon(PackedVector2Array([Vector2(-430, 66), Vector2(470, 8), Vector2(410, 44), Vector2(-360, 104)]), Color(Color("ff3f5e"), a))
	draw_colored_polygon(PackedVector2Array([Vector2(-330, -40), Vector2(330, -88), Vector2(360, -78), Vector2(-300, -26)]), Color(Color("35c8ff"), a))
	var f := Kit.big()
	var w1 := f.get_string_size("CR8V", HORIZONTAL_ALIGNMENT_LEFT, -1, 118).x
	var w2 := f.get_string_size("CLASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 210).x
	solid(Vector2(-w2 * 0.5 + 6, -62), "CR8V", 118, Color.WHITE, Color("9fd8ff"), a, 8)
	solid(Vector2(-w2 * 0.5, 92), "CLASH", 210, Color("fff0b0"), Color("ffb020"), a, 13)
	draw_set_transform(mid, -0.07, Vector2.ONE * k)
	var r := Rect2(-w2 * 0.5 + w1 + 34, -104, 96, 38)
	round_box(r, Color(Color("ff3f5e"), a), 8)
	text(r.position + Vector2(0, 29), "BETA", 28, Color(PAPER, a), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func shade_(r: Rect2, top: Color, low: Color): draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, low, low]))

func title():
	var k := 1.0 - pow(1.0 - clampf(t / 0.7, 0, 1), 3.0)
	shade_(Rect2(0, 0, size.x, 300), Color(INK, 0.55), Color(INK, 0))
	shade_(Rect2(0, size.y - 190, size.x, 190), Color(INK, 0), Color(INK, 0.85))
	logo(Vector2(size.x * 0.5, 178), lerpf(1.5, 1.0, k), k)
	if t > 0.8: text(Vector2(0, size.y - 52), "PRESS  ✕  OR  ENTER", 30, Color(PAPER, 0.55 + 0.45 * sin(t * 4.0)), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8)
	text(Vector2(0, size.y - 20), "Original fighters, stages and code by CR8V Games", 14, Color(PAPER, 0.5), Kit.plain(), HORIZONTAL_ALIGNMENT_CENTER, size.x)

# Before the fight: who this is.
func presented(f):
	var into: int = (ring.INTRO - ring.count) % ring.span()
	var k := 1.0 - pow(1.0 - clampf(into / 10.0, 0, 1), 3.0)
	var c: Color = SEATS[f.seat]
	var y := size.y - 210.0
	var left: bool = f.face > 0
	var x := lerpf(size.x if left else -640.0, size.x - 600.0 if left else 0.0, k)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 46, y), Vector2(x + 720, y), Vector2(x + 700, y + 128), Vector2(x, y + 128)]) if left else PackedVector2Array([Vector2(x - 40, y), Vector2(x + 600, y), Vector2(x + 554, y + 128), Vector2(x - 40, y + 128)]), Color(INK, 0.80))
	draw_colored_polygon(PackedVector2Array([Vector2(x + 2, y + 128), Vector2(x + 700, y + 128), Vector2(x + 700, y + 136), Vector2(x, y + 136)]) if left else PackedVector2Array([Vector2(x, y + 128), Vector2(x + 554, y + 128), Vector2(x + 551, y + 136), Vector2(x, y + 136)]), c)
	var px := x + (64.0 if left else 40.0)
	solid(Vector2(px, y + 78), f.kit.name, 86, PAPER, c, 1.0, 6)
	text(Vector2(px, y + 112), f.kit.line, 21, PAPER, Kit.bold())
	text(Vector2(px + 330, y + 40), ring.tag(f.seat), 24, c, Kit.big(), HORIZONTAL_ALIGNMENT_RIGHT, 150)
	text(Vector2(0, size.y - 22), "✕ / Enter  skip", 14, Color(PAPER, 0.5), Kit.plain(), HORIZONTAL_ALIGNMENT_CENTER, size.x)

func panel(f, at: Vector2):
	var c: Color = SEATS[f.seat]
	var hit: float = shaken[f.seat]
	var jolt: Vector2 = Vector2(sin(t * 90.0), cos(t * 77.0)) * hit * 10.0
	var out: bool = f.state == F.DEAD and f.stocks <= 0
	plate(Rect2(at + Vector2(4, 4), Vector2(238, 104)), Color(0, 0, 0, 0.35), 18)
	plate(Rect2(at, Vector2(238, 104)), Color(INK.lerp(c, 0.10 + hit * 0.25), 0.86), 18)
	plate(Rect2(at + Vector2(0, 97), Vector2(238, 7)), c, 1)
	# The face, standing a little out of its frame.
	var pic: Texture2D = ring.faces.of(f.kit.id, ring.coats[f.seat] if f.seat < ring.coats.size() else 0)
	if pic: draw_texture_rect_region(pic, Rect2(at + Vector2(4, -22) + jolt * 0.4, Vector2(110, 119)), Rect2(30, 6, 300, 325), Color(1, 1, 1, 1) if not out else Color(0.25, 0.25, 0.35, 0.8))
	text(at + Vector2(112, 24), f.kit.name, 20, PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	text(at + Vector2(150, 23), ring.tag(f.seat), 15, c, Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, 92)
	if not out:
		var whole := str(int(f.percent))
		var big := int(54 + hit * 12)
		var wide := Kit.big().get_string_size(whole, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		text(at + Vector2(208 - wide, 78) + jolt, whole, big, heat(f.percent), Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		text(at + Vector2(210, 78) + jolt, "%", 25, heat(f.percent), Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	else: text(at + Vector2(112, 70), "OUT", 40, Color(PAPER, 0.35), Kit.big(), HORIZONTAL_ALIGNMENT_RIGHT, 116)
	if not ring.world.training:
		if f.stocks > 6: text(at + Vector2(150, 94), "× %d" % f.stocks, 19, PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_RIGHT, 80, 5)
		else:
			for i in f.stocks:
				var p := at + Vector2(222 - i * 18, 89)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -6), p + Vector2(8, -6), p + Vector2(6, 5), p + Vector2(-8, 5)]), INK)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -4.5), p + Vector2(6, -4.5), p + Vector2(4.5, 3.5), p + Vector2(-5.5, 3.5)]), c.lightened(0.15))
	if f.stored > 0:
		draw_rect(Rect2(at + Vector2(8, 90), Vector2(98, 6)), Color(INK, 0.7))
		draw_rect(Rect2(at + Vector2(8, 90), Vector2(98 * f.stored / 60.0, 6)), HOT)
	if f.state in [F.SHIELD, F.BLOCKED]:
		draw_rect(Rect2(at + Vector2(8, 90), Vector2(98, 6)), Color(INK, 0.7))
		draw_rect(Rect2(at + Vector2(8, 90), Vector2(98 * f.hp / 60.0, 6)), Color("7fd8ff"))

func line(r: Rect2, y: float, a: String, b: String, c := PAPER) -> float:
	text(Vector2(r.position.x + 16, y), a, 15, Color(PAPER, 0.62), Kit.plain())
	text(Vector2(r.position.x + 96, y), b, 16, c, Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, 160)
	return y + 22

# Training: the numbers behind the fight.
func sheet():
	var w = ring.world
	var s: Dictionary = ring.study
	var r := Rect2(size.x - 292, 74, 272, 372)
	round_box(r, Color(INK, 0.78), 14)
	var y := r.position.y + 30
	for i in mini(2, w.fighters.size()):
		var f = w.fighters[i]
		text(Vector2(r.position.x + 16, y), f.kit.name, 18, SEATS[i], Kit.big()); y += 21
		y = line(r, y, "State", F.NAMES[f.state] + "  " + str(f.t))
		y = line(r, y, "Move", str(f.move.get("name", f.key)) if f.state == F.ATTACK else "–")
		y = line(r, y, "Speed", "%.2f   %.2f" % [f.v.x + f.kv.x, f.v.y + f.kv.y])
		y += 4
	text(Vector2(r.position.x + 16, y), "LAST HIT", 18, HOT, Kit.big()); y += 21
	y = line(r, y, "Damage", "%.1f" % s.damage)
	y = line(r, y, "Knockback", "%.1f   at %d°" % [s.kb, s.angle])
	y = line(r, y, "Hitstun", "%d frames" % s.stun)
	y = line(r, y, "Combo", "%d hits   %.0f%%" % [s.combo, s.total], HOT if s.combo > 1 else PAPER)
	y = line(r, y, "Advantage", "–" if s.edge == null else "%+d frames" % s.edge, PAPER if s.edge == null else Color("7dff9a") if s.edge >= 0 else Color("ff8a8a"))
	if ring.frozen: text(Vector2(0, 60), "FROZEN     F / D-pad left goes on     G / D-pad right: one frame", 20, HOT, Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 6)
	# What the hands are doing, for finding out why something did not come out.
	var p: Dictionary = ring.last_pads[0] if ring.last_pads.size() else {}
	if not p.is_empty():
		var o := Vector2(70, size.y - 190)
		for q in [[o, p.stick, SEATS[0]], [o + Vector2(94, 0), p.c, HOT]]:
			draw_circle(q[0], 34, Color(INK, 0.7)); draw_arc(q[0], 34, 0, TAU, 28, Color(PAPER, 0.4), 2)
			draw_circle(q[0] + Vector2(q[1].x, -q[1].y).limit_length(1.0) * 28.0, 9, q[2])
		var i := 0
		for b in [[F.A, "A"], [F.B, "B"], [F.JUMP, "JUMP"], [F.GUARD, "SHIELD"], [F.Z, "GRAB"]]:
			text(o + Vector2(-36 + i * 58, 56), b[1], 14, HOT if p.held & b[0] else Color(PAPER, 0.6), Kit.bold(), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
			i += 1

# ---- Menus -----------------------------------------------------------------
func menu():
	var m = ring.menu
	var page: Dictionary = m.page()
	if ring.mode == "pause": draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.55))
	var wide: float = page.get("wide", 470.0)
	if page.has("seats"): draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.45))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(wide + 120, 0), Vector2(wide + 10, size.y), Vector2(0, size.y)]), Color(INK, 0.80))
	draw_colored_polygon(PackedVector2Array([Vector2(wide + 120, 0), Vector2(wide + 130, 0), Vector2(wide + 20, size.y), Vector2(wide + 10, size.y)]), HOT)
	if page.title != "": text(Vector2(56, 108), page.title, 74 if page.title.length() < 13 else 54, PAPER, Kit.big())
	if page.has("sub"): text(Vector2(60, 140), page.sub, 19, HOT, Kit.bold())
	var rows: Array = m.rows
	var top := 176.0 if page.title != "" else 214.0
	var tall: float = page.get("tall", 50.0)
	var room := int((size.y - top - 96) / tall)
	m.scroll = clampi(m.scroll, maxi(0, m.at - room + 1), maxi(0, m.at))
	m.scroll = clampi(m.scroll, 0, maxi(0, rows.size() - room))
	for i in mini(room, rows.size() - m.scroll):
		var n: int = i + m.scroll
		var q: Dictionary = rows[n]
		var r := Rect2(44, top + i * tall, wide - 44, tall - 6)
		var on: bool = n == m.at
		if q.get("head", false):
			text(r.position + Vector2(12, tall * 0.62), q.name, 20, HOT, Kit.big())
			continue
		hits.append([r, n])
		if on: plate(r.grow_individual(0, 0, 14 + sin(t * 5.0) * 3.0, 0), q.get("tint", HOT), 10)
		var c := INK if on else PAPER if not q.get("dim", false) else Color(PAPER, 0.45)
		var px := int(clampf(tall * 0.50, 17, 26))
		if q.has("tint") and not on: plate(Rect2(r.position, Vector2(7, r.size.y)), q.tint, 2)
		text(r.position + Vector2(22, tall * 0.60), q.name, px, c, Kit.bold())
		if q.has("value"):
			var v: String = ("‹  " + q.value + "  ›") if q.get("turns", false) and on else q.value
			text(r.position + Vector2(r.size.x * 0.36, tall * 0.60), v, px, c if on else Color(PAPER, 0.85), Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x * 0.64 - 12)
	if rows.size() > room:
		var bar := Rect2(wide + 34, top, 5, room * tall)
		draw_rect(bar, Color(PAPER, 0.15))
		draw_rect(Rect2(bar.position + Vector2(0, bar.size.y * m.scroll / rows.size()), Vector2(5, bar.size.y * room / rows.size())), HOT)
	var hint: String = rows[m.at].get("hint", "") if m.at < rows.size() else ""
	if hint != "" and not page.has("card"): draw_multiline_string(Kit.plain(), Vector2(60, size.y - 62), hint, HORIZONTAL_ALIGNMENT_LEFT, wide - 30, 17, 2, Color(PAPER, 0.8))
	text(Vector2(60, size.y - 16), "✕ / Enter  choose      ○ / Esc  back      ‹ ›  change", 14, Color(PAPER, 0.5), Kit.plain())
	if page.has("card") and m.at < rows.size(): card(rows[m.at], wide)
	if page.has("seats"): cards(page.seats, rows, m.at)
	if page.title == "": logo(Vector2(300, 112), 0.52)

func card(q: Dictionary, wide: float):
	if q.get("how", "") == "" and q.get("why", "") == "": return
	var r := Rect2(wide + 150, size.y - 330, size.x - wide - 190, 290)
	round_box(r, Color(INK, 0.88), 18)
	text(r.position + Vector2(26, 48), q.name, 34, HOT, Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40)
	draw_multiline_string(Kit.bold(), r.position + Vector2(26, 88), q.get("how", ""), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 50, 21, 4, PAPER)
	draw_multiline_string(Kit.plain(), r.position + Vector2(26, 186), q.get("why", ""), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 50, 19, 5, Color(PAPER, 0.75))

# Who fights, and where, as pictures. A click changes them.
func cards(seats: int, rows: Array, at: int):
	var key: String = rows[at].get("key", "") if at < rows.size() else ""
	var left := 618.0
	var room := size.x - left - 26.0
	var gap := 12.0
	var wide := (room - gap * (seats - 1)) / seats
	var tall := size.y * 0.50
	for i in seats:
		var q: Dictionary = ring.set_.seats[i]
		var off: bool = q.type == 2 and seats > 2
		var r := Rect2(left + i * (wide + gap), 44, wide, tall)
		var on: bool = key in ["who%d" % i, "type%d" % i]
		var c: Color = SEATS[i]
		if on: round_box(r.grow(5), HOT if fmod(t, 0.9) < 0.6 else PAPER, 16)
		round_box(r, INK.lerp(c, 0.30 if not off else 0.05), 13)
		draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 1, r.position.y + tall * 0.62), Vector2(r.end.x - 1, r.position.y + tall * 0.36), Vector2(r.end.x - 1, r.end.y - 60), Vector2(r.position.x + 1, r.end.y - 60)]), Color(c, 0.55 if not off else 0.08))
		if not off:
			var same := 0
			for k in i:
				if ring.set_.seats[k].type != 2 and ring.set_.seats[k].who == q.who: same += 1
			var pic: Texture2D = ring.faces.of(q.who, same)
			var high := tall - 58.0
			var part := minf(360.0, 440.0 * wide / high)
			if pic: draw_texture_rect_region(pic, Rect2(r.position + Vector2(0, 0), Vector2(wide, high)), Rect2(180.0 - part * 0.5, 0, part, part * high / wide))
			draw_rect(Rect2(r.position.x, r.end.y - 60, wide, 34), Color(INK, 0.92))
			text(Vector2(r.position.x, r.end.y - 33), q.who.to_upper(), 27, PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, wide)
		text(Vector2(r.position.x, r.end.y - 8), ("P%d" % (i + 1) if q.type == 0 else "COMPUTER" if not off else "OFF") if seats > 2 else ["YOU", "THE OTHER ONE"][i], 16, c.lightened(0.25) if not off else Color(PAPER, 0.4), Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, wide)
		var row := rows.find_custom(func (w): return w.get("key", "") == ("type%d" % i if off else "who%d" % i))
		if off: text(Vector2(r.position.x, r.position.y + tall * 0.46), "+", 90, Color(PAPER, 0.16), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, wide)
		if row >= 0: hits.append([r, row])
	# The two stages.
	var all: Array = ring.World.STAGES.keys()
	var w2 := (room - gap) / 2.0
	var top := 44 + tall + 44
	for i in all.size():
		var r := Rect2(left + i * (w2 + gap), top, w2, minf(w2 * 0.56, size.y - top - 56))
		var on: bool = ring.set_.stage == all[i]
		if on: round_box(r.grow(5), HOT if key == "stage" and fmod(t, 0.9) < 0.6 else PAPER, 12)
		var pic := Kit.picture("stage_" + all[i])
		if pic:
			var cut := pic.get_width() * r.size.y / r.size.x
			draw_texture_rect_region(pic, r, Rect2(0, (pic.get_height() - cut) * 0.5, pic.get_width(), cut), Color.WHITE if on else Color(0.45, 0.45, 0.55))
		else: draw_rect(r, INK)
		draw_rect(Rect2(r.position.x, r.end.y - 32, w2, 32), Color(INK, 0.85))
		text(Vector2(r.position.x, r.end.y - 9), ring.World.STAGES[all[i]].name, 20, PAPER if on else Color(PAPER, 0.6), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, w2)
		var row := rows.find_custom(func (w): return w.get("key", "") == "stage")
		if row >= 0 and not on: hits.append([r, row])
	text(Vector2(left, top - 14), "STAGE", 17, HOT, Kit.big())

func results():
	var a := clampf((ring.over_for - 114) / 16.0, 0, 1)
	var k := 1.0 - pow(1.0 - a, 3.0)
	var order: Array = ring.placing()
	var win = ring.world.fighters[order[0]]
	var c: Color = SEATS[win.seat]
	var x := lerpf(size.x, size.x * 0.44, k)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 90, 0), Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(x, size.y)]), Color(INK, 0.84))
	draw_colored_polygon(PackedVector2Array([Vector2(x + 78, 0), Vector2(x + 90, 0), Vector2(x, size.y), Vector2(x - 12, size.y)]), c)
	solid(Vector2(x + 118, 112), win.kit.name + " WINS!", 84, PAPER, c, a, 7)
	var y := 150.0
	for i in order.size():
		var f = ring.world.fighters[order[i]]
		var r := Rect2(x + 100 - i * 12.0, y, size.x - x - 126 + i * 12.0, 124)
		round_box(r, Color(INK.lerp(SEATS[f.seat], 0.22 if i == 0 else 0.10), a), 12)
		var pic: Texture2D = ring.faces.of(f.kit.id, ring.coats[f.seat])
		if pic: draw_texture_rect_region(pic, Rect2(r.position + Vector2(48, 2), Vector2(112, 120)), Rect2(30, 6, 300, 322), Color(1, 1, 1, a))
		text(r.position + Vector2(14, 78), str(i + 1), 58, Color(HOT if i == 0 else PAPER, a), Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
		text(r.position + Vector2(170, 32), f.kit.name, 26, Color(PAPER, a), Kit.big())
		text(r.position + Vector2(280, 31), ring.tag(f.seat), 16, Color(SEATS[f.seat], a), Kit.bold())
		var s: Dictionary = ring.tally[f.seat]
		var n := 0
		for q in [["KOs", str(s.kos)], ["Falls", str(s.falls)], ["Given", "%d%%" % s.given], ["Taken", "%d%%" % s.taken], ["Tech", str(s.tech)], ["Combo", str(s.best)]]:
			var w: float = (r.size.x - 190.0) / 6.0
			text(r.position + Vector2(170 + n * w, 78), q[1], 26, Color(PAPER, a), Kit.big())
			text(r.position + Vector2(170 + n * w, 100), q[0], 14, Color(PAPER, 0.6 * a), Kit.plain())
			n += 1
		y += 134
	text(Vector2(x + 30, size.y - 34), "✕ / Enter  again          ○ / Esc  change fighters", 20, Color(PAPER, a), Kit.bold())
