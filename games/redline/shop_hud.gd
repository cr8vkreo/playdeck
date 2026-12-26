extends RefCounted
# What stands on the screen in the garage. The car and the room are real; this is the writing on top.
const Shop := preload("shop.gd"); const Racer := preload("racer.gd"); const Car := preload("car.gd"); const Kit := preload("kit.gd"); const Menu := preload("menu.gd"); const Pursuit := preload("pursuit.gd")
const RED := Color("ff2f3a"); const ICE := Color("eef3f8"); const DIM := Color("9aa6b5"); const DARK := Color(0.025, 0.032, 0.048, 0.82); const GOLD := Color("ffc02e"); const GREEN := Color("3df08a")
var bars: Array = [0.0, 0.0, 0.0, 0.0, 0.0]; var cash := -1.0; var flash := 0.0
func pips(h: Control, p: Vector2, n: int, sz := 22.0, next := false, clock := 0.0) -> void: for i in 3: h.slab(Rect2(p.x + i * (sz + 6.0), p.y, sz, 10), RED if i < n else Color(GOLD, 0.35 + 0.35 * sin(clock * 6.0)) if next and i == n else Color(1, 1, 1, 0.16))
func top(h: Control, name: String) -> void:
	var s: RefCounted = h.ring.shop; if cash < 0.0: cash = s.cash
	cash = move_toward(cash, s.cash, maxf(12.0, absf(cash - s.cash) * 0.10)); h.edge(name, Vector2(70, 142), 84, ICE, 0, 0); h.txt("YOUR MONEY", Vector2(h.w - 70, 78), 24, DIM, 2); h.edge(Shop.money(int(cash)), Vector2(h.w - 70, 142), 66, GOLD if flash <= 0.0 else GREEN, 2, 0); flash = maxf(0.0, flash - 0.02)
static func five(s: Dictionary) -> Array: return [["TOP SPEED", (s.top - 62.0) / 34.0, "%d km/h" % int(s.top * 3.6)], ["POWER", (s.hp - 150.0) / 610.0, "%d hp" % int(s.hp)], ["GRIP", (s.grip - 1.10) / 0.38, "%.2f g" % s.grip], ["BRAKES", (s.get("stop", 1.0) * s.grip - 1.05) / 0.60, "%d m" % int(27.8 * 27.8 / (2.0 * 9.81 * s.grip * lerpf(1.0, s.get("stop", 1.0), 0.6)) + 4.0)], ["WEIGHT", 1.0 - (s.kg - 700.0) / 1200.0, "%d kg" % int(s.kg)]]
# The car in five bars; what the next part would add glows at the end.
func sheet(h: Control, p: Vector2, now: Dictionary, then: Dictionary) -> void:
	var a := five(now); var b := five(then)
	for i in 5:
		var y := p.y + i * 40.0; bars[i] = lerpf(bars[i], clampf(a[i][1], 0.03, 1.0), 0.16); h.txt(a[i][0], Vector2(p.x, y + 16), 22, DIM); h.slab(Rect2(p.x + 128, y, 176, 14), Color(1, 1, 1, 0.12)); var more: float = clampf(b[i][1], 0.0, 1.0); if more > bars[i] + 0.004: h.slab(Rect2(p.x + 128, y, 176 * more, 14), Color(GREEN, 0.75 + 0.25 * sin(h.clock * 6.0)))
		h.slab(Rect2(p.x + 128, y, 176 * bars[i], 14), RED); h.txt(b[i][2], Vector2(p.x + 318, y + 16), 23, GREEN if b[i][2] != a[i][2] else ICE)
func draw(h: Control, n: String, all: Array) -> void:
	var m: RefCounted = h.ring.menu; var s: RefCounted = h.ring.shop; var rows: Array = m.rows; var q: Dictionary = rows[m.at]; var id: String = h.ring.look.car; var R: float = h.w - 70.0 - 474.0
	h.fade_(Rect2(0, 0, 900, 1600), Color(0.01, 0.012, 0.02, 0.78 if n != "garage" else 0.45), Color(0.01, 0.012, 0.02, 0.0)); h.fade_(Rect2(0, 0, h.w, 220), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), false)
	if n in ["parts", "garage", "rivals", "cars", "rides"]: h.fade_(Rect2(h.w - 760, 0, 760, 1600), Color(0, 0, 0, 0), Color(0.01, 0.015, 0.03, 0.72))
	top(h, {garage = "GARAGE", cars = "YOUR CARS", rides = "PICK ANY CAR" if m.pick_for < 0 else "THE CAR %s RUNS IN" % h.ring.pair.name_(m.pick_for), parts = "UPGRADES", colours = "PAINT", rivals = "RIVALS"}[n])
	for i in all.size():
		var r: Rect2 = all[i]; var e: Dictionary = rows[i]; var on: bool = i == m.at
		match e.key:
			"cars", "parts", "colours", "rivals", "back_out": h.plate(r, on, false); h.txt(e.name, r.position + Vector2(30, 56), 40, ICE, 0, Kit.big()); h.txt(e.hint, r.position + Vector2(31, 92), 21, ICE if on else DIM, 0, Kit.plain())
			"ride": h.plate(r, on, false); var its: Dictionary = Racer.SPECS[e.id]; h.txt(e.name, r.position + Vector2(18, 42), 28, ICE, 0, Kit.big()); h.txt("%d hp" % int(its.hp), r.position + Vector2(19, 72), 19, ICE if on else DIM, 0, Kit.plain()); h.txt("%d kg" % int(its.kg), Vector2(r.end.x - 16, r.position.y + 72), 19, ICE if on else DIM, 2, Kit.plain()); h.slab(Rect2(r.position + Vector2(18, 86), Vector2((r.size.x - 36), 6)), Color(1, 1, 1, 0.12)); h.slab(Rect2(r.position + Vector2(18, 86), Vector2((r.size.x - 36) * clampf(its.hp / 760.0, 0.1, 1.0), 6)), RED)
			"car":
				var own: bool = s.has(e.id); var mine: bool = id == e.id; h.plate(r, on, false); if mine: h.rim(r, GOLD, 2.5)
				h.txt(e.name, r.position + Vector2(18, 42), 28, ICE if own else DIM, 0, Kit.big()); h.txt(own_line(s, e.id, mine), r.position + Vector2(19, 72), 18, GOLD if mine or not own and Shop.PRICES.get(e.id, INF) <= s.cash else ICE if on else DIM, 0, Kit.plain())
				if own: h.slab(Rect2(r.position + Vector2(18, 86), Vector2(r.size.x - 36, 6)), Color(1, 1, 1, 0.12)); h.slab(Rect2(r.position + Vector2(18, 86), Vector2((r.size.x - 36) * s.level(e.id) / 3.0, 6)), RED)
				else: lock(h, r.position + Vector2(r.size.x - 22, 27))
			"part":
				var k: int = s.step(id, e.id); var c: int = s.price(id, e.id); h.plate(r, on, false); h.txt(e.name, r.position + Vector2(26, 38), 32, ICE, 0, Kit.big()); pips(h, r.position + Vector2(27, 54), k, 40.0, on, h.clock); h.txt("COMPLETE" if c < 0 else Shop.money(c), Vector2(r.end.x - 26, r.position.y + 48), 30, GREEN if c < 0 else GOLD if c <= s.cash else Color(DIM, 0.8), 2)
			"paint", "mark":
				var c := Color(Car.PAINTS[e.n]); h.draw_rect(r, c); h.draw_rect(r, Color(1, 1, 1, 0.18), false, 2.0); if h.ring.look[e.key] == e.n: h.draw_circle(r.get_center(), 13, Color.BLACK); h.draw_circle(r.get_center(), 10, GOLD)
				if on: h.draw_rect(r.grow(5), ICE, false, 4.0)
			"livery": var mine: bool = h.ring.look.livery == e.n; h.plate(r, on, false); h.txt(e.name, r.get_center() + Vector2(0, 11), 26, GOLD if mine and not on else ICE, 1); if mine: h.rim(r, GOLD, 2.5)
			"rival":
				var w: Dictionary = Shop.RIVALS[e.n]; var open: bool = s.open_(e.n); var won: bool = w.id in s.beaten; h.plate(r, on, false); var c := r.position + Vector2(70, r.size.y * 0.5); h.draw_circle(c, 44, Color(Car.PAINTS[w.paint]) if open else Color("1a1d24")); h.draw_circle(c, 37, Color("0b0d12")); h.txt(w.name[0] if open else str(e.n + 1), c + Vector2(0, 18), 50, ICE if open else DIM, 1, Kit.big())
				h.txt(w.name if open else "?", r.position + Vector2(136, 56), 42, ICE if open else DIM, 0, Kit.big()); h.txt(Menu.NAMES[w.car] + "   BEATEN" if won else Menu.NAMES[w.car] if open else "Beat %s first" % Shop.RIVALS[e.n - 1].name.capitalize(), r.position + Vector2(137, 92), 24, GREEN if won else GOLD if open else DIM, 0, Kit.plain()); if not open: lock(h, Vector2(r.end.x - 44, c.y - 4))
			_: h.plate(r, on, false); h.txt(e.name, r.get_center() + Vector2(0, 12), 32, ICE, 1, Kit.big())
	match n:
		"garage": side(h, Vector2(R, 236), id, s.spec(id), s.spec(id), "%d of 21 parts fitted" % int(s.level(id) * 7.0))
		"cars":
			var w: String = q.id if q.key == "car" else id; var own: bool = s.has(w); var o: Dictionary = Shop.owner_of(w); var now: Dictionary = s.spec(w) if own else Racer.SPECS[w]; side(h, Vector2(R, 236), w, now, now, ""); h.flow(Racer.SPECS[w].line, Vector2(R + 4, 590), 460, 26, ICE, 3)
		"rides": var it: Dictionary = Pursuit.getaway(q.id) if m.pick_for >= 0 else Shop.same(q.id, 1) if not s.has(q.id) else s.spec(q.id); side(h, Vector2(R, 236), q.id, it, it, "Open on the island" if m.pick_for < 0 else "Tuned to run"); h.flow(Racer.SPECS[q.id].line, Vector2(R + 4, 590), 460, 26, ICE, 3)
		"parts":
			if q.key == "part":
				var k: int = s.step(id, q.id); var d: Array = Shop.part(q.id); side(h, Vector2(R, 236), id, s.spec(id), s.spec(id, q.id) if k < 3 else s.spec(id), d[4]); h.plate(Rect2(R, 560, 474, 300), false, false); h.txt(d[1], Vector2(R + 28, 608), 30, RED, 0, Kit.big())
				for i in 3: var y := 662.0 + i * 50.0; h.draw_circle(Vector2(R + 42, y - 9), 11, GREEN if i < k else Color(1, 1, 1, 0.16)); h.txt(d[2][i], Vector2(R + 68, y), 25, ICE if i <= k else DIM, 0, Kit.plain()); h.txt("" if i < k else Shop.money(d[3][i]), Vector2(R + 446, y), 24, GOLD if i == k else DIM, 2)
				h.txt("Everything is in" if k >= 3 else ("%s to fit it" % (h.Signs.b("A") if h.ring.lately_pad else "ENTER")) if s.cash >= d[3][k] else "%s short. Races, the run and rivals pay" % Shop.money(d[3][k] - s.cash), Vector2(R + 28, 828), 24, GREEN if k >= 3 or s.cash >= d[3][k] else RED, 0, Kit.plain())
			else: side(h, Vector2(R, 236), id, s.spec(id), s.spec(id), "")
		"rivals":
			if q.key == "rival":
				var w: Dictionary = Shop.RIVALS[q.n]; var open: bool = s.open_(q.n); var won: bool = w.id in s.beaten; h.plate(Rect2(R - 60, 236, 534, 470), false, false); var x := R - 26.0; h.edge(w.name if open else "NOT YET", Vector2(x, 310), 60, ICE, 0, 0); h.flow(w.says if open else "They only race people who beat %s" % Shop.RIVALS[maxi(0, q.n - 1)].name.capitalize(), Vector2(x, 356), 460, 26, ICE, 3)
				var road := ""; for t: Array in Menu.TRACKS: if t[0] == w.track: road = t[1]
				for i in 3: var l: Array = [["THE ROAD", road], ["PRIZE", Shop.money(w.prize if not won else w.prize / 3)], ["STAKE", "Already yours" if won else "The %s itself" % Menu.NAMES[w.car].capitalize()]][i]; h.txt(l[0], Vector2(x, 484 + i * 52), 23, DIM); h.txt(l[1], Vector2(R + 446, 484 + i * 52), 27, GOLD if i > 0 else ICE, 2)
				h.txt("One against one, two laps, traffic and police", Vector2(x, 666), 23, DIM, 0, Kit.plain()); h.plate(Rect2(x - 32, 706, 532, 156), false, false); sheet(h, Vector2(x, 724), Shop.same(w.car, w.step), Shop.same(w.car, w.step))
static func own_line(s: RefCounted, id: String, mine: bool) -> String:
	if mine: return "You drive it"
	if not s.has(id) and Shop.PRICES.has(id): return Shop.money(Shop.PRICES[id])
	if s.has(id): return "%d of 21 parts" % int(s.level(id) * 7.0 + 0.5)
	return "Beat %s to win it" % Shop.owner_of(id).name.capitalize()
func side(h: Control, p: Vector2, id: String, now: Dictionary, then: Dictionary, line: String) -> void: h.plate(Rect2(p.x, p.y, 474, 306), false, false); h.txt(Menu.NAMES[id], p + Vector2(28, 52), 42, ICE, 0, Kit.big()); h.txt(line, p + Vector2(29, 82), 22, DIM, 0, Kit.plain()); sheet(h, p + Vector2(28, 108), now, then)
func lock(h: Control, p: Vector2) -> void: h.draw_arc(p, 10, PI, TAU, 12, DIM, 4.0, true); h.draw_rect(Rect2(p + Vector2(-14, 0), Vector2(28, 20)), DIM)
# After a race: what it paid, in one strip.
func strip(h: Control, x: float, wide: float) -> void:
	var s: RefCounted = h.ring.shop; if s.got.is_empty(): return
	var a := clampf((h.ring.since - 0.5) * 3.0, 0.0, 1.0); var u := clampf((h.ring.since - 0.7) * 0.9, 0.0, 1.0); h.slab(Rect2(x, 850, wide, 84), Color(DARK, 0.88 * a)); h.draw_rect(Rect2(x, 850, 6, 84), Color(GOLD, a)); h.txt("EARNED", Vector2(x + 30, 882), 21, Color(DIM, a)); h.edge(Shop.money(int(s.paid() * (1.0 - pow(1.0 - u, 3.0)))), Vector2(x + 29, 924), 44, Color(GOLD, a), 0, 0)
	var o := PackedStringArray(); for q: Array in s.got: o.append("%s %s" % [q[0], Shop.money(q[1])])
	h.txt("     ".join(o), Vector2(x + 226, 902), 23, Color(ICE, a), 0, Kit.plain()); if wide > 1200.0: h.txt("YOU HAVE", Vector2(x + wide - 30, 882), 21, Color(DIM, a), 2); h.txt(Shop.money(s.cash), Vector2(x + wide - 30, 920), 32, Color(ICE, a), 2)
