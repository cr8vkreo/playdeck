extends Control
# Everything flat on the screen. Drawn for a height of 1080 and scaled.
const Kit := preload("kit.gd")
const Arsenal := preload("arsenal.gd")
const Menu := preload("menu.gd")
const INK := Color("0b0d11"); const PAPER := Color("f3f1ea"); const SOFT := Color(0.95, 0.94, 0.91, 0.66); const HOT := Color("ffc21a"); const BAD := Color("ff4b33")
const CROSS := [Color("ffffff"), Color("ffd21f"), Color("4dff7c"), Color("ff6ad5")]
const BARS := ["DAMAGE", "FIRE RATE", "ACCURACY", "MOBILITY", "RANGE"]
var ring: Node
var k := 1.0; var w := 1920.0; var clock := 0.0; var slide := 0.0; var words: Array = []; var call_ := {text = "", sub = "", age = 9.0}; var hits: Array = []; var legend := 0.0
var hit := 9.0; var hit_big := false; var hit_head := false; var gap := 0.0; var pop := 0.0; var numbers := 9.0; var shown := [0.0, 0.0, 0.0, 0.0, 0.0]
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func fresh() -> void: words.clear(); hit = 9.0; pop = 0.0
func tell(text: String, tone: Color, size_ := 30) -> void:
	words.push_front([text, tone, 0.0, size_]); if words.size() > 4: words.pop_back()
func shout(text: String, sub: String) -> void: call_ = {text = text, sub = sub, age = 0.0}
func mark(killed: bool, head: bool) -> void: hit = 0.0; hit_big = killed; hit_head = head
func fired() -> void: pop = 1.0; numbers = 0.0
func tick(dt: float) -> void:
	size = get_viewport_rect().size; position = Vector2.ZERO; clock += dt; hit += dt; numbers += dt; pop = maxf(0.0, pop - dt * 9.0); call_.age += dt; legend = maxf(0.0, legend - dt) if ring.mode == "game" else legend
	for q: Array in words: q[2] += dt
	words = words.filter(func (q: Array) -> bool: return q[2] < 1.6); slide = minf(1.0, slide + dt * 5.0); queue_redraw()
# ---- small tools
func txt(s: String, p: Vector2, sz: int, c: Color, f: Font = null, align := 0) -> void:
	f = Kit.bold() if f == null else f; if align == 1: p.x -= f.get_string_size(s, 0, -1, sz).x / 2.0
	elif align == 2: p.x -= f.get_string_size(s, 0, -1, sz).x
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func out(s: String, p: Vector2, sz: int, c: Color, f: Font = null, align := 0, edge := 6) -> void:
	f = Kit.bold() if f == null else f; if align == 1: p.x -= f.get_string_size(s, 0, -1, sz).x / 2.0
	elif align == 2: p.x -= f.get_string_size(s, 0, -1, sz).x
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, edge, Color(INK, c.a * 0.7)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func fade(r: Rect2, a: Color, b: Color) -> void: draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, b, a]))
func box(r: Rect2, c: Color, cut := 12.0) -> void: draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut), r.end, Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.end.y - cut)]), c)
func _draw() -> void:
	if size.y < 10: return
	k = size.y / 1080.0; w = size.x / k; hits.clear(); draw_set_transform(Vector2.ZERO, 0, Vector2(k, k)); if ring == null: return
	match ring.mode:
		"game": field()
		"pause": draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.45)); page()
		"menu": page()
		"over": draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.55)); result()
	if ring.wipe > 0.0: draw_rect(Rect2(0, 0, w, 1080), Color(INK, ring.wipe))

# ---- while you shoot
func field() -> void:
	var m: Node3D = ring.man; var c := Vector2(w / 2, 540); if m.scoped > 0.5: scope(c, m)
	else: cross(c, m)
	if hit < 0.32:
		var t := hit / (0.32 if hit_big else 0.22); if t < 1.0: var a := 1.0 - t * t; var r0 := 11.0 + 7.0 * t * (1.6 if hit_big else 1.0); var r1 := r0 + (15.0 if hit_big else 11.0); var tone := BAD if hit_big else HOT if hit_head else PAPER; for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * r0 * 0.74, c + d * r1 * 0.74, Color(INK, a * 0.55), 6.0); draw_line(c + d * r0 * 0.74, c + d * r1 * 0.74, Color(tone, a), 3.2, true)
	var y := 470.0
	for q: Array in words: var t: float = q[2]; var a := clampf(minf(t * 14.0, (1.6 - t) * 3.0), 0, 1); out(q[0], Vector2(c.x + 96 - 24 * exp(-t * 18.0), y), q[3], Color(q[1], a), Kit.bold(), 0, 6); y -= q[3] * 1.25
	weapon(m); if ring.near != "": prompt("%s   TAKE THE %s" % ["X" if m.o.pad else "E", Arsenal.ALL[ring.near].name])
	elif m.ammo[m.id()] == 0 and not m.loading(): prompt("RELOADING" if m.idle_empty > 0.0 else "EMPTY", BAD)
	elif m.view.clip == "" and m.ammo[m.id()] <= int(m.gun().mag * 0.25) and m.gun().mag > 5: prompt("%s   RELOAD" % ("X" if m.o.pad else "R"))
	if m.scoped > 0.5 and m.breath < 3.95: var v: float = m.breath / 4.0; draw_rect(Rect2(c.x - 90, 1010, 180, 5), Color(1, 1, 1, 0.2)); draw_rect(Rect2(c.x - 90, 1010, 180 * v, 5), BAD if m.gasp > 0.0 else PAPER)
	var r: Dictionary = ring.run
	if r.state in ["on", "done"]:
		box(Rect2(c.x - 170, 38, 340, 92), Color(INK, 0.72)); txt(ring.clocked(r.time), Vector2(c.x, 98), 60, HOT if r.state == "done" else PAPER, Kit.big(), 1); txt("%d OF %d DOWN" % [r.down, ring.foes] + ("   ·   %d WRONG" % r.wrong if r.wrong > 0 else ""), Vector2(c.x, 122), 20, SOFT, Kit.bold(), 1)
	elif ring.rack.on: out("%.2f" % ring.rack.time, Vector2(c.x, 92), 54, PAPER, Kit.big(), 1)
	if call_.age < 2.8 and call_.text != "": var t: float = call_.age; var a := clampf(minf(t * 8.0, (2.8 - t) * 2.0), 0, 1); out(call_.text, Vector2(c.x, 262), int(74 + 40 * exp(-t * 14.0)), Color(HOT, a), Kit.big(), 1, 9); out(call_.sub, Vector2(c.x, 304), 27, Color(PAPER, a), Kit.bold(), 1, 6)
	if legend > 0.0: keys(clampf(legend, 0, 1))
func prompt(s: String, tone := PAPER) -> void: out(s, Vector2(w / 2, 690), 28, tone, Kit.bold(), 1, 7)
func cross(c: Vector2, m: Node3D) -> void:
	var a: float = 1.0 - smoothstep(0.35, 0.8, m.ads); a *= 1.0 - clampf(m.view.run + m.view.dash, 0, 1); if not m.climb.is_empty() or m.view.clip in ["away", "melee", "inspect"]: a = 0.0
	var goal: float = tan(deg_to_rad(m.spread())) / tan(deg_to_rad(m.cam.fov) * 0.5) * 540.0; if m.id() == "shotgun": goal = maxf(goal, tan(deg_to_rad(2.3)) / tan(deg_to_rad(m.cam.fov) * 0.5) * 540.0)
	gap = lerpf(gap, goal, 0.45); if a <= 0.01: return
	var tone: Color = CROSS[ring.set_.cross]; var g := gap + pop * 5.0
	if m.id() == "shotgun": draw_arc(c, g, 0, TAU, 48, Color(INK, a * 0.45), 5.0, true); draw_arc(c, g, 0, TAU, 48, Color(tone, a * 0.9), 2.4, true)
	else: for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]: draw_line(c + d * (g - 1.0), c + d * (g + 15.0), Color(INK, a * 0.5), 5.4); draw_line(c + d * g, c + d * (g + 14.0), Color(tone, a), 2.8)
	draw_circle(c, 2.6, Color(INK, a * 0.5)); draw_circle(c, 1.6, Color(tone, a))
func scope(c: Vector2, m: Node3D) -> void:
	var r := 505.0; var pts := PackedVector2Array(); var n := 72; var far := maxf(w, 1080.0)
	for i in n: var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n; draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a0) * r, c + Vector2.from_angle(a1) * r, c + Vector2.from_angle(a1) * far, c + Vector2.from_angle(a0) * far]), Color(0.004, 0.004, 0.006))
	for j in 3: var q0 := r - j * 34.0; var q1 := q0 - 34.0; var c0 := Color(0, 0, 0, [0.95, 0.42, 0.13][j]); var c1 := Color(0, 0, 0, [0.42, 0.13, 0.0][j]); for i in n: var a0 := Vector2.from_angle(TAU * i / n); var a1 := Vector2.from_angle(TAU * (i + 1) / n); draw_polygon(PackedVector2Array([c + a0 * q0, c + a1 * q0, c + a1 * q1, c + a0 * q1]), PackedColorArray([c0, c0, c1, c1]))
	draw_arc(c, r, 0, TAU, 128, Color(0, 0, 0), 5.0, true); var ink := Color(0.01, 0.01, 0.012, 0.95)
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_line(c + d * 9.0, c + d * r, ink, 1.6); draw_line(c + d * 250.0, c + d * r, ink, 8.0)
		for j in range(1, 6): var p := c + d * j * 42.0; var s := Vector2(d.y, d.x) * (9.0 if j % 2 == 0 else 5.0); draw_line(p - s, p + s, ink, 1.6)
	draw_circle(c, 2.6, Color(1.0, 0.16, 0.08)); draw_circle(c, 5.0, Color(1.0, 0.16, 0.08, 0.25))
func weapon(m: Node3D) -> void:
	var g: Dictionary = m.gun(); var n: int = m.ammo[m.id()]; var full: int = g.mag; var x := w - 74; var low := n <= int(full * 0.25); fade(Rect2(w - 520, 902, 520, 128), Color(INK, 0.0), Color(INK, 0.62)); draw_rect(Rect2(w - 46, 902, 5, 128), HOT)
	txt(str(n), Vector2(x - 74, 990), 86 + int(6 * pop), BAD if low else PAPER, Kit.big(), 2); txt("/ %d" % full, Vector2(x, 988), 34, SOFT, Kit.bold(), 2); txt(g.name, Vector2(x, 1020), 24, PAPER, Kit.bold(), 2)
	var other: Dictionary = Arsenal.ALL[m.slots[1 - m.hand]]; txt(other.name, Vector2(x, 892), 20, Color(PAPER, 0.45), Kit.bold(), 2); var step := minf(11.0, 250.0 / full)
	for i in full: draw_rect(Rect2(x - 176 - i * step, 1004, step * 0.55, 16), Color(HOT if not low else BAD, 0.95) if i < n else Color(1, 1, 1, 0.16))
func keys(a: float) -> void:
	var pad: bool = ring.man.o.pad or not Input.get_connected_joypads().is_empty(); var y := 640.0; box(Rect2(48, y - 44, 470, 372), Color(INK, 0.66 * a))
	for q: Array in Menu.KEYS.slice(0, 10): txt(q[0] if pad else q[1], Vector2(74, y), 21, Color(HOT, a), Kit.bold()); txt(q[2].split("  /  ")[0].split(". ")[0], Vector2(270, y), 21, Color(PAPER, a), Kit.bold()); y += 33

# ---- pages
func logo(p: Vector2) -> void: txt("CR8V", p, 44, HOT, Kit.big()); txt("RECOIL", p + Vector2(-5, 100), 132, PAPER, Kit.big()); draw_rect(Rect2(p + Vector2(2, 122), Vector2(150, 7)), HOT); txt("SHOOTING RANGE  ·  BETA", p + Vector2(172, 131), 22, SOFT, Kit.bold())
func page() -> void:
	var m: RefCounted = ring.menu; var ti: Array = m.title(); var many: int = m.rows.size(); var n: String = m.name(); if n == "guns": guns(ti); return
	var wide := 780.0 if n in ["keys", "how", "feel"] else 620.0; var e := 1.0 - pow(1.0 - slide, 3); var x := 96.0 - 60.0 * (1.0 - e); draw_rect(Rect2(0, 0, wide * 0.55, 1080), Color(INK, 0.90)); fade(Rect2(wide * 0.55, 0, wide * 0.45 + 460, 1080), Color(INK, 0.90), Color(INK, 0.0)); var y := 262.0
	if n == "main": logo(Vector2(x, 170)); y = 420.0
	else: txt(ti[0], Vector2(x - 3, 150), 74, PAPER, Kit.big()); txt(ti[1], Vector2(x, 190), 25, SOFT, Kit.plain()); draw_rect(Rect2(x, 206, 120, 6), HOT)
	var step := 66.0 if many <= 10 else minf(66.0, 760.0 / many); if n == "how": step = 104.0
	for i in many:
		var q: Dictionary = m.rows[i]; var sel: bool = i == m.at; var r := Rect2(x - 24, y - step * 0.70, wide + 60, step * 0.92); hits.append([r, i])
		if n == "how": if sel: box(r, Color(1, 1, 1, 0.08))
		if n == "how": txt(q.name, Vector2(x, y - 34), 24, HOT if sel else PAPER); draw_multiline_string(Kit.plain(), Vector2(x, y - 6), q.text, HORIZONTAL_ALIGNMENT_LEFT, wide + 10, 21, 3, Color(PAPER, 0.88 if sel else 0.68)); y += step; continue
		if sel: box(r, HOT)
		var f := int(clampf(step * 0.52, 22, 38)); txt(q.name, Vector2(x, y), f, INK if sel else PAPER, Kit.big() if not q.has("value") else Kit.bold())
		if q.has("value"): txt(("‹  %s  ›" % q.value) if sel and q.get("turns", false) else q.value, Vector2(x + wide, y), int(f * (0.92 if q.get("turns", false) else 0.8)), INK if sel else SOFT, Kit.bold(), 2)
		y += step
	if m.at < many and m.rows[m.at].get("hint", "") != "": txt(m.rows[m.at].hint, Vector2(x, minf(y + 6, 1000)), 25, SOFT, Kit.plain())
	txt("A  choose      B  back" if n != "main" else "A  choose      B  leave", Vector2(x, 1044), 22, SOFT, Kit.plain())
func guns(ti: Array) -> void:
	var m: RefCounted = ring.menu; draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.66)); var all := 1500.0; var x0 := (w - all) / 2; txt(ti[0], Vector2(x0 - 3, 130), 74, PAPER, Kit.big()); txt(ti[1], Vector2(x0, 170), 25, SOFT, Kit.plain()); draw_rect(Rect2(x0, 186, 120, 6), HOT); var cw := 484.0; var ch := 336.0
	for i in 5:
		var id: String = Arsenal.ORDER[i]; var g: Dictionary = Arsenal.ALL[id]; var r := Rect2(x0 + (i % 3) * (cw + 24), 222 + (i / 3) * (ch + 24), cw, ch); var sel: bool = i == m.at; hits.append([r, i]); draw_rect(r.grow(5) if sel else r, HOT if sel else Color(1, 1, 1, 0.10)); draw_rect(r.grow(-2) if not sel else r, Color("14171d")); var pic := Kit.picture("card_" + id); if pic: draw_texture_rect(pic, Rect2(r.position + Vector2(2, 2), Vector2(cw - 4, (cw - 4) * 0.5)), false)
		txt(g.name, r.position + Vector2(24, ch - 52), 40, HOT if sel else PAPER, Kit.big()); txt(g.kind, r.position + Vector2(24, ch - 22), 20, SOFT); var s: int = ring.man.slots.find(id); if s >= 0: box(Rect2(r.end - Vector2(168, 66), Vector2(148, 40)), HOT if s == ring.man.hand else Color(1, 1, 1, 0.16), 8); txt("IN HAND" if s == ring.man.hand else "CARRIED", r.end - Vector2(94, 38), 22, INK if s == ring.man.hand else PAPER, Kit.bold(), 1)
	var g: Dictionary = Arsenal.ALL[Arsenal.ORDER[clampi(m.at, 0, 4)]]; var p := Vector2(x0 + 2 * (cw + 24), 222 + ch + 24); draw_rect(Rect2(p, Vector2(cw, ch)), Color("14171d", 0.9)); draw_multiline_string(Kit.plain(), p + Vector2(24, 40), g.text, HORIZONTAL_ALIGNMENT_LEFT, cw - 48, 23, 3, PAPER)
	for i in 5: shown[i] = lerpf(shown[i], g.bars[i] / 100.0, 0.25); var y := p.y + 134 + i * 34; txt(BARS[i], Vector2(p.x + 24, y + 9), 19, SOFT); draw_rect(Rect2(p.x + 160, y - 3, cw - 190, 10), Color(1, 1, 1, 0.12)); draw_rect(Rect2(p.x + 160, y - 3, (cw - 190) * shown[i], 10), HOT)
	txt("%d ROUNDS    ·    %d A MINUTE" % [g.mag, int(g.rate)], Vector2(p.x + 24, p.y + ch - 20), 19, SOFT); txt("A  take it      B  back", Vector2(x0, 1010), 22, SOFT, Kit.plain())
func result() -> void:
	if ring.menu.name() != "over": page(); return
	var r: Dictionary = ring.run; var e := 1.0 - pow(1.0 - slide, 3); var x := w / 2 - 560; var y := 190.0 + 40 * (1.0 - e); box(Rect2(x, y, 1120, 700), Color(INK, 0.90), 26); txt("THE COURSE", Vector2(x + 56, y + 78), 30, SOFT); txt(r.rank, Vector2(x + 52, y + 178), 112, HOT, Kit.big()); txt(ring.clocked(r.total), Vector2(x + 1064, y + 178), 112, PAPER, Kit.big(), 2)
	txt("NEW BEST" if r.new else "BEST  " + ring.clocked(ring.set_.best), Vector2(x + 1064, y + 78), 30, HOT if r.new else SOFT, Kit.bold(), 2); draw_rect(Rect2(x + 56, y + 206, 1008, 3), Color(1, 1, 1, 0.14)); var q := [["ON THE CLOCK", ring.clocked(r.raw)], ["LEFT STANDING", "%d    +%d s" % [r.left, r.left * int(ring.MISS)]], ["WRONG ONES HIT", "%d    +%d s" % [r.wrong, r.wrong * int(ring.WRONG)]], ["TO THE HEAD", str(r.heads)], ["SHOTS THAT HIT", "%d OF %d    %d%%" % [r.hits, r.shots, roundi(100.0 * r.hits / maxf(1.0, r.shots))]]]
	for i in q.size(): txt(q[i][0], Vector2(x + 56, y + 262 + i * 48), 28, SOFT); txt(q[i][1], Vector2(x + 560, y + 262 + i * 48), 30, PAPER, Kit.bold(), 2)
	var m: RefCounted = ring.menu
	for i in m.rows.size(): var b := Rect2(x + 640, y + 228 + i * 66, 424, 56); hits.append([b, i]); box(b, HOT if i == m.at else Color(1, 1, 1, 0.08)); txt(m.rows[i].name, b.position + Vector2(24, 39), 30, INK if i == m.at else PAPER, Kit.big())
	var next := ""; for i in range(ring.RANKS.size() - 1, -1, -1): if ring.RANKS[i][0] < r.total: next = "%s is under %d seconds" % [ring.RANKS[i][1], int(ring.RANKS[i][0])]; break
	txt(next if next != "" else "There is nothing above this", Vector2(x + 56, y + 640), 26, SOFT, Kit.plain())
