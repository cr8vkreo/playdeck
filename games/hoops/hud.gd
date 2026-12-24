extends Control
# Everything flat on the screen. Drawn for a height of 1080 and scaled.
const Kit = preload("kit.gd")
const People = preload("people.gd")
const Faces = preload("faces.gd")
const Menu = preload("menu.gd")
const H = preload("handles.gd")
const C = preload("court.gd")
const INK := Color("0c0e14"); const PAPER := Color("f6f3ea"); const SOFT := Color(0.96, 0.95, 0.92, 0.66); const HOT := Color("ff7a2b"); const GREEN := Color("35f28c"); const NEON := Color("5ffbd0")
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
		"over": page(); table()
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
		var t: float = q[2]; var al := clampf(minf(t * 12.0, (1.7 - t) * 3.0), 0, 1) * a; out(q[0], Vector2(74 - 40 * exp(-t * 16.0), y), q[4], Color(q[1], al), Kit.big(), 0, 9); y -= q[4] * 1.12
	if call_.age < 2.0:
		var t: float = call_.age; var al := clampf(minf(t * 10.0, (2.0 - t) * 2.6), 0, 1) * a; var sz := int(96 + 60 * exp(-t * 14.0)); var left: bool = call_.aside; var at_ := Vector2(84, 470) if left else Vector2(w / 2, 300); out(call_.text, at_, sz, Color(call_.tone, al), Kit.big(), 0 if left else 1, 16); if call_.sub != "": out(call_.sub, at_ + Vector2(4 if left else 0, 50), 34, Color(PAPER, al), Kit.bold(), 0 if left else 1, 8)
	if shot.age < 1.5 and shot.has("text"):
		var al := clampf((1.5 - shot.age) * 3.0, 0, 1) * a; out(shot.text, Vector2(w / 2, 988), 44, Color(shot.tone, al), Kit.big(), 1, 10); out(shot.sub, Vector2(w / 2, 1024), 24, Color(PAPER, 0.85 * al), Kit.bold(), 1, 6)
	if wo.phase == "live" and wo.ball.mode == "held" and not wo.cleared: var g := 1.0 + 0.5 * nudge; slab(Rect2(w / 2 - 190 * g, 210 - 20 * g, 380 * g, 40 * g), Color(INK, 0.76 * a)); txt("TAKE IT OUT PAST THE ARC", Vector2(w / 2, 210 + 8 * g), int(24 * g), Color(HOT.lerp(PAPER, nudge), a), Kit.bold(), 1)
	if wo.practice: ticks(); lessons()
	elif ring.legend > 0.0 and wo.lights.team < 0: legend(clampf(ring.legend, 0, 1) * a)

func board(a: float):
	var wo = ring.world
	if not wo.practice:
		var x := w - 700; var y := 966.0; slab(Rect2(x - 12, y - 6, 684, 86), Color(INK, 0.80 * a), 26)
		for t in 2:
			var c := tone_of(t); var left: bool = t == 0; var n: String = Menu.CREWS[ring.set_.mine if left else ring.set_.theirs].name; var bx := x + 22 if left else x + 638
			txt(n, Vector2(bx if left else bx, y + 30), 27, Color(c, a), Kit.big(), 0 if left else 2); txt(str(wo.score[t]), Vector2(x + 254 if left else x + 406, y + 56), 60, Color(PAPER, a), Kit.big(), 1)
			# the bar: past the mark it is ready, twice full is the big one
			var bw := 178.0; var b0 := bx if left else bx - bw; var v: float = bar[t] / 100.0; draw_rect(Rect2(b0, y + 44, bw, 15), Color(1, 1, 1, 0.12 * a)); var ready: bool = v >= 0.995; var col := c if not ready else NEON.lerp(PAPER, 0.5 + 0.5 * sin(clock * 9.0))
			var f1 := bw * clampf(v, 0, 1); draw_rect(Rect2(b0 if left else b0 + bw - f1, y + 44, f1, 15), Color(col, a)); if v > 1.0: var f2 := bw * clampf(v - 1.0, 0, 1); draw_rect(Rect2(b0 if left else b0 + bw - f2, y + 44, f2, 6), Color(PAPER, a))
			var pot: float = clampf(wo.pot[t] / 100.0, 0, 1) * bw; var room: float = clampf(bw - f1, 0, pot); if room > 1: draw_rect(Rect2(b0 + f1 if left else b0 + bw - f1 - room, y + 44, room, 15), Color(col, 0.35 * a))
			if ready and wo.lights.team < 0: txt("R1  LIGHTS OUT" if t == 0 else "READY", Vector2(b0 if left else b0 + bw, y + 76), 16, Color(col, a), Kit.bold(), 0 if left else 2)
		var sec: int = ceili(wo.clock / 60.0); slab(Rect2(x + 292, y + 6, 76, 58), Color(HOT if sec > 5 or wo.phase != "live" else Color("ff2f3d"), a), 8); txt(str(sec), Vector2(x + 330, y + 50), 40, Color(INK, a), Kit.big(), 1)
	if wo.lights.team >= 0:
		var v: float = float(wo.lights.t) / wo.LIGHTS; var c := NEON; out("LIGHTS OUT" + ("  x2" if wo.lights.level == 2 else ""), Vector2(w / 2, 76), 52, Color(c, a), Kit.big(), 1, 12); draw_rect(Rect2(w / 2 - 170, 92, 340, 7), Color(1, 1, 1, 0.16 * a)); draw_rect(Rect2(w / 2 - 170 * v, 92, 340 * v, 7), Color(c, a)); txt(Menu.CREWS[ring.set_.mine if wo.lights.team == 0 else ring.set_.theirs].name, Vector2(w / 2, 126), 22, Color(PAPER, 0.8 * a), Kit.bold(), 1)

# Close enough to dunk: say so over his head, with the buttons to press.
func dunk_call():
	for seat in ring.mine:
		var b = ring.world.men[ring.mine[seat]]; var on_: bool = b.dunk_on(); var soon: bool = b.has() and b.state in ["move", "dribble"] and not b.picked_up and ring.world.phase == "live" and (ring.world.cleared or ring.world.practice) and b.dist() < b.dunk_from() + 1.8
		if not on_ and not soon: continue
		var n := on(Vector3(b.pos.x, b.tall + b.air + 0.28, b.pos.y)); if n.x < -500: continue
		var pad_: bool = ring.pads.device(seat) >= 0; var run: String = "R2" if pad_ else "SHIFT"; var go: String = "X" if pad_ else "J"; var word: String = "%s   DUNK" % go if b.pad.turbo else "%s + %s   DUNK" % [run, go]
		var sz := 30 if on_ else 24; var wide: float = Kit.big().get_string_size(word, 0, -1, sz).x + 44; var c := HOT if on_ else Color(INK, 0.72); var y := n.y - 78.0 - (5.0 * absf(sin(clock * 9.0)) if on_ else 0.0)
		slab(Rect2(n.x - wide / 2, y - sz * 0.5 - 12, wide, sz + 20), c, 16); txt(word, Vector2(n.x, y + sz * 0.5 - 4), sz, INK if on_ else Color(PAPER, 0.75), Kit.big(), 1)

const FIRST := [["ball", "Lean the left stick left, then right", "The ball goes with it"], ["dunk", "Hold %s, run at the rim, press %s", "When DUNK lights up"], ["green", "Hold %s, let go at the top of the meter", "In the green it always drops"], ["move", "Flick the right stick", "Every way is another move"]]
func lessons():
	if ring.first.size() >= FIRST.size(): return
	var pad_: bool = ring.pads.device(0) >= 0; var y := 44.0; slab(Rect2(40, y, 640, 78 + 62 * FIRST.size()), Color(INK, 0.80), 12); txt("FIRST THINGS FIRST", Vector2(66, y + 44), 32, HOT, Kit.big()); y += 86
	for q in FIRST:
		var ok: bool = ring.first.has(q[0]); var s: String = q[1]
		if q[0] == "dunk": s = s % (["R2", "X"] if pad_ else ["Shift", "J"])
		elif q[0] == "green": s = s % ("X" if pad_ else "J")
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
	slab(Rect2(36, 40, 1230, 46), Color(INK, 0.6 * a)); for q in l: txt(q[0], Vector2(x, 71), 21, Color(HOT, a), Kit.bold()); x += Kit.bold().get_string_size(q[0], 0, -1, 21).x + 8; txt(q[1], Vector2(x, 71), 21, Color(PAPER, 0.9 * a), Kit.plain()); x += Kit.plain().get_string_size(q[1], 0, -1, 21).x + 24

func ticks():
	var x := w - 470; fade(Rect2(x - 110, 0, 110, 1080), Color(INK, 0), Color(INK, 0.80)); draw_rect(Rect2(x, 0, 480, 1080), Color(INK, 0.80)); txt("TRY THEM ALL", Vector2(x, 86), 34, PAPER, Kit.big()); var y := 134.0
	for q in Menu.STICK:
		var done: bool = ring.done.has(q[0]); arrow(Vector2(x + 14, y - 8), q[0], GREEN if done else HOT, 13); txt(H.ALL[q[0]].name, Vector2(x + 44, y), 22, GREEN if done else PAPER, Kit.bold()); txt(q[1], Vector2(x + 44, y + 21), 16, SOFT, Kit.plain()); y += 53
	txt("%d of %d" % [ring.done.size(), Menu.STICK.size()], Vector2(w - 60, 86), 26, GREEN, Kit.bold(), 2)
	txt("Start: pause     Shots made %d of %d     Greens %d" % [ring.world.men[0].stats.made, ring.world.men[0].stats.taken, ring.world.men[0].stats.greens], Vector2(60, 1030), 24, PAPER, Kit.bold())
# The flick as a small picture; the ball is in the right hand.
func arrow(p: Vector2, m: String, c: Color, r: float):
	draw_arc(p, r, 0, TAU, 28, Color(c, 0.35), 2.0, true); if m in ["spin", "half"]: draw_arc(p, r * 0.62, -PI / 2, (PI * 0.75 if m == "spin" else 0.35), 18, c, 3.0, true); return
	var d: Vector2 = {cross = Vector2(-1, 0), power = Vector2(-1, 0), legs = Vector2(-0.7, 0.7), back = Vector2(0, 1), wrap = Vector2(0, 1), hesi = Vector2(1, 0), hang = Vector2(1, 0), inout = Vector2(-0.7, -0.7), size = Vector2(0, -1), retreat = Vector2(0.7, 0.7), shamm = Vector2(0, -1), yoyo = Vector2(-1, 0), around = Vector2(0, 1), nutmeg = Vector2(0, -1)}[m]
	draw_line(p - d * r * 0.2, p + d * r * 0.85, c, 3.0, true); var n := Vector2(-d.y, d.x); draw_colored_polygon(PackedVector2Array([p + d * r * 1.25, p + d * r * 0.55 + n * r * 0.42, p + d * r * 0.55 - n * r * 0.42]), c)

# ---- pages
func page():
	var m = ring.menu; var ti: Array = m.title(); var many: int = m.rows.size(); var n: String = m.name(); var wide := 760.0 if n in ["keys", "stick", "how"] else 640.0; var e := 1.0 - pow(1.0 - slide, 3); var x := 96.0 - 60.0 * (1.0 - e)
	fade(Rect2(0, 0, wide + 420, 1080), Color(INK, 0.93), Color(INK, 0.0)); var y := 250.0
	if n == "main": logo(Vector2(x, 210), 1.0); y = 372.0
	elif n == "over": y = 760.0
	else: txt(ti[0], Vector2(x, 150), 76, PAPER, Kit.big()); txt(ti[1], Vector2(x + 4, 190), 25, SOFT, Kit.plain()); slab(Rect2(x, 208, 120, 7), HOT, 4)
	var step := 66.0 if many <= 10 else minf(66.0, 760.0 / many); if n == "how": step = 84.0
	if n == "main": step = 70
	for i in many:
		var q: Dictionary = m.rows[i]; var sel: bool = i == m.at; var r := Rect2(x - 24, y - step * 0.70, wide + 60, step * 0.94); hits.append([r, i])
		if n == "how":
			if sel: slab(r, Color(1, 1, 1, 0.07))
			txt(q.name, Vector2(x, y - 24), 24, HOT if sel else PAPER, Kit.bold()); draw_multiline_string(Kit.plain(), Vector2(x, y + 1), q.text, HORIZONTAL_ALIGNMENT_LEFT, wide + 120, 20, 3, Color(PAPER, 0.86 if sel else 0.66)); y += step; continue
		if sel: slab(r, HOT); 
		var f := int(clampf(step * 0.52, 22, 40)); if q.has("move"): arrow(Vector2(x + 14, y - f * 0.33), q.move, INK if sel else HOT, 12)
		txt(q.name, Vector2(x + (42 if q.has("move") else 0), y), f, INK if sel else PAPER, Kit.big() if not q.has("value") else Kit.bold())
		if q.has("value"): txt(("‹  %s  ›" % q.value) if sel and q.get("turns", false) else q.value, Vector2(x + wide, y), int(f * (0.92 if q.get("turns", false) else 0.8)), INK if sel else SOFT, Kit.bold(), 2)
		y += step
	if m.at < many and m.rows[m.at].get("hint", "") != "" and n != "over": txt(m.rows[m.at].hint, Vector2(x, minf(y + 8, 1000)), 25, SOFT, Kit.plain())
	if n != "over": txt("A  choose      B  back" if n != "main" else "A  choose      B  leave", Vector2(x, 1040), 22, SOFT, Kit.plain())
	if n == "camera" and ring.mode == "menu": txt("%s" % ring.eye.o.preset, Vector2(w - 70, 1030), 40, PAPER, Kit.big(), 2)

func logo(p: Vector2, s: float):
	draw_set_transform(p * k, 0, Vector2(k, k) * s); out("CR8V", Vector2(0, -62), 74, HOT, Kit.big(), 0, 10); out("HOOPS", Vector2(-4, 62), 156, PAPER, Kit.big(), 0, 14); var c := Vector2(400, -92); draw_circle(c, 29, HOT); for q in [[Vector2(-29, 0), Vector2(29, 0)], [Vector2(0, -29), Vector2(0, 29)]]: draw_line(c + q[0], c + q[1], INK, 3.0, true)
	draw_arc(c + Vector2(-34, 0), 27, -0.85, 0.85, 16, INK, 3.0, true); draw_arc(c + Vector2(34, 0), 27, PI - 0.85, PI + 0.85, 16, INK, 3.0, true); draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))

# ---- the roster
func choose():
	var s = ring.pick; var id: String = People.ORDER[s.at]; var kit: Dictionary = People.ALL[id]; fade(Rect2(0, 0, 900, 1080), Color(INK, 0.90), Color(INK, 0.0)); fade(Rect2(0, 560, w, 520), Color(INK, 0.0), Color(INK, 0.95), true); var e := 1.0 - pow(1.0 - slide, 3); var c: Color = tone_of(s.team())
	var who: String = "CHOOSE YOUR PLAYER" if s.practice or (s.slots.is_empty() and ring.set_.per == 1) else ("YOUR CREW  %d of %d" % [s.slots.size() + 1, ring.set_.per] if s.team() == 0 else "THEIR CREW  %d of %d" % [s.slots.size() + 1 - ring.set_.per, ring.set_.per]); slab(Rect2(82, 58, 470, 46), c, 12); txt(who, Vector2(106, 91), 28, INK, Kit.bold())
	txt(kit.name, Vector2(90, 196), 78, PAPER, Kit.big()); txt("“%s”" % kit.nick, Vector2(94, 246), 40, c, Kit.big()); txt("%s     %d′%d″     #%d" % [kit.spot, int(kit.tall / 0.3048), int(fmod(kit.tall / 0.0254, 12.0)), kit.number], Vector2(94, 290), 26, SOFT, Kit.bold()); txt(kit.line, Vector2(94, 326), 26, PAPER, Kit.plain())
	var y := 376.0
	for q in [["SPEED", "speed"], ["HANDLE", "handle"], ["THREES", "three"], ["MIDRANGE", "mid"], ["FINISHING", "layup"], ["DUNKS", "dunk"], ["DEFENCE", "guard"], ["STEALS", "steal"], ["BLOCKS", "block"], ["REBOUNDS", "rebound"]]:
		txt(q[0], Vector2(94, y), 21, SOFT, Kit.bold()); draw_rect(Rect2(230, y - 14, 300, 12), Color(1, 1, 1, 0.13)); var v: float = kit[q[1]] / 100.0; draw_rect(Rect2(230, y - 14, 300 * v * e, 12), c if v > 0.85 else PAPER.lerp(INK, 0.15)); txt(str(kit[q[1]]), Vector2(546, y), 22, PAPER, Kit.bold()); y += 31
	var n := People.ORDER.size(); var cw := minf(168.0, (w - 160.0) / n - 12.0); var ch := cw * 1.25; var x0 := (w - (cw + 12.0) * n + 12.0) / 2.0; var y0 := 1012.0 - ch
	for i in n:
		var q: String = People.ORDER[i]; var r := Rect2(x0 + i * (cw + 12.0), y0, cw, ch); var sel: bool = i == s.at; var used: int = s.slots.find(q); if sel: r = r.grow(9)
		draw_rect(r, Color("1c212c")); fade(r, Color(c, 0.75 if sel else 0.10), Color(INK, 0.4), true); var tex = Faces.made.get(q); if tex: draw_texture_rect(tex, r, false, Color(1, 1, 1, 1) if used < 0 else Color(0.35, 0.36, 0.4)); fade(Rect2(r.position.x, r.end.y - 46, r.size.x, 46), Color(INK, 0), Color(INK, 0.95), true); txt(People.ALL[q].nick, Vector2(r.get_center().x, r.end.y - 11), 19, PAPER, Kit.bold(), 1)
		if sel: draw_rect(r, c, false, 5.0)
		if used >= 0: var t: Color = tone_of(0 if used < ring.set_.per or s.practice else 1); slab(Rect2(r.position + Vector2(4, 4), Vector2(54, 30)), t, 8); txt("P%d" % (used + 1), Vector2(r.position.x + 30, r.position.y + 27), 22, INK, Kit.bold(), 1)
		hits.append([r, i])
	txt("A  choose      B  back      X  fill the rest at random      Y  any player", Vector2(w / 2, 1056), 22, SOFT, Kit.plain(), 1)

# ---- after the game
func table():
	var wo = ring.world; var won: bool = wo.winner == 0; logo(Vector2(96, 170), 0.62); txt("%s WIN" % Menu.CREWS[ring.set_.mine if won else ring.set_.theirs].name, Vector2(96, 330), 84, tone_of(wo.winner), Kit.big()); txt("%d – %d" % [maxi(wo.score[0], wo.score[1]), mini(wo.score[0], wo.score[1])], Vector2(96, 400), 58, PAPER, Kit.big())
	var x := 96.0; var y := 460.0; var cols := ["PTS", "FG", "GREEN", "REB", "AST", "STL", "BLK", "ANKLES", "STYLE"]; for i in cols.size(): txt(cols[i], Vector2(x + 330 + i * 92, y), 19, SOFT, Kit.bold(), 1)
	y += 34
	for b in wo.men:
		var s: Dictionary = b.stats; txt(b.kit.nick, Vector2(x, y), 27, tone_of(b.team), Kit.bold()); var v := [s.points, "%d/%d" % [s.made, s.taken], s.greens, s.rebounds, s.assists, s.steals, s.blocks, s.ankles, s.style]; for i in v.size(): txt(str(v[i]), Vector2(x + 330 + i * 92, y), 25, PAPER, Kit.bold(), 1)
		y += 36
