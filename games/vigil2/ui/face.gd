extends Control
# The display of the fight. Small and at the edges; in the middle only what must be known now. Nothing is told by its colour alone: places, sizes and words differ too.
const Kit := preload("kit.gd")
const Settings := preload("settings.gd")
const Table := preload("../play/moves.gd")
const EDGE := 40.0; const LOW := 0.3; const SEEN := 4.0; const HINT := 9.0
const NAMES := {great = "Great sword", axe = "Axe", bow = "Bow"}
const CALLS := {soldier = "Call a soldier", knight = "Call a knight", both = "Call a soldier and a knight", nobody = "Practise on straw men", endless = "Fight without end"}
var ring: Node; var who: Node3D; var time := 0.0; var marks := {}; var had := 1.0; var had_wait := 0.0; var weapon := ""; var weapon_t := 0.0; var arrows := -1; var notes: Array = []; var gain := 0.0; var gain_t := 0.0
var dead := 0.0; var end := [0, 0, false]; var beaten := 0; var record := false; var guard_t := 0.0; var dry_t := 0.0; var pictures := {}; var edge := GradientTexture2D.new()

func begin(r: Node) -> void:
	ring = r; who = r.player; mouse_filter = MOUSE_FILTER_IGNORE; var e: Node = r.events
	e.struck.connect(func(by: Node3D, whom: Node3D, _d: float, _s: float) -> void: if by == who and whom.mind: mark(whom).t = SEEN)
	e.beaten.connect(count); e.died.connect(func(x: Node3D) -> void: if x == who: end = [beaten, Settings.of("best"), record]; gain_t = 0.0; notes.clear())
	e.healed.connect(func(_w: Node3D, much: float) -> void: gain = much; gain_t = 2.0); e.dry.connect(func(x: Node3D) -> void: if x == who: dry_t = 1.5)
	e.broken.connect(func(x: Node3D, what: String) -> void: if x == who and what == "guard": guard_t = 0.9)
	var g := Gradient.new(); g.set_color(0, Color(0.35, 0.02, 0.01, 0.0)); g.set_color(1, Color(0.35, 0.02, 0.01, 0.45)); g.set_offset(0, 0.76); edge.gradient = g; edge.fill = GradientTexture2D.FILL_RADIAL; edge.fill_from = Vector2(0.5, 0.5); edge.fill_to = Vector2(1.05, 0.5)
	if DisplayServer.get_name() != "headless": for w: String in who.bag: pictures[w] = picture(w)
# The weapon itself, seen once by a camera of its own.
func picture(w: String) -> Texture2D:
	var path: String = Table.weapons.get(w, {}).get("scene", ""); if not ResourceLoader.exists(path): return null
	var v := SubViewport.new(); v.size = Vector2i(144, 144); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v)
	var n: Node3D = load(path).instantiate(); v.add_child(n); var box := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): var b := m.global_transform * m.get_aabb(); box = b if first else box.merge(b); first = false
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = box.size.y * (0.55 if w == "bow" else 0.76); v.add_child(c); var side := Vector3.RIGHT if w == "bow" else Vector3.BACK; c.look_at_from_position(box.get_center() + side * 3.0, box.get_center(), Vector3(-1, 1, 0).normalized() if w != "bow" else Vector3(0, 1, 1).normalized())
	for l: Array in [[Vector3(-35, 30, 0), 3.5], [Vector3(-20, -40, 0), 2.0]]: var s := DirectionalLight3D.new(); s.rotation_degrees = l[0] + (Vector3(0, 90, 0) if w == "bow" else Vector3.ZERO); s.light_energy = l[1]; v.add_child(s)
	var world := WorldEnvironment.new(); var env := Environment.new(); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.85, 0.95); env.ambient_light_energy = 2.5; world.environment = env; v.add_child(world); return v.get_texture()

func mark(f: Node3D) -> Dictionary:
	if not marks.has(f): marks[f] = {t = 0.0, had = f.health / f.health_all, wait = 0.0, at = Vector3.INF}
	return marks[f]
func count(n: int) -> void:
	beaten = n
	if n == 0: record = false
	elif n > Settings.of("best") and ring.hands.orders != null: Settings.put("best", n); record = true          # only what a player did, not a check
func _process(dt: float) -> void:
	if not visible or get_tree().paused: return
	time += dt; Kit.page(self); gain_t -= dt; guard_t -= dt; dry_t -= dt; weapon_t += dt
	var h: float = who.health / who.health_all; had_wait = 0.5 if h < had and had_wait <= -9.0 else had_wait - dt
	if had <= h: had = h; had_wait = -9.0
	elif had_wait <= 0.0: had = maxf(h, had - dt * 0.8); had_wait = 0.0
	dead = dead + dt if not who.alive() else maxf(0.0, minf(dead, 0.5) - dt)
	if who.weapon != weapon: weapon = who.weapon; weapon_t = 0.0
	var n: int = who.bow.arrows; if arrows >= 0 and n > arrows and who.alive() and dead <= 0.0: more(n - arrows)
	arrows = n; for x: Dictionary in notes: x.t -= dt
	notes = notes.filter(func(x: Dictionary) -> bool: return x.t > 0.0)
	if ring.eye.foe and ring.eye.foe.mind: mark(ring.eye.foe)
	for f: Node3D in ring.foes: if f.state == "open" and f.alive() and f.mind: mark(f)
	for f: Node3D in marks.keys():
		var m: Dictionary = marks[f]; var x: float = f.health / f.health_all; m.t -= dt; m.wait = 0.4 if x < m.had and m.wait <= -9.0 else m.wait - dt
		if m.had <= x: m.had = x; m.wait = -9.0
		elif m.wait <= 0.0: m.had = maxf(x, m.had - dt * 0.8); m.wait = 0.0
		if f.state == "away" or m.t <= (0.0 if f.alive() else SEEN - 1.6) and ring.eye.foe != f and f.state != "open": marks.erase(f); continue
		var c: Vector3 = f.global_position + Vector3.UP * f.tall
		for q: Array in f.figure.capsules(): if q[3] == "head": c = q[1] if q[1].y > q[0].y else q[0]
		c += Vector3.UP * 0.32; m.at = c if m.at == Vector3.INF or m.at.distance_to(c) > 1.5 else m.at.lerp(c, 1.0 - exp(-dt * 18.0))          # follows his head, but calmly
	queue_redraw()
func more(n: int) -> void:
	if not notes.is_empty() and notes[-1].t > 1.5: notes[-1].n += n; notes[-1].t = 2.5
	else: notes.append({n = n, t = 2.5})

func bar(r: Rect2, now: float, lost: float, col: Color, frame := Color(Kit.BONE, 0.55)) -> void:
	draw_rect(r.grow(2), Color(Kit.INK, 0.9)); draw_rect(r, Color(0.16, 0.14, 0.13, 0.9)); if lost > now: draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(lost, 0, 1), r.size.y)), Color("d9c9a0"))
	var w := r.size.x * clampf(now, 0.0, 1.0); draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col); draw_rect(Rect2(r.position, Vector2(w, maxf(1.0, r.size.y * 0.3))), Color(1, 1, 1, 0.14)); draw_rect(r.grow(2), frame, false, 1.0)
func keys(action: String) -> Array: return Kit.names(ring.hands.KEYS, action, Kit.pads)
func _draw() -> void:
	if ring == null: return
	var w := size.x; var h := size.y; var life: float = who.health / who.health_all; var beat := 0.5 + 0.5 * sin(time * 5.0)
	if life < LOW and who.alive(): draw_texture_rect(edge, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.55 + 0.3 * beat))
	for f: Node3D in marks: foe(f, marks[f])
	# he himself
	bar(Rect2(EDGE, 36, 320, 14), life, had, Kit.RED, Color(Kit.BONE, 0.6 + 0.4 * beat) if life < LOW else Color(Kit.BONE, 0.55))
	var empty: bool = who.breath <= 0.0; bar(Rect2(EDGE, 58, 260, 9), who.breath / who.feel.breath.all, 0.0, Kit.GREEN, Color(Kit.BONE, 1.0 if empty and beat > 0.4 else 0.55))
	if gain_t > 0.0 and gain >= 1.0: Kit.write(self, "+%d" % roundi(gain), EDGE + 334, 43, 22, Color(Kit.BONE, minf(1.0, gain_t * 2)), Kit.bold())
	if guard_t > 0.0 or empty: Kit.write(self, "Guard broken" if guard_t > 0.0 else "Out of breath", EDGE + 274, 62, 20, Kit.BONE, Kit.bold())
	hand(h); if ring.waves.on: endless(w)
	if who.bow.up: cross(size / 2)
	if dry_t > 0.0 and not who.bow.up: Kit.write(self, "No arrows", w / 2, h - 190, 24, Color(Kit.BONE, minf(1.0, dry_t * 3)), Kit.bold(), 0)
	var at: String = ring.stone.name_of(ring.stone.at) if ring.stone.at else ""
	if at != "" and who.alive(): ask(keys("use") + ["Begin again" if at == "endless" and ring.waves.on else CALLS.get(at, "Call " + at)], h - 130)
	elif time < HINT: Kit.line(self, keys("pause") + ["Pause and all buttons"], w - EDGE, h - 50, 22, Color(Kit.BONE, clampf(HINT - time, 0.0, 1.0)), 1)
	if dead > 0.0: fallen(w, h)
func ask(parts: Array, y: float) -> void:
	var l := Kit.line_wide(parts, 24); var b := StyleBoxFlat.new(); b.bg_color = Color(Kit.INK, 0.72); b.border_color = Color(Kit.GOLD, 0.5); b.border_width_bottom = 1; b.border_width_top = 1; draw_style_box(b, Rect2(size.x / 2 - l / 2 - 28, y - 27, l + 56, 54)); Kit.line(self, parts, size.x / 2, y, 24, Kit.BONE, 0)
func hand(h: float) -> void:          # what he holds
	var r := Rect2(EDGE, h - EDGE - 76, 76, 76); draw_rect(r, Color(Kit.INK, 0.72)); draw_rect(r, Color(Kit.BONE, 0.45), false, 1.0); if pictures.get(weapon): draw_texture_rect(pictures[weapon], r.grow(-3), false)
	var x := r.end.x + 14; var bow: bool = who.bow.has(); var fade := 1.0 if weapon_t < 3.0 else maxf(0.0, 4.0 - weapon_t)
	if fade > 0.0 or pictures.get(weapon) == null: Kit.write(self, NAMES.get(weapon, weapon.capitalize()), x, r.end.y - (48 if bow else 16), 24, Color(Kit.BONE, maxf(fade, 1.0 if pictures.get(weapon) == null else 0.0)), Kit.bold())
	if bow: Kit.write(self, "No arrows" if arrows == 0 else "1 arrow" if arrows == 1 else "%d arrows" % arrows, x, r.end.y - 16, 24, Kit.GOLD if arrows <= 5 else Kit.BONE, Kit.bold())
	for i in notes.size(): Kit.write(self, "+%d arrow%s" % [notes[i].n, "" if notes[i].n == 1 else "s"], EDGE, r.position.y - 22 - 28 * (notes.size() - 1 - i), 22, Color(Kit.BONE, minf(1.0, notes[i].t * 2)), Kit.plain())
func endless(w: float) -> void:
	Kit.write(self, "Beaten  %d" % beaten, w - EDGE, 44, 26, Kit.BONE, Kit.bold(), 1); Kit.write(self, "New best" if record else "Best  %d" % Settings.of("best"), w - EDGE, 74, 22, Kit.GOLD if record else Kit.BONE, Kit.bold() if record else Kit.plain(), 1)
func foe(f: Node3D, m: Dictionary) -> void:
	var locked: bool = ring.eye.foe == f; var k := scale.x; var eye: Camera3D = ring.eye
	if locked and f.alive() and f.state != "open" and not who.bow.up: var c: Vector3 = eye.chest(f); if not eye.is_position_behind(c): var p := eye.unproject_position(c) / k; draw_circle(p, 5.5, Color(Kit.INK, 0.8), true, -1, true); draw_circle(p, 3.5, Color.WHITE, true, -1, true)
	if m.at == Vector3.INF or eye.is_position_behind(m.at): return
	var at := eye.unproject_position(m.at) / k; if not locked and not Rect2(Vector2.ZERO, size).grow(60).has_point(at): return
	at = Vector2(clampf(at.x, 90, size.x - 90), clampf(at.y, 130, size.y - 170)); var r := Rect2(at.x - 75, at.y, 150, 8); var open: bool = f.state == "open" and f.alive()
	bar(r, f.health / f.health_all, m.had, Kit.RED); var left: float = 1.0 - f.t / float(who.feel.stance.open) if open else f.stance / f.stance_all
	if open or left > 0.01: bar(Rect2(r.position.x, r.end.y + 5, 150, 5), left, 0.0, Kit.BONE if open else Kit.GOLD)
	if not open: return
	# he kneels: a sign over him, and what to press when it would do something
	var blade: bool = who.table().get("first", {}).has("deep"); var reach: bool = blade and who.open_one() == f; var y := at.y - 34; var pulse := 1.0 + 0.12 * sin(time * 9.0)
	if reach: Kit.line(self, keys("light") + ["Deep blow"], at.x, y, 26, Kit.BONE, 0); y -= 46
	else: Kit.write(self, "Open: go close" if blade else "Open: take a blade", at.x, y + 6, 22, Kit.BONE, Kit.bold(), 0); y -= 30
	for q: Array in [[15.0, Kit.INK], [11.0, Kit.GOLD], [5.0, Kit.INK]]: var s: float = q[0] * pulse; draw_colored_polygon(PackedVector2Array([Vector2(at.x, y - s), Vector2(at.x + s, y), Vector2(at.x, y + s), Vector2(at.x - s, y)]), q[1])
func cross(mid: Vector2) -> void:          # closes as he draws; a full ring: full power
	var power: float = who.bow.power if who.bow.drawing() else 0.0; var full := power >= 0.999; var gap := lerpf(20.0, 8.0, power)
	for pass_: Array in [[5.0, Color(Kit.INK, 0.7), 1.0], [2.0, Color.WHITE, 0.0]]:
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: draw_line(mid + d * (gap - pass_[2]), mid + d * (gap + 10 + pass_[2]), pass_[1], pass_[0])
		draw_circle(mid, pass_[0] * 0.6 + 0.6, pass_[1], true, -1, true)
		if power > 0.0: draw_arc(mid, 30, -PI / 2, -PI / 2 + TAU * power, 48, pass_[1] if pass_[2] > 0.0 or not full else Kit.GOLD, pass_[0] + (1.5 if full else 0.0), true)
	if arrows == 0: Kit.write(self, "No arrows", mid.x, mid.y + 58, 24, Kit.BONE, Kit.bold(), 0)
func fallen(w: float, h: float) -> void:
	var a := clampf(dead * 2.2, 0.0, 1.0); var y := h * 0.47; var g := 90.0
	for i in 18: draw_rect(Rect2(0, y - g + i * 10, w, 10), Color(0, 0, 0, a * 0.72 * sin(PI * (i + 0.5) / 18.0)))
	Kit.write(self, "You died", w / 2, y - 14, 84, Color("e2604c", a), Kit.big(), 0)
	if end[0] > 0: Kit.write(self, "Beaten %d.  %s" % [end[0], "New best" if end[2] else "Best %d" % end[1]], w / 2, y + 48, 26, Color(Kit.BONE, a), Kit.bold(), 0)
