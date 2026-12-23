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
	if ring.mode in ["fight", "pause", "over"]: fight()
	if ring.mode == "over" and ring.over_for > 110: results()
	elif ring.mode in ["menu", "pause"]: menu()

# ---- The fight -------------------------------------------------------------
func fight():
	var w = ring.world
	var n: int = w.fighters.size()
	var wide := 262.0
	var left := size.x / 2.0 - n * wide / 2.0
	for i in n if ring.mode != "over" or ring.over_for < 110 else 0: panel(w.fighters[i], Vector2(left + i * wide + 12, size.y - 126))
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
	if banner != "" and banner_age < 70:
		var k := clampf(banner_age / 8.0, 0, 1)
		var a := 1.0 - smoothstep(50, 70, banner_age)
		var px := int(lerpf(190, 128, k))
		plate(Rect2(0, size.y * 0.36, size.x, 132 * k), Color(INK, 0.55 * a))
		text(Vector2(0, size.y * 0.36 + 112), banner, px, Color(HOT, a), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(INK, a))
	if w.training: sheet()

func panel(f, at: Vector2):
	var c: Color = SEATS[f.seat]
	var jolt: Vector2 = Vector2(sin(t * 90.0), cos(t * 77.0)) * shaken[f.seat] * 9.0
	plate(Rect2(at, Vector2(238, 104)), Color(INK, 0.72), 18)
	plate(Rect2(at + Vector2(0, 98), Vector2(238, 6)), c, 1)
	text(at + Vector2(22, 27), f.kit.name, 22, PAPER, Kit.big())
	text(at + Vector2(130, 26), ring.tag(f.seat), 17, c, Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, 108)
	if f.state != F.DEAD:
		var whole := str(int(f.percent))
		text(at + Vector2(20, 84) + jolt, whole, 62, heat(f.percent), Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
		var wide := Kit.big().get_string_size(whole, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x
		text(at + Vector2(26 + wide, 84) + jolt, ".%d%%" % (int(f.percent * 10) % 10), 26, heat(f.percent), Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	else: text(at + Vector2(20, 74), "OUT", 40, Color(PAPER, 0.35), Kit.big())
	if not ring.world.training:
		if f.stocks > 6: text(at + Vector2(150, 86), "× %d" % f.stocks, 26, PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_RIGHT, 80)
		else:
			for i in f.stocks: draw_circle(at + Vector2(222 - i * 19, 78), 7.0, c)
	if f.stored > 0:
		draw_rect(Rect2(at + Vector2(130, 36), Vector2(98, 7)), Color(PAPER, 0.2))
		draw_rect(Rect2(at + Vector2(130, 36), Vector2(98 * f.stored / 60.0, 7)), HOT)
	if f.state in [F.SHIELD, F.BLOCKED]:
		draw_rect(Rect2(at + Vector2(130, 48), Vector2(98, 7)), Color(PAPER, 0.2))
		draw_rect(Rect2(at + Vector2(130, 48), Vector2(98 * f.hp / 60.0, 7)), Color("7fd8ff"))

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
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(wide + 120, 0), Vector2(wide + 10, size.y), Vector2(0, size.y)]), Color(INK, 0.80))
	draw_colored_polygon(PackedVector2Array([Vector2(wide + 120, 0), Vector2(wide + 130, 0), Vector2(wide + 20, size.y), Vector2(wide + 10, size.y)]), HOT)
	text(Vector2(56, 108), page.title, 74 if page.title.length() < 13 else 54, PAPER, Kit.big())
	if page.has("sub"): text(Vector2(60, 140), page.sub, 19, HOT, Kit.bold())
	var rows: Array = m.rows
	var top := 176.0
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

func card(q: Dictionary, wide: float):
	if q.get("how", "") == "" and q.get("why", "") == "": return
	var r := Rect2(wide + 150, size.y - 330, size.x - wide - 190, 290)
	round_box(r, Color(INK, 0.88), 18)
	text(r.position + Vector2(26, 48), q.name, 34, HOT, Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40)
	draw_multiline_string(Kit.bold(), r.position + Vector2(26, 88), q.get("how", ""), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 50, 21, 4, PAPER)
	draw_multiline_string(Kit.plain(), r.position + Vector2(26, 186), q.get("why", ""), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 50, 19, 5, Color(PAPER, 0.75))

func results():
	var a := clampf((ring.over_for - 110) / 20.0, 0, 1)
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.70 * a))
	var order: Array = ring.placing()
	var win = ring.world.fighters[order[0]]
	text(Vector2(0, 150), win.kit.name + " WINS", 96, Color(SEATS[win.seat], a), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12)
	var wide := 250.0
	var left := size.x / 2.0 - order.size() * wide / 2.0
	for i in order.size():
		var f = ring.world.fighters[order[i]]
		var r := Rect2(left + i * wide + 10, 210 + (0 if i == 0 else 22), wide - 20, 330)
		round_box(r, Color(INK, 0.85 * a), 16)
		draw_rect(Rect2(r.position + Vector2(0, 14), Vector2(6, 60)), SEATS[f.seat])
		text(r.position + Vector2(24, 62), str(i + 1), 60, Color(HOT if i == 0 else PAPER, a), Kit.big())
		text(r.position + Vector2(70, 42), f.kit.name, 28, Color(PAPER, a), Kit.big())
		text(r.position + Vector2(70, 66), ring.tag(f.seat), 17, Color(SEATS[f.seat], a), Kit.bold())
		var s: Dictionary = ring.tally[f.seat]
		var y := 116.0
		for q in [["Knockouts", str(s.kos)], ["Falls", str(s.falls)], ["Own goals", str(s.own)], ["Damage given", "%d%%" % s.given], ["Damage taken", "%d%%" % s.taken], ["Techniques", str(s.tech)], ["Best combo", str(s.best)]]:
			text(r.position + Vector2(20, y), q[0], 17, Color(PAPER, 0.65 * a), Kit.plain())
			text(r.position + Vector2(120, y), q[1], 19, Color(PAPER, a), Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 140)
			y += 29
	text(Vector2(0, size.y - 170), "✕ / Enter  again          ○ / Esc  change fighters", 22, Color(PAPER, a), Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, size.x)
