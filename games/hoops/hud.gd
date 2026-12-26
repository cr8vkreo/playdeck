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
var words: Array = []           # [text, colour, age, seat, size]
var call_ := {text = "", sub = "", age = 9.0, tone = PAPER, aside = false}
var shot := {age = 9.0}
var bursts: Array = []
var bar := [0.0, 0.0]
var slide := 0.0
var nudge := 0.0
var hits: Array = []            # what the mouse can press: [rect, call]
func _ready(): mouse_filter = MOUSE_FILTER_IGNORE
func tell(text: String, tone: Color, seat := -1, size := 34): words.push_front([text, tone, 0.0, seat, size]); if words.size() > 5: words.pop_back()
# aside: during play it stands on the left, clear of the hoop
func shout(text: String, sub: String, tone: Color, aside := false): call_ = {text = text, sub = sub, age = 0.0, tone = tone, aside = aside}
func tick(dt: float):
	size = get_viewport_rect().size; position = Vector2.ZERO
	clock += dt; for q in words: q[2] += dt
	nudge = maxf(0.0, nudge - dt * 1.6)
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
func fade(r: Rect2, a: Color, b: Color, down := false): draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b] if down else [a, b, b, a]))
func on(p: Vector3) -> Vector2: var cam: Camera3D = ring.eye; return Vector2(-999, -999) if cam.is_position_behind(p) else cam.unproject_position(p) / k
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
	var wo = ring.world; var a := 0.35 if still else 1.0
	for seat in ring.mine:
		var i: int = ring.mine[seat]; var b = wo.men[i]; var p := on(Vector3(b.pos.x, 0, b.pos.y)); var c: Color = tone_of(b.team); var n := on(Vector3(b.pos.x, b.tall + b.air + 0.28, b.pos.y)); if n.x < -500: continue
		draw_colored_polygon(PackedVector2Array([n + Vector2(-11, -12), n + Vector2(11, -12), n]), Color(c, a)); txt(b.kit.nick, n + Vector2(0, -20), 20, Color(PAPER, 0.9 * a), Kit.bold(), 1)
		if b.wind < 0.9: draw_rect(Rect2(p + Vector2(-34, 14), Vector2(68, 5)), Color(INK, 0.55)); draw_rect(Rect2(p + Vector2(-34, 14), Vector2(68 * b.wind, 5)), PAPER.lerp(Color("ff5a3c"), 1.0 - b.wind))
	if ring.set_.meter: shot_meter()
	if not still: dunk_call()
	board(a)
	for q in bursts:
		var p := on(q.at); var t: float = q.age / 0.8; for j in 3: draw_arc(p, 30 + 210 * (1.0 - pow(1.0 - t, 3)) * (1.0 - j * 0.22), 0, TAU, 64, Color(q.tone, (1.0 - t) * 0.8), 7.0 * (1.0 - t) + 1.0, true)
	var y := 640.0
	for q in words:
		var t: float = q[2]; var al := clampf(minf(t * 12.0, (1.7 - t) * 3.0), 0, 1) * a; out(q[0], Vector2(74 - 40 * exp(-t * 16.0), y), q[4], Color(q[1], al), Kit.marker(), 0, 9); y -= q[4] * 1.12
	if call_.age < 2.0:
		var t: float = call_.age; var al := clampf(minf(t * 10.0, (2.0 - t) * 2.6), 0, 1) * a; var sz := int(96 + 60 * exp(-t * 14.0)); var left: bool = call_.aside; var at_ := Vector2(84, 470) if left else Vector2(w / 2, 300); out(call_.text, at_, sz, Color(call_.tone, al), Kit.marker(), 0 if left else 1, 18); if call_.sub != "": out(call_.sub, at_ + Vector2(4 if left else 0, 50), 34, Color(PAPER, al), Kit.bold(), 0 if left else 1, 8)
	if shot.age < 1.5 and shot.has("text"):
		var al := clampf((1.5 - shot.age) * 3.0, 0, 1) * a; out(shot.text, Vector2(w / 2, 988), 44, Color(shot.tone, al), Kit.big(), 1, 10); out(shot.sub, Vector2(w / 2, 1024), 24, Color(PAPER, 0.85 * al), Kit.bold(), 1, 6)
	if wo.phase == "live" and wo.ball.mode == "held" and not wo.cleared: var g := 1.0 + 0.5 * nudge; tape(Rect2(w / 2 - 230 * g, 210 - 25 * g, 460 * g, 50 * g), Color(TAPE.lerp(YELLOW, nudge), 0.92 * a), -0.01, 6); pen("TAKE IT OUT PAST THE ARC", Vector2(w / 2, 210), int(27 * g), Color(PEN, a), -0.01, 1)
	if wo.practice: ticks(); lessons()
	elif ring.legend > 0.0 and wo.lights.team < 0: legend(clampf(ring.legend, 0, 1) * a)

func board(a: float):
	var wo = ring.world
	if not wo.practice:
		var x := w - 700; var y := 966.0; draw_rect(Rect2(x - 4, y - 8, 668, 90), Color(0.03, 0.03, 0.035, 0.84 * a)); draw_rect(Rect2(x + 2, y - 2, 656, 78), Color(PAPER, 0.30 * a), false, 3.0)
		for t in 2:
			var c := tone_of(t); var left: bool = t == 0; var n: String = Menu.CREWS[ring.set_.mine if left else ring.set_.theirs].name; var bx := x + 22 if left else x + 638
			pen(n, Vector2(bx, y + 22), 28, Color(c, a), 0.0, 0 if left else 2); pen(str(wo.score[t]), Vector2(x + 246 if left else x + 414, y + 36), 58, Color(PAPER, a), 0.0, 1)
			# the bar: past the mark it is ready, twice full is the big one
			var bw := 178.0; var b0 := bx if left else bx - bw; var v: float = bar[t] / 100.0; draw_rect(Rect2(b0, y + 44, bw, 15), Color(1, 1, 1, 0.12 * a)); var ready: bool = v >= 0.995; var col := c if not ready else NEON.lerp(PAPER, 0.5 + 0.5 * sin(clock * 9.0))
			var f1 := bw * clampf(v, 0, 1); draw_rect(Rect2(b0 if left else b0 + bw - f1, y + 44, f1, 15), Color(col, a)); if v > 1.0: var f2 := bw * clampf(v - 1.0, 0, 1); draw_rect(Rect2(b0 if left else b0 + bw - f2, y + 44, f2, 6), Color(PAPER, a))
			var pot: float = clampf(wo.pot[t] / 100.0, 0, 1) * bw; var room: float = clampf(bw - f1, 0, pot); if room > 1: draw_rect(Rect2(b0 + f1 if left else b0 + bw - f1 - room, y + 44, room, 15), Color(col, 0.35 * a))
			if ready and wo.lights.team < 0: txt(Signs.b("R1") + "  LIGHTS OUT" if t == 0 else "READY", Vector2(b0 if left else b0 + bw, y + 76), 16, Color(col, a), Kit.bold(), 0 if left else 2)
		var sec: int = ceili(wo.clock / 60.0); tape(Rect2(x + 292, y + 8, 76, 56), Color(YELLOW if sec > 5 or wo.phase != "live" else HOT, a), -0.03, 3); pen(str(sec), Vector2(x + 330, y + 36), 40, Color(PEN, a), -0.03, 1)
	if wo.lights.team >= 0:
		var v: float = float(wo.lights.t) / wo.LIGHTS; var c := NEON; out("LIGHTS OUT" + ("  x2" if wo.lights.level == 2 else ""), Vector2(w / 2, 76), 52, Color(c, a), Kit.big(), 1, 12); draw_rect(Rect2(w / 2 - 170, 92, 340, 7), Color(1, 1, 1, 0.16 * a)); draw_rect(Rect2(w / 2 - 170 * v, 92, 340 * v, 7), Color(c, a)); txt(Menu.CREWS[ring.set_.mine if wo.lights.team == 0 else ring.set_.theirs].name, Vector2(w / 2, 126), 22, Color(PAPER, 0.8 * a), Kit.bold(), 1)

# Close enough to dunk: say so over his head, with the buttons to press.
func dunk_call():
	for seat in ring.mine:
		var b = ring.world.men[ring.mine[seat]]; var on_: bool = b.dunk_on(); var soon: bool = b.has() and b.state in ["move", "dribble"] and not b.picked_up and ring.world.phase == "live" and (ring.world.cleared or ring.world.practice) and b.dist() < b.dunk_from() + 1.8
		if not on_ and not soon: continue
		var n := on(Vector3(b.pos.x, b.tall + b.air + 0.28, b.pos.y)); if n.x < -500: continue
		var pad_: bool = ring.pads.device(seat) >= 0; var run: String = Signs.b("R2") if pad_ else "SHIFT"; var go: String = Signs.b("X") if pad_ else "J"; var word: String = "%s   DUNK" % go if b.pad.turbo else "%s + %s   DUNK" % [run, go]
		var sz := 30 if on_ else 24; var wide: float = Kit.marker().get_string_size(word, 0, -1, sz).x + 44; var c := HOT if on_ else Color(INK, 0.72); var y := n.y - 78.0 - (5.0 * absf(sin(clock * 9.0)) if on_ else 0.0)
		tape(Rect2(n.x - wide / 2, y - sz * 0.5 - 12, wide, sz + 20), YELLOW if on_ else Color(TAPE, 0.55), 0.0, 8); pen(word, Vector2(n.x, y - 2), sz, PEN, 0.0, 1)

const FIRST := [["ball", "Lean the left stick left, then right", "The ball goes with it"], ["dunk", "Hold %s, run at the rim, press %s", "When DUNK lights up"], ["green", "Hold %s, let go at the top of the meter", "In the green it always drops"], ["move", "Flick the right stick", "Every way is another move"]]
func lessons():
	if ring.first.size() >= FIRST.size(): return
	var pad_: bool = ring.pads.device(0) >= 0; var y := 44.0; draw_rect(Rect2(40, y, 660, 84 + 62 * FIRST.size()), Color(0.03, 0.03, 0.035, 0.82)); draw_rect(Rect2(46, y + 6, 648, 72 + 62 * FIRST.size()), Color(PAPER, 0.22), false, 3.0); pen("FIRST THINGS FIRST", Vector2(66, y + 42), 36, YELLOW, -0.01); y += 86
	for q in FIRST:
		var ok: bool = ring.first.has(q[0]); var s: String = q[1]
		if q[0] == "dunk": s = s % ([Signs.b("R2"), Signs.b("X")] if pad_ else ["Shift", "J"])
		elif q[0] == "green": s = s % (Signs.b("X") if pad_ else "J")
		draw_arc(Vector2(80, y), 11, 0, TAU, 24, GREEN if ok else SOFT, 3.0, true)
		if ok: draw_circle(Vector2(80, y), 6, GREEN)
		txt(s, Vector2(106, y + 6), 24, GREEN if ok else PAPER, Kit.bold()); txt(q[2], Vector2(106, y + 28), 17, SOFT, Kit.plain()); y += 62

func shot_meter():
	var wo = ring.world
	for seat in ring.mine:
		var b = wo.men[ring.mine[seat]]; var live: bool = b.state == "shot" and b.shot.has("at") and not b.shot.get("fake", false) and b.shot.kind != "dunk" and not b.shot.has("gone"); var kept: bool = shot.age < 0.55 and shot.get("seat", -1) == b.seat and shot.has("v")
		if not live and not kept: continue
		var top := on(Vector3(b.pos.x, b.tall * 0.62 + b.air, b.pos.y)); var tall := absf(on(Vector3(b.pos.x, 0, b.pos.y)).y - on(Vector3(b.pos.x, b.tall, b.pos.y)).y); var rad := clampf(tall * 0.42, 62, 190); var v: float = shot.v if kept and not live else b.meter(); var a0 := 0.95; var a1 := -0.95; var peak := 0.80       # the peak sits four fifths up
		var g: float = shot.w if kept and not live else wo.window(wo.quality(b, wo.contest_of(b))); var at: float = float(b.shot.get("at", 40)) if live else shot.at; var half: float = maxf(0.012, g / at * peak); draw_arc(top, rad, a1, a0, 40, Color(INK, 0.62), 17, true); var col := PAPER if not kept or live else GREEN if shot.green else Color("ffc23c") if absf(shot.e) < 5 else Color("ff5a3c")
		draw_arc(top, rad, lerpf(a0, a1, clampf(v * peak, 0, 1)), a0, 40, col, 9, true); draw_arc(top, rad, lerpf(a0, a1, peak + half), lerpf(a0, a1, peak - half), 12, Color(GREEN, 0.95) if g > 0.6 else Color(1, 1, 1, 0.4), 15 if g > 0.6 else 6, true)
		if kept and shot.green: draw_arc(top, rad, a1, a0, 40, Color(GREEN, 0.7 - shot.age), 24, true)

func legend(a: float):
	var l := [["R stick", "dribble, hold to shoot"], ["X", "shoot / steal"], ["A", "pass / switch"], ["Y", "lob / jump"], ["R2", "sprint, + X at the rim: dunk"], ["L2", "tricks / guard"], ["L1", "pick"]]; var x := 60.0
	slab(Rect2(36, 40, 1230, 46), Color(INK, 0.6 * a)); for q in l: q = [Signs.say(q[0]) if q[0].length() < 3 else q[0], q[1].replace("+ X at", "+ %s at" % Signs.b("X"))]; txt(q[0], Vector2(x, 71), 21, Color(HOT, a), Kit.bold()); x += Kit.bold().get_string_size(q[0], 0, -1, 21).x + 8; txt(q[1], Vector2(x, 71), 21, Color(PAPER, 0.9 * a), Kit.plain()); x += Kit.plain().get_string_size(q[1], 0, -1, 21).x + 24

func ticks():
	var x := w - 470; fade(Rect2(x - 110, 0, 110, 1080), Color(INK, 0), Color(INK, 0.80)); draw_rect(Rect2(x, 0, 480, 1080), Color(INK, 0.80)); pen("TRY THEM ALL", Vector2(x, 76), 36, YELLOW, -0.01); var y := 132.0
	for q in Menu.STICK:
		var done: bool = ring.done.has(q[0]); arrow(Vector2(x + 14, y - 8), q[0], GREEN if done else HOT, 13); txt(H.ALL[q[0]].name, Vector2(x + 44, y), 22, GREEN if done else PAPER, Kit.bold()); txt(Signs.say(q[1]), Vector2(x + 44, y + 21), 16, SOFT, Kit.plain()); y += 53
	txt("%d of %d" % [ring.done.size(), Menu.STICK.size()], Vector2(w - 60, 86), 26, GREEN, Kit.bold(), 2)
	txt(Signs.b("START") + ": pause     Shots made %d of %d     Greens %d" % [ring.world.men[0].stats.made, ring.world.men[0].stats.taken, ring.world.men[0].stats.greens], Vector2(60, 1030), 24, PAPER, Kit.bold())
# The flick as a small picture; the ball is in the right hand.
func arrow(p: Vector2, m: String, c: Color, r: float):
	draw_arc(p, r, 0, TAU, 28, Color(c, 0.35), 2.0, true); if m in ["spin", "half"]: draw_arc(p, r * 0.62, -PI / 2, (PI * 0.75 if m == "spin" else 0.35), 18, c, 3.0, true); return
	var d: Vector2 = {cross = Vector2(-1, 0), power = Vector2(-1, 0), legs = Vector2(-0.7, 0.7), back = Vector2(0, 1), wrap = Vector2(-0.7, 0.7), hesi = Vector2(1, 0), hang = Vector2(1, 0), inout = Vector2(-0.7, -0.7), size = Vector2(0, -1), retreat = Vector2(0, 1), jab = Vector2(-1, 0), shamm = Vector2(0, -1), yoyo = Vector2(-1, 0), around = Vector2(0, 1), nutmeg = Vector2(0, -1)}[m]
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
			txt(q.name, Vector2(r.position.x + 38, y + 11), 32, PAPER if sel else SOFT, Kit.bold()); if q.get("hint", "") != "": txt(q.hint, Vector2(r.position.x + 38, y + 32), 17, Color(PAPER, 0.45), Kit.plain())
			var x := r.position.x + 440.0; var room := r.size.x - 450.0; var part := Rect2(x, r.position.y, room, r.size.y); hits.append([r, i])
			if q.has("opts"):
				var each: float = minf(room / q.opts.size(), 420.0); part.size.x = each * q.opts.size()
				for j in q.opts.size():
					var c := Rect2(x + j * each, r.position.y + 4, each - 10, r.size.y - 8); var tone := PAPER if j == q.on else Color(PAPER, 0.42); if q.key in ["mine", "theirs"]: tone = Color(Menu.CREWS[j].tone, 1.0 if j == q.on else 0.45)
					var f := 30; while f > 18 and Kit.marker().get_string_size(q.opts[j], 0, -1, f).x > each - 46: f -= 1
					pen(q.opts[j], c.get_center(), f, tone, 0.0, 1); if j == q.on: circled(Rect2(c.get_center() - Vector2(Kit.marker().get_string_size(q.opts[j], 0, -1, f).x / 2.0 + 22, 28), Vector2(Kit.marker().get_string_size(q.opts[j], 0, -1, f).x + 44, 56)), YELLOW if sel else HOT)
			else:
				part.size.x = minf(room - 130, 760.0); draw_line(Vector2(x, y), Vector2(x + part.size.x, y), Color(PAPER, 0.35), 4.0); var steps: int = (q.to - q.from) / q.step
				for j in steps + 1: draw_line(Vector2(x + part.size.x * j / steps, y - 9), Vector2(x + part.size.x * j / steps, y + 9), Color(PAPER, 0.35), 3.0)
				var u: float = (q.v - q.from) / float(q.to - q.from); draw_line(Vector2(x, y), Vector2(x + part.size.x * u, y), YELLOW if sel else HOT, 7.0); ball_(Vector2(x + part.size.x * u, y), 19); pen(q.value, Vector2(x + part.size.x + 40, y), 32, PAPER)
			hits[-1].append(part)
# The stick from above, where to push it, how it is held or flicked.
func stick_(p: Vector2, d: Vector2, r: float, c: Color): draw_circle(p, r, Color(1, 1, 1, 0.07)); draw_arc(p, r, 0, TAU, 32, Color(PAPER, 0.35), 2.5, true); var q := p + Vector2(d.x, -d.y).limit_length(1.0) * r * 0.62; if d.length() > 0.1: draw_line(p, q, Color(c, 0.6), 5.0, true)
func held_(p: Vector2, d: Vector2, r: float, c: Color): stick_(p, d, r, c); draw_circle(p + Vector2(d.x, -d.y).limit_length(1.0) * r * 0.62, r * 0.42, c)
func guide(t: int):
	var y0 := 350.0
	match t:
		0:
			txt("Flick the right stick and let it spring back. Pictures show the ball in the right hand; in the left everything is mirrored.", Vector2(110, y0), 24, SOFT, Kit.bold()); var n := Menu.STICK.size(); var cols := 3; var each := (w - 220.0) / cols
			for i in n: var q: Array = Menu.STICK[i]; var p := Vector2(132 + (i / 6) * each, y0 + 66 + (i % 6) * 100); arrow(p, q[0], YELLOW, 26); pen(H.ALL[q[0]].name, p + Vector2(48, -12), 30, PAPER); txt(Signs.say(q[1]), p + Vector2(50, 27), 21, SOFT, Kit.plain())
			var p := Vector2(132 + 2 * each, y0 + 66 + 5 * 100); arrow(p, "size", HOT, 26); pen("HIS OWN SIZE-UPS", p + Vector2(48, -12), 30, PAPER); txt(Signs.say("Stand still, hold R2 and keep flicking"), p + Vector2(50, 27), 21, SOFT, Kit.plain())
		1:
			txt("Hold the right stick to finish, seen from behind the ball. The side you hold is the hand he uses.", Vector2(110, y0), 24, SOFT, Kit.bold()); var each := (w - 220.0) / 3
			for i in Menu.FINISH.size(): var q: Array = Menu.FINISH[i]; var p := Vector2(150 + (i % 3) * each, y0 + 100 + (i / 3) * 145); held_(p, q[0], 44, YELLOW); pen(q[1], p + Vector2(66, -14), 33, PAPER); draw_multiline_string(Kit.plain(), p + Vector2(68, 28), q[2], HORIZONTAL_ALIGNMENT_LEFT, each - 140, 21, 2, SOFT)
		2:
			txt("CONTROLLER", Vector2(130, y0), 22, HOT, Kit.bold()); txt("KEYBOARD", Vector2(430, y0), 22, HOT, Kit.bold())
			for i in Menu.KEYS.size(): var q: Array = Menu.KEYS[i]; var y := y0 + 52 + i * 56; pen(Signs.say(q[0]), Vector2(130, y), 32, YELLOW); pen(q[1], Vector2(430, y), 28, Color(PAPER, 0.8)); txt(q[2], Vector2(740, y + 9), 26, PAPER, Kit.bold())
		3:
			var each := (w - 220.0) / 2
			for i in Menu.TIPS.size(): var q: Array = Menu.TIPS[i]; var p := Vector2(130 + (i % 2) * each, y0 + 20 + (i / 2) * 212); pen(q[0], p, 38, YELLOW, -0.012); draw_multiline_string(Kit.plain(), p + Vector2(2, 52), q[1], HORIZONTAL_ALIGNMENT_LEFT, each - 90, 25, 5, PAPER)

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
