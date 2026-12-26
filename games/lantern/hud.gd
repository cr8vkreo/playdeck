extends Control
# Everything drawn flat, for a picture 1080 high. The pages are paper: scrolls
# that hang in the street, ink on them, and a red brush stroke for your choice.
const Signs := preload("res://signs.gd")
const Kit := preload("kit.gd")
const Menu := preload("menu.gd")
const Story := preload("story.gd")
const Blows := preload("blows.gd")
const PALE := Color(0.96, 0.91, 0.80)
const INK := Color(0.10, 0.075, 0.065)
const RED := Color(0.70, 0.09, 0.055)
const GOLD := Color(1.0, 0.72, 0.30)
const NIGHT := Color(0.018, 0.02, 0.032)
var ring: Node
var k := 1.0
var W := 1920.0
var hits: Array = []
var veil := 0.0
var ban := {}                        # {a, b, t, long, col}
var said: Array = []
var said_t := 0.0
var bars := 0.0                      # the two dark bands of a scene
var red := 0.0
var ghost := 1.0
var streak_t := 9.0
var streak_n := 0
var boss_in := 0.0
var boss_ghost := 1.0
var note := {}
var out_t := -1.0                    # a flame has just gone out
var t_ := 0.0
var page_t := 0.0
var page_was := ""
var warm := {}
var soft: GradientTexture2D = null
var tapped := 0.0
var leaf := 0                        # which sheet of the guide
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func clear() -> void:
	ban = {}
	said = []
	note = {}
	red = 0.0
	streak_n = 0
	boss_in = 0.0
	out_t = -1.0
	veil = 0.0
	ghost = 1.0
func tap() -> void: tapped = 1.0
func banner(a: String, b := "", long := 3.4, col := PALE) -> void: ban = {a = a, b = b, t = 0.0, long = long, col = col}
func told(what: String, more: Variant) -> void:
	var p: Node = ring.play
	match what:
		"say":
			if more != said: said_t = 0.0
			said = more
		"scene": if not more and p.fight_ < 0 and p.done == 0 and not p.over_ and p.over_t < 0.0 and ring.mode != "end" and p.chapter < 3: banner(Story.CHAPTERS[p.chapter].name, Story.CHAPTERS[p.chapter].under, 4.0)
		"fight":
			if p.boss and p.boss.here:
				boss_in = 0.0
				boss_ghost = 1.0
				banner(str(p.boss.k.name).capitalize(), p.boss.k.under, 3.2)
		"phase": banner("Again", "They are not done yet", 1.8, Color(1.0, 0.45, 0.25))
		"beaten": banner(str(more.k.name).capitalize(), "is beaten", 2.6, GOLD)
		"tide": banner("Wave %d" % more, "", 1.8)
		"hurt": red = 1.0
		"flame": out_t = 0.0
		"nothing": note = {a = "Nothing near your hand", t = 0.0}
func tick(dt: float) -> void:
	t_ += dt
	k = size.y / 1080.0
	W = size.x / k
	var p: Node = ring.play
	if not ban.is_empty():
		if ring.mode != "scene": ban.t += dt
		if ban.t > ban.long: ban = {}
	if not note.is_empty():
		note.t += dt
		if note.t > 1.6: note = {}
	said_t += dt
	bars = move_toward(bars, 1.0 if ring.mode == "scene" else 0.0, dt * 2.4)
	red = maxf(0.0, red - dt * 1.6)
	if out_t >= 0.0:
		out_t += dt
		if out_t > 2.4: out_t = -1.0
	var y: Node3D = p.you
	ghost = maxf(y.hp / y.hp_max, ghost - dt * 0.35)
	if y.streak != streak_n:
		if y.streak > streak_n: streak_t = 0.0
		streak_n = y.streak
	streak_t += dt
	if p.boss and is_instance_valid(p.boss):
		boss_in = minf(1.0, boss_in + dt) if p.boss.here and p.boss.alive() else maxf(0.0, boss_in - dt * 0.7)
		boss_ghost = maxf(p.boss.hp / p.boss.hp_max, boss_ghost - dt * 0.15)
	else: boss_in = 0.0
	if ring.menu.name() != page_was:
		page_was = ring.menu.name()
		page_t = 0.0
	page_t += dt
	for i in ring.menu.rows.size():
		var id := "%s/%d" % [ring.menu.name(), i]
		warm[id] = move_toward(warm.get(id, 0.0), 1.0 if i == ring.menu.at else 0.0, dt * (6.0 if i == ring.menu.at else 5.0))
	queue_redraw()
func lit(i: int) -> float: return warm.get("%s/%d" % [ring.menu.name(), i], 0.0)
# ---- letters, ink and paper
func wide(t: String, s: int, f: Font) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
func fit(t: String, s: int, f: Font, most: float) -> int:
	while s > 14 and wide(t, s, f) > most: s -= 2
	return s
func txt(p: Vector2, t: String, s: int, c: Color, f: Font = null, align := 0, shade := true) -> void:
	if f == null: f = Kit.plain()
	if align != 0: p.x -= wide(t, s, f) * (0.5 if align == 1 else 1.0)
	if shade: draw_string(f, p + Vector2(0, maxf(2.0, s * 0.03)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(0, 0, 0, 0.7 * c.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
func lines_(p: Vector2, t: String, s: int, c: Color, most: float, align := 0, shade := true) -> float:
	var f := Kit.plain()
	var now := ""
	for w: String in t.split(" "):
		if now != "" and wide(now + " " + w, s, f) > most:
			txt(p, now, s, c, f, align, shade)
			p.y += s * 1.22
			now = w
		else: now = w if now == "" else now + " " + w
	txt(p, now, s, c, f, align, shade)
	return p.y
func stroke(r: Rect2, c: Color, which := 1, g := 1.0) -> void:
	var t := Kit.shape("stroke%d" % which)
	if t == null or g <= 0.0: return
	var z := t.get_size()
	draw_texture_rect_region(t, Rect2(r.position, Vector2(r.size.x * g, r.size.y)), Rect2(0, 0, z.x * g, z.y), c)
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
func shade_(r: Rect2, top: float, low: float) -> void: draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [Color(NIGHT, top), Color(NIGHT, top), Color(NIGHT, low), Color(NIGHT, low)])
# Paper between two rods. `flat` lies on its side.
func scroll(r: Rect2, a: float, bright := 1.0, flat := false, over := 26.0) -> void:
	draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.45 * a))
	var t := Kit.picture("res://art/paper.jpg")
	var c := Color(bright, bright, bright, a)
	if t == null: draw_rect(r, Color(0.8, 0.72, 0.58, a))
	elif flat: draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [c, c, c, c], [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)], t)
	else: draw_texture_rect(t, r, false, c)
	var dark := Color(0.16, 0.05, 0.035, a)
	var hi := Color(0.52, 0.17, 0.10, a)
	var rods := [Rect2(r.position - Vector2(over, 15), Vector2(r.size.x + over * 2.0, 30)), Rect2(Vector2(r.position.x - over, r.end.y - 15), Vector2(r.size.x + over * 2.0, 30))] if not flat else [Rect2(r.position - Vector2(15, 26), Vector2(30, r.size.y + 52)), Rect2(Vector2(r.end.x - 15, r.position.y - 26), Vector2(30, r.size.y + 52))]
	for q: Rect2 in rods:
		var v := q.size.x < q.size.y
		var d := Vector2(0, 1) if not v else Vector2(1, 0)
		var m: Vector2 = q.position + (q.size * d) * 0.38
		var e: Vector2 = q.size * (Vector2.ONE - d)
		draw_polygon([q.position, q.position + e, m + e, m], [dark, dark, hi, hi])
		draw_polygon([m, m + e, q.position + q.size * d + e, q.position + q.size * d], [hi, hi, dark, dark])
		for end: Vector2 in [q.position + q.size * d * 0.5, q.position + q.size * d * 0.5 + e]: draw_circle(end, minf(19.0, 11.0 + over * 0.3), Color(0.80, 0.55, 0.20, a), true, -1.0, true)
func seal(c: Vector2, s: float, a: float, turn := -0.06) -> void:
	var t := Kit.shape("seal")
	if t == null: return
	draw_set_transform(c * k, turn, Vector2(k, k))
	draw_texture_rect(t, Rect2(Vector2(-s, -s) * 0.5, Vector2(s, s)), false, Color(RED, a * 0.92))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
func lamp(c: Vector2, s: float, on: float, a := 1.0, ink := false) -> void:
	var body := Color(0.16, 0.15, 0.18).lerp(Color(1.0, 0.50, 0.14), on) if not ink else Color(INK, 0.25).lerp(RED, on)
	body.a *= a
	if on > 0.0 and not ink: glow(c, s * 2.0, Color(1.0, 0.45, 0.12, 0.40 * on * a))
	var o := PackedVector2Array()
	for i in 24: o.append(c + Vector2(cos(i * TAU / 24.0) * s * 0.54, sin(i * TAU / 24.0) * s * 0.46))
	draw_colored_polygon(o, body)
	if on > 0.0 and not ink: glow(c, s * 0.55, Color(1.0, 0.90, 0.50, 0.8 * on * a))
	var l := Color(0.08, 0.05, 0.04, 0.55 * a) if not ink else Color(0.90, 0.80, 0.62, 0.5 * a)
	for x: float in [-0.27, 0.0, 0.27]:
		var q := PackedVector2Array()
		for i in 9:
			var g := -1.0 + i / 4.0
			q.append(c + Vector2(x * s * sqrt(maxf(0.0, 1.0 - g * g * 0.94)) * 1.05, g * s * 0.45))
		draw_polyline(q, l, maxf(1.2, s * 0.035), true)
	var cap := Color(0.62, 0.42, 0.16, a) if not ink else Color(INK, a)
	for y: float in [-0.49, 0.42]: draw_rect(Rect2(c + Vector2(-0.22, y) * s, Vector2(0.44, 0.08) * s), cap)
	draw_line(c + Vector2(0, 0.5) * s, c + Vector2(0, 0.72) * s, Color(RED, a) if not ink else Color(INK, a), s * 0.06, true)
# A sentence with keys in it: [LIGHT] becomes a small plate with what to press.
func keyed(p: Vector2, t: String, s: int, c: Color, plate := true) -> void:
	var parts: Array = []
	var f := Kit.plain()
	var b := Kit.bold()
	var long := 0.0
	for q: String in t.replace("]", "[").split("["):
		if q == "": continue
		var is_key: bool = ring.Pads.PAD.has(q)
		var word: String = ring.pads.key(q) if is_key else q
		var w := wide(word, s - 4 if is_key else s, b if is_key else f) + (28.0 if is_key else 0.0)
		parts.append([is_key, word, w])
		long += w
	p.x -= long * 0.5
	if plate: stroke(Rect2(p.x - 90, p.y - s * 1.75, long + 230, s * 3.0), Color(NIGHT, 0.80 * c.a), 2)
	for q: Array in parts:
		if q[0]:
			draw_rect(Rect2(p.x, p.y - s * 0.95, q[2], s * 1.28), Color(PALE, c.a), true)
			draw_rect(Rect2(p.x, p.y + s * 0.25, q[2], 4), Color(0.55, 0.45, 0.32, c.a), true)
			txt(p + Vector2(14, 0), q[1], s - 4, Color(INK, c.a), b, 0, false)
		else: txt(p, q[1], s, c, f)
		p.x += q[2]
# ---- all of it
func _draw() -> void:
	hits = []
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	if ring.mode in ["game", "pause", "over"]: fight()
	if red > 0.0 or ring.mode == "game" and ring.play.you.hp < ring.play.you.hp_max * 0.3 and ring.play.you.alive():
		var g := maxf(red * 0.55, 0.20 + 0.08 * sin(t_ * 5.0) if ring.play.you.hp < ring.play.you.hp_max * 0.3 else 0.0)
		var c := Color(0.55, 0.0, 0.0, g)
		var z := Color(0.55, 0.0, 0.0, 0.0)
		draw_polygon([Vector2(0, 0), Vector2(W * 0.22, 0), Vector2(W * 0.22, 1080), Vector2(0, 1080)], [c, z, z, c])
		draw_polygon([Vector2(W * 0.78, 0), Vector2(W, 0), Vector2(W, 1080), Vector2(W * 0.78, 1080)], [z, c, c, z])
	if bars > 0.0:
		var h := 104.0 * smoothstep(0.0, 1.0, bars)
		draw_rect(Rect2(0, 0, W, h), Color.BLACK)
		draw_rect(Rect2(0, 1080 - h, W, h), Color.BLACK)
	if not said.is_empty() and ring.mode == "scene": speech()
	if ring.mode == "scene" and said_t > 1.0: txt(Vector2(W - 60, 64), Signs.say("A  skip") if ring.pads.by_pad else "Space  skip", 24, Color(PALE, 0.42), null, 2)
	if veil > 0.0: draw_rect(Rect2(0, 0, W, 1080), Color(NIGHT, minf(1.0, veil)))
	if ring.mode in ["menu", "pause", "over", "result", "gift", "end"]: page()
	if not ban.is_empty() and ring.mode == "game": big_word()
	if ring.curtain > 0.0: draw_rect(Rect2(0, 0, W, 1080), Color(NIGHT, ring.curtain))
func speech() -> void:
	var a := smoothstep(0.0, 0.25, said_t)
	if said[0] != "": txt(Vector2(W * 0.5, 896), str(said[0]).capitalize(), 38, Color(GOLD, a), Kit.brush(), 1)
	txt(Vector2(W * 0.5, 948), said[1], fit(said[1], 38, Kit.plain(), W - 160), Color(PALE, a), null, 1)
func big_word() -> void:
	var a := minf(smoothstep(0.0, 0.3, ban.t), 1.0 - smoothstep(ban.long - 0.6, ban.long, ban.t))
	var s := fit(ban.a, 170, Kit.brush(), W - 300)
	var w := wide(ban.a, s, Kit.brush())
	stroke(Rect2(W * 0.5 - w * 0.5 - 120, 262, w + 300, 190), Color(NIGHT, 0.72 * a), 1, smoothstep(0.0, 0.45, ban.t))
	txt(Vector2(W * 0.5, 400), ban.a, s, Color(ban.col, a), Kit.brush(), 1)
	if ban.b != "": txt(Vector2(W * 0.5, 478), ban.b, 36, Color(PALE, a * 0.85), null, 1)
# ---- while you fight
func inked(r: Rect2, g: float, was: float, c: Color, which := 1) -> void:
	stroke(Rect2(r.position - Vector2(8, 7), r.size + Vector2(20, 14)), Color(NIGHT, 0.85), which)
	stroke(r, Color(0.95, 0.82, 0.55, 0.75), which, clampf(was, 0, 1))
	stroke(r, c, which, clampf(g, 0, 1))
func fight() -> void:
	var p: Node = ring.play
	var y: Node3D = p.you
	var cam: Camera3D = p.cam
	for f: Node3D in p.foes:
		if not f.alive() or not f.here or f.k.has("boss"): continue
		if f.bar <= 0.0 and f != y.lock and f.tip < 4.0: continue
		var at: Vector3 = f.actor.spot(5) + Vector3(0, 0.36 * f.size, 0)
		if cam.is_position_behind(at): continue
		var q := cam.unproject_position(at) / k
		var far: float = cam.position.distance_to(at)
		var w := clampf(330.0 / far, 58.0, 130.0)
		draw_rect(Rect2(q.x - w * 0.5 - 2, q.y - 2, w + 4, 9), Color(NIGHT, 0.75))
		draw_rect(Rect2(q.x - w * 0.5, q.y, w * f.ghost, 5), Color(0.95, 0.82, 0.55, 0.8))
		draw_rect(Rect2(q.x - w * 0.5, q.y, w * f.hp / f.hp_max, 5), Color(0.86, 0.16, 0.10))
		var g: float = clampf(f.tip / f.tip_max, 0.0, 1.0)
		if g > 0.02: draw_rect(Rect2(q.x - w * 0.5 * g, q.y + 9, w * g, 3), GOLD.lerp(Color.WHITE, 0.5 + 0.5 * sin(t_ * 20.0) if g > 0.9 else 0.0))
		if f == y.lock: draw_colored_polygon([q + Vector2(-9, -20), q + Vector2(9, -20), q + Vector2(0, -8)], PALE)
	if y.lock and is_instance_valid(y.lock) and y.lock.k.has("boss"):
		var at: Vector3 = y.lock.actor.spot(2)
		if not cam.is_position_behind(at): draw_arc(cam.unproject_position(at) / k, 9.0, 0, TAU, 20, Color(PALE, 0.9), 2.5, true)
	if p.open_foe and p.open_foe.alive() and ring.mode == "game":
		var at: Vector3 = p.open_foe.actor.spot(5) + Vector3(0, 0.55, 0)
		if not cam.is_position_behind(at): keyed(cam.unproject_position(at) / k, "[TAKE] throw", 30, PALE)
	# you: flames, health, balance, the ring of the palm
	var x := 78.0
	for i in 5: lamp(Vector2(x + 22 + i * 52.0, 922), 42.0, 1.0 if i < p.flames else 0.0)
	var c := Color(0.80, 0.13, 0.07).lerp(Color(1.0, 0.52, 0.12), clampf(y.burning, 0.0, 1.0) * (0.7 + 0.3 * sin(t_ * 9.0)))
	if y.burning > 0.0: glow(Vector2(x + 230, 978), 330.0, Color(1.0, 0.42, 0.08, 0.22))
	inked(Rect2(x, 950, 470, 58), y.hp / y.hp_max, ghost, c)
	var g: float = clampf(y.tip / y.tip_max, 0.0, 1.0)
	draw_rect(Rect2(x + 8, 1014, 380, 7), Color(NIGHT, 0.7))
	draw_rect(Rect2(x + 8, 1014, 380 * g, 7), GOLD if g < 0.75 else GOLD.lerp(Color(1.0, 0.25, 0.1), 0.5 + 0.5 * sin(t_ * 14.0)))
	for i in 3:
		var q := Vector2(x + 520 + i * 48.0, 980)
		var on: float = clampf(y.focus - i, 0.0, 1.0)
		draw_arc(q, 17, 0, TAU, 28, Color(NIGHT, 0.8), 9.0, true)
		draw_arc(q, 17, -PI * 0.5, -PI * 0.5 + TAU * on, 28, Color(0.45, 0.85, 1.0) if on >= 1.0 else Color(0.40, 0.55, 0.68), 5.0, true)
		if on >= 1.0: glow(q, 40.0, Color(0.4, 0.8, 1.0, 0.45))
	if y.held != "":
		var words: String = {pipe = "Pipe", bat = "Bat", staff = "Staff", cleaver = "Cleaver"}.get(y.held, y.held.capitalize())
		txt(Vector2(x + 520, 1032), words, 26, PALE, Kit.bold())
		var most: int = maxi(1, int(p.Blows.THINGS[y.held].lasts))
		for i in mini(12, y.held_left): draw_rect(Rect2(x + 520 + wide(words, 26, Kit.bold()) + 14 + i * 9.0, 1016, 5, 16), GOLD if y.held_left > most * 0.3 else Color(1, 0.3, 0.15))
	if streak_n >= 3:
		var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - streak_t * 6.0)
		var a := 1.0 - smoothstep(1.8, 2.6, streak_t)
		var s := int(118 * pop)
		stroke(Rect2(W - 380, 398, 330, 96), Color(RED, 0.75 * a), 3)
		txt(Vector2(W - 178, 474), str(streak_n), s, Color(PALE, a), Kit.brush(), 2)
		txt(Vector2(W - 162, 470), "hits", 36, Color(PALE, a), Kit.brush())
	if boss_in > 0.0 and p.boss and is_instance_valid(p.boss):
		var b: Node3D = p.boss
		var w := 820.0
		var o := smoothstep(0.0, 1.0, boss_in)
		txt(Vector2(W * 0.5, 74), str(b.k.name).capitalize(), 50, Color(PALE, o), Kit.brush(), 1)
		inked(Rect2(W * 0.5 - w * 0.5, 84, w * maxf(0.02, o), 50), b.hp / b.hp_max, boss_ghost, Color(0.80, 0.13, 0.07), 2)
		var h: float = clampf(b.tip / b.tip_max, 0.0, 1.0)
		draw_rect(Rect2(W * 0.5 - 300 * h, 138, 600 * h, 6), GOLD)
		for i in 2: draw_circle(Vector2(W * 0.5 - w * 0.5 - 24 , 98 + i * 22.0), 6.0, Color(RED if (1 if b.phase == 2 else 2) > i else Color(0.2, 0.2, 0.22), o), true, -1.0, true)
	if out_t >= 0.0:
		var a := minf(smoothstep(0.0, 0.2, out_t), 1.0 - smoothstep(1.8, 2.4, out_t))
		for i in 5: lamp(Vector2(W * 0.5 + (i - 2) * 130.0, 420), 104.0, 1.0 if i < p.flames else maxf(0.0, 1.0 - out_t * 1.6) if i == p.flames else 0.0, a)
	if not ring.lesson.is_empty() and ring.mode == "game":
		var l: Dictionary = ring.lesson
		var a := smoothstep(0.0, 0.25, l.t) * (1.0 - smoothstep(0.9, 1.4, l.get("done", 0.0)))
		keyed(Vector2(W * 0.5, 858), ring.LESSONS[l.id], 34, Color(GOLD if l.has("done") else PALE, a))
	elif not note.is_empty(): keyed(Vector2(W * 0.5, 858), note.a, 30, Color(PALE, 1.0 - smoothstep(1.1, 1.6, note.t)))
# ---- the pages
func page() -> void:
	var m: RefCounted = ring.menu
	var a := smoothstep(0.0, 0.25, page_t)
	match ring.mode:
		"pause": draw_rect(Rect2(0, 0, W, 1080), Color(NIGHT, 0.55))
		"over": draw_rect(Rect2(0, 0, W, 1080), Color(NIGHT, 0.60 * a))
		"result", "gift": draw_rect(Rect2(0, 0, W, 1080), Color(NIGHT, 0.66 * a))
		"menu": if m.name() != "main": draw_rect(Rect2(0, 0, W, 1080), Color(NIGHT, 0.55 * a))
	match m.name():
		"main": title(m, a)
		"pause": hanging(m, a, 110.0, 560.0, m.heading())
		"options": table(m, a)
		"keys": guide(m, a)
		"ease", "chapters", "gift": side_by_side(m, a)
		_: across(m, a)
	if m.name() != "main": foot(a)
func foot(a: float) -> void: txt(Vector2(W * 0.5, 1056), Signs.say("A  choose        B  back") if ring.pads.by_pad else "Enter  choose        Esc  back", 24, Color(PALE, 0.42 * a), null, 1)
func title(m: RefCounted, a: float) -> void:
	shade_(Rect2(0, 620, W, 460), 0.0, 0.72)
	var x := 96.0
	var s := fit("Lantern Row", 248, Kit.brush(), W - 640.0 - x - 90.0)
	var long := wide("Lantern Row", s, Kit.brush())
	stroke(Rect2(x - 60, 918 - s * 0.88, long + 150, s * 1.25), Color(RED, 0.90 * a), 1, smoothstep(0.0, 0.7, page_t))
	txt(Vector2(x + 6, 918), "Lantern Row", s, Color(PALE, a), Kit.brush())
	txt(Vector2(x + 14, 1010), "One night. Five lanterns. Bring them home.", 36, Color(PALE, 0.85 * a))
	hanging(m, a, W - 640.0, 520.0, [])
# A scroll from the top of the picture with the choices written down it.
func hanging(m: RefCounted, a: float, x: float, w: float, h: Array) -> void:
	var step := 92.0
	var top := 262.0 if h.is_empty() else 336.0
	var tall: float = top + m.rows.size() * step + 96.0
	var y0: float = -40.0 - tall * (1.0 - smoothstep(0.0, 0.35, page_t)) * 0.25
	scroll(Rect2(x, y0, w, tall - y0), a)
	if h.is_empty(): seal(Vector2(x + w * 0.5, y0 + 150), 132, a)
	else:
		txt(Vector2(x + w * 0.5, 138), h[0], fit(h[0], 92, Kit.brush(), w - 70), Color(INK, a), Kit.brush(), 1, false)
		lines_(Vector2(x + w * 0.5, 186), h[1], 28, Color(INK, 0.75 * a), w - 90, 1, false)
	for i in m.rows.size():
		var r: Dictionary = m.rows[i]
		var g := lit(i)
		var q := Vector2(x + w * 0.5, top + i * step)
		if g > 0.0: stroke(Rect2(x + 18, q.y - 98, w - 24, 158), Color(RED, a), 1 + i % 3, g)
		txt(q, r.name, fit(r.name, 60, Kit.brush(), w - 110), Color(INK.lerp(Color(1.0, 0.95, 0.86), g), a), Kit.brush(), 1, false)
		hits.append([Rect2(x + 20, q.y - 62, w - 40, step), i])
	var t: String = m.rows[m.at].hint
	if t != "": txt(Vector2(x + w * 0.5, tall - 50), t, fit(t, 27, Kit.plain(), w - 60), Color(INK, 0.8 * a), null, 1, false)
# A wide sheet: settings.
func table(m: RefCounted, a: float) -> void:
	var w := 1120.0
	var x := W * 0.5 - w * 0.5
	scroll(Rect2(x, 60, w, 930), a)
	txt(Vector2(W * 0.5, 168), m.heading()[0], 96, Color(INK, a), Kit.brush(), 1, false)
	for i in m.rows.size():
		var r: Dictionary = m.rows[i]
		var g := lit(i)
		var y: float = 262.0 + i * minf(64.0, 612.0 / maxf(1.0, m.rows.size() - 1.0))
		if g > 0.0: stroke(Rect2(x + 36, y - 72, w - 56, 118), Color(RED, a), 1 + i % 3, g)
		var c := Color(INK.lerp(Color(1.0, 0.95, 0.86), g), a)
		txt(Vector2(x + 96, y), r.name, 38, c, Kit.bold(), 0, false)
		var cut := W * 0.5 + 230.0
		if r.has("of"):
			for j in 10: draw_circle(Vector2(W * 0.5 + 100 + j * 36.0, y - 13), 11.0 if j < r.of else 4.0, Color(c, c.a if j < r.of else 0.45 * a), true, -1.0, true)
			cut = W * 0.5 + 82.0 + r.of * 36.0
		else: txt(Vector2(W * 0.5 + 90, y), r.value, 38, c, null, 0, false)
		hits.append([Rect2(x + 40, y - 46, w - 80, 64), i, cut])
	var h: String = m.rows[m.at].hint
	if h != "": txt(Vector2(W * 0.5, 940), h, 28, Color(INK, 0.8 * a), null, 1, false)
# Everything to choose from hangs side by side; yours hangs a little lower and brighter.
func side_by_side(m: RefCounted, a: float) -> void:
	var h: Array = m.heading()
	txt(Vector2(W * 0.5, 136), h[0], 112, Color(PALE, a), Kit.brush(), 1)
	txt(Vector2(W * 0.5, 184), h[1], 32, Color(PALE, 0.75 * a), null, 1)
	var n: int = m.rows.size()
	var gap := minf(450.0, (W - 90.0) / n)
	var w := gap - 62.0
	for i in n:
		var r: Dictionary = m.rows[i]
		var g := lit(i)
		var off: bool = r.get("off", false)
		var x := W * 0.5 + (i - (n - 1) * 0.5) * gap - w * 0.5
		var y := 236.0 + 26.0 * smoothstep(0.0, 1.0, g) - 60.0 * (1.0 - smoothstep(0.0, 0.3 + i * 0.07, page_t))
		var tall := 700.0
		if g > 0.0: glow(Vector2(x + w * 0.5, y + tall * 0.5), 560.0, Color(1.0, 0.55, 0.18, 0.30 * g * a))
		scroll(Rect2(x, y, w, tall), a, 0.48 + 0.52 * g if not off else 0.36 + 0.14 * g, false, 12.0)
		var box := Rect2(x + 26, y + 40, w - 52, 330)
		drawing(r.icon, box, a, off)
		if g > 0.0: stroke(Rect2(x + 6, y + 366, w - 6, 158), Color(RED, a), 1 + i % 3, g)
		txt(Vector2(x + w * 0.5, y + 464), r.name, fit(r.name, 58, Kit.brush(), w - 60), Color(INK.lerp(Color(1.0, 0.95, 0.86), g), a), Kit.brush(), 1, false)
		lines_(Vector2(x + w * 0.5, y + 528), r.hint, 27, Color(INK, 0.9 * a), w - 60, 1, false)
		if r.has("marks") and r.marks > 0: for j in 5: lamp(Vector2(x + w * 0.5 + (j - 2) * 44.0, y + 618), 34.0, 1.0 if j < r.marks else 0.0, a, true)
		if r.get("value", "") != "": txt(Vector2(x + w * 0.5, y + 672), r.value, 27, Color(INK, 0.85 * a), Kit.bold(), 1, false)
		hits.append([Rect2(x, y, w, tall), i])
func drawing(n: String, r: Rect2, a: float, off: bool) -> void:
	var t := Kit.picture("res://art/at_%s.jpg" % n) if n in ["row", "dye", "ledger", "night"] else null
	if t:
		draw_texture_rect(t, r, false, Color(0.30, 0.28, 0.27, a) if off else Color(1, 1, 1, a))
		draw_rect(r, Color(INK, a), false, 4.0)
		return
	var c := r.get_center()
	var s := r.size.y * 0.5
	var ink := Color(INK, 0.92 * a)
	var l := func (p: Array, w: float, q := ink) -> void:
		var o := PackedVector2Array()
		for v: Vector2 in p: o.append(c + v * s)
		draw_polyline(o, q, w * s, true)
		for v: Vector2 in [o[0], o[-1]]: draw_circle(v, w * s * 0.5, q, true, -1.0, true)
	match n:
		"ease0", "ease1", "ease2":
			var m := int(n.right(1)) + 1
			for i in m:
				draw_set_transform((c + Vector2((i - (m - 1) * 0.5) * s * 0.56, 0)) * k, -PI * 0.5 + 0.10, Vector2(k, k))
				stroke(Rect2(-s * 0.85, -s * 0.24, s * 1.8, s * 0.48), Color(RED if i == m - 1 else INK, a), 1 + i)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		"iron":
			l.call([Vector2(-0.55, -0.62), Vector2(0.0, -0.76), Vector2(0.55, -0.62), Vector2(0.50, 0.15), Vector2(0.0, 0.78), Vector2(-0.50, 0.15), Vector2(-0.55, -0.62)], 0.12)
			l.call([Vector2(0.0, -0.42), Vector2(0.0, 0.40)], 0.14, Color(RED, a))
			l.call([Vector2(-0.28, -0.08), Vector2(0.28, -0.08)], 0.14, Color(RED, a))
		"feather":
			var v: Array = []
			for i in 15: v.append(Vector2(-0.52 + i * 0.075, 0.78 - i * 0.107 - 0.16 * sin(i / 14.0 * PI)))
			l.call(v, 0.07)
			for i in range(3, 14):
				var q: Vector2 = v[i]
				l.call([q, q + Vector2(0.30, 0.10) * (1.1 - absf(i - 8) * 0.09)], 0.055, Color(RED if i % 3 == 0 else INK, 0.92 * a))
				l.call([q, q + Vector2(-0.12, -0.28) * (1.1 - absf(i - 8) * 0.09)], 0.055)
		"eye":
			var u: Array = []
			var d: Array = []
			for i in 17:
				var x := -0.85 + i * 1.7 / 16.0
				u.append(Vector2(x, -0.46 * (1.0 - x * x / 0.7225)))
				d.append(Vector2(x, 0.40 * (1.0 - x * x / 0.7225)))
			l.call(u, 0.13)
			l.call(d, 0.07)
			draw_circle(c, 0.27 * s, Color(RED, a), true, -1.0, true)
			draw_circle(c, 0.12 * s, ink, true, -1.0, true)
		"mirror":
			for i in 3: draw_arc(c + Vector2(0, 0.18 * s), s * (0.28 + i * 0.24), PI * 0.04, PI * 0.96, 30, ink, s * 0.07, true)
			l.call([Vector2(-0.8, 0.10), Vector2(0.8, 0.10)], 0.07)
			draw_circle(c + Vector2(0, -0.40) * s, 0.24 * s, Color(RED, a), true, -1.0, true)
		"ember":
			var o := PackedVector2Array()
			for q: Vector2 in [Vector2(0.05, -0.86), Vector2(0.30, -0.42), Vector2(0.56, -0.02), Vector2(0.52, 0.40), Vector2(0.26, 0.72), Vector2(-0.10, 0.78), Vector2(-0.44, 0.58), Vector2(-0.54, 0.22), Vector2(-0.38, -0.10), Vector2(-0.22, 0.10), Vector2(-0.12, -0.36)]: o.append(c + q * s)
			draw_colored_polygon(o, Color(RED, a))
			var z := PackedVector2Array()
			for q: Vector2 in [Vector2(0.06, -0.10), Vector2(0.24, 0.24), Vector2(0.18, 0.54), Vector2(-0.04, 0.64), Vector2(-0.24, 0.48), Vector2(-0.22, 0.22)]: z.append(c + q * s)
			draw_colored_polygon(z, Color(0.95, 0.62, 0.20, a))
# A sheet lying on its side with a few choices next to each other.
func across(m: RefCounted, a: float) -> void:
	var res: bool = m.name() == "result"
	var w := 1300.0
	var y0: float = 250.0 if res else 330.0
	var tall: float = 580.0 if res else 380.0
	if m.name() == "end": y0 = 640.0
	scroll(Rect2(W * 0.5 - w * 0.5, y0, w, tall), a, 1.0, true)
	var h: Array = m.heading()
	txt(Vector2(W * 0.5, y0 + 126), h[0], fit(h[0], 116, Kit.brush(), w - 160), Color(INK, a), Kit.brush(), 1, false)
	txt(Vector2(W * 0.5, y0 + 178), h[1], 32, Color(INK, 0.8 * a), null, 1, false)
	if res:
		var r: Dictionary = ring.result
		for i in 5:
			var on := 1.0 if i < r.marks and page_t > 0.5 + i * 0.22 else 0.0
			lamp(Vector2(W * 0.5 + (i - 2) * 124.0, y0 + 262), 92.0 * (1.0 + 0.3 * on * maxf(0.0, 1.0 - (page_t - 0.5 - i * 0.22) * 5.0)), on, a, true)
		var l := [["Time", Menu.clock(r.time)], ["Longest string", "%d hits" % r.best], ["Turned aside", str(r.parries)], ["Thrown", str(r.throws)], ["Falls", str(r.falls)]]
		for i in l.size():
			var x := W * 0.5 + (i - 2) * 232.0
			txt(Vector2(x, y0 + 372), l[i][0], 27, Color(INK, 0.7 * a), null, 1, false)
			txt(Vector2(x, y0 + 416), l[i][1], 38, Color(INK, a), Kit.bold(), 1, false)
		if r.new: seal(Vector2(W * 0.5 + 520, y0 + 110), 110, a, 0.18)
	var gap := minf(400.0, (w - 100.0) / m.rows.size())
	for i in m.rows.size():
		var x: float = W * 0.5 + (i - (m.rows.size() - 1) * 0.5) * gap
		var g := lit(i)
		var y: float = y0 + tall - 72.0
		if g > 0.0: stroke(Rect2(x - gap * 0.5 + 6, y - 96, gap - 6, 156), Color(RED, a), 1 + i % 3, g)
		txt(Vector2(x, y), m.rows[i].name, fit(m.rows[i].name, 56, Kit.brush(), gap - 70), Color(INK.lerp(Color(1.0, 0.95, 0.86), g), a), Kit.brush(), 1, false)
		hits.append([Rect2(x - gap * 0.5, y - 70, gap, 110), i])
const HANDS := [["Walk", "MOVE"], ["Look", "LOOK"], ["Strike that way", "STRIKE"], ["Quick hit", "LIGHT"], ["Hard hit", "HEAVY"], ["Cover, turn aside", "GUARD"], ["Step away", "DODGE"], ["Throw, or push off", "TAKE"], ["Open palm", "FOCUS"], ["Eyes on one of them", "LOCK"], ["Pick up, throw away", "USE"]]
const WISE := [["Which way", "Flick the right stick at somebody to hit them. Keep it there for a hard one. Roll it round to hit them all."], ["Turn it aside", "Press cover just as a blow lands. They stumble, and you lose nothing."], ["Balance", "The gold line. When theirs is full they stand open: throw them. When yours is full your cover breaks."], ["Red", "A red blow goes through any cover. Step out of its way."], ["Flames", "Five a chapter. Fall, and one burns out while you stand up on fire, hitting harder for a while."]]
func guide(m: RefCounted, a: float) -> void:
	var w := 1560.0
	var x := W * 0.5 - w * 0.5
	scroll(Rect2(x, 50, w, 950), a)
	txt(Vector2(W * 0.5, 150), "Guide" if leaf == 0 else "Strings", 100, Color(INK, a), Kit.brush(), 1, false)
	if leaf == 0:
		for i in HANDS.size():
			var q := 240.0 + i * 57.0
			txt(Vector2(x + 90, q), HANDS[i][0], 34, Color(INK, a), Kit.bold(), 0, false)
			txt(Vector2(x + 660, q), ring.pads.key(HANDS[i][1]), 34, Color(RED, a), Kit.bold(), 2, false)
		draw_line(Vector2(x + 720, 200), Vector2(x + 720, 830), Color(INK, 0.35 * a), 2.0)
		var y := 240.0
		for q: Array in WISE:
			txt(Vector2(x + 780, y), q[0], 46, Color(RED, a), Kit.brush(), 0, false)
			y = lines_(Vector2(x + 780, y + 38), q[1], 28, Color(INK, 0.92 * a), 690, 0, false) + 60.0
	else:
		for i in Blows.NAMED.size():
			var n: Array = Blows.NAMED[i]
			var y := 232.0 + i * 64.0
			var p := x + 90.0
			for c: String in n[0].split(" "):
				if c in ["l", "h"]:
					var t: String = ring.pads.key("LIGHT" if c == "l" else "HEAVY") if ring.pads.by_pad else ("Hit" if c == "l" else "F")
					var b := maxf(48.0, wide(t, 30, Kit.bold()) + 22.0)
					draw_rect(Rect2(p, y - 36, b, 48), Color(INK if c == "l" else RED, a))
					txt(Vector2(p + b * 0.5, y - 1), t, 30, Color(PALE, a), Kit.bold(), 1, false)
					p += b + 10.0
				else:
					var t: String = {ahead = "towards +", back = "away +", run = "run +"}[c]
					txt(Vector2(p, y - 1), t, 30, Color(INK, a), null, 0, false)
					p += wide(t, 30, Kit.plain()) + 12.0
			txt(Vector2(x + 500, y), n[1], 44, Color(RED, a), Kit.brush(), 0, false)
			txt(Vector2(x + 830, y - 2), n[2], fit(n[2], 30, Kit.plain(), 660), Color(INK, 0.92 * a), null, 0, false)
	stroke(Rect2(W * 0.5 - 170, 850, 350, 150), Color(RED, a), 1)
	txt(Vector2(W * 0.5, 942), "Back", 56, Color(1.0, 0.95, 0.86, a), Kit.brush(), 1, false)
	txt(Vector2(x + w - 90, 942), "%s   %d of 2" % ["Right: strings" if leaf == 0 else "Left: hands", leaf + 1], 28, Color(INK, 0.8 * a), null, 2, false)
	hits.append([Rect2(W * 0.5 - 150, 880, 300, 100), 0])
	hits.append([Rect2(x + w - 380, 890, 330, 80), 0, "leaf"])
