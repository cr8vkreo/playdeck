extends Control
# Everything flat on the screen, cut from felt and sewn on. Drawn for a height of 1080 and scaled.
const Kit := preload("kit.gd")
const Doll := preload("doll.gd")
const Items := preload("items.gd")
const Race := preload("race.gd")
const Pads := preload("pads.gd")
const Show := preload("show.gd")
const INK := Color("33263a")
const PAPER := Color("fff6e4")
const HOT := Color("ff5d5d")
const GOLD := Color("ffc53d")
const TEAL := Color("35b8a0")
const PLUM := Color("7a5cff")
const PLACE := [Color("ffd23d"), Color("e6edf7"), Color("f0a35a"), Color("fff6e4")]
const TIER := [Color("fff1d6"), Color("4fb4ff"), Color("ff9d2e"), Color("ff5dc4")]
var ring: Node
var k := 1.0
var w := 1920.0
var clock := 0.0
var note := ""
var note_age := 9.0
var slide := 0.0
var skins := {}
var words := {}                 # racer -> [text, colour, age]
var pops := {}                  # racer -> [place, age]
var count := [0, 9.0]           # 3 2 1 and how long ago
var maps := {}
var o := Vector2.ZERO           # where the picture of this person begins
var z := 1.0
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func tell(text: String) -> void:
	note = text
	note_age = 0.0
func say(c: RefCounted, text: String, tone: Color) -> void: words[c] = [text, tone, 0.0]
func clear() -> void:
	words.clear()
	pops.clear()
	count = [0, 9.0]
func tick(dt: float) -> void:
	size = get_viewport_rect().size
	position = Vector2.ZERO
	k = maxf(0.01, minf(size.y / 1080.0, size.x / 1660.0))
	w = size.x / k
	clock += dt
	note_age += dt
	count[1] += dt
	slide = minf(1.0, slide + dt * 5.0)
	for q: Variant in words: words[q][2] += dt
	for q: Variant in pops: pops[q][1] += dt
	queue_redraw()
# ---- cloth and letters
func txt(s: String, p: Vector2, sz: int, c: Color, align := 0, f: Font = null) -> void:
	f = Kit.bold() if f == null else f
	if align > 0: p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func out(s: String, p: Vector2, sz: int, c: Color, align := 0, edge := 12) -> void:
	var f := Kit.bold()
	if align > 0: p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string_outline(f, p + Vector2(0, sz * 0.05), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, edge, Color(INK, c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func wide(s: String, sz: int) -> float: return Kit.bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
func fit(s: String, most: float, sz: int) -> int:
	while sz > 11 and wide(s, sz) > most: sz -= 1
	return sz
func flow(s: String, p: Vector2, much: float, sz: int, c: Color) -> void: draw_multiline_string(Kit.plain(), p, s, HORIZONTAL_ALIGNMENT_CENTER, much, sz, 4, c)
func skin(c: Color, r: int) -> StyleBoxFlat:
	var key := "%s%d" % [c.to_html(), r]
	if not skins.has(key):
		var b := StyleBoxFlat.new()
		b.bg_color = c
		b.set_corner_radius_all(r)
		b.corner_detail = 6
		b.anti_aliasing_size = 0.8
		skins[key] = b
	return skins[key]
func patch(r: Rect2, c: Color, thread := Color(1, 1, 1, 0.75), round_ := 22, lift := 6.0) -> void:
	if lift > 0.0: draw_style_box(skin(Color(INK, 0.32), round_), Rect2(r.position + Vector2(0, lift), r.size))
	draw_style_box(skin(c, round_), r)
	if thread.a <= 0.0 or r.size.y < 40.0: return
	var q := r.grow(-9.0)
	var e := float(round_) * 0.6
	for l: Array in [[Vector2(q.position.x + e, q.position.y), Vector2(q.end.x - e, q.position.y)], [Vector2(q.end.x, q.position.y + e), Vector2(q.end.x, q.end.y - e)], [Vector2(q.end.x - e, q.end.y), Vector2(q.position.x + e, q.end.y)], [Vector2(q.position.x, q.end.y - e), Vector2(q.position.x, q.position.y + e)]]: draw_dashed_line(l[0], l[1], thread, 3.0, 11.0)
func icon(key: String, c: Vector2, s: float, m := Color.WHITE) -> void: if ring.icons.tex: draw_texture_rect_region(ring.icons.tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), ring.icons.rect(key), m)
func level() -> void: draw_set_transform(o * k, 0, Vector2(k, k) * z)
func whole() -> void:
	o = Vector2.ZERO
	z = 1.0
	level()
func grow(c: Vector2, big: float, turn := 0.0) -> void: draw_set_transform_matrix(Transform2D(0.0, Vector2(k, k) * z, 0.0, o * k) * Transform2D(turn, Vector2(big, big), 0.0, c) * Transform2D(0.0, -c))
static func th(n: int) -> String: return ["ST", "ND", "RD"][n - 1] if n < 4 else "TH"
func face(c: RefCounted) -> String: return "seat%d" % c.seat if c.seat >= 0 else "who%d" % c.who
func tone(c: RefCounted) -> Color: return Color(Doll.TONES[ring.seats[c.seat].look.tone]) if c.seat >= 0 and c.seat < ring.seats.size() else Color(Doll.TONES[Doll.OWN[c.who]])
func _draw() -> void:
	if ring == null or size.y < 10: return
	whole()
	match ring.mode:
		"race": race()
		"over": board()
		"podium": podium()
		"pause":
			draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.6))
			page()
		"menu": page()
	if note_age < 2.6:
		var a := minf(1.0, (2.6 - note_age) * 3.0)
		var much := wide(note, 30) + 80.0
		patch(Rect2(w * 0.5 - much * 0.5, 984, much, 66), Color(INK, a), Color(1, 1, 1, 0.4 * a), 20, 0.0)
		txt(note, Vector2(w * 0.5, 1027), 30, Color(PAPER, a), 1)
	if ring.wipe > 0.0: curtain(ring.wipe)
func curtain(u: float) -> void:
	# Two sheets of cloth close over the picture and open again.
	var a := minf(1.0, u) * w * 0.52
	for s: int in [0, 1]:
		var x := 0.0 if s == 0 else w - a
		draw_rect(Rect2(x, 0, a, 1600), TEAL)
		var e := a - 22 if s == 0 else w - a + 22
		draw_dashed_line(Vector2(e, 0), Vector2(e, 1080), PAPER, 5.0, 20.0)
# ---- racing
func race() -> void:
	var g: Node = ring.show_.race
	if g == null: return
	var n: int = ring.show_.seen.size()
	var all: Array = Show.parts(n, ring.set_.beside)
	for i in n:
		var r: Rect2 = all[i]
		z = [1.0, 0.72, 0.62, 0.62][n - 1]
		o = Vector2(r.position.x * w, r.position.y * size.y / k)
		level()
		mine(ring.show_.seen[i], g, Vector2(r.size.x * w, r.size.y * size.y / k) / z, n)
	whole()
	var high := size.y / k
	if n == 3:
		draw_rect(Rect2(w * 0.5, high * 0.5, w * 0.5, high * 0.5), Color(road_tone(g.road.id)))
		draw_dashed_line(Vector2(w * 0.5 + 20, high * 0.5 + 20), Vector2(w - 20, high * 0.5 + 20), PAPER, 4.0, 16.0)
		draw_dashed_line(Vector2(w * 0.5 + 20, high - 20), Vector2(w - 20, high - 20), PAPER, 4.0, 16.0)
		map(g, Rect2(w * 0.75 - 200, high * 0.75 - 180, 400, 400), 1.5)
		txt(ring.road_name(g.road.id), Vector2(w * 0.5 + 44, high * 0.5 + 74), 34, PAPER)
	elif n == 1: map(g, Rect2(w - 330, high - 330, 290, 290), 1.0)
	elif n == 2 and not ring.set_.beside: map(g, Rect2(w - 230, high * 0.5 - 105, 210, 210), 0.8)
	else: map(g, Rect2(w * 0.5 - 100, high * 0.5 - 100, 200, 200), 0.75)
	if n > 1: draw_rect(Rect2(0, high * 0.5 - 2, w, 4), INK) if not (n == 2 and ring.set_.beside) and n != 2 else null
	# Three, two, one.
	if count[1] < 0.95:
		var u: float = count[1]
		var s := 1.0 + 0.7 * maxf(0.0, 1.0 - u * 6.0)
		var a := clampf((0.95 - u) * 4.0, 0.0, 1.0)
		var c := Vector2(w * 0.5, high * 0.42)
		grow(c, s)
		out(str(count[0]) if count[0] > 0 else "GO!", c + Vector2(0, 90), 260, Color([Color("6ee07a"), GOLD, Color("ff9d2e"), HOT][count[0]], a), 1, 34)
		level()
func mine(c: RefCounted, g: Node, s: Vector2, n: int) -> void:
	var t := clock
	var flip := n > 2 and o.x > 1.0       # on the right half everything keeps to the right, the map is in the middle
	# Lines of speed.
	if c.boost > 0.0 or c.gold > 0.0:
		for i in 18:
			var a := i * TAU / 18.0 + sin(i * 7.0) * 0.2
			var u := fposmod(t * 2.6 + i * 0.37, 1.0)
			var e := Vector2(cos(a) * s.x * 0.62, sin(a) * s.y * 0.62)
			draw_line(s * 0.5 + e * (0.72 + 0.4 * u), s * 0.5 + e * (0.86 + 0.5 * u), Color(1, 1, 1, 0.34 * (1.0 - u)), 5.0)
	if c.rescue > 0.0: draw_rect(Rect2(Vector2.ZERO, s), Color(INK, 0.35 * clampf(c.rescue * 2.0, 0.0, 1.0)))
	if c.done > 0.0:
		var p: int = c.place
		var u: float = clampf((g.time - c.done) * 4.0, 0.0, 1.0)
		var m := Vector2(s.x * 0.5, s.y * 0.30)
		grow(m, 0.6 + 0.4 * u)
		out("%d%s" % [p, th(p)] if ring.job != "trial" else "DONE!", m + Vector2(0, 60), 190, PLACE[mini(3, p - 1)], 1, 28)
		level()
		txt_out(ring.exact(c.done), Vector2(s.x * 0.5, s.y * 0.30 + 130), 54, PAPER, 1)
		return
	# Place.
	var pop: float = 1.0
	if not pops.has(c) or pops[c][0] != c.place: pops[c] = [c.place, 0.0 if pops.has(c) else 9.0]
	if pops[c][1] < 0.35: pop = 1.0 + 0.35 * sin(pops[c][1] / 0.35 * PI)
	if ring.job != "trial":
		var at := Vector2(44 if not flip else s.x - 60 - wide(str(c.place), 190) - wide(th(c.place), 72), s.y - 44)
		grow(at + Vector2(60, -60), pop)
		var tint: Color = PLACE[mini(3, c.place - 1)]
		out(str(c.place), at, 190, tint, 0, 26)
		out(th(c.place), at + Vector2(wide(str(c.place), 190) + 8, 0), 72, tint, 0, 18)
		level()
	# Rounds and buttons.
	var x0 := 0.0 if not flip else s.x - 286.0
	patch(Rect2(x0 + 36, 30, 214, 72), PAPER, Color(INK, 0.25))
	txt("LAP", Vector2(x0 + 60, 80), 32, Color(INK, 0.6))
	txt("%d/%d" % [clampi(c.lap + 1, 1, g.laps), g.laps], Vector2(x0 + 226, 83), 44, INK, 2)
	x0 = 0.0 if not flip else s.x - 202.0
	patch(Rect2(x0 + 36, 116, 130, 62), PAPER, Color(INK, 0.25), 20)
	icon("coin", Vector2(x0 + 74, 147), 56)
	txt(str(c.coins), Vector2(x0 + 144, 162), 38, INK if c.coins < 10 else HOT, 2)
	# Time.
	if n == 1:
		patch(Rect2(s.x - 226, 30, 190, 66), PAPER, Color(INK, 0.25), 20)
		txt(ring.exact(maxf(0.0, g.time)), Vector2(s.x - 131, 76), 34, INK, 1)
	if ring.job == "trial" and ring.target > 0.0: txt_out("BEST  " + ring.exact(ring.target), Vector2(s.x - 40, 136), 30, PAPER, 2)
	# What you carry.
	if g.with_items or c.item != "":
		var r := Rect2(s.x * 0.5 - 74, 26, 148, 148)
		var rolling: bool = c.roll > 0.0
		patch(r, Color(PAPER, 0.92 if c.item != "" or rolling else 0.55), Color(HOT, 0.9) if c.item != "" else Color(INK, 0.25), 30)
		if rolling: icon(Items.ORDER[int(clock * 14.0) % 10], r.get_center(), 122)
		elif c.item != "":
			icon(c.item if c.item != "fizz3" else ["fizz", "fizz", "fizz3", "fizz3"][c.left], r.get_center(), 122 + 6.0 * sin(t * 6.0))
			if c.left > 1:
				draw_circle(r.end - Vector2(20, 20), 24, HOT)
				txt(str(c.left), r.end - Vector2(20, 9), 32, PAPER, 1)
	# Who is where.
	if n == 1 and ring.job != "trial":
		var i := 0
		for q: RefCounted in g.standing():
			var y := 214.0 + i * 62.0
			var me: bool = q == c
			draw_style_box(skin(Color(tone(q), 0.95 if me else 0.70), 18), Rect2(36, y, 128 if me else 104, 54))
			txt(str(i + 1), Vector2(54, y + 39), 32, PAPER)
			icon(face(q), Vector2(112 if not me else 124, y + 22), 70 if me else 60, Color.WHITE if q.rescue <= 0.0 else Color(1, 1, 1, 0.4))
			if q.small > 0.0: draw_circle(Vector2(152, y + 14), 8, Color("9fdcff"))
			i += 1
	# The drift, as a thread that fills.
	if c.drift != 0:
		var q: int = c.tier()
		var from: float = 0.0 if q == 0 else c.TIERS[q - 1]
		var to: float = c.TIERS[mini(q, 2)]
		var u := clampf((c.charge - from) / maxf(0.01, to - from), 0.0, 1.0) if q < 3 else 1.0
		var r := Rect2(s.x * 0.5 - 130, s.y - 96, 260, 26)
		draw_style_box(skin(Color(INK, 0.55), 13), r)
		if q > 0: draw_style_box(skin(TIER[q], 11), r.grow(-3))
		if u > 0.1 and q < 3: draw_style_box(skin(TIER[mini(3, q + 1)], 11), Rect2(r.position + Vector2(3, 3), Vector2((r.size.x - 6) * u, 20)))
	# Something is coming.
	for q: Dictionary in g.things:
		if q.get("aim") != c or not q.kind in ["plane", "needle"]: continue
		var away: float = g.road.gap(q.s, c.s)
		if away > 0.0 and away < 55.0:
			var blink := 0.55 + 0.45 * sin(t * (10.0 + 14.0 * (1.0 - away / 55.0)))
			var m := Vector2(s.x * 0.5 + 210, s.y - 120)
			draw_circle(m, 52, Color(HOT, blink))
			icon(q.kind, m, 86)
	if c.back > 1.0 and fmod(t, 0.8) < 0.55: out("WRONG WAY", Vector2(s.x * 0.5, s.y * 0.46), 90, HOT, 1, 18)
	# A word for what you just did.
	if words.has(c) and words[c][2] < 1.15:
		var q: Array = words[c]
		var a := clampf((1.15 - q[2]) * 4.0, 0.0, 1.0)
		var m := Vector2(s.x * 0.5, s.y * 0.30 - q[2] * 26.0)
		grow(m, 1.0 + 0.5 * maxf(0.0, 1.0 - q[2] * 7.0))
		out(q[0], m, 62, Color(q[1], a), 1, 16)
		level()
func txt_out(s: String, p: Vector2, sz: int, c: Color, align := 0) -> void: out(s, p, sz, c, align, 12)
static func road_tone(id: String) -> String: return {park = "4c9f58", kitchen = "3d4668", canyon = "b0683c", lantern = "3b2f78"}[id]
# The road from above, drawn once and kept.
func lines(road: RefCounted) -> Array:
	if not maps.has(road.id):
		var a := Vector2(1e9, 1e9)
		var b := -a
		for p: Vector3 in road.P:
			a = a.min(Vector2(p.x, p.z))
			b = b.max(Vector2(p.x, p.z))
		var s := maxf(b.x - a.x, b.y - a.y)
		var m := (a + b) * 0.5
		var pts := PackedVector2Array()
		for i in range(0, road.P.size(), 3): pts.append((Vector2(road.P[i].x, road.P[i].z) - m) / s)
		pts.append(pts[0])
		maps[road.id] = [pts, m, s]
	return maps[road.id]
func map(g: Node, r: Rect2, big: float) -> void:
	var q := lines(g.road)
	var m: Vector2 = r.get_center()
	var s: float = r.size.x * 0.88
	var pts := PackedVector2Array()
	for p: Vector2 in q[0]: pts.append(m + p * s)
	draw_polyline(pts, Color(INK, 0.75), 17.0 * big, true)
	draw_polyline(pts, PAPER, 9.0 * big, true)
	var first: Vector2 = pts[0]
	var across: Vector2 = (pts[1] - pts[0]).orthogonal().normalized()
	draw_line(first - across * 10.0 * big, first + across * 10.0 * big, HOT, 5.0 * big)
	for o_: Dictionary in g.things:
		if o_.kind == "needle":
			var p: Vector3 = g.road.at(o_.s, o_.d)
			draw_circle(m + (Vector2(p.x, p.z) - q[1]) / q[2] * s, 7.0 * big, HOT)
	var order: Array = g.standing()
	order.reverse()
	for c: RefCounted in order:
		var p: Vector2 = m + (Vector2(c.p.x, c.p.z) - q[1]) / q[2] * s
		var me: bool = c.seat >= 0
		draw_circle(p, (15.0 if me else 10.0) * big, INK if not me else PAPER)
		draw_circle(p, (11.5 if me else 7.5) * big, tone(c))
# ---- after the race
func board() -> void:
	var high := size.y / k
	draw_rect(Rect2(0, 0, w, high), Color(INK, 0.55))
	var g: Node = ring.show_.race
	if ring.job == "trial":
		clock_board(g)
		rows_()
		return
	var cup: bool = ring.job == "cup"
	out("RACE %d OF 4" % (ring.leg + 1) if cup else "RESULTS", Vector2(w * 0.5, 112), 76, PAPER, 1, 14)
	txt(ring.road_name(ring.track), Vector2(w * 0.5, 158), 32, PAPER, 1, Kit.plain())
	var all: Array = g.standing()
	var much := 1180.0
	for i in all.size():
		var c: RefCounted = all[i]
		var u := clampf(slide * 5.0 / 5.0 * 1.6 - i * 0.08, 0.0, 1.0)
		var r := Rect2(w * 0.5 - much * 0.5 + (1.0 - u) * (1.0 - u) * 500.0, 190 + i * 94, much, 82)
		var me: bool = c.seat >= 0
		patch(r, tone(c) if me else PAPER, Color(1, 1, 1, 0.7) if me else Color(INK, 0.18), 24)
		var ink := PAPER if me else INK
		txt(str(i + 1), r.position + Vector2(58, 60), 54, ink, 1)
		icon(face(c), r.position + Vector2(142, 34), 104)
		txt(c.name + ("   P%d" % (c.seat + 1) if me and ring.seats.size() > 1 else ""), r.position + Vector2(220, 56), 42, ink)
		txt(ring.exact(c.done) if c.done > 0.0 else "still out there", r.position + Vector2(much - (460 if cup else 60), 54), 36, ink, 2 if not cup else 0, Kit.plain())
		if cup:
			txt("+%d" % Race.POINTS[i], r.position + Vector2(much - 180, 56), 40, ink, 2)
			txt(str(ring.points.get(ring.key(c), 0)), r.position + Vector2(much - 46, 56), 46, ink, 2)
	rows_()
func clock_board(g: Node) -> void:
	var c: RefCounted = g.racers[0]
	out("NEW BEST!" if ring.record else "TIME TRIAL", Vector2(w * 0.5, 150), 96, GOLD if ring.record else PAPER, 1, 16)
	txt(ring.road_name(ring.track), Vector2(w * 0.5, 204), 34, PAPER, 1, Kit.plain())
	patch(Rect2(w * 0.5 - 400, 250, 800, 620), PAPER, Color(INK, 0.2), 34)
	txt(ring.exact(c.done), Vector2(w * 0.5, 386), 120, INK, 1)
	if ring.target > 0.0:
		var q: float = c.done - ring.target
		txt("%s%.2f against your best" % ["+" if q > 0.0 else "-", absf(q)], Vector2(w * 0.5, 446), 36, HOT if q > 0.0 else TEAL, 1)
	else: txt("The first one. Now there is a ghost to beat", Vector2(w * 0.5, 446), 34, Color(INK, 0.7), 1, Kit.plain())
	for i in c.laps.size():
		var y: float = 520.0 + i * 74.0
		txt("LAP %d" % (i + 1), Vector2(w * 0.5 - 320, y), 38, Color(INK, 0.65))
		txt(ring.exact(c.laps[i]), Vector2(w * 0.5 + 320, y), 42, HOT if c.laps[i] == c.laps.min() else INK, 2)
	txt("Medals   %s   %s   %s" % [ring.exact(ring.medal(ring.track, 0)), ring.exact(ring.medal(ring.track, 1)), ring.exact(ring.medal(ring.track, 2))], Vector2(w * 0.5, 772), 30, Color(INK, 0.6), 1, Kit.plain())
	var m: int = ring.medal_of(ring.track, c.done)
	if m < 3: txt(["GOLD", "SILVER", "BRONZE"][m], Vector2(w * 0.5, 836), 50, [Color("d99a00"), Color("7c8798"), Color("b5652d")][m], 1)
func podium() -> void:
	fade_top()
	var first: Array = ring.final[0]
	out("THE CUP GOES TO %s" % str(first[1]).to_upper() if first[3] < 0 or ring.seats.size() > 1 else "THE CUP IS YOURS!", Vector2(w * 0.5, 130), 88, GOLD, 1, 16)
	txt(["GENTLE", "QUICK", "WILD"][ring.set_.pace], Vector2(w * 0.5, 184), 36, PAPER, 1)
	for i in ring.final.size():
		var q: Array = ring.final[i]
		var r := Rect2(w * 0.5 - 760 + (i % 4) * 384, 760 + (i / 4) * 98, 368, 86)
		var me: bool = q[3] >= 0
		patch(r, Color(Doll.TONES[ring.seats[q[3]].look.tone]) if me else PAPER, Color(1, 1, 1, 0.7) if me else Color(INK, 0.18), 22)
		var ink := PAPER if me else INK
		txt(str(i + 1), r.position + Vector2(44, 60), 46, ink, 1)
		icon("seat%d" % q[3] if me else "who%d" % q[2], r.position + Vector2(108, 34), 90)
		txt(q[1], r.position + Vector2(166, 56), 34, ink)
		txt(str(q[0]), r.position + Vector2(338, 58), 42, ink, 2)
	rows_()
# ---- pages
func fade_top() -> void: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, 420), Vector2(0, 420)]), PackedColorArray([Color(INK, 0.75), Color(INK, 0.75), Color(INK, 0), Color(INK, 0)]))
func logo(p: Vector2, sz: int) -> void:
	# Each letter on a patch of its own, rolling a little.
	txt("CR8V", p + Vector2(4, -sz * 0.90), int(sz * 0.30), PAPER)
	var x := p.x
	var tones := ["ff5d8f", "ffc53d", "3fa7f0", "58c04c", "ff7a2b", "7a5cff", "35c2a5", "e5484d"]
	var i := 0
	for ch: String in "WHEELIES":
		var much := wide(ch, sz) + sz * 0.12
		var m := Vector2(x + much * 0.5, p.y - sz * 0.36 + sin(clock * 2.2 + i * 0.7) * 5.0)
		grow(m, 1.0, 0.05 * sin(clock * 1.7 + i * 1.3))
		out(ch, m + Vector2(0, sz * 0.36), sz, Color(tones[i]), 1, 26)
		level()
		x += much
		i += 1
func page() -> void:
	var m: Variant = ring.menu
	var p: String = m.name()
	var t: Array = m.title()
	if ring.mode == "menu" and not p in ["main", "who"]: draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.55))
	if p == "main":
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1000, 0), Vector2(1000, 1300), Vector2(0, 1300)]), PackedColorArray([Color(INK, 0.72), Color(INK, 0), Color(INK, 0), Color(INK, 0.72)]))
		logo(Vector2(100, 262), 150)
		txt("BETA", Vector2(232, 262 - 134), 28, GOLD)
	else:
		if p == "who": fade_top()
		out(t[0], Vector2(w * 0.5, 104), fit(t[0], w - 200, 72), PAPER, 1, 14)
		if t[1] != "": txt(t[1], Vector2(w * 0.5, 158), 30, Color(PAPER, 0.92), 1, Kit.plain())
	if p == "who": crowd()
	rows_()
	if p in ["main", "options"] and m.rows[m.at].get("hint", "") != "": txt(m.rows[m.at].hint, Vector2(100 if p == "main" else w * 0.5, 1030), 30, PAPER, 0 if p == "main" else 1, Kit.plain())
func crowd() -> void:
	for i in 4:
		var x := w * 0.5 - 700 + i * 352
		var r := Rect2(x, 196, 342, 72)
		if i < ring.seats.size():
			var s: Dictionary = ring.seats[i]
			patch(r, Color(Doll.TONES[s.look.tone]))
			txt("PLAYER %d" % (i + 1), Vector2(x + 171, 232), 32, PAPER, 1)
			txt(Pads.named(s.dev), Vector2(x + 171, 256), 20, PAPER, 1, Kit.plain())
		else:
			patch(r, Color(INK, 0.45), Color(1, 1, 1, 0.35), 22, 0.0)
			txt("Press A", Vector2(x + 171, 242), 30, Color(PAPER, 0.8), 1)
func rows_() -> void:
	var m: Variant = ring.menu
	var p: String = m.name()
	var all: Array = m.rects(w)
	for i in all.size():
		var q: Dictionary = m.rows[i]
		var r: Rect2 = all[i]
		var on: bool = i == m.at and p != "who"
		r.position.y += (1.0 - slide) * (1.0 - slide) * (30.0 + i * 6.0)
		if on: r = r.grow(6.0)
		match p:
			"tracks": card(r, q, on)
			"pace":
				patch(r, GOLD if on else PAPER, Color(INK, 0.3), 30)
				var c := Color(m.PACES[i][2])
				for j in i + 1: spool(r.position + Vector2(r.size.x * 0.5 + (j - i * 0.5) * 120.0, 150), c)
				txt(q.name, Vector2(r.get_center().x, r.position.y + 290), 58, INK, 1)
				flow(q.hint, r.position + Vector2(40, 340), r.size.x - 80, 28, Color(INK, 0.75))
				if ring.job == "cup" and ring.cup_best[i] > 0: txt(["", "BRONZE", "SILVER", "GOLD"][ring.cup_best[i]], Vector2(r.get_center().x, r.position.y + 52), 28, HOT, 1)
			"who": person(i, q, r)
			"keys":
				patch(r, Color(INK, 0.72), Color(1, 1, 1, 0.16), 18, 0.0)
				txt(q.name, r.position + Vector2(34, 46), 31, PAPER, 0, Kit.plain())
				txt(q.value, Vector2(r.end.x - 34, r.position.y + 46), 29, GOLD, 2)
			_:
				if p == "main" and on: grow(r.get_center(), 1.0, 0.012 * sin(clock * 3.0) - 0.008)
				patch(r, HOT if on else PAPER, Color(1, 1, 1, 0.8) if on else Color(INK, 0.22))
				var c := PAPER if on else INK
				if q.get("turns", false):
					txt(q.name, r.position + Vector2(34, 53), 34, c)
					txt(q.value, Vector2(r.end.x - 34, r.position.y + 53), 34, c, 2)
				elif p == "main": txt(q.name, r.position + Vector2(36, 53), 42, c)
				else: txt(q.name, r.get_center() + Vector2(0, 13), 36, c, 1)
				level()
func spool(c: Vector2, t: Color) -> void:
	for y: int in [-1, 1]: draw_style_box(skin(Color("c68e4e"), 8), Rect2(c.x - 46, c.y + y * 52 - 11, 92, 22))
	draw_style_box(skin(t, 8), Rect2(c.x - 34, c.y - 42, 68, 84))
	for i in 5: draw_line(Vector2(c.x - 34, c.y - 30 + i * 15), Vector2(c.x + 34, c.y - 34 + i * 15), t.darkened(0.22), 3.0)
func card(r: Rect2, q: Dictionary, on: bool) -> void:
	patch(r, GOLD if on else PAPER, Color(INK, 0.3), 30)
	var s := Rect2(r.position + Vector2(18, 18), Vector2(r.size.x - 36, r.size.y - 120))
	var t: Texture2D = Kit.picture(q.id)
	if t:
		var f := t.get_size()
		var h := f.x * s.size.y / s.size.x
		draw_texture_rect_region(t, s, Rect2(0, maxf(0.0, (f.y - h) * 0.5), f.x, minf(f.y, h)))
	else: draw_style_box(skin(TEAL, 16), s)
	# The way it winds, in the corner of the picture.
	if not maps.has(q.id): lines(ring.Road.new().read(q.id))
	var pts := PackedVector2Array()
	for p: Vector2 in maps[q.id][0]: pts.append(s.end - Vector2(98, 96) + p * 150.0)
	draw_polyline(pts, Color(INK, 0.85), 11.0, true)
	draw_polyline(pts, PAPER, 5.0, true)
	txt(q.name, Vector2(r.position.x + 30, r.end.y - 52), 40, INK)
	txt(q.hint, Vector2(r.position.x + 30, r.end.y - 20), 23, Color(INK, 0.75), 0, Kit.plain())
	var b: Dictionary = ring.best.get(q.id, {})
	if ring.job == "trial" and b.has("time"): txt(ring.exact(b.time), Vector2(r.end.x - 30, r.end.y - 44), 40, HOT if not on else INK, 2)
func person(i: int, q: Dictionary, r: Rect2) -> void:
	var who: Array = []
	for d: int in ring.curs: if ring.curs[d] == i and ring.seat_of(d) >= 0: who.append(ring.seat_of(d))
	if ring.curs.is_empty() and q.key == "kind" and q.n == ring.seats[0].look.kind: who.append(0)
	var has: Array = []
	for j in ring.seats.size(): if q.key != "done" and (ring.seats[j].kart if q.key == "kart" else ring.seats[j].look[q.key]) == q.n: has.append(j)
	var on := not who.is_empty()
	if on: r = r.grow(5.0)
	match q.key:
		"tone": patch(r, Color(Doll.TONES[q.n]), Color(1, 1, 1, 0.6), 18, 4.0)
		"done":
			patch(r, HOT if on else PAPER, Color(1, 1, 1, 0.8) if on else Color(INK, 0.22), 22, 4.0)
			txt(q.name, r.get_center() + Vector2(0, 13), 38, PAPER if on else INK, 1)
		"kind":
			patch(r, GOLD if on else PAPER, Color(INK, 0.22), 24, 4.0)
			icon(q.icon, r.get_center() - Vector2(0, 18), 128)
			txt(q.name, Vector2(r.get_center().x, r.end.y - 14), 25, INK, 1)
		"kart":
			patch(r, GOLD if on else PAPER, Color(INK, 0.22), 24, 4.0)
			icon(q.icon, r.position + Vector2(66, 54), 118)
			txt(q.name, r.position + Vector2(134, 50), 34, INK)
			txt(q.hint, r.position + Vector2(134, 82), fit(q.hint, r.size.x - 150, 18), Color(INK, 0.7), 0, Kit.plain())
		"hat":
			patch(r, GOLD if on else PAPER, Color(INK, 0.22), 20, 4.0)
			icon(q.icon, r.get_center(), 92)
	for j in has.size(): flag(r.position + Vector2(20 + j * 28, 18), has[j], 15)
	for j in who.size():
		var c := Color(Doll.TONES[ring.seats[who[j]].look.tone]).lerp(INK, 0.25)
		draw_style_box(edge(c, j * 4), r.grow(2 + j * 5))
		if ring.seats.size() > 1: txt("P%d" % (who[j] + 1), Vector2(r.end.x - 8 - j * 34, r.position.y - 4), 24, PAPER, 2)
func flag(p: Vector2, i: int, s: float) -> void:
	draw_circle(p, s, INK)
	draw_circle(p, s - 3, Color(Doll.TONES[ring.seats[i].look.tone]))
	txt(str(i + 1), p + Vector2(0, 7), 19, PAPER, 1)
func edge(c: Color, _n: int) -> StyleBoxFlat:
	var b: StyleBoxFlat = skin(Color(c, 0.0), 22).duplicate()
	b.set_border_width_all(6)
	b.border_color = c
	b.draw_center = false
	return b
