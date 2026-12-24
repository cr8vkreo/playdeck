extends Control
# Everything drawn flat: bars, words, pages. Written for a picture 1080 high.
const Kit := preload("kit.gd")
const Moves := preload("moves.gd")
const Menu := preload("menu.gd")
const PALE := Color(0.93, 0.89, 0.80)
const DIM := Color(0.93, 0.89, 0.80, 0.55)
const GOLD := Color(1.0, 0.78, 0.42)
const INK := Color(0.015, 0.02, 0.03)
var ring: Node
var k := 1.0
var W := 1920.0
var hits: Array = []
var veil := 0.0
var ban := {}                        # {text, col, t, long}
var name_ := {}                      # area name
var note := {}                       # something found: {a, b, t}
var line := {}
var result := {}
var red := 0.0
var ghost := 1.0
var wind_ghost := 1.0
var light_ := 0.0
var gain := {}
var hurt_n := {}                     # foe hit -> {n, t}
var boss_ghost := 1.0
var boss_in := 0.0
var bump := 0.0
var t_ := 0.0
var page_t := 0.0
var page_was := ""
var arm_t := 0.0
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func clear() -> void:
	ban = {}
	name_ = {}
	note = {}
	line = {}
	result = {}
	red = 0.0
	hurt_n = {}
	boss_in = 0.0
	light_ = ring.play.you.light
	gain = {}
static func nice(t: String) -> String: return t if t == "" else (t[0] + t.substr(1).to_lower() if t.contains("?") else " ".join(Array(t.to_lower().split(" ")).map(func (w: String) -> String: return w[0].to_upper() + w.substr(1) if w != "" else w)))
func banner(t: String, c: Color, long: float) -> void: ban = {text = nice(t), col = c, t = 0.0, long = long}
func place(t: String) -> void: name_ = {text = t, t = 0.0}
func told(what: String, more: Variant) -> void:
	match what:
		"lit": banner("LANTERN LIT", GOLD, 3.0)
		"item": note = {a = more[0], b = more[1], t = 0.0}
		"say": line = {text = more, t = 0.0}
		"back": note = {a = "YOUR LIGHT RETURNS", b = "%d" % more, t = 0.0}
		"hurt": red = 1.0
		"arm": arm_t = 2.0
		"cut": hurt_n = {n = (hurt_n.n if not hurt_n.is_empty() and hurt_n.t < 1.6 else 0.0) + more[1], t = 0.0}
		"light": if ring.play.trial == "": gain = {n = more, t = 0.0}
		"boss":
			boss_in = 0.0
			boss_ghost = 1.0
func tick(dt: float) -> void:
	t_ += dt
	k = size.y / 1080.0
	W = size.x / k
	for d: Dictionary in [ban, name_, note, line, hurt_n, gain]: if not d.is_empty(): d.t += dt
	if not ban.is_empty() and ban.t > ban.long: ban = {}
	if not name_.is_empty() and name_.t > 4.0: name_ = {}
	if not note.is_empty() and note.t > 4.0: note = {}
	if not line.is_empty() and line.t > 2.6: line = {}
	if not gain.is_empty() and gain.t > 2.2: gain = {}
	red = maxf(0.0, red - dt * 1.8)
	arm_t = maxf(0.0, arm_t - dt)
	var y: Node3D = ring.play.you
	ghost = maxf(y.hp / y.hp_max, ghost - dt * 0.35)
	wind_ghost = maxf(y.wind / y.wind_max, wind_ghost - dt * 0.8)
	light_ = move_toward(light_, y.light, maxf(4.0, absf(y.light - light_) * 4.0) * dt)
	if ring.play.boss:
		boss_in = minf(1.0, boss_in + (dt * 0.9 if ring.play.boss.awake else 0.0))
		boss_ghost = maxf(ring.play.boss.hp / ring.play.boss.hp_max, boss_ghost - (dt * 0.18 if hurt_n.is_empty() or hurt_n.t > 0.7 else 0.0))
	else: boss_in = maxf(0.0, boss_in - dt * 0.5)
	if ring.menu.name() != page_was:
		page_was = ring.menu.name()
		page_t = 0.0
	page_t += dt
	queue_redraw()
# ---- letters
func wide(t: String, s: int, f: Font) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
func txt(p: Vector2, t: String, s: int, c: Color, f: Font = null, align := 0, shade := true) -> void:
	if f == null: f = Kit.plain()
	if align != 0: p.x -= wide(t, s, f) * (0.5 if align == 1 else 1.0)
	if shade: draw_string(f, p + Vector2(0, 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(0, 0, 0, 0.75 * c.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
func spaced(p: Vector2, t: String, s: int, c: Color, f: Font, gap: float) -> void:        # letters pulled apart, centred
	var w := 0.0
	for i in t.length(): w += f.get_char_size(t.unicode_at(i), s).x + gap
	p.x -= (w - gap) * 0.5
	for i in t.length():
		draw_char(f, p, t[i], s, c)
		p.x += f.get_char_size(t.unicode_at(i), s).x + gap
func lines_(p: Vector2, t: String, s: int, c: Color, most: float, align := 0) -> float:
	var f := Kit.plain()
	var now := ""
	for w: String in t.split(" "):
		if now != "" and wide(now + " " + w, s, f) > most:
			txt(p, now, s, c, f, align)
			p.y += s * 1.25
			now = w
		else: now = w if now == "" else now + " " + w
	txt(p, now, s, c, f, align)
	return p.y
func fadebar(r: Rect2, c: Color, both := true) -> void:
	var z := Color(c, 0.0)
	var m := r.position.x + r.size.x * (0.5 if both else 0.0)
	if both: draw_polygon([r.position, Vector2(m, r.position.y), Vector2(m, r.end.y), Vector2(r.position.x, r.end.y)], [z, c, c, z])
	draw_polygon([Vector2(m, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(m, r.end.y)], [c, z, z, c])
func bar(p: Vector2, w: float, h: float, g: float, was: float, c: Color) -> void:
	draw_rect(Rect2(p - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0.02, 0.025, 0.03, 0.85))
	draw_rect(Rect2(p - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0.62, 0.55, 0.42, 0.75), false, 1.5)
	draw_rect(Rect2(p, Vector2(w * clampf(was, 0, 1), h)), Color(0.95, 0.80, 0.45, 0.8))
	g = clampf(g, 0, 1)
	draw_rect(Rect2(p, Vector2(w * g, h)), c)
	draw_rect(Rect2(p, Vector2(w * g, h * 0.4)), Color(1, 1, 1, 0.13))
	draw_rect(Rect2(p + Vector2(0, h * 0.75), Vector2(w * g, h * 0.25)), Color(0, 0, 0, 0.25))
	var e := p + Vector2(w + 3, h * 0.5)
	draw_colored_polygon([e + Vector2(0, -h * 0.5 - 4), e + Vector2(h * 0.5 + 5, 0), e + Vector2(0, h * 0.5 + 4)], Color(0.62, 0.55, 0.42, 0.9))
# ---- small pictures
func icon(n: String, c: Vector2, s: float, col: Color) -> void:
	var l := func (a: Vector2, b: Vector2, w: float, q := col) -> void: draw_line(c + a * s, c + b * s, q, w * s, true)
	match n:
		"sword":
			l.call(Vector2(-0.32, 0.36), Vector2(0.42, -0.44), 0.10)
			l.call(Vector2(-0.34, 0.06), Vector2(-0.02, 0.36), 0.08)
			l.call(Vector2(-0.44, 0.48), Vector2(-0.20, 0.24), 0.07)
			draw_arc(c + Vector2(0.18, 0.22) * s, s * 0.20, 0, TAU, 20, Color(col, 0.55 * col.a), s * 0.05, true)
		"great":
			l.call(Vector2(-0.26, 0.28), Vector2(0.46, -0.48), 0.20)
			l.call(Vector2(-0.44, 0.02), Vector2(0.00, 0.44), 0.08)
			l.call(Vector2(-0.50, 0.52), Vector2(-0.20, 0.22), 0.08)
		"spear":
			l.call(Vector2(-0.48, 0.50), Vector2(0.24, -0.26), 0.055)
			draw_colored_polygon([c + Vector2(0.50, -0.52) * s, c + Vector2(0.36, -0.14) * s, c + Vector2(0.20, -0.22) * s, c + Vector2(0.12, -0.38) * s], col)
		"flask":
			draw_colored_polygon([c + Vector2(-0.12, -0.46) * s, c + Vector2(0.12, -0.46) * s, c + Vector2(0.12, -0.18) * s, c + Vector2(0.34, 0.12) * s, c + Vector2(0.30, 0.44) * s, c + Vector2(-0.30, 0.44) * s, c + Vector2(-0.34, 0.12) * s, c + Vector2(-0.12, -0.18) * s], Color(0.35, 0.22, 0.10, col.a))
			draw_colored_polygon([c + Vector2(-0.28, 0.10) * s, c + Vector2(0.28, 0.10) * s, c + Vector2(0.24, 0.38) * s, c + Vector2(-0.24, 0.38) * s], col)
			draw_rect(Rect2(c + Vector2(-0.16, -0.54) * s, Vector2(0.32, 0.10) * s), Color(0.75, 0.66, 0.5, col.a))
		"lamp":
			draw_arc(c + Vector2(0, -0.34) * s, s * 0.12, PI, TAU, 12, col, s * 0.05, true)
			draw_colored_polygon([c + Vector2(-0.22, -0.24) * s, c + Vector2(0.22, -0.24) * s, c + Vector2(0.30, 0.40) * s, c + Vector2(-0.30, 0.40) * s], Color(col, 0.20 * col.a))
			draw_polyline([c + Vector2(-0.22, -0.24) * s, c + Vector2(0.22, -0.24) * s, c + Vector2(0.30, 0.40) * s, c + Vector2(-0.30, 0.40) * s, c + Vector2(-0.22, -0.24) * s], col, s * 0.05, true)
			flame(c + Vector2(0, 0.26) * s, s * 0.42, col)
		"life", "ease0": flame(c + Vector2(0, 0.42) * s, s * 0.95, col)
		"ease1":
			for x in [-0.26, 0.26]: flame(c + Vector2(x, 0.42) * s, s * 0.80, col)
		"ease2":
			for x in [-0.38, 0.0, 0.38]: flame(c + Vector2(x, 0.42) * s, s * (0.95 if x == 0.0 else 0.70), Color(1.0, 0.42, 0.28, col.a))
		"wind":
			for i in 3:
				var y := (i - 1) * 0.26
				draw_polyline(range(13).map(func (j: int) -> Vector2: return c + Vector2(-0.46 + j * 0.076, y + 0.07 * sin(j * 0.9 + i)) * s), col, s * 0.07, true)
		"might":
			l.call(Vector2(-0.34, 0.40), Vector2(0.10, -0.04), 0.12)
			draw_colored_polygon([c + Vector2(-0.14, -0.20) * s, c + Vector2(0.16, -0.50) * s, c + Vector2(0.52, -0.14) * s, c + Vector2(0.22, 0.16) * s], col)
		"bellward":
			draw_colored_polygon([c + Vector2(-0.10, -0.44) * s, c + Vector2(0.10, -0.44) * s, c + Vector2(0.26, -0.20) * s, c + Vector2(0.30, 0.18) * s, c + Vector2(0.46, 0.36) * s, c + Vector2(-0.46, 0.36) * s, c + Vector2(-0.30, 0.18) * s, c + Vector2(-0.26, -0.20) * s], col)
			draw_circle(c + Vector2(0, 0.44) * s, s * 0.09, col)
			draw_line(c + Vector2(-0.20, -0.04) * s, c + Vector2(0.20, -0.04) * s, INK, s * 0.07)
		"maren":
			for i in 3: draw_arc(c + Vector2(-0.02, 0.62 + i * 0.02) * s, s * (0.42 + i * 0.22), -PI * 0.86, -PI * 0.14, 24, Color(col, col.a * (1.0 - i * 0.25)), s * 0.07, true)
			l.call(Vector2(0.0, 0.36), Vector2(0.0, -0.50), 0.05)
		"king":
			draw_colored_polygon([c + Vector2(-0.40, 0.30) * s, c + Vector2(-0.44, -0.22) * s, c + Vector2(-0.20, 0.02) * s, c + Vector2(0, -0.40) * s, c + Vector2(0.20, 0.02) * s, c + Vector2(0.44, -0.22) * s, c + Vector2(0.40, 0.30) * s], col)
			flame(c + Vector2(0, 0.22) * s, s * 0.34, Color(1.0, 0.40, 0.12, col.a))
func flame(b: Vector2, h: float, col: Color) -> void:
	var o := PackedVector2Array()
	for i in 21:
		var g := i / 20.0
		var y := g * 2.0 if g < 0.5 else (1.0 - g) * 2.0
		var side := -1.0 if g < 0.5 else 1.0
		var w := 0.30 * pow(sin(PI * pow(y, 0.62)), 0.9) if y < 1.0 else 0.0
		o.append(b + Vector2(side * w + 0.07 * sin(y * 4.0 + t_ * 5.0) * y, -y) * h)
	draw_colored_polygon(o, col)
	draw_circle(b + Vector2(0, -h * 0.24), h * 0.12, Color(1, 1, 0.85, col.a * 0.8))
# ---- the picture
func _draw() -> void:
	hits.clear()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var m: String = ring.mode
	if m == "menu":
		draw_polygon([Vector2.ZERO, Vector2(W * 0.55, 0), Vector2(W * 0.42, 1080), Vector2(0, 1080)], [Color(INK, 0.82), Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.90)])
		if veil > 0.0: draw_rect(Rect2(0, 0, W, 1080), Color(INK, minf(1.0, veil)))
	else: game_()
	if m != "game": page()
	if ring.curtain > 0.0: draw_rect(Rect2(0, 0, W, 1080), Color(0.004, 0.006, 0.010, smoothstep(0.0, 1.0, ring.curtain)))
func game_() -> void:
	var p: Node = ring.play
	var y: Node3D = p.you
	var show_: bool = p.ending < 4.0 and ring.mode in ["game", "over"]
	if red > 0.0 or y.hp < y.hp_max * 0.28 and y.alive():
		var a := maxf(red * 0.55, (0.20 + 0.08 * sin(t_ * 5.0)) if y.hp < y.hp_max * 0.28 else 0.0)
		var c := Color(0.55, 0.02, 0.02, a)
		var z := Color(0.55, 0.02, 0.02, 0.0)
		var d := 260.0
		draw_polygon([Vector2(0, 0), Vector2(W, 0), Vector2(W - d, d), Vector2(d, d)], [c, c, z, z])
		draw_polygon([Vector2(0, 1080), Vector2(W, 1080), Vector2(W - d, 1080 - d), Vector2(d, 1080 - d)], [c, c, z, z])
		draw_polygon([Vector2(0, 0), Vector2(0, 1080), Vector2(d, 1080 - d), Vector2(d, d)], [c, c, z, z])
		draw_polygon([Vector2(W, 0), Vector2(W, 1080), Vector2(W - d, 1080 - d), Vector2(W - d, d)], [c, c, z, z])
	if show_: marks()
	if show_:
		var x := 64.0
		bar(Vector2(x, 54), 3.6 * y.hp_max, 20, y.hp / y.hp_max, ghost, Color(0.62, 0.09, 0.08))
		bar(Vector2(x, 88), 2.7 * y.wind_max, 13, maxf(0.0, y.wind) / y.wind_max, wind_ghost, Color(0.28, 0.52, 0.30) if not y.spent else Color(0.55, 0.42, 0.16))
		for i in y.flasks_max: icon("flask", Vector2(x + 16 + i * 38, 140), 34, Color(1.0, 0.62, 0.20) if i < y.flasks else Color(0.25, 0.22, 0.20, 0.8))
		var b := Vector2(118, 958)
		draw_circle(b, 58, Color(0.02, 0.025, 0.03, 0.62))
		draw_arc(b, 58, 0, TAU, 48, Color(0.62, 0.55, 0.42, 0.75), 2.0, true)
		icon(y.arm, b, 74, PALE)
		if arm_t > 0.0: txt(b + Vector2(78, 8), Moves.ARMS[y.arm].name, 30, Color(PALE, minf(1.0, arm_t)), Kit.bold())
		if p.trial == "":
			fadebar(Rect2(W - 330, 985, 300, 46), Color(0, 0, 0, 0.5))
			flame(Vector2(W - 84, 1026), 34, GOLD)
			txt(Vector2(W - 110, 1021), "%d" % roundi(light_), 34, PALE, Kit.bold(), 2)
			if not gain.is_empty(): txt(Vector2(W - 110, 975 - gain.t * 10.0), "+%d" % gain.n, 28, Color(GOLD, clampf(2.2 - gain.t, 0, 1)), Kit.bold(), 2)
	if boss_in > 0.0 and p.boss: big_bar(p.boss)
	if ring.mode == "game" and show_:
		if not p.near.is_empty() and y.state == "stand":
			var t := "%s   %s" % ["A" if ring.pads.by_pad else "E", p.near.text]
			var w := wide(t, 32, Kit.bold()) + 120
			fadebar(Rect2(W * 0.5 - w * 0.5, 806, w, 54), Color(0, 0, 0, 0.72))
			txt(Vector2(W * 0.5, 843), t, 32, PALE, Kit.bold(), 1)
		elif p.hint != "":
			var t: String = ring.pads.words(p.hint)
			fadebar(Rect2(W * 0.5 - 640, 770, 1280, 100), Color(0, 0, 0, 0.62))
			var long := wide(t, 30, Kit.plain()) > 940
			lines_(Vector2(W * 0.5, 812 if long else 830), t, 30, PALE, 940, 1)
	if not line.is_empty():
		var a := clampf(2.6 - line.t, 0, 1)
		fadebar(Rect2(W * 0.5 - 420, 700, 840, 52), Color(0, 0, 0, 0.6 * a))
		txt(Vector2(W * 0.5, 736), line.text, 30, Color(PALE, a), Kit.plain(), 1)
	if not note.is_empty():
		var a := clampf(note.t * 4.0, 0, 1) * clampf(4.0 - note.t, 0, 1)
		fadebar(Rect2(W * 0.5 - 480, 610, 960, 104), Color(0, 0, 0, 0.7 * a))
		txt(Vector2(W * 0.5, 656), note.a, 38, Color(GOLD, a), Kit.bold(), 1)
		txt(Vector2(W * 0.5, 696), note.b, 28, Color(PALE, a), Kit.plain(), 1)
	if ring.mode in ["pause", "rest", "end"]: return
	if not name_.is_empty() and ban.is_empty():
		var a := clampf(name_.t * 1.2, 0, 1) * clampf(4.0 - name_.t, 0, 1)
		spaced(Vector2(W * 0.5, 300), name_.text, 78, Color(PALE, a), Kit.big(), 4.0 + name_.t * 1.2)
		fadebar(Rect2(W * 0.5 - 300, 326, 600, 2), Color(GOLD, 0.8 * a))
	if not ban.is_empty():
		var a := clampf(ban.t * 1.4, 0, 1) * clampf((ban.long - ban.t) * 1.6, 0, 1)
		draw_polygon([Vector2(0, 430), Vector2(W, 430), Vector2(W, 540), Vector2(0, 540)], [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.72 * a), Color(0, 0, 0, 0.72 * a)])
		draw_polygon([Vector2(0, 540), Vector2(W, 540), Vector2(W, 650), Vector2(0, 650)], [Color(0, 0, 0, 0.72 * a), Color(0, 0, 0, 0.72 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
		var s := 128 if ban.text.length() < 20 else 108
		spaced(Vector2(W * 0.5, 577), ban.text, s, Color(ban.col, a * 0.20), Kit.big(), 12.0 + ban.t * 7.0)
		spaced(Vector2(W * 0.5, 575), ban.text, s, Color(ban.col, a), Kit.big(), 8.0 + ban.t * 2.5)
# Above their heads: how they are, and whom you look at.
func marks() -> void:
	var p: Node = ring.play
	var c: Camera3D = p.cam
	for f: Node3D in p.foes:
		if not f.alive() or not f.visible: continue
		if f == p.you.lock and f.hidden <= 0.0:
			var w: Vector3 = f.position + Vector3(0, 1.15 * f.size, 0)
			if not c.is_position_behind(w):
				var q: Vector2 = c.unproject_position(w) / k
				draw_circle(q, 6, Color(1, 1, 1, 0.95))
				draw_arc(q, 13, 0, TAU, 28, Color(1, 1, 1, 0.40), 2.0, true)
				if f.opened: draw_arc(q, 22 + 5 * sin(t_ * 12.0), 0, TAU, 32, Color(GOLD, 0.9), 3.0, true)
		if f.boss or (f.bar <= 0.0 and f != p.you.lock): continue
		var h: Vector3 = f.position + Vector3(0, 2.15 * f.size, 0)
		if c.is_position_behind(h) or c.position.distance_to(h) > 26.0: continue
		var s: Vector2 = c.unproject_position(h) / k
		bar(s - Vector2(62, 0), 124, 8, f.hp / f.hp_max, f.ghost, Color(0.62, 0.09, 0.08))
		if f == p.you.lock and not hurt_n.is_empty() and hurt_n.t < 1.8: txt(s + Vector2(78, 10), "%d" % roundi(hurt_n.n), 26, Color(PALE, clampf(1.8 - hurt_n.t, 0, 1)), Kit.bold())
func big_bar(f: Node3D) -> void:
	var a := smoothstep(0.0, 1.0, boss_in)
	var w := minf(1080.0, W - 500.0)
	var x := W * 0.5 - w * 0.5
	fadebar(Rect2(x - 120, 880, w + 240, 104), Color(0, 0, 0, 0.45 * a))
	txt(Vector2(x, 926), f.k.name, 46, Color(PALE, a), Kit.big())
	txt(Vector2(x + wide(f.k.name, 46, Kit.big()) + 18, 926), f.k.under, 27, Color(DIM, 0.75 * a))
	if not hurt_n.is_empty() and hurt_n.t < 1.8: txt(Vector2(x + w, 926), "%d" % roundi(hurt_n.n), 32, Color(PALE, clampf(1.8 - hurt_n.t, 0, 1)), Kit.bold(), 2)
	bar(Vector2(x, 944), w * a, 15, f.hp / f.hp_max, boss_ghost, Color(0.66, 0.10, 0.08) if f.phase == 1 else {bellward = Color(0.72, 0.42, 0.10), maren = Color(0.12, 0.48, 0.60), king = Color(0.85, 0.32, 0.06)}[f.kind])
	var q := clampf(1.0 - f.poise / f.k.poise, 0, 1)
	if q > 0.02 and not f.opened: draw_rect(Rect2(x, 966, w * q * a, 3), Color(GOLD, 0.8))
	if f.opened: draw_rect(Rect2(x, 966, w * a, 3), Color(1, 1, 1, 0.6 + 0.4 * sin(t_ * 14.0)))
# ---- pages
func page() -> void:
	var m: RefCounted = ring.menu
	var h: Array = m.heading()
	var a := smoothstep(0.0, 0.28, page_t)
	if ring.mode in ["pause", "over"]: draw_rect(Rect2(0, 0, W, 1080), Color(INK, 0.62))
	elif ring.mode == "rest": draw_polygon([Vector2.ZERO, Vector2(W, 0), Vector2(W, 1080), Vector2(0, 1080)], [Color(INK, 0.55), Color(INK, 0.25), Color(INK, 0.35), Color(INK, 0.80)])
	elif ring.mode == "end": draw_polygon([Vector2(0, 480), Vector2(W, 480), Vector2(W, 1080), Vector2(0, 1080)], [Color(INK, 0), Color(INK, 0), Color(INK, 0.85), Color(INK, 0.85)])
	elif m.name() != "main": draw_rect(Rect2(0, 0, W, 1080), Color(INK, 0.55 * a))
	var g: int = m.grid()
	var x := 130.0
	var y := 330.0
	if m.name() == "main":
		txt(Vector2(x - 6, 330), "Vigil", 230, Color(PALE, a), Kit.big())
		txt(Vector2(x + 8, 392), h[1], 34, Color(GOLD, a))
		y = 500.0
	elif ring.mode == "end" or ring.mode == "over":
		spaced(Vector2(W * 0.5, 640 if ring.mode == "end" else 330), nice(h[0]), 112, Color(GOLD if m.name() != "lost" else Color(0.85, 0.16, 0.12), a), Kit.big(), 8.0)
		if h[1] != "": txt(Vector2(W * 0.5, 700), h[1], 34, Color(PALE, a), null, 1)
		if m.name() == "won" and not result.is_empty():
			txt(Vector2(W * 0.5, 410), "%s%s" % [Menu.clock(result.time), "   a new best" if result.best else ""], 44, Color(PALE, a), Kit.bold(), 1)
			if result.clean: txt(Vector2(W * 0.5, 456), "Untouched", 32, Color(GOLD, a), null, 1)
		x = W * 0.5 - 300
		y = 760.0 if ring.mode == "end" else 520.0
	else:
		txt(Vector2(x, 170), nice(h[0]), 84, Color(PALE, a), Kit.big())
		txt(Vector2(x + 2, 220), h[1], 30, Color(DIM, a * 0.75))
		if m.name() == "levels": flame(Vector2(x + 6 - 40, 222), 34, GOLD)
	if m.name() == "keys": keys(x, a)
	if g > 1:
		cards(m, g, x, a)
		foot(a)
		return
	if m.name() == "keys": y = 930.0
	elif m.name() == "options": y = 290.0
	var step := 78.0 if m.name() != "options" else 72.0
	for i in m.rows.size():
		var r: Dictionary = m.rows[i]
		var on: bool = i == m.at
		var w := 600.0 if m.name() != "options" else 980.0
		var q := Rect2(x - 20, y + i * step - 46, w, step - 8)
		hits.append([q, i])
		if on:
			fadebar(Rect2(q.position, q.size), Color(0.80, 0.55, 0.22, 0.34 * a), false)
			flame(q.position + Vector2(-6, 50), 36, Color(GOLD, a))
		txt(Vector2(x + 22, y + i * step), r.name, 42 if on else 38, Color(PALE if on else DIM, a * (1.0 if on else 0.62)), Kit.bold())
		if r.has("value"):
			txt(Vector2(x + 940, y + i * step), r.value, 34, Color(GOLD if on else DIM, a), Kit.bold(), 2)
			if on: txt(Vector2(x + 960, y + i * step), "›", 40, Color(GOLD, a), Kit.bold())
	var hint: String = m.rows[m.at].get("hint", "") if not m.rows.is_empty() else ""
	if hint != "" and ring.mode not in ["over", "end"]: txt(Vector2(x + 22, y + m.rows.size() * step + 22), hint, 30, Color(PALE, 0.8 * a))
	elif hint != "": txt(Vector2(W * 0.5, y + m.rows.size() * step + 14), hint, 28, Color(PALE, 0.8 * a), null, 1)
	foot(a)
func foot(a: float) -> void: txt(Vector2(W - 130, 1016), "A  choose     B  back" if ring.pads.by_pad else "Enter  choose     Esc  back", 26, Color(DIM, 0.55 * a), null, 2)
func cards(m: RefCounted, g: int, x: float, a: float) -> void:
	var gap := 30.0
	var w := (W - 2 * x - gap * (g - 1)) / g
	var h := 520.0
	for i in m.rows.size():
		var r: Dictionary = m.rows[i]
		var on: bool = i == m.at
		var off: bool = r.get("off", false)
		var q := Rect2(x + i * (w + gap), 330 - (8 if on else 0), w, h)
		hits.append([q, i])
		draw_rect(q, Color(0.03, 0.045, 0.06, 0.88 * a))
		if on: draw_polygon([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)], [Color(0.5, 0.32, 0.12, 0.05), Color(0.5, 0.32, 0.12, 0.05), Color(0.75, 0.48, 0.18, 0.42 * a), Color(0.75, 0.48, 0.18, 0.42 * a)])
		draw_rect(q, Color(GOLD if on else Color(0.62, 0.55, 0.42), a * (1.0 if on else 0.4)), false, 3.0 if on else 1.5)
		var c := q.position + Vector2(w * 0.5, 160)
		var s := 190.0
		var col := Color(PALE if not on else GOLD, a * (0.35 if off and m.name() == "travel" else 0.9))
		icon(r.icon, c, s, col)
		var size_ := 40
		while wide(r.name, size_, Kit.bold()) > w - 40: size_ -= 2
		txt(q.position + Vector2(w * 0.5, 318), r.name, size_, Color(PALE, a * (0.5 if off and m.name() == "travel" else 1.0)), Kit.bold(), 1)
		lines_(q.position + Vector2(w * 0.5, 366), r.hint, 27, Color(PALE, 0.72 * a), w - 60, 1)
		if r.has("value"): txt(q.position + Vector2(w * 0.5, 482), r.value, 30 if m.name() != "levels" else 54, Color(GOLD, a * (0.55 if off else 1.0)), Kit.bold(), 1)
	if m.name() == "levels" and m.rows[0].off: txt(Vector2(W * 0.5, 920), "Not enough light for the next step", 30, Color(DIM, a), null, 1)
func keys(x: float, a: float) -> void:
	var l := [["Move", "Left stick", "W A S D"], ["Look", "Right stick", "Mouse"], ["Quick cut", "RB", "Left mouse button"], ["Heavy blow, hold for more", "RT", "F"], ["Shield. Late means a throw back", "LB", "Right mouse button"], ["Look at one foe", "LT", "Q"], ["Next foe", "Flick the right stick", "Arrow keys"], ["Roll through a blow", "B", "Space"], ["Run", "Hold B", "Hold Shift"], ["Drink", "X", "R"], ["Next weapon", "Y", "Tab"], ["Rest, take, open", "A", "E"]]
	txt(Vector2(x + 620, 262), "Controller", 28, Color(GOLD, a), Kit.bold())
	txt(Vector2(x + 1020, 262), "Keyboard and mouse", 28, Color(GOLD, a), Kit.bold())
	for i in l.size():
		var y := 312.0 + i * 47.0
		if i % 2 == 0: fadebar(Rect2(x - 20, y - 33, W - 2 * x, 46), Color(1, 1, 1, 0.05 * a), false)
		txt(Vector2(x, y), l[i][0], 31, Color(PALE, a), Kit.bold())
		txt(Vector2(x + 620, y), l[i][1], 31, Color(PALE, 0.85 * a))
		txt(Vector2(x + 1020, y), l[i][2], 31, Color(PALE, 0.85 * a))
