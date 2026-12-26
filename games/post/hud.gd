extends Control
# Everything drawn flat, for a picture 1080 high: a record sleeve with your choices on its back, the record turning behind it, and little while you play.
const Signs := preload("res://signs.gd")
const Kit := preload("res://kit.gd")
const Menu := preload("res://menu.gd")
const INK := Color(0.085, 0.045, 0.17)
const NIGHT := Color(0.16, 0.08, 0.34)
const CREAM := Color(0.98, 0.94, 0.86)
const GOLD := Color(1.0, 0.70, 0.10)
const HOT := Color(1.0, 0.26, 0.20)
const TEAL := Color(0.10, 0.78, 0.76)
var ring: Node
var k := 1.0
var W := 1920.0
var hits: Array = []
var veil := 0.0
var t_ := 0.0
var page_t := 0.0
var page_was := ""
var warm := {}
var note := {}                       # {text, small, t}
var said := ""
var said_t := 0.0
var said_a := 0.0
var beat_t := 9.0
var heart_t := 9.0
var hurt_t := 9.0
var stage := ""
var stage_t := 0.0
var did := {}
var turn_ := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func clear() -> void:
	note = {}
	said = ""
	said_t = 0.0
	said_a = 0.0
	beat_t = 0.0
	heart_t = 0.0
	hurt_t = 9.0
	stage = ""
	stage_t = 0.0
	did = {}
	veil = 0.0
static func track(id: String) -> Array:
	for q: Array in Menu.TRACKS: if q[0] == id: return q
	return []
func told(what: String, more: Variant) -> void:
	did[what] = int(did.get(what, 0)) + 1
	match what:
		"beat": beat_t = 0.0
		"heart": heart_t = 0.0
		"hurt":
			heart_t = 0.0
			hurt_t = 0.0
		"record":
			var q := track(more)
			beat_t = -2.0
			note = {text = q[1], small = q[2] + " back in the song  ·  %d of 8" % ring.play.found, t = 0.0, long = 3.4}
		"shown": note = {text = "A gold record", small = track(more)[1], t = 0.0, long = 2.4}
		"strike": note = {text = "Strike!", small = "", t = 0.0, long = 1.6}
		"all": note = {text = "The Block has its song back", small = "", t = 0.0, long = 6.0}
# What helps now. Nothing is said more than a few times.
func help() -> String:
	var p: Node = ring.play
	var h: Node3D = p.hero
	if p.end_t >= 0.0: return ""
	if p.show_t > 0.0 and not did.has("jump") and p.found == 0 and p.time < 9.0: return "Lights out. The Block wakes up, but its song is gone: eight gold records, lost all over the room"
	if p.show_t > 0.0: return ""
	if h.state == "hang" and int(did.get("climb", 0)) < 3: return "[JUMP] or push up: climb.   Sideways: along the edge.   [ROLL] let go"
	if h.state == "cloth" and int(did.get("cloth", 0)) < 40: return "The stick climbs.   [JUMP] kick off"
	if h.state == "pole" and int(did.get("catch", 0)) < 5: return "The stick climbs and goes round.   [JUMP] jump off"
	if h.state == "grind": return "Lean against the swing.   [JUMP] jump off" if int(did.get("wire", 0)) < 3 else ""
	var f: Vector3 = h.feet
	if f.distance_to(p.room.ball.p) < 3.2 and not p.room.record("strike").there and p.room.bowl_t <= 0.0: return "[HAND] ram the ball into the pins"
	if h.under != null and "tag" in h.under and h.under.tag == "bass" and int(did.get("bass", 0)) < 5: return "Jump up and [ROLL] slam down on the cone"
	if not did.has("jump"): return "[MOVE] run   [LOOK] look   [JUMP] jump, three in a row go higher and higher"
	if p.time < 60.0 or p.found == 0:
		if not did.has("roll"): return "[ROLL] roll.   Jump out of a roll to fly far"
		if not did.has("ram"): return "[HAND] ram, horns first. Also in the air"
		if not did.has("slam"): return "[ROLL] in the air: slam down"
	if stage_wait > 150.0: return "Lost? The track list in the pause menu says where to look"
	return ""
var stage_wait := 0.0
var found_was := -1
func tick(dt: float) -> void:
	t_ += dt
	turn_ += dt * 1.6
	k = size.y / 1080.0
	W = size.x / k
	if not note.is_empty():
		note.t += dt
		if note.t > note.long: note = {}
	beat_t += dt
	heart_t += dt
	hurt_t += dt
	if ring.play.found != found_was:
		found_was = ring.play.found
		stage_wait = 0.0
	if ring.mode == "game": stage_wait = stage_wait + dt if stage_wait < 165.0 else -200.0
	var now := help() if ring.mode == "game" and ring.set_.hints else ""
	if now != stage:
		stage = now
		stage_t = 0.0
	stage_t += dt
	var show_: bool = stage != "" and (stage_t > 0.9 or ring.play.time < 2.0) and stage_t < 12.0
	if show_ and said != stage and said_a <= 0.0: said = stage
	said_a = move_toward(said_a, 1.0 if show_ and said == stage else 0.0, dt * 5.0)
	if ring.menu.name() != page_was:
		page_was = ring.menu.name()
		page_t = 0.0
	page_t += dt
	for i in ring.menu.rows.size():
		var id := "%s/%d" % [ring.menu.name(), i]
		warm[id] = move_toward(warm.get(id, 0.0), 1.0 if i == ring.menu.at else 0.0, dt * 8.0)
	queue_redraw()
func lit(i: int) -> float: return smoothstep(0.0, 1.0, warm.get("%s/%d" % [ring.menu.name(), i], 0.0))
# ---- letters and paper
func big() -> Font: return Kit.font("lilita-one")
func plain() -> Font: return Kit.font("fredoka-500")
func strong() -> Font: return Kit.font("fredoka-700")
func wide(t: String, s: int, f: Font) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
func txt(p: Vector2, t: String, s: int, c: Color, f: Font = null, align := 0, shade := 0.0) -> void:
	if f == null: f = plain()
	if align != 0: p.x -= wide(t, s, f) * (0.5 if align == 1 else 1.0)
	if shade > 0.0: draw_string(f, p + Vector2(0, maxf(2.0, s * 0.05)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(0, 0, 0, shade * c.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
func plate(r: Rect2, c: Color, round_ := 14.0) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(int(round_))
	b.anti_aliasing = true
	draw_style_box(b, r)
func key_(p: Vector2, w: String, s: int, a := 1.0) -> float:       # one button, drawn; how wide it was
	var n: String = ring.pads.key(w)
	if ring.pads.by_pad and n.length() == 1:
		var c: Color = Color("55505f") if Signs.maker == "nintendo" else Signs.hue(ring.Pads.PAD[w]).darkened(0.18)
		var r := s * 0.62
		draw_circle(p + Vector2(r, -s * 0.34), r, Color(0, 0, 0, 0.35 * a))
		draw_circle(p + Vector2(r, -s * 0.38), r, Color(c, a))
		txt(p + Vector2(r, -s * 0.38 + s * 0.31), n, int(s * 0.86), Color(1, 1, 1, a), strong(), 1)
		return r * 2.0
	var l := wide(n, int(s * 0.78), strong()) + s * 0.7
	plate(Rect2(p + Vector2(0, -s * 0.98), Vector2(l, s * 1.24)), Color(0, 0, 0, 0.4 * a), s * 0.26)
	plate(Rect2(p + Vector2(0, -s * 1.04), Vector2(l, s * 1.20)), Color(CREAM, a), s * 0.26)
	txt(p + Vector2(l * 0.5, -s * 0.44 + s * 0.27), n, int(s * 0.78), Color(INK, a), strong(), 1)
	return l
func parts(t: String) -> Array:
	var out: Array = []
	for q: String in t.split("["):
		var i := q.find("]")
		if i < 0: out.append([false, q])
		else:
			out.append([true, q.substr(0, i)])
			out.append([false, q.substr(i + 1)])
	return out.filter(func (q: Array) -> bool: return q[1] != "")
func long(t: String, s: int, f: Font) -> float:
	var x := 0.0
	for q: Array in parts(t):
		if q[0]: x += (s * 1.24 if ring.pads.by_pad and ring.pads.key(q[1]).length() == 1 else wide(ring.pads.key(q[1]), int(s * 0.78), strong()) + s * 0.7) + s * 0.12
		else: x += wide(q[1], s, f)
	return x
func line(p: Vector2, t: String, s: int, c: Color, f: Font, align := 0) -> void:
	if align == 1: p.x -= long(t, s, f) * 0.5
	for q: Array in parts(t):
		if q[0]: p.x += key_(p, q[1], s, c.a) + s * 0.12
		else:
			txt(p, q[1], s, c, f)
			p.x += wide(q[1], s, f)
var _base := Transform2D()
func flat() -> void:
	_base = Transform2D(0.0, Vector2.ZERO).scaled(Vector2(k, k))
	draw_set_transform_matrix(_base)
func at_(c: Vector2, a := 0.0, s := Vector2.ONE) -> void: draw_set_transform_matrix(_base * Transform2D(a, s, 0.0, c))
# A record. gold: how much of it shines; a small one leaves out the fine lines.
func disc(c: Vector2, r: float, gold: float, a := 1.0, turn := 0.0, name_ := "") -> void:
	at_(c, turn)
	var dark := Color(0.09, 0.075, 0.13, a)
	var body := dark.lerp(Color(1.0, 0.66, 0.12, a), gold)
	draw_circle(Vector2.ZERO, r, body, true, -1.0, true)
	var line := Color(0, 0, 0, 0.28 * a) if gold > 0.5 else Color(1, 1, 1, 0.09 * a)
	var n := 11 if r > 150.0 else 3
	for i in n: draw_arc(Vector2.ZERO, r * lerpf(0.44, 0.95, float(i) / (n - 1)), 0, TAU, 72 if r > 150.0 else 28, line, maxf(1.0, r * 0.008), true)
	for i in 2:                          # light on it: two wedges that stay a shape while it turns
		var w := PackedVector2Array()
		for j in 9: w.append(Vector2.from_angle(i * PI - turn - 0.9 + j * 0.055) * r * 0.96)
		for j in 9: w.append(Vector2.from_angle(i * PI - turn - 0.9 + (8 - j) * 0.055) * r * 0.42)
		draw_colored_polygon(w, Color(1, 1, 1, (0.30 if gold > 0.5 else 0.10) * a))
	draw_circle(Vector2.ZERO, r * 0.36, Color(NIGHT if gold > 0.5 else HOT, a), true, -1.0, true)
	horns(r * 0.27, Color(GOLD if gold > 0.5 else CREAM, a))
	draw_circle(Vector2.ZERO, r * 0.035, Color(0, 0, 0, a), true, -1.0, true)
func horns(r: float, c: Color) -> void:        # his mark: two curled horns
	for g: float in [-1.0, 1.0]:
		var l := PackedVector2Array()
		for i in 26:
			var u := i / 25.0
			var q := -PI * 0.5 + u * 4.6
			l.append(Vector2(g * (r * 0.50 + cos(q) * r * 0.50 * (1.0 - u * 0.62)), -r * 0.05 + sin(q) * r * 0.62 * (1.0 - u * 0.60)))
		draw_polyline(l, c, r * 0.21, true)
func heart(c: Vector2, r: float, col: Color) -> void:
	var l := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		l.append(c + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * r / 16.0)
	draw_colored_polygon(l, col)
func beat_(c: Vector2, r: float, col: Color) -> void:       # one note
	draw_set_transform_matrix(_base * Transform2D(-0.35, Vector2(1.0, 0.76), 0.0, c + Vector2(-r * 0.25, r * 0.62)))
	draw_circle(Vector2.ZERO, r * 0.46, col, true, -1.0, true)
	flat()
	draw_rect(Rect2(c + Vector2(r * 0.02, -r * 0.95), Vector2(r * 0.17, r * 1.5)), col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.02, -r * 0.95), c + Vector2(r * 0.72, -r * 0.55), c + Vector2(r * 0.72, -r * 0.05), c + Vector2(r * 0.10, -r * 0.45)]), col)
# ---- all of it
func _draw() -> void:
	hits = []
	flat()
	if ring.mode in ["game", "done"]: playing()
	if ring.mode != "game": page()
	flat()
	if ring.curtain > 0.0:                # the needle comes down: dark closes in like a record's hole
		var r := lerpf(maxf(W, 1080.0) * 0.72, 0.0, smoothstep(0.0, 1.0, ring.curtain))
		if r < 1.0: draw_rect(Rect2(0, 0, W, 1080), INK)
		else: draw_arc(Vector2(W * 0.5, 540), r + 800.0, 0, TAU, 72, INK, 1600.0, false)
func sleeve(r: Rect2, stripe: Color) -> void:                # the back of a sleeve, a little worn at its edges
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(18, 20), Vector2(r.end.x + 18, r.position.y + 20), r.end + Vector2(18, 20), Vector2(r.position.x + 18, r.end.y + 20)]), Color(0, 0, 0, 0.36))
	draw_rect(r, INK)
	draw_rect(Rect2(r.position, Vector2(18, r.size.y)), stripe)
	draw_rect(Rect2(r.position + Vector2(26, 0), Vector2(6, r.size.y)), Color(HOT, 0.95))
	draw_rect(Rect2(r.position + Vector2(38, 0), Vector2(3, r.size.y)), Color(TEAL, 0.95))
	draw_rect(r.grow(-1), Color(1, 1, 1, 0.07), false, 2.0)
func title_(p: Vector2, s: float) -> void:
	txt(p + Vector2(6, 0), "OFF THE", int(s * 0.46), CREAM, big())
	var f := big()
	var n := int(s)
	var q := p + Vector2(0, s * 0.86)
	for c: Array in [[Vector2(12, 12), Color(0.36, 0.10, 0.72)], [Vector2(6, 6), HOT], [Vector2.ZERO, GOLD]]: draw_string(f, q + (c[0] as Vector2) * s / 150.0, "BLOCK", HORIZONTAL_ALIGNMENT_LEFT, -1, n, c[1])
func page() -> void:
	var m: RefCounted = ring.menu
	var name_: String = m.name()
	if ring.mode == "pause": draw_rect(Rect2(0, 0, W, 1080), Color(0.05, 0.02, 0.10, 0.50))
	elif ring.mode == "menu" and veil > 0.0: draw_rect(Rect2(0, 0, W, 1080), Color(INK, veil))
	var come := 1.0 - pow(1.0 - clampf(page_t / 0.26, 0.0, 1.0), 3.0)
	var rows: Array = m.rows
	var left := 100.0
	var step_ := 78.0 if name_ in ["main", "pause", "done"] else 74.0
	var s := Vector2(690, 0)
	match name_:
		"main": s.y = 378.0 + rows.size() * step_
		"options": s = Vector2(860, 200.0 + rows.size() * step_)
		"keys": s = Vector2(1200, 930)
		"records": s = Vector2(1400, 860)
		"leave", "fresh": s = Vector2(740, 330)
		"done": s.y = 430.0 + rows.size() * step_
		_: s.y = 260.0 + rows.size() * step_
	var r := Rect2(Vector2(left, (1080.0 - s.y) * 0.5), s)
	if name_ in ["leave", "fresh", "records", "keys"]: r.position.x = (W - s.x) * 0.5
	r.position.x -= (1.0 - come) * 120.0
	if name_ in ["main", "pause", "done", "options"]:        # the record, half out of its sleeve
		var big_ := minf(r.size.y * 0.46, 330.0)
		disc(Vector2(r.end.x + big_ * (0.36 * come - 0.3), r.get_center().y), big_, 1.0 if ring.over or name_ == "done" else 0.0, 1.0, turn_)
		flat()
	sleeve(r, GOLD)
	var x := r.position.x + 84.0
	var y := r.position.y
	if name_ == "main":
		title_(Vector2(x - 6, y + 92), 150.0)
		pressed(Vector2(x + 14, y + 282), 40.0)
		y += 384.0
	else:
		txt(Vector2(x, y + 112), m.heading(), 64, GOLD, big())
		y += 190.0
	match name_:
		"keys": return controls(r, y)
		"records": return tracks(r, y)
		"pause":
			pressed(Vector2(x + 14, y - 26), 40.0)
			y += 70.0
		"done":
			pressed(Vector2(x + 14, y - 26), 40.0)
			for l: Array in [["Your time", Menu.clock(ring.play.time)], ["Loose notes", "%d of %d" % [ring.play.count, ring.play.room.beats.size()]]]:
				y += 62.0
				txt(Vector2(x, y), l[0], 34, Color(CREAM, 0.7), plain())
				txt(Vector2(r.end.x - 60, y), l[1], 36, CREAM, strong(), 2)
			y += 96.0
		"leave", "fresh":
			var each := (r.size.x - 128.0) / rows.size()
			for i in rows.size():
				var b := Rect2(x + i * each, y - 30, each - 24, 84)
				var a := lit(i)
				plate(b, Color(1, 1, 1, 0.10).lerp(GOLD, a), 10)
				txt(b.get_center() + Vector2(0, 15), rows[i].name, 40, CREAM.lerp(INK, a), strong(), 1)
				hits.append([b, i, 0.0])
			return
	for i in rows.size():
		var w: Dictionary = rows[i]
		var a := lit(i)
		var b := Rect2(r.position.x + 41, y - step_ * 0.62, r.size.x - 41, step_ * 0.88)
		if a > 0.02:
			var e := b.position.x + (b.size.x + 26.0) * a
			draw_colored_polygon(PackedVector2Array([b.position, Vector2(e, b.position.y), Vector2(e - 22.0 * a, b.end.y), Vector2(b.position.x, b.end.y)]), GOLD)
		var c := CREAM.lerp(INK, a)
		var sz := 44 if step_ > 75.0 else 40
		txt(Vector2(x + a * 16.0, y), w.name, sz, c, strong())
		if w.has("value"):
			var vx := r.end.x - 70.0
			if w.has("of"):
				for j in 10:
					var on: bool = j < w.of
					draw_circle(Vector2(vx - (9 - j) * 25.0 - 8.0, y - 14), 9.0 if on else 5.0, Color(c, 1.0 if on else 0.45), true, -1.0, true)
				hits.append([b, i, vx - 130.0])
			else:
				txt(Vector2(vx, y), w.value, 36, c, plain(), 2)
				hits.append([b, i, -1.0])
			if a > 0.5:
				var lx := vx - (260.0 if w.has("of") else wide(w.value, 36, plain()) + 26.0)
				draw_colored_polygon(PackedVector2Array([Vector2(lx, y - 26), Vector2(lx, y - 2), Vector2(lx - 14, y - 14)]), c)
				draw_colored_polygon(PackedVector2Array([Vector2(vx + 14, y - 26), Vector2(vx + 14, y - 2), Vector2(vx + 28, y - 14)]), c)
		else: hits.append([b, i, 0.0])
		y += step_
	foot("[JUMP] choose   [ROLL] back" if ring.pads.by_pad else "Enter choose    Esc back")
func foot(t: String) -> void:
	var w := long(t, 28, plain())
	plate(Rect2(W - w - 90, 1002, w + 50, 50), Color(INK, 0.8), 25)
	line(Vector2(W - w - 65, 1036), t, 28, CREAM, plain())
func pressed(p: Vector2, r: float) -> void:                  # the eight of them, small
	var g: Dictionary = ring.play.parts()
	for i in Menu.TRACKS.size():
		var on: bool = g.get(Menu.TRACKS[i][0], false)
		disc(p + Vector2(i * r * 1.62, 0), r * 0.68, 1.0 if on else 0.0, 1.0 if on else 0.75, turn_ * 1.4 if on else 0.0)
	flat()
func tracks(r: Rect2, y: float) -> void:                     # all eight at once
	var m: RefCounted = ring.menu
	var g: Dictionary = ring.play.parts()
	var w := (r.size.x - 41.0 - 56.0) / 4.0
	for i in m.rows.size():
		var q: Dictionary = m.rows[i]
		var a := lit(i)
		var on: bool = g.get(q.key, false)
		var b := Rect2(r.position.x + 41 + 28 + (i % 4) * w, y - 44 + (i / 4) * 256.0, w - 14, 242)
		plate(b, Color(1, 1, 1, 0.06).lerp(Color(NIGHT, 1.0), a), 12)
		if a > 0.0: draw_rect(b.grow(-2), Color(GOLD, a), false, 4.0)
		disc(Vector2(b.get_center().x, b.position.y + 92), 70.0 + a * 5.0, 1.0 if on else 0.0, 1.0 if on else 0.85, turn_ if on else 0.0)
		flat()
		txt(Vector2(b.get_center().x, b.position.y + 200), q.name, 30, GOLD if on else CREAM, strong(), 1)
		txt(Vector2(b.get_center().x, b.position.y + 230), q.plays, 23, Color(CREAM, 0.65), plain(), 1)
		hits.append([b, i, 0.0])
	var q: Dictionary = m.rows[m.at]
	var t: String = ("Found. " + q.plays + " are back in the song" if not q.plays in ["Bass", "Guitar", "The tune"] else "Found. " + q.plays + " is back in the song") if g.get(q.key, false) else q.where
	if q.key == "beats" and not g.beats: t += ".  You have %d" % ring.play.count
	txt(Vector2(r.position.x + 41 + (r.size.x - 41) * 0.5, r.end.y - 56), t, 32, CREAM, plain(), 1)
	foot("[ROLL] back" if ring.pads.by_pad else "Esc back")
const SHEET := [["Run", "Left stick", "W A S D"], ["Look round", "Right stick", "Mouse"], ["Jump, higher the longer you hold", "A", "Space"], ["Three in a row, higher each time", "A   A   A", "Space  x3"], ["Kick off a wall", "A", "Space"], ["Roll, faster downhill", "B", "Shift"], ["Out of a roll: a long jump", "A", "Space"], ["In the air: slam down", "B", "Shift"], ["Ram, horns first, also in the air", "X", "E"], ["Edges, cloth, posts", "walk up to them", "walk up to them"], ["Look where Knox looks", "LT", "Q"]]
func controls(r: Rect2, y: float) -> void:
	var x := r.position.x + 84.0
	var a := r.position.x + 660.0
	var b := r.position.x + 940.0
	txt(Vector2(a, y - 52), "Controller", 28, Color(CREAM, 0.6), plain())
	txt(Vector2(b, y - 52), "Keyboard", 28, Color(CREAM, 0.6), plain())
	for q: Array in SHEET:
		txt(Vector2(x, y), q[0], 33, CREAM, plain())
		txt(Vector2(a, y), Signs.say(q[1]), 33, GOLD, strong())
		txt(Vector2(b, y), q[2], 31, TEAL, strong())
		draw_line(Vector2(x, y + 15), Vector2(r.end.x - 60, y + 15), Color(1, 1, 1, 0.10), 2.0)
		y += 52.0
	y += 34.0
	var w := Rect2(x - 4, y - 40, 180, 62)
	plate(w, GOLD, 10)
	txt(w.get_center() + Vector2(0, 13), "Back", 36, INK, strong(), 1)
	hits.append([w, 0, 0.0])
func playing() -> void:
	var p: Node = ring.play
	if ring.mode == "game" and p.end_t < 0.0:
		var a := 1.0 if p.show_t <= 0.0 else 0.0
		for i in p.hero.HEARTS:                # what he can still take
			var on: bool = i < p.hero.hearts
			var c := Vector2(76 + i * 62, 78)
			var s := 24.0
			if on and p.hero.hearts == 1: s += sin(t_ * 9.0) * 3.0
			if i == p.hero.hearts and hurt_t < 0.5:
				s += hurt_t * 40.0
				heart(c, s, Color(HOT, (1.0 - hurt_t * 2.0) * a))
				s = 24.0
			heart(c + Vector2(2, 5), s + 5.0, Color(0, 0, 0, 0.45 * a))
			heart(c, s + 4.0, Color(INK, a))
			heart(c, s, Color(HOT if on else Color(0.32, 0.24, 0.44), a))
			if on: draw_circle(c + Vector2(-8, -9), 5.0, Color(1, 1, 1, 0.65 * a), true, -1.0, true)
		var b := a * clampf(5.0 - beat_t, 0.0, 1.0)
		if b > 0.0:                            # notes and records, while they change
			var pop := maxf(0.0, 1.0 - absf(beat_t) * 6.0)
			var t := "%d" % p.count
			var x := W - 70.0
			txt(Vector2(x, 96), t, 54, Color(CREAM, b), big(), 2, 0.7)
			beat_(Vector2(x - wide(t, 54, big()) - 34.0, 74), 26.0 + pop * 9.0, Color(GOLD, b))
			var g: Dictionary = p.parts()
			for i in 8:
				var on: bool = g.get(Menu.TRACKS[i][0], false)
				disc(Vector2(W - 84.0 - (7 - i) * 46.0, 146), 19.0, 1.0 if on else 0.0, b * (1.0 if on else 0.6), turn_ if on else 0.0)
			flat()
	if said_a > 0.0 and ring.mode == "game":
		var s := 34
		var w := long(said, s, plain()) + 90.0
		if w > W - 80.0:
			s = 27
			w = long(said, s, plain()) + 80.0
		var b := Rect2((W - w) * 0.5, 960.0 + (1.0 - said_a) * 40.0, w, 70)
		plate(Rect2(b.position + Vector2(0, 5), b.size), Color(0, 0, 0, 0.35 * said_a), 10)
		plate(b, Color(INK, 0.92 * said_a), 10)
		draw_rect(Rect2(b.position + Vector2(14, 0), Vector2(9, b.size.y)), Color(GOLD, said_a))
		draw_rect(Rect2(b.position + Vector2(28, 0), Vector2(4, b.size.y)), Color(HOT, said_a))
		line(Vector2(b.position.x + 56, b.position.y + 47), said, s, Color(CREAM, said_a), plain())
	if not note.is_empty():
		var a := clampf(minf(note.t * 6.0, (float(note.long) - note.t) * 3.0), 0.0, 1.0)
		var y := 800.0 + (1.0 - a) * 24.0
		txt(Vector2(W * 0.5, y), note.text, 82, Color(GOLD, a), big(), 1, 0.75)
		if note.small != "": txt(Vector2(W * 0.5, y + 56), note.small, 36, Color(CREAM, a), strong(), 1, 0.7)
