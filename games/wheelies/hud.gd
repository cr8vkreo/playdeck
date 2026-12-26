extends Control
# Everything flat on the screen: wheels, slanted plates and road signs, night violet with fire on it. Drawn for a height of 1080 and scaled.
const Signs := preload("res://signs.gd")
const Kit := preload("kit.gd")
const Doll := preload("doll.gd")
const Items := preload("items.gd")
const Race := preload("race.gd")
const Pads := preload("pads.gd")
const Show := preload("show.gd")
const Crew := preload("crew.gd")
const INK := Color("120a26")
const PAPER := Color("f6f1e8")
const PLATE := Color("24174a")
const HOT := Color("ff4a1c")
const GOLD := Color("ffb21a")
const TEAL := Color("17c3b2")
const PLUM := Color("8a3cff")
const PLACE := [Color("ffc62a"), Color("dfe8f5"), Color("f08a3c"), Color("f6f1e8")]
const TIER := [Color("f6f1e8"), Color("38a8ff"), Color("ff9a14"), Color("b45aff")]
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
var radio := {}                 # who says what: {who, text, tone, age}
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
	radio.clear()
	count = [0, 9.0]
# Somebody of the crew has a word. Nothing said: the line for the one they cannot stand.
func talk(i: int, text: String) -> void: radio = {who = i, text = text if text != "" else str(Crew.of(i).rivals), tone = Color(Doll.TONES[Doll.tone_of(i)]), age = 0.0}
func tick(dt: float) -> void:
	size = get_viewport_rect().size
	position = Vector2.ZERO
	k = maxf(0.01, minf(size.y / 1080.0, size.x / 1660.0))
	w = size.x / k
	clock += dt
	note_age += dt
	count[1] += dt
	slide = minf(1.0, slide + dt * 5.0)
	if not radio.is_empty(): radio.age += dt
	for q: Variant in words: words[q][2] += dt
	for q: Variant in pops: pops[q][1] += dt
	queue_redraw()
# ---- plates and letters
func txt(s: String, p: Vector2, sz: int, c: Color, align := 0, f: Font = null) -> void:
	f = Kit.bold() if f == null else f
	if align > 0: p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * (0.5 if align == 1 else 1.0)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func out(s: String, p: Vector2, sz: int, c: Color, align := 0, edge := 12, f: Font = null) -> void:
	if f == null: f = Kit.bold()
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
		b.set_corner_radius_all(mini(r, 12))
		b.corner_detail = 6
		b.anti_aliasing_size = 0.8
		skins[key] = b
	return skins[key]
# A plate cut at a slant, lit from above, a line of fire along the bottom.
func patch(r: Rect2, c: Color, rim := Color(1, 1, 1, 0.75), _round := 22, lift := 6.0) -> void:
	var q := clampf(r.size.y * 0.16, 5.0, 16.0)
	var p := PackedVector2Array([r.position + Vector2(q, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(q, 0), Vector2(r.position.x, r.end.y)])
	if lift > 0.0: draw_colored_polygon(Transform2D(0.0, Vector2(4, lift)) * p, Color(INK, 0.55 * c.a))
	var hi := Color(c.lightened(0.06), c.a)
	var lo := Color(c.darkened(0.30), c.a)
	draw_polygon(p, PackedColorArray([hi, hi, lo, lo]))
	p.append(p[0])
	draw_polyline(p, Color(c.lightened(0.30), 0.55 * c.a), 2.0, true)
	if rim.a > 0.0 and r.size.y >= 40.0: draw_line(Vector2(r.position.x + 3, r.end.y - 3), Vector2(r.end.x - q - 2, r.end.y - 3), Color(GOLD if c.is_equal_approx(PLATE) or c.is_equal_approx(Color(PLATE, c.a)) else PAPER, (0.9 if c.v < 0.5 else 0.6) * c.a), 5.0)
func screw(p: Vector2) -> void:
	draw_circle(p + Vector2(0, 1.5), 6.5, Color(INK, 0.45))
	draw_circle(p, 6.0, Color("cfd3de"))
	draw_line(p - Vector2(3.6, 2.2), p + Vector2(3.6, 2.2), Color("6b7083"), 2.0)
func hoop(c: Color, r: int, thick: int) -> StyleBoxFlat:
	var key := "o%s%d_%d" % [c.to_html(), r, thick]
	if not skins.has(key):
		var b := StyleBoxFlat.new()
		b.draw_center = false
		b.border_color = c
		b.set_border_width_all(thick)
		b.set_corner_radius_all(r)
		skins[key] = b
	return skins[key]
func icon(key: String, c: Vector2, s: float, m := Color.WHITE) -> void: if ring.icons.tex: draw_texture_rect_region(ring.icons.tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), ring.icons.rect(key), m)
func level() -> void: draw_set_transform(o * k, 0, Vector2(k, k) * z)
func whole() -> void:
	o = Vector2.ZERO
	z = 1.0
	level()
func grow(c: Vector2, big: float, turn := 0.0) -> void: draw_set_transform_matrix(Transform2D(0.0, Vector2(k, k) * z, 0.0, o * k) * Transform2D(turn, Vector2(big, big), 0.0, c) * Transform2D(0.0, -c))
static func th(n: int) -> String: return ["ST", "ND", "RD"][n - 1] if n < 4 else "TH"
func face(c: RefCounted) -> String: return "seat%d" % c.seat if c.seat >= 0 else "who%d" % c.who
# A name in somebody's own colour, light enough to read on a dark plate.
func ink(c: Color, more: float) -> Color: return c.lightened(more) if c.v > 0.45 else Color("cfd0e0")
func tone(c: RefCounted) -> Color: return Color(Doll.TONES[ring.seats[c.seat].look.tone]) if c.seat >= 0 and c.seat < ring.seats.size() else Color(Doll.TONES[Doll.tone_of(c.who)])
func _draw() -> void:
	if ring == null or size.y < 10: return
	whole()
	match ring.mode:
		"race": race()
		"over": board()
		"podium": podium()
		"pause":
			draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.68))
			page()
		"menu": page()
	if note_age < 2.6:
		var a := minf(1.0, (2.6 - note_age) * 3.0)
		var much := wide(note, 30) + 80.0
		patch(Rect2(w * 0.5 - much * 0.5, 984, much, 66), Color(INK, a), Color(1, 1, 1, 0.4 * a), 20, 0.0)
		txt(note, Vector2(w * 0.5, 1027), 30, Color(PAPER, a), 1)
	if ring.wipe > 0.0: curtain(ring.wipe)
func curtain(u: float) -> void:
	# A chequered flag rolls over the picture and off again.
	var a := minf(1.0, u) * (w * 0.5 + 180.0)
	for s: int in [0, 1]:
		var x := a - 160.0 if s == 0 else w - a + 160.0
		draw_rect(Rect2(0, 0, maxf(0.0, x), 1600) if s == 0 else Rect2(x, 0, maxf(0.0, w - x), 1600), INK)
		for i in 28: draw_rect(Rect2((x + (i % 2) * 80.0) if s == 0 else (x - 80.0 - (i % 2) * 80.0), i * 80.0 * 0.5 - (i % 2) * 40.0, 80, 80) if i % 2 == 0 else Rect2(x + 80.0 if s == 0 else x - 160.0, (i - 1) * 40.0 + 80.0 - 80.0 * (1 if i % 4 == 1 else 0) * 0.0, 80, 80), PAPER if (i / 2) % 2 == 0 else INK)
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
		out(str(count[0]) if count[0] > 0 else "GO!", c + Vector2(0, 60), 190, Color([TEAL.lightened(0.25), GOLD, Color("ff7a1a"), HOT][count[0]], a), 1, 34, Kit.big())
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
		out("%d%s" % [p, th(p)] if ring.job != "trial" else "DONE!", m + Vector2(0, 60), 170, PLACE[mini(3, p - 1)], 1, 28, Kit.big())
		level()
		txt_out(ring.exact(c.done), Vector2(s.x * 0.5, s.y * 0.30 + 130), 54, PAPER, 1)
		return
	# Place.
	var pop: float = 1.0
	if not pops.has(c) or pops[c][0] != c.place: pops[c] = [c.place, 0.0 if pops.has(c) else 9.0]
	if pops[c][1] < 0.35: pop = 1.0 + 0.35 * sin(pops[c][1] / 0.35 * PI)
	if ring.job != "trial":
		var at := Vector2(44 if not flip else s.x - 260, s.y - 44)
		grow(at + Vector2(60, -60), pop)
		var tint: Color = PLACE[mini(3, c.place - 1)]
		out(str(c.place), at, 170, tint, 0, 26, Kit.big())
		out(th(c.place), at + Vector2(Kit.big().get_string_size(str(c.place), HORIZONTAL_ALIGNMENT_LEFT, -1, 170).x + 10, 0), 78, tint, 0, 18)
		level()
	# Rounds and buttons.
	var x0 := 0.0 if not flip else s.x - 286.0
	patch(Rect2(x0 + 36, 30, 214, 72), Color(PLATE, 0.92))
	txt("LAP", Vector2(x0 + 62, 80), 36, GOLD)
	txt("%d/%d" % [clampi(c.lap + 1, 1, g.laps), g.laps], Vector2(x0 + 226, 84), 50, PAPER, 2)
	x0 = 0.0 if not flip else s.x - 202.0
	patch(Rect2(x0 + 36, 116, 130, 62), Color(PLATE, 0.92), Color(1, 1, 1, 0))
	icon("coin", Vector2(x0 + 74, 147), 56)
	txt(str(c.coins), Vector2(x0 + 144, 162), 42, PAPER if c.coins < 10 else GOLD, 2)
	# Time.
	if n == 1:
		patch(Rect2(s.x - 226, 30, 190, 66), Color(PLATE, 0.92))
		txt(ring.exact(maxf(0.0, g.time)), Vector2(s.x - 133, 77), 42, PAPER, 1)
	if ring.job == "trial" and ring.target > 0.0: txt_out("BEST  " + ring.exact(ring.target), Vector2(s.x - 40, 136), 30, PAPER, 2)
	# What you carry.
	if g.with_items or c.item != "":
		var r := Rect2(s.x * 0.5 - 74, 26, 148, 148)
		var rolling: bool = c.roll > 0.0
		patch(r, Color(PLATE, 0.94 if c.item != "" or rolling else 0.5))
		if c.item != "" and not rolling: draw_circle(r.get_center(), 60, Color(GOLD, 0.16 + 0.08 * sin(t * 6.0)))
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
			patch(Rect2(36, y, 128 if me else 104, 54), Color(tone(q).darkened(0.0 if me else 0.35), 0.95 if me else 0.80), Color(1, 1, 1, 0), 8, 3.0)
			txt(str(i + 1), Vector2(56, y + 41), 38, PAPER)
			icon(face(q), Vector2(112 if not me else 124, y + 22), 70 if me else 60, Color.WHITE if q.rescue <= 0.0 else Color(1, 1, 1, 0.4))
			if q.small > 0.0: draw_circle(Vector2(152, y + 14), 8, Color("9fdcff"))
			i += 1
	if n == 1: radio_(s)
	# The drift, as a line that burns up.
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
	if c.back > 1.0 and fmod(t, 0.8) < 0.55: out("WRONG WAY", Vector2(s.x * 0.5, s.y * 0.46), 104, HOT, 1, 18)
	# A word for what you just did.
	if words.has(c) and words[c][2] < 1.15:
		var q: Array = words[c]
		var a := clampf((1.15 - q[2]) * 4.0, 0.0, 1.0)
		var m := Vector2(s.x * 0.5, s.y * 0.30 - q[2] * 26.0)
		grow(m, 1.0 + 0.5 * maxf(0.0, 1.0 - q[2] * 7.0))
		out(q[0], m, 74, Color(q[1], a), 1, 18)
		level()
# A face, a name, and what they have to say. Under the clock, out of the way of the road.
func radio_(s: Vector2) -> void:
	if radio.is_empty() or radio.age > 3.6: return
	var u := clampf(radio.age * 6.0, 0.0, 1.0) * clampf((3.6 - radio.age) * 5.0, 0.0, 1.0)
	speech(Rect2(s.x - 36 - 560 + (1.0 - u) * 640.0, 116, 560, 122))
func speech(r: Rect2) -> void:
	patch(r, Color(PLATE, 0.95), Color(1, 1, 1, 0))
	draw_line(Vector2(r.position.x + 3, r.end.y - 3), Vector2(r.end.x - 18, r.end.y - 3), radio.tone, 6.0)
	draw_circle(r.position + Vector2(68, 60), 50, Color(radio.tone, 0.9))
	icon("who%d" % radio.who, r.position + Vector2(68, 46), 122)
	txt(str(Crew.of(radio.who).name).to_upper(), r.position + Vector2(136, 40), 34, ink(radio.tone, 0.30))
	draw_multiline_string(Kit.firm(), r.position + Vector2(136, 70), radio.text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 160, 25, 2, PAPER)
	for i in 4: draw_line(r.position + Vector2(r.size.x - 70 + i * 11, 38), r.position + Vector2(r.size.x - 70 + i * 11, 38 - 20.0 * absf(sin(clock * 9.0 + i * 1.7)) - 3.0), Color(radio.tone, 0.9), 6.0)
func txt_out(s: String, p: Vector2, sz: int, c: Color, align := 0) -> void: out(s, p, sz, c, align, 12)
static func road_tone(id: String) -> String: return {park = "4a2352", kitchen = "17243f", canyon = "5a1f18", lantern = "3b2f78"}[id]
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
	draw_polyline(pts, Color(INK, 0.80), 18.0 * big, true)
	draw_polyline(pts, PLUM.lightened(0.15), 10.0 * big, true)
	draw_polyline(pts, PAPER, 4.0 * big, true)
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
	out("RACE %d OF 4" % (ring.leg + 1) if cup else "RESULTS", Vector2(w * 0.5, 116), 92, GOLD, 1, 16)
	txt(ring.road_name(ring.track), Vector2(w * 0.5, 158), 32, PAPER, 1, Kit.plain())
	var all: Array = g.standing()
	var much := 1180.0
	for i in all.size():
		var c: RefCounted = all[i]
		var u := clampf(slide * 5.0 / 5.0 * 1.6 - i * 0.08, 0.0, 1.0)
		var r := Rect2(w * 0.5 - much * 0.5 + (1.0 - u) * (1.0 - u) * 500.0, 190 + i * 94, much, 82)
		var me: bool = c.seat >= 0
		patch(r, tone(c).darkened(0.12) if me else PLATE)
		var ink := PAPER
		txt(str(i + 1), r.position + Vector2(58, 62), 62, PLACE[mini(i, 3)] if not me else ink, 1)
		icon(face(c), r.position + Vector2(142, 34), 104)
		txt(c.name + ("   P%d" % (c.seat + 1) if me and ring.seats.size() > 1 else ""), r.position + Vector2(220, 57), 48, ink)
		txt(ring.exact(c.done) if c.done > 0.0 else "still out there", r.position + Vector2(much - (460 if cup else 60), 54), 36, ink, 2 if not cup else 0, Kit.plain())
		if cup:
			txt("+%d" % Race.POINTS[i], r.position + Vector2(much - 180, 56), 40, ink, 2)
			txt(str(ring.points.get(ring.key(c), 0)), r.position + Vector2(much - 46, 56), 46, ink, 2)
	rows_()
func clock_board(g: Node) -> void:
	var c: RefCounted = g.racers[0]
	out("NEW BEST!" if ring.record else "TIME TRIAL", Vector2(w * 0.5, 150), 110, GOLD if ring.record else PAPER, 1, 16)
	txt(ring.road_name(ring.track), Vector2(w * 0.5, 204), 34, PAPER, 1, Kit.plain())
	patch(Rect2(w * 0.5 - 400, 250, 800, 620), Color(PLATE, 0.96))
	txt(ring.exact(c.done), Vector2(w * 0.5, 386), 110, GOLD, 1, Kit.big())
	if ring.target > 0.0:
		var q: float = c.done - ring.target
		txt("%s%.2f against your best" % ["+" if q > 0.0 else "-", absf(q)], Vector2(w * 0.5, 446), 36, HOT if q > 0.0 else TEAL, 1)
	else: txt("The first one. Now there is a ghost to beat", Vector2(w * 0.5, 446), 32, Color(PAPER, 0.8), 1, Kit.plain())
	for i in c.laps.size():
		var y: float = 520.0 + i * 74.0
		txt("LAP %d" % (i + 1), Vector2(w * 0.5 - 320, y), 42, Color(PAPER, 0.7))
		txt(ring.exact(c.laps[i]), Vector2(w * 0.5 + 320, y), 48, GOLD if c.laps[i] == c.laps.min() else PAPER, 2)
	txt("Medals   %s   %s   %s" % [ring.exact(ring.medal(ring.track, 0)), ring.exact(ring.medal(ring.track, 1)), ring.exact(ring.medal(ring.track, 2))], Vector2(w * 0.5, 772), 30, Color(PAPER, 0.7), 1, Kit.plain())
	var m: int = ring.medal_of(ring.track, c.done)
	if m < 3: txt(["GOLD", "SILVER", "BRONZE"][m], Vector2(w * 0.5, 836), 60, PLACE[m], 1)
func podium() -> void:
	fade_top()
	var first: Array = ring.final[0]
	out("THE CUP GOES TO %s" % str(first[1]).to_upper() if first[3] < 0 or ring.seats.size() > 1 else "THE CUP IS YOURS!", Vector2(w * 0.5, 118), 104, GOLD, 1, 18)
	txt(["GENTLE", "QUICK", "WILD"][ring.set_.pace], Vector2(w * 0.5, 162), 36, PAPER, 1)
	# How it goes on for whoever took it.
	var b := Rect2(w * 0.5 - 640, 182, 1280, 144)
	var t := Color(Doll.TONES[Doll.tone_of(first[2])])
	patch(b, Color(PLATE, 0.95), Color(1, 1, 1, 0))
	draw_line(Vector2(b.position.x + 3, b.end.y - 3), Vector2(b.end.x - 18, b.end.y - 3), t, 6.0)
	draw_circle(b.position + Vector2(82, 70), 58, t)
	icon("who%d" % first[2], b.position + Vector2(82, 54), 142)
	draw_multiline_string(Kit.plain(), b.position + Vector2(166, 40), Crew.of(first[2]).end if ring.leg >= 3 else "", HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 210, 26, 4, PAPER)
	for i in ring.final.size():
		var q: Array = ring.final[i]
		var r := Rect2(w * 0.5 - 760 + (i % 4) * 384, 760 + (i / 4) * 98, 368, 86)
		var me: bool = q[3] >= 0
		patch(r, Color(Doll.TONES[ring.seats[q[3]].look.tone]).darkened(0.12) if me else PLATE)
		var ink := PAPER
		txt(str(i + 1), r.position + Vector2(44, 60), 46, ink, 1)
		icon("seat%d" % q[3] if me else "who%d" % q[2], r.position + Vector2(108, 34), 90)
		txt(q[1], r.position + Vector2(166, 58), 42, ink)
		txt(str(q[0]), r.position + Vector2(338, 58), 48, GOLD if not me else ink, 2)
	rows_()
# ---- pages
func fade_top() -> void: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, 420), Vector2(0, 420)]), PackedColorArray([Color(INK, 0.75), Color(INK, 0.75), Color(INK, 0), Color(INK, 0)]))
func logo(c: Vector2, wide_: float) -> void:
	var t: Texture2D = Kit.logo()
	if t == null: return
	var z_ := Vector2(wide_, wide_ * t.get_height() / t.get_width())
	grow(c, 1.0 + 0.012 * sin(clock * 2.0), 0.008 * sin(clock * 1.3))
	draw_texture_rect(t, Rect2(c - z_ * 0.5, z_), false)
	var m := c + Vector2(z_.x * 0.47, -z_.y * 0.30)
	patch(Rect2(m - Vector2(46, 21), Vector2(92, 42)), HOT, Color(1, 1, 1, 0), 8, 4.0)
	txt("BETA", m + Vector2(0, 12), 32, PAPER, 1)
	level()
# ---- a wheel: tyre, rim, spokes, and a picture in the middle that stays upright
var turned := {}
var stood := {}
func spin(id: String, on: bool) -> float:
	stood[id] = move_toward(stood.get(id, 0.0), 1.0 if on else 0.0, 0.10)
	turned[id] = fposmod(turned.get(id, 0.0) + lerpf(0.006, 0.13, stood[id]), TAU)
	return stood[id]
func disc(c: Vector2, rad: float, col: Color) -> void: draw_circle(c, rad, col, true, -1.0, true)
func wheel(c: Vector2, rad: float, tone_: Color, a: float) -> void:
	draw_set_transform_matrix(Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO) * Transform2D(a, c))
	for i in 22:
		var u := i * TAU / 22.0
		draw_line(Vector2.from_angle(u) * rad * 0.94, Vector2.from_angle(u) * rad * 1.035, Color("0c0818"), rad * 0.17)
	disc(Vector2.ZERO, rad, Color("151022"))
	draw_arc(Vector2.ZERO, rad * 0.90, 0, TAU, 56, Color("3a3150"), rad * 0.05, true)
	for i in 3: draw_arc(Vector2.ZERO, rad * 0.82, i * TAU / 3.0, i * TAU / 3.0 + 1.1, 16, Color(tone_.lightened(0.25), 0.95), rad * 0.035, true)
	disc(Vector2.ZERO, rad * 0.745, Color("e8edf8"))
	disc(Vector2.ZERO, rad * 0.715, tone_.darkened(0.5))
	disc(Vector2.ZERO, rad * 0.695, tone_)
	for i in 5:
		var u := i * TAU / 5.0
		var p := PackedVector2Array()
		for q: Array in [[0.40, 0.26], [0.64, 0.33], [0.64, -0.33], [0.40, -0.26]]: p.append(Vector2.from_angle(u + q[1]) * rad * q[0])
		draw_colored_polygon(p, tone_.darkened(0.72))
	level()
	disc(c, rad * 0.435, Color("cfd6e6"))
	disc(c, rad * 0.405, Color("1a1036"))
	draw_arc(c, rad * 0.66, -2.5, -1.2, 18, Color(1, 1, 1, 0.45), rad * 0.05, true)
func mark(key: String, c: Vector2, s: float) -> void:
	var d := PAPER
	match key:
		"cup":
			for x: int in [-1, 1]: draw_arc(c + Vector2(x * s * 0.30, -s * 0.16), s * 0.15, 0, TAU, 20, Color("e09a00"), s * 0.07, true)
			var p := PackedVector2Array()
			for i in 13: p.append(c + Vector2(cos(i * PI / 12.0) * s * 0.32, -s * 0.36 + sin(i * PI / 12.0) * s * 0.52))
			draw_colored_polygon(p, GOLD)
			draw_rect(Rect2(c + Vector2(-s * 0.06, s * 0.12), Vector2(s * 0.12, s * 0.16)), Color("e09a00"))
			draw_style_box(skin(d, 5), Rect2(c + Vector2(-s * 0.23, s * 0.25), Vector2(s * 0.46, s * 0.13)))
			txt("1", c + Vector2(0, s * 0.05), int(s * 0.46), INK, 1)
		"race":
			draw_line(c + Vector2(-s * 0.30, -s * 0.38), c + Vector2(-s * 0.30, s * 0.42), Color("cfd6e6"), s * 0.08)
			for x in 4: for y in 3:
				var wave := func (u: float) -> float: return sin(clock * 5.0 + u * 1.6) * s * 0.03
				var a := c + Vector2(-s * 0.27 + x * s * 0.17, -s * 0.37 + y * s * 0.16)
				draw_colored_polygon(PackedVector2Array([a + Vector2(0, wave.call(x)), a + Vector2(s * 0.17, wave.call(x + 1)), a + Vector2(s * 0.17, s * 0.16 + wave.call(x + 1)), a + Vector2(0, s * 0.16 + wave.call(x))]), Color("0a0614") if (x + y) % 2 == 0 else Color.WHITE)
		"trial":
			draw_rect(Rect2(c + Vector2(-s * 0.07, -s * 0.46), Vector2(s * 0.14, s * 0.14)), d)
			disc(c + Vector2(0, s * 0.05), s * 0.37, HOT)
			disc(c + Vector2(0, s * 0.05), s * 0.29, INK)
			for i in 12: draw_line(c + Vector2(0, s * 0.05) + Vector2.from_angle(i * TAU / 12.0) * s * 0.22, c + Vector2(0, s * 0.05) + Vector2.from_angle(i * TAU / 12.0) * s * 0.27, Color(d, 0.6), 2.5)
			draw_line(c + Vector2(0, s * 0.05), c + Vector2(0, s * 0.05) + Vector2.from_angle(floorf(clock * 4.0) * TAU / 40.0 - PI * 0.5) * s * 0.23, d, s * 0.055)
			disc(c + Vector2(0, s * 0.05), s * 0.045, d)
		"crew":
			for i in 3: icon("who%d" % [1, 6, 0][i], c + Vector2(s * [-0.24, 0.24, 0.0][i], s * [-0.10, -0.10, 0.10][i]), s * 0.66)
		"guide":
			for x: int in [-1, 1]: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.22), c + Vector2(x * s * 0.40, -s * 0.32), c + Vector2(x * s * 0.40, s * 0.22), c + Vector2(0, s * 0.32)]), TEAL if x < 0 else Color("2a9c86"))
			for i in 3: for x: int in [-1, 1]: draw_line(c + Vector2(x * s * 0.08, -s * 0.10 + i * s * 0.13), c + Vector2(x * s * 0.32, -s * 0.16 + i * s * 0.13), Color(PAPER, 0.9), s * 0.045)
		"options":
			for i in 3:
				var y := c.y - s * 0.24 + i * s * 0.24
				draw_line(Vector2(c.x - s * 0.36, y), Vector2(c.x + s * 0.36, y), Color(d, 0.45), s * 0.07)
				disc(Vector2(c.x + s * [-0.15, 0.18, -0.02][i], y), s * 0.10, [HOT, PLUM, TEAL][i])
		"leave":
			draw_style_box(skin(d, 6), Rect2(c + Vector2(-s * 0.36, -s * 0.36), Vector2(s * 0.34, s * 0.72)))
			var x := s * 0.04 * sin(clock * 4.0)
			draw_line(c + Vector2(-s * 0.10 + x, 0), c + Vector2(s * 0.24 + x, 0), HOT, s * 0.12)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.18 + x, -s * 0.20), c + Vector2(s * 0.43 + x, 0), c + Vector2(s * 0.18 + x, s * 0.20)]), HOT)
const HUB := {cup = "ff9a14", race = "e8252f", trial = "8a3cff", crew = "ff5a14", guide = "2f7bff", options = "35c94a", leave = "5a5278"}
func wheels() -> void:
	var m: Variant = ring.menu
	var high := size.y / k
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, 420), Vector2(0, 420)]), PackedColorArray([Color(INK, 0.80), Color(INK, 0.80), Color(INK, 0), Color(INK, 0)]))
	logo(Vector2(w * 0.5 - 10, 206), 960)
	# The road they stand on.
	var y0 := 812.0
	draw_polygon(PackedVector2Array([Vector2(0, y0 - 12), Vector2(w, y0 - 12), Vector2(w, high), Vector2(0, high)]), PackedColorArray([Color("2a2140"), Color("2a2140"), Color("0c0718"), Color("0c0718")]))
	for i in int(w / 60.0) + 2: draw_rect(Rect2(i * 60.0 - 30, y0 - 12, 30, 24), HOT if i % 2 else GOLD)
	draw_rect(Rect2(0, y0 + 12, w, 6), Color(INK, 0.35))
	var run := fposmod(clock * 120.0, 220.0)
	for i in int(w / 220.0) + 3: draw_rect(Rect2(i * 220.0 - run, 984, 120, 12), Color(PAPER, 0.85))
	var all: Array = m.rects(w)
	for i in all.size():
		var r: Rect2 = all[i]
		var q: Dictionary = m.rows[i]
		var big := i < 3
		var g := spin(q.key, i == m.at)
		var late := clampf(slide * 1.7 - i * 0.10, 0.0, 1.0)
		var rad := (150.0 if big else 54.0) * (1.0 + 0.13 * g)
		# The big ones stand on the kerb, the small ones hang above it.
		var c := Vector2(r.get_center().x + (1.0 - late) * (1.0 - late) * 900.0, (y0 - 12 - rad) if big else r.position.y + 60 - 5.0 * g)
		if big: draw_colored_polygon(oval(Vector2(c.x, y0 + 4), rad * 0.9, 16), Color(INK, 0.35))
		if g > 0.05 and big:
			for j in 5:
				var u := fposmod(clock * 2.2 + j * 0.2, 1.0)
				disc(Vector2(c.x - rad * (0.5 + u * 0.9), y0 - 22 - u * 44.0 - (j % 2) * 16), (10.0 + 24.0 * u) * g, Color(PAPER, 0.55 * (1.0 - u)))
		wheel(c, rad, Color(HUB[q.key]).lerp(Color.WHITE, 0.10 * g), turned[q.key] + late * 5.0)
		mark(q.key, c, rad * (0.62 if big else 0.64))
		var sz := 54 if big else 32
		var tag := Rect2(0, 0, wide(q.name, sz) + (88.0 if big else 36.0), 72 if big else 44)
		tag.position = Vector2(c.x - tag.size.x * 0.5, 832 if big else r.end.y - 48)
		patch(tag.grow((5.0 if big else 3.0) * g), HOT if g > 0.5 else PLATE, Color(1, 1, 1, 0.8 if big else 0.0), 16, 5.0 if big else 3.0)
		txt(q.name, tag.get_center() + Vector2(0, sz * 0.36), sz, PAPER, 1)
	var h: String = m.rows[m.at].get("hint", "")
	txt(h, Vector2(w * 0.5, 962), 32, PAPER, 1, Kit.plain())
	txt(Signs.b("A") + " / Enter  choose", Vector2(w - 50, 1050), 24, Color(PAPER, 0.6), 2, Kit.plain())
func oval(c: Vector2, a: float, b: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 28: p.append(c + Vector2(cos(i * TAU / 28.0) * a, sin(i * TAU / 28.0) * b))
	return p
# Road signs on one post, each pointing its own way.
func signs() -> void:
	var m: Variant = ring.menu
	var all: Array = m.rects(w)
	var high := size.y / k
	var mid := w * 0.5
	draw_rect(Rect2(mid - 17, 190, 34, high), Color("4a4560"))
	draw_rect(Rect2(mid - 17, 190, 10, high), Color("9a96b4"))
	disc(Vector2(mid, 188), 25, GOLD)
	for i in all.size():
		var q: Dictionary = m.rows[i]
		var g := spin(m.name() + q.key, i == m.at)
		var r: Rect2 = all[i]
		var away := 1.0 if i % 2 else -1.0
		var late := clampf(slide * 1.8 - i * 0.12, 0.0, 1.0)
		draw_set_transform_matrix(Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO) * Transform2D((1.0 - late) * 0.9 * away + [0.018, -0.014, 0.012, -0.02, 0.01][i % 5] + 0.012 * g * sin(clock * 6.0), Vector2.ONE * (1.0 + 0.05 * g), 0.0, r.get_center()) * Transform2D(0.0, -r.get_center()))
		var tip := 64.0
		var y := r.get_center().y
		var p := PackedVector2Array([Vector2(r.position.x, r.position.y), Vector2(r.end.x - tip, r.position.y), Vector2(r.end.x, y), Vector2(r.end.x - tip, r.end.y), Vector2(r.position.x, r.end.y)]) if away > 0 else PackedVector2Array([Vector2(r.position.x + tip, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x + tip, r.end.y), Vector2(r.position.x, y)])
		var c := Color([Color("0f8f84"), Color("1f5fd8"), Color("6a28d8"), Color("228a38"), Color("c8221a")][(i if q.key != "leave_now" else 4) % 5])
		draw_colored_polygon(Transform2D(0.0, Vector2(0, 8)) * p, Color(INK, 0.45))
		draw_colored_polygon(p, c if g < 0.5 else GOLD)
		var rim := PackedVector2Array()
		for v: Vector2 in p: rim.append(r.get_center() + (v - r.get_center()) * Vector2(0.955, 0.80))
		rim.append(rim[0])
		draw_polyline(rim, PAPER if g < 0.5 else INK, 5.0, true)
		txt(q.name, Vector2(r.get_center().x + away * -14.0, y + 22), 64, PAPER if g < 0.5 else INK, 1)
		for x: float in [-13.0, 13.0]: screw(Vector2(mid + x, r.position.y + 25))
		level()
# Settings: a stretch of road with a wheel on it for loud and quiet, plates for the rest.
func answers(r: Rect2, q: Dictionary) -> Array:
	var o_: Array = []
	if q.all.is_empty(): for i in 11: o_.append(Rect2(r.position.x + 520 + i * 63.0, r.position.y + 14, 63, r.size.y - 28))
	else: for i in q.all.size(): o_.append(Rect2(r.end.x - 30 - (q.all.size() - i) * 236.0, r.position.y + 16, 224, r.size.y - 32))
	return o_
func answer(r: Rect2, q: Dictionary, p: Vector2) -> int:
	var all := answers(r, q)
	for i in all.size(): if all[i].has_point(p): return i
	return -1
func setting(r: Rect2, q: Dictionary, on: bool) -> void:
	patch(r, GOLD if on else Color(PLATE, 0.90), Color(1, 1, 1, 0), 24, 4.0)
	var c := INK if on else PAPER
	txt(q.name, r.position + Vector2(40, r.size.y * 0.5 + 17), 50, c)
	var all := answers(r, q)
	if q.all.is_empty():
		var y := r.get_center().y + 14
		var a: float = all[0].get_center().x
		var b: float = all[10].get_center().x
		draw_line(Vector2(a - 12, y + 16), Vector2(b + 12, y + 16), Color("0a0616"), 16.0)
		for i in 11: draw_line(Vector2(all[i].get_center().x, y + 10), Vector2(all[i].get_center().x, y + 22), Color(PAPER, 0.7), 3.0)
		var at: float = all[clampi(q.on, 0, 10)].get_center().x
		turned[q.key] = move_toward(turned.get(q.key, at), at, 14.0)
		draw_line(Vector2(a, y + 16), Vector2(turned[q.key], y + 16), HOT, 8.0)
		wheel(Vector2(turned[q.key], y - 18), 28, Color(HUB.race if q.key == "music" else HUB.cup), turned[q.key] / 28.0)
		txt(str(q.on * 10), Vector2(r.position.x + 480, r.size.y * 0.5 + r.position.y + 14), 40, c, 2)
	else:
		for i in all.size():
			var yes: bool = i == q.on
			if yes: patch(all[i], HOT if on else PLUM, Color(1, 1, 1, 0), 14, 4.0)
			else: draw_style_box(hoop(Color(c, 0.35), 14, 3), all[i])
			txt(q.all[i], all[i].get_center() + Vector2(0, 14), 40, PAPER if yes else Color(c, 0.55), 1)
func page() -> void:
	var m: Variant = ring.menu
	var p: String = m.name()
	var t: Array = m.title()
	if p == "main":
		wheels()
		return
	if ring.mode == "menu" and not p in ["drivers", "karts", "crew"]: draw_rect(Rect2(0, 0, w, 1600), Color(INK, 0.66))
	if p in ["drivers", "karts", "crew"]: fade_top()
	if p == "crew": story()
	out(t[0], Vector2(w * 0.5, 110), fit(t[0], w - 200, 104), GOLD, 1, 18)
	if t[1] != "": txt(t[1], Vector2(w * 0.5, 158), 30, Color(PAPER, 0.92), 1, Kit.plain())
	if m.picks():
		choosing(p)
		return
	if p in ["pause", "leave"]:
		signs()
		return
	rows_()
	if p == "options" and m.rows[m.at].get("hint", "") != "": txt(m.rows[m.at].hint, Vector2(w * 0.5, 1030), 30, PAPER, 1, Kit.plain())
# ---- who drives, and in what. On the left everybody as they are, on the right all there is to choose from.
const STATS := ["SPEED", "PICK-UP", "STEERING", "WEIGHT"]
const SPANS := [[0.975, 1.04], [0.72, 1.30], [0.83, 1.15], [0.6, 1.55]]
func stat(s: Dictionary, i: int, karts: bool) -> float:
	var v: float = Race.FEEL[s.look.kind][i] + (Race.KARTS[s.kart][2][i] if karts else 0.0)
	return clampf(remap(v, SPANS[i][0], SPANS[i][1], 0.12, 1.0), 0.06, 1.0)
func bars(j: int, r: Rect2, cols: int, karts: bool) -> void:
	var s: Dictionary = ring.seats[j]
	var t := Color(Doll.TONES[s.look.tone])
	if t.v < 0.45: t = GOLD
	var lines_ := 4 / cols
	var each := Vector2(r.size.x / cols, r.size.y / lines_)
	for i in 4:
		var at := r.position + Vector2((i % cols) * each.x, (i / cols) * each.y)
		var key := "bar%d%d" % [j, i]
		turned[key] = lerpf(turned.get(key, 0.0), stat(s, i, karts), 0.16)
		var small := each.x < 300.0
		var from := 104.0 if small else 148.0
		txt(STATS[i], at + Vector2(0, each.y * 0.5 + (8 if small else 11)), 22 if small else 31, PAPER)
		var b := Rect2(at.x + from, at.y + each.y * 0.5 - (7 if small else 11), each.x - from - (8 if small else 34), 14 if small else 22)
		draw_style_box(skin(Color("0a0616"), 7), b)
		draw_style_box(skin(t, 7), Rect2(b.position + Vector2(2, 2), Vector2(maxf(10.0, (b.size.x - 4) * turned[key]), b.size.y - 4)))
func choosing(p: String) -> void:
	var m: Variant = ring.menu
	var all: Array = m.rects(w)
	var mid := w * 0.5
	var high := size.y / k
	# A darker half for the choices, cut at a slant.
	var in_ := (1.0 - slide) * (1.0 - slide) * 500.0
	var x0 := mid + 6 + in_
	draw_colored_polygon(PackedVector2Array([Vector2(x0 + 70, 172), Vector2(w + 10, 172), Vector2(w + 10, high), Vector2(x0 - 40, high)]), Color(INK, 0.72))
	draw_line(Vector2(x0 + 70, 172), Vector2(x0 - 40, high), GOLD, 7.0, true)
	if p == "drivers":
		for i in 3:
			var y := 196.0 + i * 226.0
			var tone_: Color = [TEAL, GOLD, HOT][i]
			draw_set_transform_matrix(Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO) * Transform2D(-PI * 0.5, Vector2(all[0].position.x - 26 + in_, y + 106)))
			txt(m.HEFT[i], Vector2.ZERO, 44, tone_, 1)
			level()
			draw_rect(Rect2(all[0].position.x - 16 + in_, y + 6, 6, 200), tone_)
	else: txt("YOUR COLOUR", Vector2(all[4].position.x + in_, 760), 34, GOLD)
	for i in all.size():
		var r: Rect2 = all[i]
		r.position.x += (1.0 - slide) * (1.0 - slide) * (500.0 + i * 40.0)
		person(i, m.rows[i], r)
	# The people.
	var n: int = ring.seats.size()
	var room := 800.0 / n
	for j in n:
		var s: Dictionary = ring.seats[j]
		var q: Dictionary = Crew.of(s.look.kind)
		var t := Color(Doll.TONES[s.look.tone])
		var c := mid - 420.0 + (j - (n - 1) * 0.5) * room
		var in_box := Rect2(c - room * 0.5 + 8, 812, room - 16, 236)
		patch(in_box, Color(PLATE, 0.94), Color(1, 1, 1, 0))
		draw_line(Vector2(in_box.position.x + 4, 815), Vector2(in_box.end.x - 4, 815), t, 6.0)
		var name_ := str(q.name if p == "drivers" else Race.KARTS[s.kart][0]).to_upper()
		if n == 1:
			out(name_, Vector2(in_box.position.x + 30, 894), 78, ink(t, 0.22), 0, 16, Kit.big())
			var past := in_box.position.x + 30 + Kit.big().get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 78).x + 30
			draw_multiline_string(Kit.firm(), Vector2(past, 864), q.what if p == "drivers" else Race.KARTS[s.kart][1], HORIZONTAL_ALIGNMENT_LEFT, in_box.end.x - past - 24, 23, 2, Color(PAPER, 0.88))
			bars(j, Rect2(in_box.position.x + 32, 912, in_box.size.x - 50, 124), 2, p == "karts")
		else:
			txt("P%d" % (j + 1), Vector2(in_box.position.x + 18, 862), 38, ink(t, 0.22))
			txt(name_, Vector2(in_box.end.x - 16, 862), fit(name_, in_box.size.x - 86, 42), PAPER, 2)
			bars(j, Rect2(in_box.position.x + 18, 878, in_box.size.x - 28, 160), 1, p == "karts")
		if ring.ready_.get(s.dev, false):
			grow(Vector2(c, 744), 1.0 + 0.04 * sin(clock * 9.0), -0.08)
			var tag := Rect2(-0, 0, 190, 78)
			tag.position = Vector2(c - 95, 706)
			patch(tag, HOT, PAPER, 18, 6.0)
			txt("READY!", Vector2(c, 764), 56, PAPER, 1)
			level()
	var a := Signs.b("A")
	var b_ := Signs.b("B")
	txt("%s / Enter  choose     %s / Esc  back" % [a, b_], Vector2(w * 0.5 + 420, 1052), 25, Color(PAPER, 0.8), 1, Kit.plain())
	if p == "drivers":
		var at: int = clampi(m.GRID.find(ring.seats[0].look.kind) / 3, 0, 2)
		txt(m.HEFTS[at], Vector2(w * 0.5 + 482, 912), 30, PAPER, 1, Kit.plain())
# The page of one: a name as big as a wall, and why they are here.
func story() -> void:
	var i: int = ring.menu.at
	var q: Dictionary = Crew.of(i)
	var t := Color(Doll.TONES[q.tone])
	var u := 1.0 - pow(1.0 - slide, 3.0)
	var r := Rect2(w * 0.5 + 110 + (1.0 - u) * 500.0, 196, 690, 800)
	patch(r, Color(PLATE, 0.94), Color(1, 1, 1, 0))
	draw_line(Vector2(r.position.x + 3, r.end.y - 4), Vector2(r.end.x - 18, r.end.y - 4), t, 8.0)
	var x := r.position.x + 44
	var much := r.size.x - 92
	var name_ := str(q.name).to_upper()
	out(name_, Vector2(x, r.position.y + 116), 100, ink(t, 0.20), 0, 20, Kit.big())
	txt(q.what, Vector2(x, r.position.y + 164), fit(q.what, much, 34), PAPER)
	draw_multiline_string(Kit.plain(), Vector2(x, r.position.y + 210), q.tale, HORIZONTAL_ALIGNMENT_LEFT, much, 27, 8, Color(PAPER, 0.92))
	txt("WANTS", Vector2(x, r.position.y + 492), 32, GOLD)
	draw_multiline_string(Kit.firm(), Vector2(x, r.position.y + 526), q.want, HORIZONTAL_ALIGNMENT_LEFT, much, 27, 2, PAPER)
	var v: Dictionary = Crew.of(q.rival)
	var o_ := Color(Doll.TONES[v.tone])
	txt("TO %s" % str(v.name).to_upper(), Vector2(x + 128, r.position.y + 612), 32, ink(o_, 0.25))
	draw_circle(Vector2(x + 54, r.position.y + 634), 48, o_)
	icon("who%d" % q.rival, Vector2(x + 54, r.position.y + 621), 116)
	draw_multiline_string(Kit.firm(), Vector2(x + 128, r.position.y + 646), "\u201c%s\u201d" % q.rivals, HORIZONTAL_ALIGNMENT_LEFT, much - 130, 26, 3, PAPER)
	icon("kart%d" % q.kart, Vector2(x + 54, r.position.y + 744), 120)
	txt("DRIVES THE %s" % str(Race.KARTS[q.kart][0]).to_upper(), Vector2(x + 128, r.position.y + 744), 32, GOLD)
	txt(Race.KARTS[q.kart][1], Vector2(x + 128, r.position.y + 774), 24, Color(PAPER, 0.8), 0, Kit.plain())
	if not ring.hud.radio.is_empty() and radio.who == i and radio.age < 3.6: speech(Rect2(w * 0.5 - 380, 868, 460, 122))
	txt("%s / Enter  a word from %s" % [Signs.b("A"), q.name], Vector2(w * 0.5 - 150, 1036), 26, Color(PAPER, 0.85), 1, Kit.plain())
func rows_() -> void:
	var m: Variant = ring.menu
	var p: String = m.name()
	var all: Array = m.rects(w)
	for i in all.size():
		var q: Dictionary = m.rows[i]
		var r: Rect2 = all[i]
		var on: bool = i == m.at
		r.position.y += (1.0 - slide) * (1.0 - slide) * (30.0 + i * 6.0)
		if on: r = r.grow(6.0)
		match p:
			"tracks": card(r, q, on)
			"pace":
				patch(r, Color("4a24a0") if on else PLATE)
				dial(r.position + Vector2(r.size.x * 0.5, 172), 132, i, Color(m.PACES[i][2]), spin("pace%d" % i, on))
				txt(q.name, Vector2(r.get_center().x, r.position.y + 298), 76, GOLD if on else PAPER, 1)
				flow(q.hint, r.position + Vector2(40, 344), r.size.x - 80, 28, Color(PAPER, 0.85))
				if ring.job == "cup" and ring.cup_best[i] > 0: txt(["", "BRONZE", "SILVER", "GOLD"][ring.cup_best[i]], Vector2(r.get_center().x, r.position.y + 236), 30, HOT, 1)
			"crew":
				var t := Color(Doll.TONES[Doll.tone_of(q.n)])
				patch(r, t if on else PLATE, Color(1, 1, 1, 0) if on else Color(1, 1, 1, 0.8))
				icon(q.icon, r.get_center() - Vector2(0, 26), 160)
				txt(str(q.name).to_upper(), Vector2(r.get_center().x, r.end.y - 14), 34, INK if on and q.n == 1 else PAPER, 1)
			"guide":
				patch(r, Color("3a2080") if on else Color(PLATE, 0.92), Color(1, 1, 1, 0), 26, 4.0)
				var c := Vector2(r.position.x + 78, r.get_center().y)
				var g := spin("g%d" % i, on)
				wheel(c, 56 + 5 * g, Color(["2f7bff", "17c3b2", "e8252f", "5a5278", "8a3cff", "ff9a14", "ff5a14", "35c94a", "c8221a", "ffb21a"][i]), turned["g%d" % i])
				txt(str(i + 1), c + Vector2(0, 14), 42, PAPER, 1)
				txt(q.name, r.position + Vector2(160, 54), 48, GOLD if on else PAPER)
				var pad: bool = ring.last >= 0
				txt(Signs.say(q.pad), Vector2(r.position.x + 160, r.position.y + 92), 32, PAPER if pad else Color(PAPER, 0.5))
				if q.keys != q.pad: txt(q.keys, Vector2(r.position.x + 200 + wide(Signs.say(q.pad), 32), r.position.y + 92), 32, PAPER if not pad else Color(PAPER, 0.5))
				txt(q.hint, r.position + Vector2(160, 129), 24, Color(PAPER, 0.8), 0, Kit.plain())
			"options": setting(r, q, on)
			_:
				patch(r, HOT if on else PLATE)
				txt(q.name, r.get_center() + Vector2(0, 16), 48, PAPER, 1)
# How fast: a dial, and the needle of the chosen one trembles.
func dial(c: Vector2, rad: float, n: int, t: Color, g: float) -> void:
	draw_arc(c, rad, PI * 0.86, PI * 2.14, 44, Color("0a0616"), 34.0, true)
	draw_arc(c, rad, PI * 0.88, PI * 0.88 + PI * 1.24 * [0.30, 0.62, 1.0][n], 36, t, 22.0, true)
	for i in 9:
		var v := Vector2.from_angle(PI * 0.88 + PI * 1.24 * i / 8.0)
		draw_line(c + v * (rad - 40), c + v * (rad - 26), Color(PAPER, 0.7), 5.0)
	var a: float = PI * 0.88 + PI * 1.24 * [0.27, 0.59, 0.95][n] * lerpf(0.55, 1.0, g) + 0.03 * g * sin(clock * 31.0)
	draw_line(c, c + Vector2.from_angle(a) * (rad - 34), HOT, 11.0, true)
	disc(c, 20, PAPER)
	disc(c, 9, t)
func card(r: Rect2, q: Dictionary, on: bool) -> void:
	patch(r, Color("4a24a0") if on else PLATE)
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
	draw_polyline(pts, GOLD if on else PAPER, 5.0, true)
	txt(q.name, Vector2(r.position.x + 30, r.end.y - 50), 52, GOLD if on else PAPER)
	txt(q.hint, Vector2(r.position.x + 30, r.end.y - 20), 24, Color(PAPER, 0.85), 0, Kit.plain())
	var b: Dictionary = ring.best.get(q.id, {})
	if ring.job == "trial" and b.has("time"): txt(ring.exact(b.time), Vector2(r.end.x - 34, r.end.y - 44), 46, GOLD, 2)
func person(i: int, q: Dictionary, r: Rect2) -> void:
	var who: Array = []
	for d: int in ring.curs: if ring.curs[d] == i and ring.seat_of(d) >= 0: who.append(ring.seat_of(d))
	var has: Array = []
	for j in ring.seats.size(): if (ring.seats[j].kart if q.key == "kart" else ring.seats[j].look[q.key]) == q.n: has.append(j)
	var on := not who.is_empty()
	if on: r = r.grow(5.0)
	match q.key:
		"tone": patch(r, Color(Doll.TONES[q.n]), Color(1, 1, 1, 0), 18, 4.0)
		"kind":
			patch(r, (Color(Doll.TONES[Doll.tone_of(q.n)]) if q.n >= 0 else PLUM) if on else PLATE, Color(1, 1, 1, 0) if on else Color(1, 1, 1, 0.8), 24, 4.0)
			if q.n < 0: txt("?", r.get_center() + Vector2(0, 46), 170, GOLD, 1)
			else: icon(q.icon, r.get_center() - Vector2(0, 34), 216)
			txt(str(q.name).to_upper(), Vector2(r.get_center().x, r.end.y - 13), 32, INK if on and q.n == 1 else PAPER, 1)
		"kart":
			patch(r, Color("4a24a0") if on else PLATE, Color(1, 1, 1, 0.8), 24, 4.0)
			icon(q.icon, r.get_center() - Vector2(0, 18), 204)
			txt(str(q.name).to_upper(), Vector2(r.get_center().x, r.end.y - 42), 46, GOLD if on else PAPER, 1)
			txt(q.hint, Vector2(r.get_center().x, r.end.y - 15), 22, Color(PAPER, 0.85), 1, Kit.plain())
	for j in has.size(): flag(r.position + Vector2(20 + j * 28, 18), has[j], 15)
	for j in who.size():
		var c := Color(Doll.TONES[ring.seats[who[j]].look.tone]).lerp(PAPER, 0.35)
		draw_style_box(edge(c, j * 4), r.grow(2 + j * 5))
		if ring.seats.size() > 1: txt("P%d" % (who[j] + 1), Vector2(r.end.x - 8 - j * 34, r.position.y - 4), 24, PAPER, 2)
func flag(p: Vector2, i: int, s: float) -> void:
	draw_circle(p, s, INK)
	draw_circle(p, s - 3, Color(Doll.TONES[ring.seats[i].look.tone]))
	txt(str(i + 1), p + Vector2(0, 7), 19, PAPER, 1)
func edge(c: Color, _n: int) -> StyleBoxFlat:
	var b: StyleBoxFlat = skin(Color(c, 0.0), 8).duplicate()
	b.set_border_width_all(5)
	b.border_color = c
	b.draw_center = false
	return b
