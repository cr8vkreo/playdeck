extends Control
# Everything flat on the screen. Drawn for a height of 1080 and scaled.
const Signs := preload("res://signs.gd")
const Kit = preload("kit.gd")
const People = preload("people.gd")
const Faces = preload("faces.gd")
const Menu = preload("menu.gd")
const H = preload("handles.gd")
const C = preload("court.gd")
const INK := Color("0c0e14"); const PAPER := Color("f6f3ea"); const SOFT := Color(0.96, 0.95, 0.92, 0.66); const HOT := Color("e5312c"); const GREEN := Color("35f28c"); const NEON := Color("5ffbd0"); const TAPE := Color("ece4cf"); const YELLOW := Color("f5c62c"); const PEN := Color("17171b")
var ring
var k := 1.0
var w := 1920.0
var clock := 0.0
var words: Array = []           # [text, colour, age]: small notes that belong to nobody
var tags := {}                  # man -> how high his head is, calmly
var combos := {}                # man -> {name, count, points, age, tone}: his moves in a row, on one line
const ROW := 1.8                # seconds in which the next move still counts to the same row
var call_ := {text = "", sub = "", age = 9.0, tone = PAPER, aside = false}
var shot := {age = 9.0}
var bursts: Array = []
var bar := [0.0, 0.0]
var slide := 0.0
var nudge := 0.0
var hits: Array = []            # what the mouse can press: [rect, call]
func _ready(): mouse_filter = MOUSE_FILTER_IGNORE
# "CROSSOVER  +8" from a man goes to his row, anything else is a note. The same move comes twice in the shootaround: its name, then its points.
func tell(text: String, tone: Color, seat := -1, _size := 34):
	if seat < 0: words.push_front([text, tone, 0.0]); words.resize(mini(words.size(), 2)); return
	var name_ := text.get_slice("  +", 0); var points := int(text.get_slice("  +", 1)) if "  +" in text else 0; var q: Dictionary = combos.get(seat, {})
	if q.is_empty() or q.age > ROW: q = {name = "", count = 0, points = 0, age = 9.0, tone = tone, bare = false}; combos[seat] = q
	if not (q.name == name_ and q.age < 0.6 and (q.bare != (points == 0))): q.count += 1
	q.merge({name = name_, points = q.points + points, age = 0.0, bare = points == 0}, true); if points > 0: q.tone = tone
# aside: during play it stands on the left, clear of the hoop
func shout(text: String, sub: String, tone: Color, aside := false): call_ = {text = text, sub = sub, age = 0.0, tone = tone, aside = aside}
func tick(dt: float):
	size = get_viewport_rect().size; position = Vector2.ZERO
	clock += dt; for q in words: q[2] += dt
	for i in combos.keys(): combos[i].age += dt; if combos[i].age > ROW + 0.4: combos.erase(i)
	nudge = maxf(0.0, nudge - dt * 1.6)
	if ring.world and ring.mode in ["game", "pause"]: for i in mini(ring.bodies.size(), ring.world.men.size()): var bo = ring.bodies[i]; var up: float = clampf(bo.P[bo.ix.head].y + 0.36, 1.2, ring.world.men[i].tall + 0.24); tags[i] = lerpf(tags.get(i, up), up, 1.0 - exp(-6.0 * dt))
	words = words.filter(func (q): return q[2] < 1.7); call_.age += dt; shot.age += dt
	for q in bursts: q.age += dt
	bursts = bursts.filter(func (q): return q.age < 0.8); slide = minf(1.0, slide + dt * 5.0); for t in 2: bar[t] = lerpf(bar[t], ring.world.meter[t] if ring.world else 0.0, 1.0 - exp(-7.0 * dt))
	queue_redraw()
# ---- small tools
func txt(s: String, p: Vector2, size: int, c: Color, f: Font = null, align := 0, wide := -1.0):
	f = Kit.bold() if f == null else f; if align == 1: p.x -= f.get_string_size(s, 0, -1, size).x / 2.0
	elif align == 2: p.x -= f.get_string_size(s, 0, -1, size).x
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, wide, size, c)
func out(s: String, p: Vector2, size: int, c: Color, f: Font = null, align := 0, edge := 8):
	f = Kit.big() if f == null else f; if align == 1: p.x -= f.get_string_size(s, 0, -1, size).x / 2.0
	elif align == 2: p.x -= f.get_string_size(s, 0, -1, size).x
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Color(INK, c.a * 0.85)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
func slab(r: Rect2, c: Color, cut := 14.0): draw_colored_polygon(PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x, r.position.y), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x, r.end.y)]), c)
# Everything during play lies on the same dark plate, with a stripe that says whose or how good it is.
func plate(r: Rect2, a := 0.80, stripe := Color.TRANSPARENT, c := INK):
	slab(r, Color(c, a), r.size.y * 0.20); if stripe.a > 0.0: slab(Rect2(r.position, Vector2(6 + r.size.y * 0.20, r.size.y)), stripe, r.size.y * 0.20)
# A line of words and buttons: "#X" is the button, everything else is written as it is.
const KEYBOARD := {"X": "J", "A": "K", "Y": "L", "R2": "SHIFT", "L2": "SPACE", "L1": "U", "R1": "I", "RS": "ARROWS"}
func button(what: String) -> String: return ("R" if what == "RS" else Signs.b(what)) if ring.pads.device(0) >= 0 else KEYBOARD[what]
func part_w(q: String, sz: int) -> float: return maxf(sz * 1.3, Kit.bold().get_string_size(button(q.substr(1)), 0, -1, int(sz * 0.86)).x + sz * 0.62) if q.begins_with("#") else Kit.bold().get_string_size(q, 0, -1, sz).x
func line_w(l: Array, sz: int) -> float:
	var x := -sz * 0.38; for q: String in l: x += part_w(q, sz) + sz * (0.38 if q != "" else 0.5)
	return x
func line(l: Array, p: Vector2, sz: int, c: Color):
	for q: String in l:
		var wide := part_w(q, sz)
		if q.begins_with("#"):
			var h := sz * 1.30; var box := Rect2(p.x, p.y - h / 2, wide, h); var hue: Color = Signs.hue(q.substr(1)).lerp(PAPER, 0.35) if ring.pads.device(0) >= 0 else PAPER
			if q in ["#A", "#B", "#X", "#Y", "#RS"] and wide <= h + 1: draw_circle(box.get_center(), h / 2, Color(INK, c.a)); draw_arc(box.get_center(), h / 2, 0, TAU, 28, Color(hue, 0.8 * c.a), 2.0, true)
			else: draw_rect(box, Color(INK, c.a)); draw_rect(box, Color(hue, 0.8 * c.a), false, 2.0)
			txt(button(q.substr(1)), Vector2(box.get_center().x, p.y + sz * 0.30), int(sz * 0.86), Color(hue, c.a), Kit.bold(), 1)
		else: txt(q, Vector2(p.x, p.y + sz * 0.35), sz, c, Kit.bold())
		p.x += wide + sz * (0.38 if q != "" else 0.5)
# Something to do, over somebody's head. go: do it now.
func hint(l: Array, at_: Vector2, go: bool, a := 1.0):
	var sz := 30 if go else 25; var wide := line_w(l, sz) + 44; var r := Rect2(clampf(at_.x - wide / 2, 20, w - wide - 20), clampf(at_.y - sz, 20, 1000), wide, sz * 1.8)
	plate(r, (0.96 if go else 0.74) * a, Color.TRANSPARENT if go else Color(YELLOW, a), YELLOW if go else INK); line(l, Vector2(r.position.x + 24, r.get_center().y), sz, Color(INK if go else PAPER, a))
func fade(r: Rect2, a: Color, b: Color, down := false): draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b] if down else [a, b, b, a]))
func on(p: Vector3) -> Vector2: var cam: Camera3D = ring.eye; return Vector2(-999, -999) if cam.is_position_behind(p) else cam.unproject_position(p) / k
func over(b) -> Vector2: return on(Vector3(b.pos.x, tags.get(b.seat, b.tall + 0.24) + b.air, b.pos.y))
func tone_of(team: int) -> Color: return Menu.CREWS[ring.set_.mine if team == 0 else ring.set_.theirs].tone

func _draw():
	if size.y < 10: return
	k = size.y / 1080.0; w = size.x / k; hits.clear(); draw_set_transform(Vector2.ZERO, 0, Vector2(k, k)); if ring == null: return
	match ring.mode:
		"game": court()
		"pause": court(true); page()
		"menu": page()
		"select": choose()
		"over": table(); page()
	if ring.wipe > 0.0: draw_rect(Rect2(0, 0, w, 1080), Color(INK, ring.wipe))

# ---- during play
func court(still := false):
	draw_texture_rect(edges(), Rect2(0, 0, w, 1080), false)
	var wo = ring.world; var a := 0.35 if still else 1.0
	for seat in ring.mine:
		var i: int = ring.mine[seat]; var b = wo.men[i]; var c: Color = tone_of(b.team); var n := over(b); if n.x < -500 or b.state == "shot": continue      # in a shot the ball is there, and the meter says who it is
		draw_colored_polygon(PackedVector2Array([n + Vector2(-11, -12), n + Vector2(11, -12), n]), Color(c, a))
		# breath: only once it costs him speed and range, under 0.45 (baller.gd, world.gd)
		var low := clampf((0.52 - b.wind) / 0.07, 0, 1) * a; var up := 14.0 * low; out(b.kit.nick, n + Vector2(0, -20 - up), 22, Color(PAPER, 0.92 * a), Kit.bold(), 1, 5)
		if low > 0.01:
			var last: bool = b.wind < 0.18; var col := Color("ff5a3c") if last else YELLOW; if last: low *= 0.65 + 0.35 * sin(clock * 11.0)
			draw_rect(Rect2(n + Vector2(-37, -28), Vector2(74, 10)), Color(INK, 0.80 * low)); draw_rect(Rect2(n + Vector2(-35, -26), Vector2(70 * clampf(b.wind / 0.52, 0.04, 1), 6)), Color(col, low))
	if ring.set_.meter: shot_meter()
	if not still: dunk_call(); clear_call()
	board(a)
	for q in bursts:
		var p := on(q.at); var t: float = q.age / 0.8; for j in 3: draw_arc(p, 30 + 210 * (1.0 - pow(1.0 - t, 3)) * (1.0 - j * 0.22), 0, TAU, 64, Color(q.tone, (1.0 - t) * 0.8), 7.0 * (1.0 - t) + 1.0, true)
	rows(a)
	if call_.age < 2.0:
		var t: float = call_.age; var al := clampf(minf(t * 10.0, (2.0 - t) * 2.6), 0, 1) * a; var sz := int(96 + 60 * exp(-t * 14.0)); var left: bool = call_.aside; var at_ := Vector2(84, 470) if left else Vector2(w / 2, 300); out(call_.text, at_, sz, Color(call_.tone, al), Kit.marker(), 0 if left else 1, 18); if call_.sub != "": out(call_.sub, at_ + Vector2(4 if left else 0, 50), 34, Color(PAPER, al), Kit.bold(), 0 if left else 1, 8)
	if shot.age < 1.5 and shot.has("text") and shot.seat < wo.men.size(): verdict(a)
	if wo.practice: ticks(); lessons()
	elif ring.legend > 0.0 and wo.lights.team < 0: legend(clampf(ring.legend, 0, 1) * a)

# The corners of the picture a little darker, so the eye stays with the ball.
static var edges_: GradientTexture2D
static func edges() -> GradientTexture2D:
	if edges_ == null:
		var g := Gradient.new(); g.set_color(0, Color(0.02, 0.02, 0.04, 0.0)); g.set_color(1, Color(0.02, 0.02, 0.04, 0.50)); g.set_offset(0, 0.52); edges_ = GradientTexture2D.new(); edges_.width = 192; edges_.height = 108; edges_.fill = GradientTexture2D.FILL_RADIAL; edges_.fill_from = Vector2(0.5, 0.52); edges_.fill_to = Vector2(1.10, 1.02); edges_.gradient = g
	return edges_

# Whose moves in a row, how many and what they are worth: one calm line each.
func rows(a: float):
	var y := 664.0; var both: bool = ring.mine.size() > 1
	for i: int in combos:
		if i >= ring.world.men.size(): continue
		var q: Dictionary = combos[i]; var al := clampf(minf(q.age * 12.0 + (0.7 if q.count > 1 else 0.0), (ROW + 0.4 - q.age) * 3.0), 0, 1) * a; var f := Kit.big(); var x := 66.0; var his: bool = both or not ring.mine.values().has(i)
		var name_: String = (ring.world.men[i].kit.nick + "  " if his else "") + q.name; var wide := f.get_string_size(name_, 0, -1, 32).x; var n_ := "x%d" % q.count if q.count > 1 else ""; var pts := "+%d" % q.points if q.points > 0 else ""
		var all := wide + 44 + (Kit.bold().get_string_size(n_, 0, -1, 30).x + 18 if n_ != "" else 0.0) + (Kit.bold().get_string_size(pts, 0, -1, 30).x + 18 if pts != "" else 0.0)
		plate(Rect2(x - 26, y - 24, all, 48), 0.66 * al, Color(q.tone, al)); txt(name_, Vector2(x, y + 11), 32, Color(PAPER, al), f); x += wide + 18
		if n_ != "": txt(n_, Vector2(x, y + 11), 30, Color(YELLOW, al), Kit.bold()); x += Kit.bold().get_string_size(n_, 0, -1, 30).x + 18
		if pts != "": txt(pts, Vector2(x, y + 11), 30, Color(PAPER, 0.75 * al), Kit.bold())
		y -= 56
	y = 730.0
	for q in words:
		var al := clampf(minf(q[2] * 12.0, (1.7 - q[2]) * 3.0), 0, 1) * a; plate(Rect2(40, y - 22, Kit.bold().get_string_size(q[0], 0, -1, 26).x + 48, 44), 0.66 * al); txt(q[0], Vector2(64, y + 9), 26, Color(PAPER, al), Kit.bold()); y += 50

# Where the meter of a man is: its middle and how far out it runs.
func round_(b) -> Array:
	var foot := on(Vector3(b.pos.x, 0, b.pos.y)); var tall := absf(foot.y - on(Vector3(b.pos.x, b.tall, b.pos.y)).y); return [on(Vector3(b.pos.x, b.tall * 0.62 + b.air, b.pos.y)), clampf(tall * 0.38, 62, 170)]
# How it left his hand, and how free he was, right beside the meter.
const FREE := {"WIDE OPEN": GREEN, "OPEN": Color("a9f5c8"), "CONTESTED": YELLOW, "SMOTHERED": Color("ff7a5c")}
func verdict(a: float):
	var c: Array = round_(ring.world.men[shot.seat]); var mid: Vector2 = c[0]; if mid.x < -500: mid = Vector2(w / 2, 700)
	var t: float = shot.age; var al := clampf((1.5 - t) * 3.0, 0, 1) * a; var g: bool = shot.green; var f := Kit.big(); var sz := 44 + int(26.0 * exp(-t * 13.0)) if g else 34; var word: String = shot.text
	var wide := maxf(f.get_string_size(word, 0, -1, sz).x, Kit.bold().get_string_size(shot.sub, 0, -1, 24).x) + 50; var h := 84.0 if g else 76.0; var x: float = mid.x + c[1] + 30.0 + 24.0 * exp(-t * 16.0); if x + wide > w - 24: x = mid.x - c[1] - 30.0 - wide
	var r := Rect2(maxf(x, 24), clampf(mid.y - 70, 90, 880), wide, h)
	if g:          # the good one: the plate itself lights up, and a gleam runs over it
		for i in 3: slab(r.grow(4.0 + i * 7.0), Color(GREEN, 0.16 * al * exp(-t * 2.5)), h * 0.2)
		plate(r, 0.96 * al, Color.TRANSPARENT, GREEN); var u := clampf((t - 0.08) / 0.38, 0, 1); if u > 0.0 and u < 1.0: slab(Rect2(r.position.x + u * (wide - 46), r.position.y, 46, h), Color(1, 1, 1, 0.75 * al * sin(u * PI)), h * 0.2)
		txt(word, Vector2(r.position.x + 24, r.position.y + 47), sz, Color(INK, al), f); txt(shot.sub, Vector2(r.position.x + 22, r.position.y + 74), 24, Color(INK, 0.85 * al), Kit.bold())
	else:
		plate(r, 0.82 * al, Color(shot.tone, al)); txt(word, Vector2(r.position.x + 28, r.position.y + 37), sz, Color(shot.tone, al), f); txt(shot.sub, Vector2(r.position.x + 26, r.position.y + 65), 24, Color(FREE.get(shot.sub, PAPER), al), Kit.bold())

func board(a: float):
	var wo = ring.world
	if not wo.practice:
		var sec: int = ceili(wo.clock / 60.0); var hurry: bool = sec <= 5 and wo.phase == "live"; var x := w - 484; var y := 994.0; var each := 188.0; var mid := x + each + 36.0
		slab(Rect2(x, y, each * 2 + 72, 50), Color(INK, 0.86 * a), 10)
		for t in 2:
			var c := tone_of(t); var left: bool = t == 0; var n: String = Menu.CREWS[ring.set_.mine if left else ring.set_.theirs].name; var out_ := x + 24 if left else x + each * 2 + 48; var in_ := mid - 58 if left else mid + 58
			slab(Rect2(x if left else x + each * 2 + 58, y, 14, 50), Color(c, a), 10); txt(n, Vector2(out_, y + 34), 26, Color(c.lerp(PAPER, 0.25), a), Kit.bold(), 0 if left else 2); txt(str(wo.score[t]), Vector2(in_, y + 39), 42, Color(PAPER, a), Kit.bold(), 1)
			# the bar: past the mark it is ready, twice full is the big one
			var bw := each - 6.0; var b0 := x if left else x + each + 78.0 - 10.0; var by := y + 54.0; var v: float = bar[t] / 100.0; var ready: bool = v >= 0.995; var col := c if not ready else NEON.lerp(PAPER, 0.5 + 0.5 * sin(clock * 9.0))
			var f1 := bw * clampf(v, 0, 1); draw_rect(Rect2(b0, by, bw, 9), Color(INK, 0.80 * a)); draw_rect(Rect2(b0 if left else b0 + bw - f1, by, f1, 9), Color(col, a)); if v > 1.0: var f2 := bw * clampf(v - 1.0, 0, 1); draw_rect(Rect2(b0 if left else b0 + bw - f2, by, f2, 4), Color(PAPER, a))
			var room: float = clampf(bw - f1, 0, clampf(wo.pot[t] / 100.0, 0, 1) * bw); if room > 1: draw_rect(Rect2(b0 + f1 if left else b0 + bw - f1 - room, by, room, 9), Color(col, 0.40 * a))
			if ready and wo.lights.team < 0:
				var l := ["#R1", "LIGHTS OUT"] if left else ["LIGHTS READY"]; var lw := line_w(l, 22) + 28; var px := x if left else x + each * 2 + 72 - lw; plate(Rect2(px, y - 42, lw, 36), 0.86 * a); line(l, Vector2(px + 14, y - 24), 22, Color(col, a))
		var big_ := (1.0 + 0.10 * absf(sin(clock * PI))) if hurry else 1.0; var box := Rect2(mid - 36 * big_, y + 25 - (25 + (8 if hurry else 0)) * big_, 72 * big_, (50 + (16 if hurry else 0)) * big_)
		slab(box, Color(HOT if hurry else YELLOW, a), 10); txt(str(sec), Vector2(mid, y + 25 + (18 if hurry else 13) * big_), int((50 if hurry else 36) * big_), Color(PAPER if hurry else INK, a), Kit.bold(), 1)
	if wo.lights.team >= 0:
		var v: float = float(wo.lights.t) / wo.LIGHTS; var left: bool = wo.lights.team == 0; var l := ["LIGHTS OUT" + ("  x2" if wo.lights.level == 2 else "")]; var lw := maxf(line_w(l, 28) + 40, 224); var r := Rect2(w - 484 if left else w - 36 - lw, 934, lw, 50)
		plate(r, 0.88 * a, Color(NEON, a)); line(l, Vector2(r.position.x + 28, r.position.y + 20), 28, Color(NEON, a)); draw_rect(Rect2(r.position.x + 20, r.end.y - 11, lw - 40, 6), Color(PAPER, 0.20 * a)); draw_rect(Rect2(r.position.x + 20, r.end.y - 11, (lw - 40) * v, 6), Color(NEON, a))

# Close enough to dunk: say so over his head, with the buttons to press.
func dunk_call():
	for seat in ring.mine:
		var b = ring.world.men[ring.mine[seat]]; var on_: bool = b.dunk_on(); var soon: bool = b.has() and b.state in ["move", "dribble"] and not b.picked_up and ring.world.phase == "live" and (ring.world.cleared or ring.world.practice) and b.dist() < b.dunk_from() + 1.8
		if not on_ and not soon: continue
		var n := over(b); if n.x < -500: continue
		hint(["#X", "DUNK"] if b.pad.turbo else ["#R2", "+", "#X", "DUNK"], n - Vector2(0, 74.0 + (5.0 * absf(sin(clock * 9.0)) if on_ else 0.0)), on_, 1.0 if on_ else 0.85)
# He has it, but it has to go out first: said where he is, and louder when he shoots all the same.
func clear_call():
	var wo = ring.world; if wo.phase != "live" or wo.cleared or wo.practice: return
	var h = wo.holder(); if h == null or not ring.mine.values().any(func (i): return wo.men[i].team == h.team): return
	var n := over(h); if n.x > -500: hint(["TAKE IT OUT PAST THE ARC"], n - Vector2(0, 74), nudge > 0.02)

const FIRST := [["ball", "Lean the left stick left, then right", "The ball goes with it"], ["dunk", "Hold %s, run at the rim, press %s", "When DUNK lights up"], ["green", "Hold %s, let go at the top of the meter", "Or pull the right stick down. Green always drops"], ["move", "Flick the right stick", "Every way is another move"]]
func lessons():
	if ring.first.size() >= FIRST.size(): return
	var pad_: bool = ring.pads.device(0) >= 0; var y := 36.0; draw_rect(Rect2(40, y, 600, 76 + 66 * FIRST.size()), Color(INK, 0.80)); draw_rect(Rect2(40, y, 7, 76 + 66 * FIRST.size()), YELLOW); txt("FIRST THINGS FIRST", Vector2(68, y + 42), 32, YELLOW, Kit.big()); y += 82
	for q in FIRST:
		var ok: bool = ring.first.has(q[0]); var s: String = q[1]
		if q[0] == "dunk": s = s % ([Signs.b("R2"), Signs.b("X")] if pad_ else ["Shift", "J"])
		elif q[0] == "green": s = s % (Signs.b("X") if pad_ else "J")
		elif not pad_: s = "Walk left with A, then right with D" if q[0] == "ball" else "Tap an arrow key"
		var more: String = q[2] if pad_ or q[0] != "green" else "Or hold the down arrow. Green always drops"
		draw_arc(Vector2(82, y), 11, 0, TAU, 24, GREEN if ok else SOFT, 3.0, true)
		if ok: draw_polyline(PackedVector2Array([Vector2(76, y), Vector2(81, y + 5), Vector2(89, y - 6)]), GREEN, 4.0, true)
		txt(s, Vector2(108, y + 7), 25, GREEN if ok else PAPER, Kit.bold()); txt(more, Vector2(108, y + 31), 20, SOFT, Kit.plain()); y += 66

func shot_meter():
	var wo = ring.world
	for seat in ring.mine:
		var b = wo.men[ring.mine[seat]]; var live: bool = b.state == "shot" and b.shot.has("at") and not b.shot.get("fake", false) and b.shot.kind != "dunk" and not b.shot.has("gone"); var kept: bool = shot.age < 0.55 and shot.get("seat", -1) == b.seat and shot.has("v")
		if not live and not kept: continue
		var c_: Array = round_(b); var top: Vector2 = c_[0]; var rad: float = c_[1]; var v: float = shot.v if kept and not live else b.meter(); var a0 := 0.95; var a1 := -0.95; var peak := 0.80       # the peak sits four fifths up
		var g: float = shot.w if kept and not live else wo.window(wo.quality(b, wo.contest_of(b))); var at: float = float(b.shot.get("at", 40)) if live else shot.at; var half: float = maxf(0.012, g / at * peak); var done: bool = kept and not live; var col := PAPER if not done else GREEN if shot.green else Color("ffc23c") if absf(shot.e) < 5 else Color("ff5a3c"); var end_ := lerpf(a0, a1, clampf(v * peak, 0, 1))
		draw_arc(top, rad, a1 - 0.02, a0 + 0.02, 48, Color(INK, 0.88), 14, true); draw_arc(top, rad, a1, a0, 48, Color(PAPER, 0.20), 6, true)
		# the green lies wider than the line that fills up, so both can be seen at once; without one only a notch marks the top
		var open_ := g > 0.6; var p0 := lerpf(a0, a1, peak + half); var p1 := lerpf(a0, a1, peak - half)
		if open_: draw_arc(top, rad, p0 - 0.025, p1 + 0.025, 16, INK, 22, true); draw_arc(top, rad, p0, p1, 14, GREEN, 16, true)
		draw_arc(top, rad, end_, a0, 48, col, 6, true); var tip := Vector2.from_angle(end_); draw_line(top + tip * (rad - 12), top + tip * (rad + 12), INK, 9.0, true); draw_line(top + tip * (rad - 10), top + tip * (rad + 10), col, 5.0, true)
		if not open_: var q := Vector2.from_angle(lerpf(a0, a1, peak)); draw_line(top + q * (rad + 5), top + q * (rad + 17), INK, 8.0, true); draw_line(top + q * (rad + 6), top + q * (rad + 16), Color(PAPER, 0.9), 4.0, true)
		if done and shot.green: draw_arc(top, rad, a1, a0, 40, Color(GREEN, clampf(0.8 - shot.age * 1.4, 0, 1)), 26, true)
		var nd = b.shot.get("needle", null) if live else shot.get("needle", null)
		if nd != null: aim(on(Vector3(b.pos.x, 0, b.pos.y)), float(nd), g, done)
# Aiming with the stick: keep the mark in the green. Always whole on the screen, also when his feet are at its lower edge.
func aim(foot: Vector2, nd: float, g: float, done: bool):
	var half := 150.0; var p := Vector2(clampf(foot.x, half + 30, w - half - 30), minf(foot.y + 44, 1036)); if p.x + half > w - 500 and p.y > 950: p.y = 924
	var zone := maxf(7.0, half * g / 14.0); var bar_ := Rect2(p - Vector2(half, 9), Vector2(half * 2, 18)); draw_rect(bar_.grow(5), Color(INK, 0.92)); draw_rect(bar_, Color("49505e")); draw_rect(bar_.grow(5), Color(PAPER, 0.85), false, 2.0)
	draw_rect(Rect2(p - Vector2(zone, 9), Vector2(zone * 2, 18)), GREEN); var x := p.x + clampf(nd, -1, 1) * half; var col := PAPER if not done else GREEN if shot.green else Color("ff5a3c")
	draw_colored_polygon(PackedVector2Array([Vector2(x - 14, p.y - 30), Vector2(x + 14, p.y - 30), Vector2(x + 4, p.y - 10), Vector2(x + 4, p.y + 19), Vector2(x - 4, p.y + 19), Vector2(x - 4, p.y - 10)]), INK); draw_colored_polygon(PackedVector2Array([Vector2(x - 10, p.y - 28), Vector2(x + 10, p.y - 28), Vector2(x + 2, p.y - 11), Vector2(x + 2, p.y + 17), Vector2(x - 2, p.y + 17), Vector2(x - 2, p.y - 11)]), col)

# What the buttons do right now: with the ball, or without it.
func legend(a: float):
	var wo = ring.world; var ours: bool = ring.mine.values().any(func (i): return wo.men[i].team == wo.ball.team); var many: bool = wo.per > 1
	var l := ["#RS", "flick: dribble, pull down: shoot", "", "#X", "shoot"] + (["", "#A", "pass", "", "#L1", "pick"] if many else []) + ["", "#R2", "sprint", "", "#L2", "tricks"] if ours else ["#X", "steal", "", "#Y", "jump"] + (["", "#A", "switch"] if many else []) + ["", "#L2", "get low"]
	plate(Rect2(36, 36, line_w(l, 24) + 48, 46), 0.70 * a, Color(YELLOW, a)); line(l, Vector2(62, 59), 24, Color(PAPER, a))

# With which button, for the ones the arrow alone does not tell apart.
const WITH := {power = "R2", hang = "R2", wrap = "R2", retreat = "R2", shamm = "L2", yoyo = "L2", around = "L2", nutmeg = "L2"}
func ticks():
	var x := w - 372; draw_rect(Rect2(x, 0, 372, 1080), Color(INK, 0.76)); txt("TRY THEM ALL", Vector2(x + 26, 62), 32, YELLOW, Kit.big()); txt("%d / %d" % [ring.done.size(), Menu.STICK.size()], Vector2(w - 28, 62), 28, GREEN, Kit.bold(), 2); var y := 112.0; var next_ := false
	for q in Menu.STICK:
		var done: bool = ring.done.has(q[0]); var c := GREEN if done else PAPER; arrow(Vector2(x + 40, y - 8), q[0], GREEN if done else YELLOW, 14); txt(H.ALL[q[0]].name, Vector2(x + 68, y), 25, c, Kit.bold())
		if done: draw_polyline(PackedVector2Array([Vector2(w - 48, y - 9), Vector2(w - 40, y - 1), Vector2(w - 28, y - 18)]), GREEN, 4.0, true)
		elif WITH.has(q[0]): line(["#" + WITH[q[0]]], Vector2(w - 28 - part_w("#" + WITH[q[0]], 20), y - 8), 20, PAPER)
		y += 49
		if not done and not next_: next_ = true; txt(Signs.say(q[1]), Vector2(x + 68, y - 21), 21, YELLOW, Kit.plain()); y += 28       # how the next one goes
	txt((Signs.b("START") if ring.pads.device(0) >= 0 else "Esc") + ": pause     Shots made %d of %d     Greens %d" % [ring.world.men[0].stats.made, ring.world.men[0].stats.taken, ring.world.men[0].stats.greens], Vector2(60, 1030), 24, PAPER, Kit.bold())
# The flick as a small picture; the ball is in the right hand.
func arrow(p: Vector2, m: String, c: Color, r: float):
	draw_arc(p, r, 0, TAU, 28, Color(c, 0.35), 2.0, true); if m in ["spin", "half"]: draw_arc(p, r * 0.62, -PI / 2, (PI * 0.75 if m == "spin" else 0.35), 18, c, 3.0, true); return
	var d: Vector2 = {cross = Vector2(-1, 0), power = Vector2(-1, 0), legs = Vector2(-0.7, 0.7), back = Vector2(0, 1), wrap = Vector2(-0.7, 0.7), hesi = Vector2(1, 0), hang = Vector2(1, 0), inout = Vector2(-0.7, -0.7), size = Vector2(0, -1), retreat = Vector2(0, 1), jab = Vector2(-1, 0), escape = Vector2(-1, 0), shamm = Vector2(0, -1), yoyo = Vector2(-1, 0), around = Vector2(0, 1), nutmeg = Vector2(0, -1)}[m]
	draw_line(p - d * r * 0.2, p + d * r * 0.85, c, 3.0, true); var n := Vector2(-d.y, d.x); draw_colored_polygon(PackedVector2Array([p + d * r * 1.25, p + d * r * 0.55 + n * r * 0.42, p + d * r * 0.55 - n * r * 0.42]), c)

# ---- pages: tape, marker and painted lines
# A strip of tape: torn ends, a little crooked. Everything on it is written with a pen.
func tape(r: Rect2, c: Color, tilt := 0.0, seed_ := 1):
	var m := r.get_center(); var x := r.size.x / 2.0; var y := r.size.y / 2.0; var l := PackedVector2Array(); var n := 7
	for i in n: l.append(Vector2(-x + 7.0 * sin(seed_ * 3.7 + i * 2.9), -y + 2.0 * y * (1.0 - i / float(n - 1))))
	for i in n: l.append(Vector2(x + 7.0 * sin(seed_ * 5.1 + i * 3.3), -y + 2.0 * y * i / float(n - 1)))
	var low := PackedVector2Array(); for i in l.size(): l[i] = m + l[i].rotated(tilt); low.append(l[i] + Vector2(5, 7))
	draw_colored_polygon(low, Color(0, 0, 0, 0.35 * c.a)); draw_colored_polygon(l, c)
	for i in 3: var yy := lerpf(-y, y, 0.2 + i * 0.3); draw_line(m + Vector2(-x + 12, yy).rotated(tilt), m + Vector2(x - 12, yy + 1.5).rotated(tilt), Color(1, 1, 1, 0.10 * c.a), 2.0)
func pen(t: String, at_: Vector2, size: int, c: Color, tilt := 0.0, align := 0):
	var f := Kit.marker(); var wide := f.get_string_size(t, 0, -1, size).x; draw_set_transform(at_ * k, tilt, Vector2(k, k)); draw_string(f, Vector2([0.0, -wide / 2.0, -wide][align], size * 0.34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c); draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
# A ring round an answer, drawn by hand: it does not quite meet itself.
func circled(r: Rect2, c: Color, thick := 4.0):
	var l := PackedVector2Array(); var m := r.get_center(); for i in 40: var t := -2.4 + i / 39.0 * (TAU + 0.35); var g := 1.0 + 0.05 * (i / 39.0); l.append(m + Vector2(cos(t) * r.size.x * 0.5 * g, sin(t) * r.size.y * 0.5 * g + 2.0 * sin(t * 2.0)))
	draw_polyline(l, c, thick, true)
func ball_(p: Vector2, r: float):
	draw_circle(p, r, Color("d9672b")); draw_arc(p, r, 0, TAU, 32, PEN, r * 0.10, true); draw_line(p - Vector2(r, 0), p + Vector2(r, 0), PEN, r * 0.09, true); draw_line(p - Vector2(0, r), p + Vector2(0, r), PEN, r * 0.09, true); draw_arc(p + Vector2(-r * 1.25, 0), r, -0.90, 0.90, 14, PEN, r * 0.09, true); draw_arc(p + Vector2(r * 1.25, 0), r, PI - 0.90, PI + 0.90, 14, PEN, r * 0.09, true)
# The street tapes went from hand to hand: a machine counting in the corner, and lines over the picture.
func machine(word: String, sign_: int):
	var y := fposmod(clock * 90.0, 1500.0) - 200.0; draw_rect(Rect2(0, y, w, 90), Color(1, 1, 1, 0.022)); draw_rect(Rect2(0, y + 90, w, 3), Color(1, 1, 1, 0.05))
	for i in 180: draw_rect(Rect2(0, i * 6.0, w, 2.0), Color(0, 0, 0, 0.13))
	var p := Vector2(w - 330, 92); out(word, p, 40, PAPER, Kit.bold(), 0, 6); var q := p + Vector2(Kit.bold().get_string_size(word, 0, -1, 40).x + 24, -28)
	if sign_ == 0: draw_colored_polygon(PackedVector2Array([q, q + Vector2(26, 14), q + Vector2(0, 28)]), PAPER)
	elif fposmod(clock, 1.2) < 0.8: draw_rect(Rect2(q, Vector2(9, 28)), PAPER); draw_rect(Rect2(q + Vector2(17, 0), Vector2(9, 28)), PAPER)
	var t := int(clock); out("SP  %d:%02d:%02d" % [t / 3600, t / 60 % 60, t % 60], p + Vector2(0, 44), 30, PAPER, Kit.bold(), 0, 6)
func logo(p: Vector2, s: float):
	var c := PAPER; draw_set_transform(p * k, -0.055, Vector2(k, k) * s); var f := Kit.marker(); for d in [Vector2(9, 11), Vector2(5, 6)]: draw_string(f, d, "HOOPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 230, Color(0, 0, 0, 0.55))
	draw_string_outline(f, Vector2.ZERO, "HOOPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 230, 10, HOT); draw_string(f, Vector2.ZERO, "HOOPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 230, c)
	var wide := f.get_string_size("HOOPS", 0, -1, 230).x; draw_polyline(PackedVector2Array([Vector2(8, 44), Vector2(wide * 0.45, 32), Vector2(wide * 0.98, 38)]), HOT, 13.0, true); draw_polyline(PackedVector2Array([Vector2(wide * 0.20, 66), Vector2(wide * 0.62, 56), Vector2(wide * 0.90, 60)]), HOT, 8.0, true)
	for q: Array in [[0.18, 34.0], [0.55, 58.0], [0.83, 26.0]]: draw_line(Vector2(wide * q[0], 34), Vector2(wide * q[0], 34 + q[1]), HOT, 5.0, true); draw_circle(Vector2(wide * q[0], 34 + q[1]), 4.0, HOT)
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
func strips(l: Array, m, e: float):
	for i in m.rows.size():
		var sel: bool = i == m.at; var r: Rect2 = l[i]; var tilt := 0.016 * sin(i * 2.3 + 0.6); r.position.x += (1.0 - e) * (90.0 + i * 50.0) * (1.0 if m.name() == "main" else -1.0)
		if sel: r = r.grow_individual(16, 5, 16, 5); tilt *= 0.2
		tape(r, YELLOW if sel else TAPE, tilt, i + 2); pen(m.rows[i].name, r.get_center(), int(r.size.y * (0.60 if sel else 0.56)), HOT.darkened(0.25) if sel and i % 2 == 9 else PEN, tilt, 1); hits.append([l[i], i])
		if sel: ball_(Vector2(r.position.x - 40, r.get_center().y + 3.0 * sin(clock * 6.0)), 21)
func page():
	var m = ring.menu; var n: String = m.name(); var l: Array = m.places(w); var e := 1.0 - pow(1.0 - slide, 3)
	match n:
		"main": fade(Rect2(0, 0, w * 0.55, 1080), Color(INK, 0.55), Color(INK, 0.0)); fade(Rect2(w * 0.5, 0, w * 0.5, 1080), Color(INK, 0.0), Color(INK, 0.60)); machine("PLAY", 0); logo(Vector2(110, 470), 1.0); strips(l, m, e); foot(Signs.say("A  choose"))
		"pause": draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.50)); machine("PAUSE", 1); logo(Vector2(110, 250), 0.62); strips(l, m, e); foot(Signs.say("A  choose      B  go on"))
		"leave": draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.72)); pen(m.title(), Vector2(w / 2, 440), 92, PAPER, -0.02, 1); strips(l, m, 1.0)
		"over": strips(l, m, 1.0)
		_:
			# a black court from above, and we write between its lines
			draw_rect(Rect2(0, 0, w, 1080), Color(0.045, 0.047, 0.055, 0.55 if n == "settings" and m.tab.settings == 1 else 0.93)); var line := Color(PAPER, 0.16); draw_rect(Rect2(60, 200, w - 120, 830), line, false, 5.0); draw_arc(Vector2(w - 60, 615), 250, PI / 2, PI * 1.5, 60, Color(PAPER, 0.07), 5.0, true); draw_arc(Vector2(w - 60, 615), 90, PI / 2, PI * 1.5, 40, Color(PAPER, 0.07), 5.0, true)
			pen(m.title(), Vector2(110, 112), 84, PAPER, -0.02); var tw := Kit.marker().get_string_size(m.title(), 0, -1, 84).x; draw_polyline(PackedVector2Array([Vector2(114, 172), Vector2(110 + tw * 0.45, 162), Vector2(118 + tw, 166)]), HOT, 9.0, true); answers(l, m, e)
			if n == "guide": guide(int(m.tab.guide))
			foot(Signs.say("L1  R1  next page      B  back") if m.TABS.has(n) else Signs.say("Left, right  change      A  choose      B  back"))
func foot(t: String): txt(t, Vector2(110, 1064), 22, SOFT, Kit.bold())
func answers(l: Array, m, e: float):
	for i in m.rows.size():
		var q: Dictionary = m.rows[i]; var sel: bool = i == m.at; var r: Rect2 = l[i]; r.position.x -= (1.0 - e) * (30.0 + i * 12.0); var y := r.get_center().y
		if q.key == "tab":
			var x := r.position.x; var each: float = r.size.x / q.opts.size()
			for j in q.opts.size(): var c := Rect2(x + j * each, r.position.y, each - 18, r.size.y); tape(c, (YELLOW if sel else TAPE) if j == q.on else Color(TAPE, 0.20), 0.008 * sin(j * 2.0 + 1.0), j + 5); pen(q.opts[j], c.get_center(), 34, PEN if j == q.on else Color(PAPER, 0.75), 0.0, 1); hits.append([c, i, 1, j])
			continue
		if not q.has("turns"):
			tape(r, YELLOW if sel else TAPE, -0.006, i + 3); pen(q.name, r.get_center(), int(r.size.y * 0.56), PEN, -0.006, 1); hits.append([r, i])
			if sel: ball_(Vector2(r.position.x - 26, y), 17)
		else:
			if sel: draw_rect(Rect2(r.position.x - 14, r.position.y, r.size.x + 28, r.size.y), Color(PAPER, 0.07)); ball_(Vector2(r.position.x + 8, y), 14)
			txt(q.name, Vector2(r.position.x + 38, y + 11), 32, PAPER if sel else SOFT, Kit.bold()); if q.get("hint", "") != "": txt(q.hint, Vector2(r.position.x + 38, y + 34), 20, Color(PAPER, 0.70), Kit.plain())
			var x := r.position.x + 440.0; var room := r.size.x - 450.0; var part := Rect2(x, r.position.y, room, r.size.y); hits.append([r, i])
			if q.has("opts"):
				var each: float = minf(room / q.opts.size(), 420.0); part.size.x = each * q.opts.size()
				for j in q.opts.size():
					var c := Rect2(x + j * each, r.position.y + 4, each - 10, r.size.y - 8); var tone := PAPER if j == q.on else Color(PAPER, 0.58); if q.key in ["mine", "theirs"]: tone = Color(Menu.CREWS[j].tone, 1.0 if j == q.on else 0.45)
					# a long name goes on two lines before it gets too small to read
					var l_: PackedStringArray = [q.opts[j]]; if Kit.marker().get_string_size(q.opts[j], 0, -1, 24).x > each - 40 and " " in q.opts[j]: var cut: int = q.opts[j].rfind(" "); l_ = [q.opts[j].left(cut), q.opts[j].substr(cut + 1)]
					var long := func (size_: int) -> float: return Array(l_).map(func (t_): return Kit.marker().get_string_size(t_, 0, -1, size_).x).max()
					var f := 30 if l_.size() == 1 else 23; while f > 18 and long.call(f) > each - 40: f -= 1
					for n_ in l_.size(): pen(l_[n_], c.get_center() + Vector2(0, (n_ - (l_.size() - 1) / 2.0) * f * 1.05), f, tone, 0.0, 1)
					if j == q.on: var half := Vector2(long.call(f) / 2.0 + 20, 28 if l_.size() == 1 else 31); circled(Rect2(c.get_center() - half, half * 2), YELLOW if sel else HOT)
			else:
				part.size.x = minf(room - 130, 760.0); draw_line(Vector2(x, y), Vector2(x + part.size.x, y), Color(PAPER, 0.35), 4.0); var steps: int = (q.to - q.from) / q.step
				for j in steps + 1: draw_line(Vector2(x + part.size.x * j / steps, y - 9), Vector2(x + part.size.x * j / steps, y + 9), Color(PAPER, 0.35), 3.0)
				var u: float = (q.v - q.from) / float(q.to - q.from); draw_line(Vector2(x, y), Vector2(x + part.size.x * u, y), YELLOW if sel else HOT, 7.0); ball_(Vector2(x + part.size.x * u, y), 19); pen(q.value, Vector2(x + part.size.x + 40, y), 32, PAPER)
			hits[-1].append(part)
# The stick from above, where to push it, how it is held or flicked.
func stick_(p: Vector2, d: Vector2, r: float, c: Color): draw_circle(p, r, Color(1, 1, 1, 0.07)); draw_arc(p, r, 0, TAU, 32, Color(PAPER, 0.35), 2.5, true); var q := p + Vector2(d.x, -d.y).limit_length(1.0) * r * 0.62; if d.length() > 0.1: draw_line(p, q, Color(c, 0.6), 5.0, true)
func held_(p: Vector2, d: Vector2, r: float, c: Color): stick_(p, d, r, c); draw_circle(p + Vector2(d.x, -d.y).limit_length(1.0) * r * 0.62, r * 0.42, c)
# In prose a button is written {X}: there an A is only a word.
func tip(t: String) -> String:
	for q in ["X", "L2", "R2"]: t = t.replace("{%s}" % q, Signs.b(q))
	return t
func guide(t: int):
	var y0 := 350.0
	match t:
		0:
			txt("Flick the right stick and let it spring back. Hold it instead: down shoots, at the hoop sizes him up, to a side escapes.", Vector2(110, y0 - 4), 24, PAPER, Kit.bold()); txt("The ball is in the right hand here; in the left everything is mirrored.", Vector2(110, y0 + 26), 21, SOFT, Kit.plain()); var n := Menu.STICK.size(); var each := (w - 220.0) / 3
			for i in n + 1:
				var own: bool = i == n; var p := Vector2(132 + (i / 7) * each, y0 + 82 + (i % 7) * 86); arrow(p, "size" if own else Menu.STICK[i][0], HOT if own else YELLOW, 25); pen("HIS OWN SIZE-UPS" if own else H.ALL[Menu.STICK[i][0]].name, p + Vector2(46, -11), 28, PAPER); txt(Signs.say("Hold at the hoop, or stand still: R2 and flick" if own else Menu.STICK[i][1]), p + Vector2(48, 26), 21, SOFT, Kit.plain())
		1:
			txt("On the way to the rim, hold the right stick: the side you hold is the hand he uses. Seen from behind the ball.", Vector2(110, y0), 24, SOFT, Kit.bold()); var each := (w - 220.0) / 3
			for i in Menu.FINISH.size():
				var q: Array = Menu.FINISH[i]; var p := Vector2(150 + (i % 3) * each, y0 + 100 + (i / 3) * 145); held_(p, q[0], 44, YELLOW); if q.size() > 3: txt(q[3], p + Vector2(q[0].x, -q[0].y) * 27 + Vector2(0, 9), 26, INK, Kit.bold(), 1)
				pen(q[1], p + Vector2(66, -14), 33, PAPER); draw_multiline_string(Kit.plain(), p + Vector2(68, 28), Signs.say(q[2]), HORIZONTAL_ALIGNMENT_LEFT, each - 140, 21, 2, SOFT)
		2:
			txt("CONTROLLER", Vector2(130, y0), 22, HOT, Kit.bold()); txt("KEYBOARD", Vector2(430, y0), 22, HOT, Kit.bold())
			for i in Menu.KEYS.size(): var q: Array = Menu.KEYS[i]; var y := y0 + 52 + i * 56; pen(Signs.say(q[0]), Vector2(130, y), 32, YELLOW); pen(q[1], Vector2(430, y), 28, Color(PAPER, 0.8)); txt(q[2], Vector2(740, y + 9), 26, PAPER, Kit.bold())
		3:
			var each := (w - 220.0) / 2
			for i in Menu.TIPS.size(): var q: Array = Menu.TIPS[i]; var p := Vector2(130 + (i % 2) * each, y0 + 20 + (i / 2) * 212); pen(q[0], p, 38, YELLOW, -0.012); draw_multiline_string(Kit.plain(), p + Vector2(2, 52), tip(q[1]), HORIZONTAL_ALIGNMENT_LEFT, each - 90, 25, 5, PAPER)

# ---- the roster
func choose():
	var s = ring.pick; var id: String = People.ORDER[s.at]; var kit: Dictionary = People.ALL[id]; fade(Rect2(0, 0, 900, 1080), Color(INK, 0.90), Color(INK, 0.0)); fade(Rect2(0, 560, w, 520), Color(INK, 0.0), Color(INK, 0.95), true); var e := 1.0 - pow(1.0 - slide, 3); var c: Color = tone_of(s.team())
	var who: String = "CHOOSE YOUR PLAYER" if s.practice or (s.slots.is_empty() and ring.set_.per == 1) else ("YOUR CREW  %d of %d" % [s.slots.size() + 1, ring.set_.per] if s.team() == 0 else "THEIR CREW  %d of %d" % [s.slots.size() + 1 - ring.set_.per, ring.set_.per]); tape(Rect2(86, 48, 520, 62), YELLOW, -0.012, 4); pen(who, Vector2(346, 79), 34, PEN, -0.012, 1)
	pen(kit.nick, Vector2(90, 176), 92, c, -0.02); txt(kit.name, Vector2(94, 258), 38, PAPER, Kit.bold()); txt("%s     %d′%d″     #%d" % [kit.spot, int(kit.tall / 0.3048), int(fmod(kit.tall / 0.0254, 12.0)), kit.number], Vector2(94, 294), 26, SOFT, Kit.bold()); txt(kit.line, Vector2(94, 328), 26, PAPER, Kit.plain())
	var y := 376.0
	for q in [["SPEED", "speed"], ["HANDLE", "handle"], ["THREES", "three"], ["MIDRANGE", "mid"], ["FINISHING", "layup"], ["DUNKS", "dunk"], ["DEFENCE", "guard"], ["STEALS", "steal"], ["BLOCKS", "block"], ["REBOUNDS", "rebound"]]:
		txt(q[0], Vector2(94, y), 21, SOFT, Kit.bold()); draw_rect(Rect2(230, y - 14, 300, 12), Color(1, 1, 1, 0.13)); var v: float = kit[q[1]] / 100.0; draw_rect(Rect2(230, y - 14, 300 * v * e, 12), c if v > 0.85 else PAPER.lerp(INK, 0.15)); txt(str(kit[q[1]]), Vector2(546, y), 22, PAPER, Kit.bold()); y += 31
	var n := People.ORDER.size(); var cw := minf(168.0, (w - 160.0) / n - 12.0); var ch := cw * 1.25; var x0 := (w - (cw + 12.0) * n + 12.0) / 2.0; var y0 := 1012.0 - ch
	for i in n:
		var q: String = People.ORDER[i]; var r := Rect2(x0 + i * (cw + 12.0), y0, cw, ch); var sel: bool = i == s.at; var used: int = s.slots.find(q); if sel: r = r.grow(9)
		draw_rect(r, Color("1c212c")); fade(r, Color(c, 0.75 if sel else 0.10), Color(INK, 0.4), true); var tex = Faces.made.get(q); if tex: draw_texture_rect(tex, r, false, Color(1, 1, 1, 1) if used < 0 else Color(0.35, 0.36, 0.4)); fade(Rect2(r.position.x, r.end.y - 46, r.size.x, 46), Color(INK, 0), Color(INK, 0.95), true); pen(People.ALL[q].nick, Vector2(r.get_center().x, r.end.y - 18), 20, PAPER, 0.0, 1)
		if sel: draw_rect(r, YELLOW, false, 6.0)
		if used >= 0: var t: Color = tone_of(0 if used < ring.set_.per or s.practice else 1); circled(Rect2(r.position + Vector2(8, 8), Vector2(58, 44)), t); pen("P%d" % (used + 1), r.position + Vector2(37, 30), 24, t, 0.0, 1)
		hits.append([r, i])
	txt(Signs.say("A  choose      B  back      X  fill the rest at random      Y  any player"), Vector2(w / 2, 1056), 22, SOFT, Kit.plain(), 1)

# ---- after the game
func table():
	var wo = ring.world; var won: bool = wo.winner == 0; draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.66)); machine("STOP", 1); logo(Vector2(96, 190), 0.55); pen("%s WIN" % Menu.CREWS[ring.set_.mine if won else ring.set_.theirs].name, Vector2(96, 320), 92, tone_of(wo.winner), -0.015); pen("%d - %d" % [maxi(wo.score[0], wo.score[1]), mini(wo.score[0], wo.score[1])], Vector2(96, 404), 66, PAPER)
	var x := 96.0; var y := 460.0; var cols := ["PTS", "FG", "GREEN", "REB", "AST", "STL", "BLK", "ANKLES", "STYLE"]; for i in cols.size(): txt(cols[i], Vector2(x + 330 + i * 92, y), 19, SOFT, Kit.bold(), 1)
	y += 34
	for b in wo.men:
		var s: Dictionary = b.stats; txt(b.kit.nick, Vector2(x, y), 27, tone_of(b.team), Kit.bold()); var v := [s.points, "%d/%d" % [s.made, s.taken], s.greens, s.rebounds, s.assists, s.steals, s.blocks, s.ankles, s.style]; for i in v.size(): txt(str(v[i]), Vector2(x + 330 + i * 92, y), 25, PAPER, Kit.bold(), 1)
		y += 36
