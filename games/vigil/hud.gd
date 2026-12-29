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
var ghost_wait := 0.0                # the lost part stays a moment before it runs out
var hp_was := 1.0
var dry := 0.0                       # the breath ran out, or was not enough: the bar shows it
var spent_was := false
var light_ := 0.0
var gain := {}
var hurt_n := {}                     # what your last blows did, added up: {n, t, who}
var boss_ghost := 1.0
var boss_in := 0.0
var shaken := 0.0                    # how much of the boss's stance is gone, as drawn
var broken_t := 9.0                  # since it broke
var warned := {}                     # whose stance has given its warning
var counter_top := 0.0               # how long this chance for a guard counter was
const NEAR := 0.75                   # from here a stance is about to break
const RIM := Color(0.62, 0.55, 0.42)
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
	hp_was = ring.play.you.hp
	ghost = hp_was / ring.play.you.hp_max
	ghost_wait = 0.0
	dry = 0.0
	spent_was = false
	shaken = 0.0
	broken_t = 9.0
	warned = {}
	counter_top = 0.0
	light_ = ring.play.you.light
	gain = {}
static func nice(t: String) -> String:
	var l := t.to_lower()
	if t == "" or t.contains("?"): return t if t == "" else l[0].to_upper() + l.substr(1)
	var o := " ".join(Array(l.split(" ")).map(func (w: String) -> String: return w if w in ["", "to", "the", "of", "and", "my", "in"] else w[0].to_upper() + w.substr(1)))
	return o[0].to_upper() + o.substr(1)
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
		"cut":
			var who: Node3D = null       # the one whose bar has just come up
			for f: Node3D in ring.play.foes: if f.bar > 0.0 and (who == null or f.bar > who.bar): who = f
			hurt_n = {n = (hurt_n.n if not hurt_n.is_empty() and hurt_n.t < 1.6 and hurt_n.who == who else 0.0) + more[1], t = 0.0, who = who}
		"refused": dry = 1.0             # a press there was no breath for
		"light": if ring.play.trial == "": gain = {n = more, t = 0.0}
		"boss":
			boss_in = 0.0
			boss_ghost = 1.0
			shaken = 0.0
			broken_t = 9.0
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
	if y.hp < hp_was: ghost_wait = 0.6
	hp_was = y.hp
	ghost_wait -= dt
	ghost = maxf(y.hp / y.hp_max, ghost - (dt * 0.45 if ghost_wait <= 0.0 else 0.0))
	if y.spent and not spent_was: dry = 1.0
	spent_was = y.spent
	dry = maxf(0.0, dry - dt * 1.6)
	var c := counter_left()
	counter_top = maxf(counter_top, c) if c > 0.0 else 0.0
	stances(dt)
	light_ = move_toward(light_, y.light, maxf(4.0, absf(y.light - light_) * 4.0) * dt)
	if ring.play.boss:
		boss_in = minf(1.0, boss_in + (dt * 0.9 if ring.play.boss.awake else 0.0))
		boss_ghost = maxf(ring.play.boss.hp / ring.play.boss.hp_max, boss_ghost - (dt * 0.18 if hurt_n.is_empty() or hurt_n.t > 0.7 else 0.0))
	else: boss_in = maxf(0.0, boss_in - dt * 0.5)
	if ring.menu.name() != page_was:
		page_was = ring.menu.name()
		page_t = 0.0
	page_t += dt
	warm_up(dt)
	queue_redraw()
# Seconds in which a heavy blow is a guard counter. Nothing to show when there is no breath for it.
func counter_left() -> float:
	var y: Node3D = ring.play.you
	var c: Variant = y.get("counter")
	return float(c) if (c is float or c is int) and y.state == "stand" and y.wind > 0.0 else 0.0
func gone(f: Node3D) -> float: return clampf(1.0 - f.poise / maxf(1.0, f.k.poise), 0.0, 1.0)
# The stance of the ones you fight: how far it is gone, and one warning before it breaks.
func stances(dt: float) -> void:
	var b: Node3D = ring.play.boss
	if b:
		shaken = move_toward(shaken, 0.0 if b.opened else gone(b), dt * 2.5)
		broken_t = 0.0 if b.opened else broken_t + dt
	for f: Node3D in ring.play.foes:
		if not f.boss and f != ring.play.you.lock: continue
		var on: bool = f.awake and f.alive() and not f.opened and gone(f) >= NEAR
		if on and not warned.get(f, false) and ring.mode == "game": ring.sounds.at("stance_low", f.chest(), -2.0)
		warned[f] = on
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
# Empty: stripes instead of a smooth bar, and a frame that lights up. To be seen without its colour.
func dry_bar(p: Vector2, w: float, h: float, g: float) -> void:
	var x := 0.0
	var end := w * clampf(g, 0, 1)
	while x < end:
		draw_line(p + Vector2(x, h), p + Vector2(minf(x + h * 0.7, end), 0), Color(0.06, 0.04, 0.02, 0.85), 4.0)
		x += 12.0
func rim(p: Vector2, w: float, h: float, a: float) -> void: draw_rect(Rect2(p - Vector2(4, 4), Vector2(w + 8, h + 8)), Color(1.0, 0.86, 0.60, a), false, 3.0)
# A stance: fills from the middle to both sides. Two marks show where it is about to break.
func stance_bar(p: Vector2, w: float, h: float, g: float, a: float, marks_: bool) -> void:
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, h + 4)), Color(0.02, 0.025, 0.03, 0.85 * a))
	var near := g >= NEAR
	var c := Color(1.0, 0.93, 0.74) if near else Color(0.86, 0.66, 0.34)
	draw_rect(Rect2(p + Vector2(w * (1.0 - g) * 0.5, 0), Vector2(w * g, h)), Color(c, a))
	if near: draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, h + 4)), Color(c, a * (0.65 + 0.25 * sin(t_ * 7.0))), false, 1.5)
	if marks_: for d: float in [-1.0, 1.0]: draw_rect(Rect2(p + Vector2(w * (0.5 + d * 0.5 * NEAR) - 1, -2), Vector2(2, h + 4)), Color(RIM, a))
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
	if show_:
		marks()
		chance()
	if show_:
		var x := 64.0
		bar(Vector2(x, 54), 3.6 * y.hp_max, 20, y.hp / y.hp_max, ghost, Color(0.62, 0.09, 0.08))
		var left: float = maxf(0.0, y.wind) / y.wind_max
		bar(Vector2(x, 88), 2.7 * y.wind_max, 13, left, 0.0, Color(0.30, 0.60, 0.33) if not y.spent else Color(0.72, 0.52, 0.18))
		if y.spent: dry_bar(Vector2(x, 88), 2.7 * y.wind_max, 13, left)
		if y.spent or dry > 0.0: rim(Vector2(x, 88), 2.7 * y.wind_max, 13, maxf(dry, 0.45 if y.spent else 0.0))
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
			var t := "%s   %s" % [ring.Signs.b("A") if ring.pads.by_pad else "E", p.near.text]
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
			if not c.is_position_behind(w): look_here(c.unproject_position(w) / k, f.opened)
		if f.boss or (f.bar <= 0.0 and f != p.you.lock): continue
		var h: Vector3 = f.position + Vector3(0, 2.15 * f.size, 0)
		if c.is_position_behind(h) or c.position.distance_to(h) > 26.0: continue
		var s: Vector2 = c.unproject_position(h) / k
		bar(s - Vector2(62, 0), 124, 8, f.hp / f.hp_max, f.ghost, Color(0.62, 0.09, 0.08))
		if f == p.you.lock and not f.opened and gone(f) > 0.02: stance_bar(s + Vector2(-62, 15), 124, 3, gone(f), 1.0, false)
		if not hurt_n.is_empty() and hurt_n.who == f and hurt_n.t < 1.8: txt(s + Vector2(78, 10), "%d" % roundi(hurt_n.n), 26, Color(PALE, clampf(1.8 - hurt_n.t, 0, 1)), Kit.bold())
# A white point in a dark ring: it holds against the moon and against black armour alike.
func look_here(q: Vector2, open: bool) -> void:
	draw_circle(q, 8.5, Color(0.0, 0.0, 0.0, 0.70), true, -1.0, true)
	draw_circle(q, 5.0, Color(1.0, 0.98, 0.93), true, -1.0, true)
	if not open: return
	draw_arc(q, 21, 0, TAU, 40, Color(0, 0, 0, 0.6), 6.0, true)
	draw_arc(q, 21, 0, TAU, 40, GOLD, 3.0, true)
	for i in 4: draw_line(q + Vector2.from_angle(i * PI * 0.5) * 17, q + Vector2.from_angle(i * PI * 0.5) * 30, GOLD, 3.0, true)
# A blow was blocked: beside you, for as long as a heavy one is a guard counter, a sword, the time left and the button.
func chance() -> void:
	var left := counter_left()
	if left <= 0.0 or ring.mode != "game": return
	var y: Node3D = ring.play.you
	var c: Camera3D = ring.play.cam
	var w: Vector3 = y.position + Vector3(0, 1.75, 0)
	if c.is_position_behind(w): return
	var q: Vector2 = c.unproject_position(w) / k + Vector2(-96, 0)
	q = Vector2(clampf(q.x, 80.0, W - 80.0), clampf(q.y, 180.0, 780.0))
	var a := clampf(left * 6.0, 0.0, 1.0)
	draw_circle(q, 27, Color(0.02, 0.025, 0.03, 0.62 * a), true, -1.0, true)
	draw_arc(q, 27, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / counter_top, 0.0, 1.0), 40, Color(GOLD, a), 3.0, true)
	icon("sword", q, 32, Color(1.0, 0.93, 0.78, a))
	txt(q + Vector2(0, 58), ring.Signs.b("RT") if ring.pads.by_pad else "F", 30, Color(PALE, a), Kit.bold(), 1)
func big_bar(f: Node3D) -> void:
	var a := smoothstep(0.0, 1.0, boss_in)
	var w := minf(1080.0, W - 500.0)
	var x := W * 0.5 - w * 0.5
	fadebar(Rect2(x - 120, 880, w + 240, 128), Color(0, 0, 0, 0.50 * a))
	txt(Vector2(x, 926), f.k.name, 46, Color(PALE, a), Kit.big())
	var after := wide(f.k.name, 46, Kit.big()) + 18
	if after + wide(f.k.under, 27, Kit.plain()) + 100 < w: txt(Vector2(x + after, 926), f.k.under, 27, Color(PALE, 0.70 * a))
	if not hurt_n.is_empty() and hurt_n.who == f and hurt_n.t < 1.8: txt(Vector2(x + w, 926), "%d" % roundi(hurt_n.n), 34, Color(PALE, clampf((1.8 - hurt_n.t) * 2.0, 0, 1)), Kit.bold(), 2)
	bar(Vector2(x, 944), w * a, 15, f.hp / f.hp_max, boss_ghost, Color(0.66, 0.10, 0.08) if f.phase == 1 else {bellward = Color(0.72, 0.42, 0.10), maren = Color(0.12, 0.48, 0.60), king = Color(0.85, 0.32, 0.06)}[f.kind])
	if broken_t < 0.4:
		var b := 1.0 - broken_t / 0.4
		stance_bar(Vector2(x, 970), w * a, 5, 1.0, a * b, false)
		txt(Vector2(W * 0.5, 1008), "Stance broken", 30, Color(GOLD, a * b), Kit.bold(), 1)
	else: stance_bar(Vector2(x, 970), w * a, 5, shaken, a, true)
# ---- pages. No boxes anywhere: candles on a ledge, words cut in stone, and everything else on a line down the middle.
const COLD := Color(0.70, 0.74, 0.80)
var warm := {}                       # how far a candle or a word is lit
var soft: GradientTexture2D
func glow(c: Vector2, r: float, col: Color) -> void:
	if soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
		soft = GradientTexture2D.new()
		soft.gradient = g
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		soft.width = 128
		soft.height = 128
	draw_texture_rect(soft, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)
func lit(i: int, r: Dictionary) -> float: return warm.get("%s/%s%d" % [ring.menu.name(), r.key, i], 0.0)
func warm_up(dt: float) -> void:
	var m: RefCounted = ring.menu
	for i in m.rows.size():
		var id := "%s/%s%d" % [m.name(), m.rows[i].key, i]
		warm[id] = move_toward(warm.get(id, 0.0), 1.0 if i == m.at else 0.0, dt * (5.0 if i == m.at else 3.0))
func page() -> void:
	var m: RefCounted = ring.menu
	var a := smoothstep(0.0, 0.28, page_t)
	match ring.mode:
		"pause": draw_rect(Rect2(0, 0, W, 1080), Color(INK, 0.80))
		"over": draw_rect(Rect2(0, 0, W, 1080), Color(INK, 0.62))
		"rest": draw_polygon([Vector2(0, 0), Vector2(W, 0), Vector2(W, 1080), Vector2(0, 1080)], [Color(INK, 0.55 if m.name() == "rest" else 0.86), Color(INK, 0.55 if m.name() == "rest" else 0.86), Color(INK, 0.92), Color(INK, 0.92)])
		"end": draw_polygon([Vector2(0, 480), Vector2(W, 480), Vector2(W, 1080), Vector2(0, 1080)], [Color(INK, 0), Color(INK, 0), Color(INK, 0.85), Color(INK, 0.85)])
		_: if m.name() != "main": draw_rect(Rect2(0, 0, W, 1080), Color(INK, 0.80 * a))
	match m.name():
		"main": ledge(m, a)
		"pause":
			head(m, a, 250.0)
			column(m, a, 470.0)
		"rest":
			head(m, a, 170.0)
			words_(m, a, 930.0)
		"over", "leave":
			head(m, a, 430.0)
			words_(m, a, 640.0)
		"lost", "won":
			spaced(Vector2(W * 0.5, 400), nice(m.heading()[0]), 132, Color(GOLD if m.name() == "won" else Color(0.85, 0.16, 0.12), a), Kit.big(), 8.0)
			if m.name() == "won" and not result.is_empty():
				txt(Vector2(W * 0.5, 480), "%s%s" % [Menu.clock(result.time), "   a new best" if result.best else ""], 44, Color(PALE, a), Kit.bold(), 1)
				if result.clean: txt(Vector2(W * 0.5, 530), "Untouched", 32, Color(GOLD, a), null, 1)
			words_(m, a, 680.0)
		"end":
			spaced(Vector2(W * 0.5, 720), nice(m.heading()[0]), 112, Color(GOLD, a), Kit.big(), 8.0)
			txt(Vector2(W * 0.5, 780), m.heading()[1], 34, Color(PALE, a), null, 1)
			words_(m, a, 910.0)
		"options":
			head(m, a, 170.0)
			axis(m, a)
		"keys":
			head(m, a, 130.0)
			guide(m, a)
		_:
			head(m, a, 190.0)
			seals(m, a)
	if m.name() not in ["main", "keys"]: foot(a)
func head(m: RefCounted, a: float, y: float) -> void:
	var h: Array = m.heading()
	spaced(Vector2(W * 0.5, y), nice(h[0]), 92, Color(PALE, a), Kit.big(), 5.0)
	if h[1] != "": txt(Vector2(W * 0.5, y + 48), h[1], 30, Color(PALE, a * 0.62), null, 1)
	if m.name() == "levels": flame(Vector2(W * 0.5, y - 96), 44, Color(GOLD, a))
func foot(a: float) -> void: txt(Vector2(W * 0.5, 1040), ring.Signs.say("A  choose        B  back") if ring.pads.by_pad else "Enter  choose        Esc  back", 24, Color(DIM, 0.45 * a), null, 1)
# The title: a stone ledge with one candle for every choice. Yours is the one that burns.
const TALL := [168.0, 214.0, 142.0, 188.0, 120.0, 72.0]
func ledge(m: RefCounted, a: float) -> void:
	draw_polygon([Vector2.ZERO, Vector2(W, 0), Vector2(W, 420), Vector2(0, 420)], [Color(INK, 0.62), Color(INK, 0.62), Color(INK, 0), Color(INK, 0)])
	draw_polygon([Vector2(0, 560), Vector2(W, 560), Vector2(W, 850), Vector2(0, 850)], [Color(INK, 0), Color(INK, 0), Color(INK, 0.80), Color(INK, 0.80)])
	glow(Vector2(W * 0.5, 190), 420.0, Color(1.0, 0.72, 0.36, 0.16 * a))
	spaced(Vector2(W * 0.5, 262), "Vigil", 270, Color(PALE, a), Kit.big(), 10.0)
	spaced(Vector2(W * 0.5, 338), m.heading()[1], 34, Color(GOLD, a * 0.9), Kit.plain(), 5.0)
	var n: int = m.rows.size()
	var gap := minf(270.0, (W - 200.0) / n)
	var x0 := W * 0.5 - gap * (n - 1) * 0.5
	var top := 846.0
	var face := 884.0
	var st: Texture2D = Kit.picture("stone")
	texture_repeat = TEXTURE_REPEAT_ENABLED
	var u := W / 620.0
	var dim_ := Color(0.36, 0.40, 0.49)
	var low := Color(0.13, 0.15, 0.19)
	draw_polygon([Vector2(0, top), Vector2(W, top), Vector2(W, face), Vector2(0, face)], [Color(0.26, 0.29, 0.35), Color(0.26, 0.29, 0.35), Color(0.62, 0.68, 0.80), Color(0.62, 0.68, 0.80)], [Vector2(0, 0), Vector2(u, 0), Vector2(u, 0.10), Vector2(0, 0.10)], st)
	draw_polygon([Vector2(0, face), Vector2(W, face), Vector2(W, 1080), Vector2(0, 1080)], [dim_, dim_, low, low], [Vector2(0, 0.2), Vector2(u, 0.2), Vector2(u, 0.52), Vector2(0, 0.52)], st)
	draw_rect(Rect2(0, face - 1.5, W, 3), Color(0.72, 0.78, 0.88, 0.20))
	draw_rect(Rect2(0, face + 1.5, W, 5), Color(0, 0, 0, 0.45))
	for i in n:
		var g := lit(i, m.rows[i])
		if g <= 0.0: continue
		var x := x0 + i * gap
		var f := g * (0.94 + 0.06 * sin(t_ * 9.0 + sin(t_ * 5.3)))
		glow(Vector2(x, top - TALL[i] - 20), 330.0, Color(1.0, 0.62, 0.24, 0.42 * f))
		draw_set_transform(Vector2(x, face + 6) * k, 0.0, Vector2(k, k * 0.42))
		glow(Vector2.ZERO, 300.0, Color(1.0, 0.66, 0.30, 0.50 * f))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	for i in n:
		var r: Dictionary = m.rows[i]
		var g := lit(i, r)
		var x := x0 + i * gap
		hits.append([Rect2(x - gap * 0.5, top - 260, gap, 1080 - top + 260), i])
		candle(Vector2(x, top + 22), TALL[i], 27.0 + 4.0 * (i % 3), g, i)
		var s := 42
		while wide(nice(r.name), s, Kit.bold()) > gap - 24: s -= 2
		var c := Color(0.62, 0.66, 0.74).lerp(Color(1.0, 0.86, 0.56), g)
		var q := Vector2(x, 962)
		txt(q + Vector2(0, -2.5), nice(r.name), s, Color(0, 0, 0, 0.75), Kit.bold(), 1, false)
		txt(q + Vector2(0, 2), nice(r.name), s, Color(1, 1, 1, 0.12 + 0.10 * g), Kit.bold(), 1, false)
		txt(q, nice(r.name), s, c, Kit.bold(), 1, false)
	var now: Dictionary = m.rows[m.at]
	var hx := clampf(x0 + m.at * gap, 330.0, W - 330.0)
	if now.hint != "": txt(Vector2(hx, 1016), now.hint, 28, Color(1.0, 0.90, 0.72, 0.85 * a), null, 1)
func candle(b: Vector2, h: float, w: float, g: float, seed_: int) -> void:
	draw_set_transform(b * k, 0.0, Vector2(k, k * 0.28))
	draw_circle(Vector2.ZERO, w * 1.9, Color(0, 0, 0, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var cold := Color(0.50, 0.49, 0.47)
	var side := Color(0.17, 0.18, 0.22)
	var hot := Color(1.0, 0.76, 0.42)
	var t := b - Vector2(0, h)
	var up := cold.lerp(hot, g)
	var us := side.lerp(Color(0.86, 0.46, 0.18), g)
	var dn := cold.lerp(Color(0.66, 0.50, 0.34), g)
	var ds := side.lerp(Color(0.34, 0.24, 0.17), g)
	var foot_ := PackedVector2Array()
	for i in 9: foot_.append(b + Vector2(cos(PI * i / 8.0) * w * 1.28, sin(PI * i / 8.0) * w * 0.36))
	foot_.append(b + Vector2(-w, -9))
	foot_.append(b + Vector2(w, -9))
	draw_colored_polygon(foot_, ds.lerp(dn, 0.35))
	draw_polygon([t + Vector2(-w, 0), t + Vector2(-w * 0.15, 0), b + Vector2(-w * 0.15, w * 0.26), b + Vector2(-w, 0)], [us, up, dn, ds])
	draw_polygon([t + Vector2(-w * 0.15, 0), t + Vector2(w, 0), b + Vector2(w, 0), b + Vector2(-w * 0.15, w * 0.26)], [up, us, ds, dn])
	# what ran down and set
	for j in 3:
		var x: float = w * [-0.86, 0.30, 0.90][(j + seed_) % 3]
		var l: float = h * [0.42, 0.26, 0.60][(j * 2 + seed_) % 3]
		var ww := w * (0.20 + 0.05 * j)
		var c := us.lerp(up, 0.55)
		draw_colored_polygon([t + Vector2(x - ww, 2), t + Vector2(x + ww, 2), t + Vector2(x + ww * 0.7, l), t + Vector2(x - ww * 0.7, l)], c)
		draw_circle(t + Vector2(x, l), ww * 0.95, c)
	draw_set_transform(t * k, 0.0, Vector2(k, k * 0.30))
	draw_circle(Vector2.ZERO, w, up.lerp(Color(1.0, 0.95, 0.80), 0.55 * g))
	draw_circle(Vector2.ZERO, w * 0.62, up.darkened(0.25 * (1.0 - g)).lerp(Color(1.0, 0.98, 0.86), 0.8 * g))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	draw_line(t + Vector2(0, 2), t + Vector2(2, -15), Color(0.05, 0.04, 0.04), 4.0, true)
	if g > 0.02:
		glow(t + Vector2(0, -34), 74.0 * g, Color(1.0, 0.72, 0.36, 0.75 * g))
		flame(t + Vector2(1, -7), 66.0 * (0.35 + 0.65 * g) * (0.96 + 0.04 * sin(t_ * 11.0)), Color(1.0, 0.80, 0.42, minf(1.0, g * 2.0)))
	elif seed_ >= 0:
		draw_circle(t + Vector2(2, -15), 2.4, Color(0.9, 0.35, 0.15, 0.30 + 0.20 * sin(t_ * 2.0 + seed_)))
	if g > 0.0 and g < 1.0 and ring.menu.at != seed_:                                    # just blown out
		var o := PackedVector2Array()
		for j in 14: o.append(t + Vector2(2 + sin(j * 0.55 + t_ * 3.0) * j * 0.9, -16 - j * 9.0 * (1.4 - g)))
		draw_polyline(o, Color(0.75, 0.78, 0.84, 0.30 * g), 3.0, true)
# Words below each other on the middle line, a flame on both sides of yours.
func column(m: RefCounted, a: float, y: float) -> void:
	for i in m.rows.size():
		var r: Dictionary = m.rows[i]
		var g := lit(i, r)
		var q := Vector2(W * 0.5, y + i * 84.0)
		hits.append([Rect2(q.x - 330, q.y - 54, 660, 80), i])
		word(q, r.name, 46, g, a)
	var h: String = m.rows[m.at].hint
	if h != "": txt(Vector2(W * 0.5, y + m.rows.size() * 84.0 + 10), h, 28, Color(PALE, 0.7 * a), null, 1)
func word(q: Vector2, t: String, s: int, g: float, a: float) -> void:
	var w := wide(nice(t), s, Kit.bold()) * 0.5
	if g > 0.0:
		glow(q + Vector2(0, -14), w + 120.0, Color(1.0, 0.62, 0.24, 0.16 * g * a))
		for d: float in [-1.0, 1.0]: flame(q + Vector2(d * (w + 44.0 - 10.0 * (1.0 - g)), 6), 40.0 * g, Color(GOLD, g * a))
	txt(q, nice(t), s, Color(COLD.lerp(Color(1.0, 0.90, 0.66), g), a * (0.62 + 0.38 * g)), Kit.bold(), 1)
# The same words beside each other.
func words_(m: RefCounted, a: float, y: float) -> void:
	var gap := 176.0
	var w: Array = m.rows.map(func (r: Dictionary) -> float: return wide(nice(r.name), 44, Kit.bold()))
	var x: float = W * 0.5 - (w.reduce(func (p: float, q: float) -> float: return p + q, 0.0) + gap * (w.size() - 1)) * 0.5
	for i in m.rows.size():
		var r: Dictionary = m.rows[i]
		hits.append([Rect2(x - gap * 0.5, y - 60, w[i] + gap, 100), i])
		word(Vector2(x + w[i] * 0.5, y), r.name, 44, lit(i, r), a)
		if i > 0: draw_colored_polygon([Vector2(x - gap * 0.5, y - 20), Vector2(x - gap * 0.5 + 6, y - 14), Vector2(x - gap * 0.5, y - 8), Vector2(x - gap * 0.5 - 6, y - 14)], Color(COLD, 0.35 * a))
		x += w[i] + gap
	var h: String = m.rows[m.at].hint
	if h != "": txt(Vector2(W * 0.5, y + 62), h, 28, Color(PALE, 0.75 * a), null, 1)
# Settings: the name on one side of the line, what it is set to on the other.
func axis(m: RefCounted, a: float) -> void:
	var c := W * 0.5
	var y := 318.0
	draw_line(Vector2(c, 270), Vector2(c, 270 + m.rows.size() * 66.0), Color(COLD, 0.22 * a), 1.5)
	for i in m.rows.size():
		var r: Dictionary = m.rows[i]
		var g := lit(i, r)
		var q: float = y + i * 66.0
		var col := Color(COLD.lerp(Color(1.0, 0.90, 0.66), g), a * (0.62 + 0.38 * g))
		var cut := c + 200.0
		txt(Vector2(c - 34, q), nice(r.name), 38, col, Kit.bold(), 2)
		if g > 0.0: flame(Vector2(c, q + 8), 40.0 * g, Color(GOLD, g * a))
		if r.has("of"):
			for j in 10:
				var on: bool = j < r.of
				var p := Vector2(c + 48 + j * 27.0, q - 12)
				if on and g > 0.0: glow(p, 22.0, Color(1.0, 0.62, 0.24, 0.35 * g * a))
				draw_circle(p, 6.0 if on else 3.0, Color(col if on else COLD, col.a if on else 0.35 * a))
			cut = c + 34.0 + r.of * 27.0
		else:
			var v := nice(r.value)
			txt(Vector2(c + 34, q), v, 36, col, null)
			var e := c + 34 + wide(v, 36, Kit.plain()) + 26
			if g > 0.0: txt(Vector2(e, q), "›", 38, Color(GOLD, g * a), Kit.bold())
			cut = c + 34.0
		hits.append([Rect2(c - 600, q - 44, 1200, 64), i, cut])
	var h: String = m.rows[m.at].hint
	if h != "": txt(Vector2(c, y + m.rows.size() * 66.0 + 26), h, 28, Color(PALE, 0.75 * a), null, 1)
# Everything to choose from lies open: seals in a row, yours is lit from behind.
func seals(m: RefCounted, a: float) -> void:
	var n: int = m.rows.size()
	var gap := minf(470.0, (W - 160.0) / n)
	for i in n:
		var r: Dictionary = m.rows[i]
		var g := lit(i, r)
		var off: bool = r.get("off", false)
		var faint := 0.45 if off and m.name() == "travel" else 1.0
		var x := W * 0.5 + (i - (n - 1) * 0.5) * gap
		var c := Vector2(x, 480)
		var s := 122.0 + 8.0 * g
		hits.append([Rect2(x - gap * 0.5, 330, gap, 560), i])
		if g > 0.0: glow(c, s * 2.3, Color(1.0, 0.58, 0.20, 0.42 * g * a * faint))
		draw_circle(c, s, Color(0.05, 0.06, 0.08, 0.85 * a))
		var line_ := Color(COLD.lerp(GOLD, g), a * faint * (0.55 + 0.45 * g))
		draw_arc(c, s, 0, TAU, 72, line_, 3.0, true)
		draw_arc(c, s - 13, 0, TAU, 72, Color(line_, line_.a * 0.55), 1.5, true)
		for j in 36: draw_line(c + Vector2.from_angle(j * TAU / 36 + g * 0.12) * (s - 11), c + Vector2.from_angle(j * TAU / 36 + g * 0.12) * (s - 3), Color(line_, line_.a * 0.7), 1.5, true)
		icon(r.icon, c, 134.0, Color(COLD.lerp(Color(1.0, 0.86, 0.56), g), a * faint * (0.7 + 0.3 * g)))
		var z := 40
		while wide(nice(r.name), z, Kit.bold()) > gap - 30: z -= 2
		txt(Vector2(x, 682), nice(r.name), z, Color(COLD.lerp(Color(1.0, 0.90, 0.66), g), a * faint * (0.7 + 0.3 * g)), Kit.bold(), 1)
		lines_(Vector2(x, 728), r.hint, 27, Color(PALE, (0.45 + 0.35 * g) * a), gap - 70, 1)
		if r.has("value") and r.value != "": txt(Vector2(x, 850), r.value, 30 if m.name() != "levels" else 58, Color(GOLD, a * (0.55 if off else 0.9)), Kit.bold(), 1)
	if m.name() == "levels" and m.rows[0].off: txt(Vector2(W * 0.5, 950), "Not enough light for the next step", 30, Color(PALE, 0.7 * a), null, 1)
const HANDS := [["Move", "Left stick", "W A S D"], ["Look", "Right stick", "Mouse"], ["Quick cut", "RB", "Left mouse button"], ["Heavy blow, hold for more", "RT", "F"], ["Shield", "LB", "Right mouse button"], ["Keep your eyes on one foe", "LT", "Q"], ["The next foe", "Flick the right stick", "Arrow keys"], ["Roll, or run when held", "B", "Space, Shift to run"], ["Drink", "X", "R"], ["Next weapon", "Y", "Tab"], ["Rest, take, open", "A", "E"]]
const WISE := [
	["Guard counter", "Block a blow, then strike heavy at once. It hits hard and shakes the stance."],
	["Throwing back", "Raise the shield just as a blow lands. The heaviest blows cannot be thrown back."],
	["Stance", "The thin line under a foe's health. When it is full they fall open: a quick cut goes deep."],
	["Breath", "The green bar. Blows, blocks and rolls use it. Keep some for the next roll."],
	["Lanterns", "Rest heals you and fills the flasks. All but the three great ones rise again."],
	["Light", "Spend it at a lantern to grow. If you fall, fetch it before you fall again."]]
func guide(m: RefCounted, a: float) -> void:
	var c := W * 0.5
	var pad: bool = ring.pads.by_pad or not ring.Pads.all().is_empty()
	draw_line(Vector2(c, 162), Vector2(c, 162 + HANDS.size() * 40.0), Color(COLD, 0.22 * a), 1.5)
	for i in HANDS.size():
		var y := 192.0 + i * 40.0
		txt(Vector2(c - 34, y), HANDS[i][0], 31, Color(PALE, 0.85 * a), Kit.bold(), 2)
		txt(Vector2(c + 34, y), ring.Signs.say(HANDS[i][1]) if pad else HANDS[i][2], 31, Color(GOLD, 0.95 * a))
	var w := minf(540.0, (W - 120.0) / 3.0)
	for i in WISE.size():
		var p := Vector2(c + (i % 3 - 1) * w, 676.0 + (i / 3) * 154.0)
		txt(p, WISE[i][0], 34, Color(1.0, 0.90, 0.66, a), Kit.bold(), 1)
		lines_(p + Vector2(0, 38), WISE[i][1], 27, Color(PALE, 0.80 * a), w - 50, 1)
	words_(m, a, 1010.0)
