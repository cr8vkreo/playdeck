extends RefCounted
# What the screen shows on the island: where you are, the clock of whatever you have just begun, a map round the car. And the page with the nine places.
const Kit := preload("kit.gd"); const Menu := preload("menu.gd"); const Play := preload("play.gd"); const Signs := preload("signs.gd")
const RED := Color("ff2f3a"); const ICE := Color("eef3f8"); const DIM := Color("9aa6b5"); const DARK := Color(0.025, 0.032, 0.048, 0.72); const GOLD := Color("ffc02e"); const GREEN := Color("3df08a"); const BLUE := Color("2fb6ff")
var plan: ImageTexture; var name_age := 9.0; var name_ := ""; var speed_ := 0.0
func picture() -> Texture2D:
	if plan == null: var im := Image.load_from_file("res://world/roam_plan.png") if FileAccess.file_exists("res://world/roam_plan.png") else null; plan = ImageTexture.create_from_image(im) if im else null
	return plan
static func spot(p: Vector2) -> Vector2: return Vector2((p.x + 480.0) * 0.5, (2560.0 - p.y) * 0.5)          # metres right and up the island, to a place in the picture
func start() -> void: name_ = ""; name_age = 9.0
func heard(h: Control, what: String, more: Variant) -> void:
	match what:
		"r_say": h.shout(more[0], ("NEW BEST   " if more[2] else "") + more[1], GOLD if more[2] else ICE)
		"r_trap": h.shout(h.pace_(more[0]).to_upper(), "FASTEST YET" if more[1] else "", GOLD if more[1] else ICE)
		"r_ring": h.tally.earn(h.ring, "FULL CIRCLE" if more == 1 else "%d FULL CIRCLES" % more, 0.0)
		"r_miss": h.say("WRONG SIDE  +2 s", RED)
		"dive": h.say("BACK ON DRY LAND", ICE)
# what you hold there
func held(best: Dictionary, zone: String, lane: int, h: Control) -> String:
	var k: String = {"MOUNTAIN PASS": "climb", "THE SUMMIT": "north", "SLALOM": "slalom_%d" % lane, "BROKEN BRIDGE": "jump", "RUNWAY": "speed", "DRIFT YARD": "slide", "THE BOWL": "slide", "SOLANO ISLAND": "tour"}.get(zone, ""); var b: float = best.get(k, 0.0); if b <= 0.0: return ""
	return "BEST  " + (h.pace_(b) if k == "speed" else "%d m" % int(b) if k in ["slide", "jump"] else Play.time_(b)) + (" ROUND THE ISLAND" if k == "tour" else "")
func field(h: Control, race: Node3D, me: RefCounted, dt := 1.0 / 60.0) -> void:
	var p: Node3D = race.play; if p.zone != name_: name_ = p.zone; name_age = 0.0
	name_age += dt; h.shade_(Rect2(0, 0, 470, 150)); var u := 1.0 - pow(1.0 - clampf(name_age * 3.0, 0.0, 1.0), 3.0); h.lean(true, 80.0); h.edge(name_, Vector2(48 - (1.0 - u) * 60.0, 80), 44, Color(ICE, u), 0, 4); h.lean(false); h.draw_rect(Rect2(48, 92, 190.0 * u, 3), RED)
	var lane := 0; for i in 3: if absf(me.d - Play.LANES[i]) < 15.5: lane = i
	var clock := -1.0; var what := ""
	if not p.row.is_empty(): clock = p.row.t; what = Play.GATES[p.row.lane] + (("   +%d s" % (p.row.hit + p.row.bad * 2)) if p.row.hit + p.row.bad > 0 else "")
	elif not p.climb.is_empty(): clock = p.climb.t; what = p.climb.name
	elif p.dash.get("on", false) and me.v > 1.0: clock = p.clock - p.dash.t; what = "FROM A STANDSTILL"
	elif not p.tour.is_empty() and p.tour.done > 14: clock = p.tour.t; what = "ROUND THE ISLAND  %d%%" % int(100.0 * p.tour.done / maxf(1.0, p.way["ring"][3].size()))
	if clock >= 0.0: h.edge("%d:%05.2f" % [int(clock / 60.0), fmod(clock, 60.0)] if clock >= 60.0 else "%.2f" % clock, Vector2(48, 146), 42, GOLD, 0, 4); h.txt(what, Vector2(50, 170), 17, ICE)
	else: h.txt(held(race.play.best, name_, lane, h), Vector2(50, 118), 18, GOLD)
	if p.slide.get("t", 0.0) > 0.5: h.edge("%d m" % int(p.slide.m), Vector2(48, 222), 34, Color("ff5fa2"), 0, 4); h.txt("SIDEWAYS   %d°" % int(rad_to_deg(absf(me.slip))), Vector2(50 + h.long("%d m" % int(p.slide.m), 34, Kit.big()) + 10, 222), 17, ICE)
	map(h, race, me)
	var y := 1046.0; h.txt("SET UP FOR %s" % ("SLIDING" if h.ring.set_.loose else "GRIP"), Vector2(302, y), 19, BLUE if h.ring.set_.loose else ICE); if race.clock < 25.0 or h.ring.menu.at < 0: h.txt("%s  Other set-up     %s  Go anywhere, change car" % (["D-PAD UP", Signs.b("START")] if h.ring.lately_pad else ["E", "ESC"]), Vector2(302, y - 28), 18, DIM, 0, Kit.plain())
func map(h: Control, race: Node3D, me: RefCounted) -> void:
	var t := picture(); if t == null: return
	var r := Rect2(48, 818, 236, 236); speed_ = lerpf(speed_, clampf(me.v / 60.0, 0.0, 1.0), 0.03); var see := lerpf(190.0, 340.0, speed_); var c := spot(Vector2(me.d, me.s)); h.slab(r.grow(3), Color(0.05, 0.12, 0.18, 0.62)); var from := Rect2(c - Vector2.ONE * see * 0.5, Vector2.ONE * see); var whole := Rect2(Vector2.ZERO, t.get_size()); var cut := from.intersection(whole); var k := r.size.x / see
	if cut.size.x > 0.0 and cut.size.y > 0.0: h.draw_texture_rect_region(t, Rect2(r.position + (cut.position - from.position) * k, cut.size * k), cut)
	for q: Array in Play.SPOTS: var o := (spot(Vector2(q[3], q[2])) - from.position) * k; if Rect2(Vector2(8, 8), r.size - Vector2(16, 16)).has_point(o): h.draw_circle(r.position + o, 7.0, Color(0, 0, 0, 0.7)); h.draw_circle(r.position + o, 5.0, GOLD)
	h.rim(r.grow(3), Color(1, 1, 1, 0.22)); arrow(h, r.get_center(), me.turned, 1.0)
func arrow(h: Control, p: Vector2, way: float, k: float) -> void:
	var d := Vector2(sin(way), -cos(way)); var n := Vector2(-d.y, d.x); h.draw_colored_polygon(PackedVector2Array([p + d * 17 * k, p - d * 10 * k + n * 11 * k, p - d * 10 * k - n * 11 * k]), Color.BLACK); h.draw_colored_polygon(PackedVector2Array([p + d * 13 * k, p - d * 7 * k + n * 8 * k, p - d * 7 * k - n * 8 * k]), RED)
# ---- the page: the whole island on the left, its places on the right
func spots(h: Control, all: Array) -> void:
	var t := picture(); var m := Rect2(h.w * 0.5 - 780, 232, 284, 757 - 20); h.slab(m.grow(8), Color(0.05, 0.12, 0.18, 0.85)); if t: h.draw_texture_rect(t, m, false)
	h.rim(m.grow(8), Color(1, 1, 1, 0.2)); var k := m.size / Vector2(480, 1280); var on: int = h.ring.menu.at
	for i in all.size():
		var q: Array = Play.SPOTS[i]; var r: Rect2 = all[i]; h.plate(r, i == on, false); h.txt(str(i + 1), r.position + Vector2(24, 52), 32, RED if i != on else ICE, 0, Kit.big()); h.txt(q[0], r.position + Vector2(24 + 26 + 18 * int(i > 8), 51), 28, ICE, 0, Kit.big()); h.flow(q[1], r.position + Vector2(25, 96), r.size.x - 44, 24, ICE if i == on else DIM, 3); h.txt(held(h.ring.race.play.best if h.ring.race and h.ring.race.play else h.ring.best, q[0], 1, h), r.position + Vector2(25, 208), 20, GOLD)
		var p := m.position + spot(Vector2(q[3], q[2])) * k; h.draw_circle(p, 17.0 if i == on else 13.0, Color.BLACK); h.draw_circle(p, 14.0 if i == on else 10.0, RED if i == on else GOLD); h.txt(str(i + 1), p + Vector2(0, 6), 17, ICE if i == on else Color.BLACK, 1)
	if h.ring.race and h.ring.race.play: arrow(h, m.position + spot(Vector2(h.ring.race.me.d, h.ring.race.me.s)) * k, h.ring.race.me.turned, 0.8)
