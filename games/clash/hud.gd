extends Control
# Everything flat: percents, stocks, the clock, words over the fighters, the
# menus and the training sheet. Knows nothing about rules; ring.gd fills it.
const Signs := preload("res://signs.gd")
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
	if ring.mode in ["fight", "over"]: fight()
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
	var w2 := f.get_string_size("CLASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 210).x
	solid(Vector2(-w2 * 0.5, 92), "CLASH", 210, Color("fff0b0"), Color("ffb020"), a, 13)
	draw_set_transform(mid, -0.07, Vector2.ONE * k)
	var r := Rect2(-w2 * 0.5 + 10, -104, 96, 38)
	round_box(r, Color(Color("ff3f5e"), a), 8)
	text(r.position + Vector2(0, 29), "BETA", 28, Color(PAPER, a), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func shade_(r: Rect2, top: Color, low: Color): draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, low, low]))

func title():
	var k := 1.0 - pow(1.0 - clampf(t / 0.7, 0, 1), 3.0)
	shade_(Rect2(0, 0, size.x, 300), Color(INK, 0.55), Color(INK, 0))
	shade_(Rect2(0, size.y - 190, size.x, 190), Color(INK, 0), Color(INK, 0.85))
	logo(Vector2(size.x * 0.5, 178), lerpf(1.5, 1.0, k), k)
	if t > 0.8: text(Vector2(0, size.y - 52), "PRESS  %s  OR  ENTER" % Signs.b("A"), 30, Color(PAPER, 0.55 + 0.45 * sin(t * 4.0)), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8)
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
	text(Vector2(0, size.y - 22), Signs.b("A") + " / Enter  skip", 14, Color(PAPER, 0.5), Kit.plain(), HORIZONTAL_ALIGNMENT_CENTER, size.x)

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
		for b in [[F.A, Signs.b("A")], [F.B, Signs.b("B")], [F.JUMP, "JUMP"], [F.GUARD, "SHIELD"], [F.Z, "GRAB"]]:
			text(o + Vector2(-36 + i * 58, 56), b[1], 14, HOT if p.held & b[0] else Color(PAPER, 0.6), Kit.bold(), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
			i += 1

# ---- Menus -----------------------------------------------------------------
# Shards: the screen is cut along one slant, and every choice is a piece of it.
const SLANT := 0.24                  # how far an edge leans for every pixel down
const RED := Color("f0304f")
const BLUE := Color("2a7bff")
const TEAL := Color("0fb5a6")
const VIOLET := Color("8a4bf5")
const DULL := Color("3a4170")
var page_t := 0.0
var lit := {}                        # how far a piece stands out
const PAIRS := [["kite", "sable"], ["brick", "wren"], ["juno", "mako"], ["pepper", "pip"]]

func slab(x0: float, x1: float, y0: float, y1: float, base := 0.0) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0 - (y0 - base) * SLANT, y0), Vector2(x1 - (y0 - base) * SLANT, y0), Vector2(x1 - (y1 - base) * SLANT, y1), Vector2(x0 - (y1 - base) * SLANT, y1)])
func inside(h: Array, p: Vector2) -> bool: return h[0].has_point(p) if h[0] is Rect2 else Geometry2D.is_point_in_polygon(p, h[0])
func out(i: int) -> float: return lit.get("%s%d" % [ring.menu.name(), i], 0.0)
func ink_line(poly: PackedVector2Array, c: Color, w: float):
	var o := poly.duplicate()
	o.append(poly[0])
	draw_polyline(o, c, w, true)
static func moved(poly: PackedVector2Array, by: Vector2, k := 1.0) -> PackedVector2Array:
	var mid := Vector2.ZERO
	for p in poly: mid += p / poly.size()
	var o := PackedVector2Array()
	for p in poly: o.append(mid + (p - mid) * k + by)
	return o
# A picture, only where the piece is.
func pictured(poly: PackedVector2Array, pic: Texture2D, r: Rect2, tone: Color, flip := false):
	if pic == null: return
	for part in Geometry2D.intersect_polygons(poly, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])):
		var uv := PackedVector2Array()
		for p in part:
			var q: Vector2 = (p - r.position) / r.size
			uv.append(Vector2(1.0 - q.x if flip else q.x, q.y))
		draw_colored_polygon(part, tone, uv, pic)
func striped(poly: PackedVector2Array, box: Rect2, c: Color):
	for i in 14:
		var x := box.position.x - 200 + fposmod(i * 110.0 + t * 22.0, box.size.x + 500.0)
		for part in Geometry2D.intersect_polygons(poly, slab(x, x + 34, box.position.y - 40, box.end.y + 40, box.position.y)): draw_colored_polygon(part, c)
static func box_of(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly: r = r.expand(p)
	return r
func leaning(p: Vector2, s: String, px: int, c: Color, deep: Color, thick := 6, how := 0):
	var f := Kit.big()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_set_transform(p, -0.05, Vector2.ONE)
	solid(Vector2(-w * 0.5 * how, 0), s, px, c, deep, 1.0, thick)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func menu():
	var m = ring.menu
	page_t += 1.0 / 60.0
	for i in m.rows.size():
		var id := "%s%d" % [m.name(), i]
		lit[id] = move_toward(lit.get(id, 0.0), 1.0 if i == m.at else 0.0, 0.12)
	match m.name():
		"main": first_page(m)
		"pause":
			draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.60))
			strips(m)
		"lab", "options": chips(m)
		"guide": guide(m)

# One big piece with two fighters in it, and four to the right of it.
func pieces() -> Array:
	var W := size.x
	var H := size.y - 54.0
	var x := W * 0.655
	return [slab(-40, x - 8, 0, H), slab(x + 4, W + 300, 0, H * 0.40), slab(x + 4, W + 300, H * 0.40 + 12, H * 0.655), slab(x + 4, W + 300, H * 0.655 + 12, H * 0.855), slab(x + 4, W + 300, H * 0.855 + 12, H)]
func first_page(m):
	var W := size.x
	var k := 1.0 - pow(1.0 - clampf(page_t / 0.35, 0, 1), 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var all := pieces()
	var tone := [RED, Color("ff9d1e"), VIOLET, TEAL, DULL]
	var who := ["", "brick" , "juno", "pip", ""]
	var pair: Array = PAIRS[ring.cast_ % PAIRS.size()] if ring.cast_ >= 0 else PAIRS[0]
	if "brick" in pair: who[1] = "mako"
	if "juno" in pair: who[2] = "wren"
	if "pip" in pair: who[3] = "kite"
	var order := range(5)
	order.sort_custom(func (a, b): return out(a) < out(b))
	for i in order:
		var g := out(i)
		var poly := moved(all[i], Vector2((-1.0 if i == 0 else 1.0) * (1.0 - k) * W * 0.7 - (10.0 * g if i > 0 else 0.0), 0), 1.0 + (0.012 if i == 0 else 0.035) * g)
		var b := box_of(poly)
		hits.append([all[i], i])
		if g > 0.0: draw_colored_polygon(moved(poly, Vector2(10, 12) * g), Color(0, 0, 0, 0.5))
		var c: Color = tone[i].darkened(0.52 * (1.0 - g))
		draw_polygon(poly, [c.lightened(0.10), c.lightened(0.04), c.darkened(0.35), c.darkened(0.25)])
		var dim := Color.WHITE.lerp(Color(0.50, 0.50, 0.66), 1.0 - g)
		if i == 0:
			# Two halves, and the crack between them.
			var mid := b.size.x * 0.44
			var other := slab(mid, 3000, -60, size.y + 60)
			for part in Geometry2D.intersect_polygons(poly, other): draw_colored_polygon(part, BLUE.darkened(0.52 * (1.0 - g)))
			striped(poly, b, Color(1, 1, 1, 0.05 + 0.04 * g))
			var tall := size.y * 1.02
			pictured(poly, ring.faces.of(pair[0], 0, 2), Rect2(-size.x * 0.055 + 8.0 * sin(t * 0.7), size.y * 0.10, tall * 0.80, tall * 0.98), dim)
			for part in Geometry2D.intersect_polygons(poly, other): pictured(part, ring.faces.of(pair[1], 0, 2), Rect2(size.x * 0.215 - 8.0 * sin(t * 0.7), size.y * 0.10, tall * 0.80, tall * 0.98), dim, true)
			var crack := PackedVector2Array()
			for j in 15:
				var y := j * size.y / 14.0
				crack.append(Vector2(mid - y * SLANT + (13.0 if j % 2 else -13.0) + 3.0 * sin(t * 13.0 + j * 2.0), y))
			draw_polyline(crack, INK, 22.0, true)
			draw_polyline(crack, HOT if g > 0.5 else Color("8a86b8"), 9.0, true)
			if g > 0.5: draw_polyline(crack, Color.WHITE, 3.0, true)
		else:
			striped(poly, b, Color(1, 1, 1, 0.05 + 0.05 * g))
			if who[i] != "":
				var tall: float = b.size.y * [0, 1.35, 1.75, 2.0][i]
				pictured(poly, ring.faces.of(who[i], 0, 2 if i == 1 else 1), Rect2(W - tall * [0, 0.74, 0.70, 0.66][i], b.position.y + b.size.y * [0, 0.02, 0.0, -0.10][i], tall * 0.82, tall), dim, true)
		shade_poly(poly, b, Color(INK, 0.0), Color(INK, 0.62))
		ink_line(poly, HOT if g > 0.5 else INK, 6.0 if g > 0.5 else 3.0)
		if g > 0.0 and g < 1.0 and i == m.at:
			var x := b.position.x + b.size.x * g * 1.3
			for part in Geometry2D.intersect_polygons(poly, slab(x - 90, x, -60, size.y + 60, b.get_center().y)): draw_colored_polygon(part, Color(1, 1, 1, 0.35 * (1.0 - g)))
		var px: int = [150, 76, 60, 52, 40][i]
		var low: Vector2 = poly[3]
		var c2 := PAPER if g > 0.5 else Color("b9bbdc")
		leaning(Vector2(64, b.end.y - 46) if i == 0 else low + Vector2(30 + (b.size.y - 16) * SLANT * 0.0 + 22, -20), m.rows[i].name, px, c2, tone[i].lightened(0.25) if g > 0.5 else tone[i].darkened(0.2), 8 if i == 0 else 5)
	logo(Vector2(196, 74), 0.40, k)
	var y := size.y - 54.0
	draw_rect(Rect2(0, y, W, 54), INK)
	draw_rect(Rect2(0, y, W, 3), HOT)
	text(Vector2(34, y + 36), m.rows[m.at].hint, 22, PAPER, Kit.bold())
	text(Vector2(0, y + 35), Signs.b("A") + " / Enter  choose", 16, Color(PAPER, 0.55), Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, W - 34)
func shade_poly(poly: PackedVector2Array, b: Rect2, up: Color, low: Color):
	for part in Geometry2D.intersect_polygons(poly, slab(b.position.x - 400, b.end.x + 400, b.position.y + b.size.y * 0.55, b.end.y + 10, b.end.y)):
		var c := PackedColorArray()
		for p in part: c.append(up.lerp(low, clampf((p.y - b.position.y - b.size.y * 0.55) / (b.size.y * 0.45), 0, 1)))
		draw_polygon(part, c)

# Paused: strips that shoot in along the slant, and whoever stopped the fight.
func strips(m):
	var k := 1.0 - pow(1.0 - clampf(page_t / 0.22, 0, 1), 3.0)
	var W := size.x
	var f = ring.world.fighters[0]
	var c: Color = SEATS[f.seat]
	var wall := moved(slab(-60, W * 0.50, 0, size.y), Vector2((k - 1.0) * W * 0.6, 0))
	draw_colored_polygon(wall, Color(c.darkened(0.55), 0.94))
	striped(wall, box_of(wall), Color(1, 1, 1, 0.05))
	var tall := size.y * 1.05
	pictured(wall, ring.faces.of(f.kit.id, ring.coats[f.seat] if f.seat < ring.coats.size() else 0, 2), Rect2(-70 + (k - 1.0) * W * 0.6, size.y * 0.12, tall * 0.82, tall), Color.WHITE)
	draw_polyline(PackedVector2Array([wall[1], wall[2]]), HOT, 8.0, true)
	leaning(Vector2(40, size.y - 40), "PAUSED", 104, PAPER, c, 7)
	var n: int = m.rows.size()
	var h := 74.0
	var y0 := (size.y - n * (h + 12)) * 0.5
	for i in n:
		var g := out(i)
		var y := y0 + i * (h + 12)
		var late := 1.0 - pow(1.0 - clampf((page_t - 0.03 * i) / 0.20, 0, 1), 3.0)
		var poly := moved(slab(W * 0.565 - 34 * g, W + 260, y, y + h), Vector2((1.0 - late) * W * 0.6, 0))
		hits.append([poly, i])
		draw_colored_polygon(moved(poly, Vector2(6, 7)), Color(0, 0, 0, 0.4))
		draw_colored_polygon(poly, Color(INK, 0.92).lerp(HOT, g))
		if g < 0.5: draw_polyline(PackedVector2Array([poly[0], poly[3]]), Color(PAPER, 0.35), 5.0, true)
		text(poly[3] + Vector2(48, -20), m.rows[i].name, 44, PAPER.lerp(INK, g), Kit.big())

# Settings and the training page: every answer lies open, the one that counts is lit.
func chips(m):
	var W := size.x
	var lab: bool = m.name() == "lab"
	var pausing: bool = ring.mode == "pause"
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.86 if pausing else 1.0))
	if not pausing:
		striped(PackedVector2Array([Vector2.ZERO, Vector2(W, 0), size, Vector2(0, size.y)]), Rect2(Vector2.ZERO, size), Color(BLUE, 0.05))
	headline("TRAINING" if lab else "SETTINGS", TEAL if not lab else Color("ff9d1e"))
	var most: int = mini(m.rows.size(), m.beside())
	var h := 58.0
	var gap := minf(78.0, (size.y - 330.0) / most)
	var y0 := 150.0
	for i in most:
		var q: Dictionary = m.rows[i]
		var g := out(i)
		var y := y0 + i * gap
		var tag_ := slab(40 + 18 * g + (y0 + 500 - y) * SLANT * 0.5, 372 + 18 * g + (y0 + 500 - y) * SLANT * 0.5, y, y + h, y + h)
		hits.append([Rect2(0, y, 400, h), i])
		draw_colored_polygon(tag_, DULL.darkened(0.45).lerp(HOT, g))
		text(tag_[3] + Vector2(24, -20), q.name, 25, PAPER.lerp(INK, g), Kit.bold())
		var x := tag_[2].x + 12
		var n: int = q.chips.size()
		var all := 0.0
		for s: String in q.chips: all += maxf(56.0, Kit.big().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 38.0) + 8.0
		var tight := minf(1.0, (W - 50.0 - x) / all)
		for j in n:
			var on: bool = j == q.on
			var s: String = q.chips[j]
			var wide := (maxf(56.0, Kit.big().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 38.0) + 8.0) * tight - 8.0
			var poly := slab(x, x + wide, y + 6, y + h - 6, y + h)
			var fill := HOT if on and g > 0.5 else PAPER if on else Color(PAPER, 0.09 + 0.05 * g)
			draw_colored_polygon(poly, fill)
			var px := 23
			while px > 13 and Kit.big().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide - 20: px -= 1
			text(Vector2(poly[3].x + (h - 12) * SLANT * 0.5, y + h * 0.5 + px * 0.36), s, px, INK if on else Color(PAPER, 0.70), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, wide)
			hits.append([poly, i, j])
			x += wide + 8.0
	if lab:
		var n: int = m.rows.size() - most
		var wide := (W - 150.0) / n
		var y := size.y - 142.0
		for i in n:
			var g := out(most + i)
			var poly := slab(60 + i * wide, 60 + (i + 1) * wide - 10, y - 8 * g, y + 60, y + 60)
			hits.append([poly, most + i])
			draw_colored_polygon(poly, DULL.darkened(0.25).lerp(HOT, g))
			var px := 27
			while px > 12 and Kit.big().get_string_size(m.rows[most + i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide - 40: px -= 1
			text(Vector2(poly[3].x + 7, y + 40), m.rows[most + i].name, px, PAPER.lerp(INK, g), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, wide - 10)
	footer(m.rows[m.at].get("hint", ""), "‹ ›  change        %s / Esc  back" % Signs.b("B"))
func headline(s: String, c: Color):
	var poly := PackedVector2Array([Vector2(-10, -10), Vector2(560, -10), Vector2(530, 112), Vector2(-10, 112)])
	draw_colored_polygon(poly, c.darkened(0.15))
	striped(poly, Rect2(0, 0, 560, 112), Color(1, 1, 1, 0.08))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 112), Vector2(size.x * 0.8, 112), Vector2(size.x * 0.8 - 6, 118), Vector2(-10, 118)]), HOT)
	leaning(Vector2(44, 96), s, 84, PAPER, c.darkened(0.45), 6)
func footer(hint: String, how: String):
	text(Vector2(44, size.y - 26), hint, 20, PAPER, Kit.bold())
	text(Vector2(0, size.y - 26), how, 16, Color(PAPER, 0.55), Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 40)

# One guide with three leaves.
func guide(m):
	var W := size.x
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.90 if ring.mode == "pause" else 1.0))
	headline("GUIDE", VIOLET)
	var x := 590.0
	for i in m.TABS.size():
		var on: bool = i == m.tab
		var wide := Kit.big().get_string_size(m.TABS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 56.0
		var poly := slab(x, x + wide, 38 if on else 48, 104, 104)
		draw_colored_polygon(poly, HOT if on else DULL.darkened(0.2))
		text(poly[3] + Vector2(34, -18), m.TABS[i], 30, INK if on else PAPER, Kit.big())
		hits.append([poly, -1, i])
		x += wide + 8.0
	match m.tab:
		0: controls(m)
		1: reading(m, 150.0)
		2:
			faces(m)
			reading(m, 262.0)
	footer("", Signs.say("L1  R1  or  Q  E   turn the page        B / Esc  back"))
func controls(m):
	var n: int = m.rows.size()
	var gap := (size.y - 240.0) / (n + 1)
	var y0 := 148.0
	var a := size.x * 0.30
	var b := size.x * 0.66
	text(Vector2(a + 26, y0 + 28), "CONTROLLER", 22, HOT, Kit.big())
	text(Vector2(b + 26, y0 + 28), "KEYBOARD", 22, HOT, Kit.big())
	for i in n:
		var q: Dictionary = m.rows[i]
		var y := y0 + (i + 1) * gap
		var g := out(i)
		draw_colored_polygon(slab(40, a, y, y + gap - 6, y + gap), DULL.darkened(0.35).lerp(HOT, g))
		draw_colored_polygon(slab(a + 6, b, y, y + gap - 6, y + gap), Color(PAPER, 0.08 + 0.05 * g))
		draw_colored_polygon(slab(b + 6, size.x - 30, y, y + gap - 6, y + gap), Color(PAPER, 0.08 + 0.05 * g))
		var ty := y + gap * 0.5 + 5
		text(Vector2(60, ty), q.name, 21, PAPER.lerp(INK, g), Kit.bold())
		text(Vector2(a + 28, ty), Signs.say(q.pad), 21, PAPER, Kit.bold())
		text(Vector2(b + 28, ty), q.keys, 21, PAPER, Kit.bold())
		hits.append([Rect2(40, y, size.x - 80, gap), i])
func reading(m, top: float):
	var tall := 38.0
	var wide := 500.0
	var room := int((size.y - top - 74.0) / tall)
	var from := 1 if m.tab == 2 else 0
	var count: int = m.rows.size() - from
	m.scroll = clampi(m.scroll, m.at - from - room + 1, maxi(0, m.at - from))
	if m.at - from <= 1: m.scroll = 0
	m.scroll = clampi(m.scroll, 0, maxi(0, count - room))
	for i in mini(room, count - m.scroll):
		var n: int = i + m.scroll + from
		var q: Dictionary = m.rows[n]
		var y := top + i * tall
		if q.get("head", false):
			text(Vector2(52, y + 28), q.name, 22, HOT, Kit.big())
			draw_rect(Rect2(52, y + 33, wide - 40, 2), Color(HOT, 0.5))
			continue
		var g := out(n)
		hits.append([Rect2(40, y, wide, tall - 4), n])
		if g > 0.0: draw_colored_polygon(slab(44, 44 + wide * lerpf(0.6, 1.0, g), y, y + tall - 4, y + tall), Color(HOT, g))
		text(Vector2(66, y + 25), q.name, 20, PAPER.lerp(INK, g), Kit.bold())
		if q.has("press"): text(Vector2(66, y + 25), Signs.say(q.press), 20, Color(PAPER, 0.75).lerp(INK, g), Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, wide - 52)
	if count > room:
		var r := Rect2(26, top, 5, room * tall)
		draw_rect(r, Color(PAPER, 0.15))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y * m.scroll / count), Vector2(5, r.size.y * room / count)), HOT)
	var now: Dictionary = m.rows[m.at]
	var x := 600.0
	var w := size.x - x - 50.0
	var card := PackedVector2Array([Vector2(x + 36, top), Vector2(size.x - 24, top), Vector2(size.x - 50, size.y - 74), Vector2(x - 24, size.y - 74)])
	draw_colored_polygon(card, Color(DULL.darkened(0.55), 0.95))
	draw_polyline(PackedVector2Array([card[0], card[3]]), HOT, 5.0, true)
	if m.tab == 2: pictured(card, ring.faces.of(m.Moves.ORDER[m.study_of]), Rect2(size.x - 330, size.y - 74 - 366, 300, 366), Color(1, 1, 1, 0.9))
	var ww := w - (250.0 if m.tab == 2 else 40.0)
	text(Vector2(x + 56, top + 62), now.name, 46 if now.name.length() < 18 else 36, HOT, Kit.big())
	draw_multiline_string(Kit.bold(), Vector2(x + 50, top + 116), Signs.say(now.get("how", "")) if m.tab == 1 else now.get("how", ""), HORIZONTAL_ALIGNMENT_LEFT, ww, 24, 4, PAPER)
	draw_multiline_string(Kit.plain(), Vector2(x + 40, top + 246), now.get("why", ""), HORIZONTAL_ALIGNMENT_LEFT, ww, 22, 6, Color(PAPER, 0.8))
# Whose moves these are: everybody side by side.
func faces(m):
	var all: Array = m.Moves.ORDER
	var gap := (size.x - 96.0) / all.size()
	var on_row: bool = m.at == 0
	for i in all.size():
		var on: bool = i == m.study_of
		var poly := slab(60 + i * gap, 60 + (i + 1) * gap - 10, 136, 240, 240)
		draw_colored_polygon(poly, DULL.darkened(0.45) if not on else VIOLET)
		pictured(poly, ring.faces.of(all[i]), Rect2(poly[3].x + 10 + (gap - 130) * 0.5, 128, 120, 146), Color.WHITE if on else Color(0.55, 0.55, 0.68))
		for part in Geometry2D.intersect_polygons(poly, slab(0, size.x + 100, 214, 240, 240)): draw_colored_polygon(part, Color(INK, 0.8))
		text(Vector2(poly[3].x + 3, 234), m.Moves.of(all[i]).name, 18, HOT if on else PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, gap - 10)
		if on: ink_line(poly, HOT if on_row else PAPER, 5.0 if on_row else 3.0)
		hits.append([poly, 0, i])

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
	text(Vector2(x + 30, size.y - 34), Signs.say("A / Enter  again          B / Esc  change fighters"), 20, Color(PAPER, a), Kit.bold())
