extends RefCounted
# The points, where they are in nobody's way: under the instruments in the upper left corner, never over the road. What you earn goes into a pot that rolls up
# while you keep going, every link rings one note higher, and when the chain ends the pot runs into your score.
const Kit := preload("kit.gd")
const ICE := Color("eef3f8"); const DIM := Color("9aa6b5"); const GOLD := Color("ffc02e"); const HOT := Color("ff7a1f"); const PINK := Color("ff4f8b"); const RED := Color("ff2f3a")
const NOTES := [1.0, 1.125, 1.26, 1.5, 1.68, 2.0, 2.25, 2.52, 3.0]; const WORDS := ["", "", "ON A ROLL", "SMOOTH", "COLD", "UNTOUCHABLE"]
var shown := 0.0; var was := 0.0; var pot := 0.0; var rolled := 0.0; var quiet := 9.0; var pop := 0.0; var flash := 0.0; var step := 0; var lines: Array = []; var fly := {}; var mult := 1; var word := {text = "", age = 9.0}; var top := false; var tick_ := 0.0
func start(score: float) -> void: shown = score; was = score; pot = 0.0; rolled = 0.0; quiet = 9.0; pop = 0.0; flash = 0.0; step = 0; lines.clear(); fly = {}; mult = 1; word.age = 9.0; top = false
static func tone(m: int) -> Color: return [ICE, ICE, GOLD, GOLD, HOT, PINK][clampi(m, 0, 5)]
static func big(n: float) -> String:
	var s := str(int(n)); var o := ""; while s.length() > 3: o = "," + s.right(3) + o; s = s.left(-3)
	return s + o
func line(text: String, p := 0.0, c := ICE) -> void:
	if p > 0.0 and not lines.is_empty() and lines[-1].text == text and lines[-1].age < 1.0: lines[-1].p += p; lines[-1].age = 0.0; lines[-1].n += 1; return
	lines.append({text = text, p = p, age = 0.0, c = c, n = 1}); if lines.size() > 4: lines.pop_front()
# Something that pays: rings, and one step higher than the last time.
func earn(ring: Node, text: String, p: float) -> void:
	line(text, p, tone(ring.race.way.mult() if ring.race.way else 1)); quiet = 0.0; pop = 1.0; ring.sounds.play("link", -2.0, NOTES[mini(step, NOTES.size() - 1)], 0.0); step += 1; ring.rumble(0.12, 0.0, 0.05)
func tick(ring: Node, dt: float) -> void:
	for l: Dictionary in lines: l.age += dt
	while not lines.is_empty() and lines[0].age > 2.0: lines.pop_front()
	pop = maxf(0.0, pop - dt * 4.5); flash = maxf(0.0, flash - dt * 1.8); word.age += dt; if not fly.is_empty(): fly.age += dt
	var race: Node3D = ring.race; if race == null or not ring.kind in ["run", "hunt"]: return
	var now: float = race.score; var more := now - was; was = now; var me: RefCounted = race.me; var walk: float = maxf(0.0, me.v - 20.0) * dt * 0.6 if ring.kind == "run" and me.drifting == 0 else 0.0
	if more > walk + 0.01 and more < 1e6: pot += more; quiet = 0.0
	else: shown += maxf(0.0, more); quiet += dt
	rolled = move_toward(rolled, pot, maxf(30.0, absf(pot - rolled) * 9.0) * dt); var m: int = race.way.mult() if race.way else 1
	if m > mult: pop = 1.6; word = {text = WORDS[clampi(m, 0, 5)], age = 0.0}
	mult = m
	if pot > 0.0 and quiet > 1.3 and (race.way == null or race.way.chain < 2 or me.wrecked > 0.0): bank(ring)
	if not fly.is_empty() and fly.age > 0.32:
		if not fly.there: fly.there = true; flash = 1.0
		var left: float = now - pot - shown; shown = move_toward(shown, now - pot, maxf(60.0, left * 7.0) * dt); if left < 1.0: shown = now - pot; fly = {}
	elif fly.is_empty(): shown = maxf(shown, now - pot)
	var best: float = ring.best.get("run_score", 0.0); if ring.kind == "run" and best > 2000.0 and now > best and not top: top = true; line("MOST POINTS EVER", 0.0, GOLD); ring.sounds.play("gain", 0.0)
func bank(ring: Node) -> void:
	step = 0; if pot < 60.0: shown += pot; pot = 0.0; rolled = 0.0; return
	fly = {p = pot, age = 0.0, there = false}; pot = 0.0; rolled = 0.0; ring.sounds.play("bank", clampf(-9.0 + fly.p * 0.003, -9.0, 1.0), 1.0, 0.0); ring.rumble(0.25, 0.25 if fly.p > 1500.0 else 0.0, 0.12)
# at: the upper left corner of all this. way: -1 = it hangs from the right edge.
func draw(h: Control, at: Vector2, counts: bool, way := 1.0) -> void:
	var y := at.y; var al := 0 if way > 0.0 else 2
	if counts:
		var c := ICE.lerp(GOLD, minf(1.0, flash * 1.4)); var s := big(shown); h.edge(s, Vector2(at.x, y), int(34 + 9 * flash), c, 0, 4); h.txt("PTS", Vector2(at.x + h.long(s, int(34 + 9 * flash), Kit.big()) + 9, y), 15, Color(ICE, 0.8))
		if pot >= 25.0:
			var hot := tone(mult); var x := at.x; var py := y + 50.0; if mult > 1: h.edge("x%d" % mult, Vector2(x, py), int(42 + 16 * minf(pop, 1.6)), hot, 0, 5); x += h.long("x%d" % mult, 42, Kit.big()) + 14.0
			h.edge("+" + big(rolled), Vector2(x, py), int(36 + 7 * minf(pop, 1.0)), hot, 0, 5); var q: Node = h.ring.race.way; h.draw_rect(Rect2(at.x, py + 9, 210, 4), Color(0, 0, 0, 0.45)); h.draw_rect(Rect2(at.x, py + 9, 210.0 * (clampf(q.chain_t / q.LAST, 0.0, 1.0) if q and q.chain > 1 else clampf(1.0 - quiet / 1.3, 0.0, 1.0)), 4), hot)
			if word.age < 1.5 and word.text != "": h.txt(word.text, Vector2(at.x + 222, py + 12), 17, Color(hot, clampf((1.5 - word.age) * 3.0, 0.0, 1.0)))
		elif not fly.is_empty() and fly.age < 0.36: var u := clampf(fly.age / 0.32, 0.0, 1.0); u *= u; h.edge("+" + big(fly.p), Vector2(at.x, lerpf(y + 50.0, y, u)), int(lerpf(42, 34, u)), Color(GOLD, 1.0 - u * 0.4), 0, 5)
		y += 88.0
	for i in lines.size():
		var l: Dictionary = lines[lines.size() - 1 - i]; var a := clampf(minf(l.age * 12.0, (2.0 - l.age) * 3.0), 0.0, 1.0); var in_: float = 1.0 - clampf(l.age * 7.0, 0.0, 1.0); var s: String = l.text + (" x%d" % l.n if l.n > 1 else "") + ("  +" + big(l.p) if l.p > 0.0 else ""); h.edge(s, Vector2(at.x - in_ * in_ * 90.0 * way, y + i * 27.0), 21 if i > 0 else 23, Color(l.c, a * (1.0 if i == 0 else 0.7)), al, 5, Kit.bold())
