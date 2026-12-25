extends Node3D
# LAST FERRY. The last night of the season on Halcyon Pier, 1962: the sea has taken the way back to the beach, and it sends
# people. Round after round of them. Tickets for every hit; tickets open doors, buy guns, wake the lights and the fortune
# teller's cards. drowned.gd is one of them, pier.gd is the place, this says who comes when and what everything costs.
const Drowned := preload("drowned.gd")
const Arsenal := preload("arsenal.gd")
const Gun_ := preload("gun.gd")
const Raid := preload("raid.gd")
const Kit := preload("kit.gd")
const SPARE := {rifle = 180, smg = 224, shotgun = 42, sniper = 35, pistol = 90}
const CARDS := {candle = {name = "THE CANDLE", cost = 500, text = "Burns once when you go down, and you stand up again", tone = Color("ffd27a")}, hare = {name = "THE HARE", cost = 1500, text = "Reloads and draws much faster", tone = Color("9fe8ff")}, oak = {name = "THE OAK", cost = 2000, text = "Takes twice as much", tone = Color("9be07a")}, twin = {name = "THE TWIN", cost = 2000, text = "Every gun fires faster and hits harder", tone = Color("ff8fb8")}, swallow = {name = "THE SWALLOW", cost = 1250, text = "Runs faster and hardly ever tires", tone = Color("b9a4ff")}}
const GILDED := {pistol = ["ROMAN CANDLE", "Every shot goes off like a rocket"], smg = ["QUEEN HORNET", "The sting jumps from one to the next"], shotgun = ["BIG TOP", "Sets fire to the front row"], rifle = ["KING TIDE", "Goes through all of them, 50 rounds"], sniper = ["LIGHTHOUSE", "One beam, the whole pier"]}
const PRIZES := {pockets = ["FULL POCKETS", "MAX", Color("7dff9a")], double = ["DOUBLE TICKETS", "x2", Color("ffd24a")], glass = ["GLASS BONES", "1", Color("ff6a5a")], lights = ["LIGHTS OUT", "0", Color("8fd0ff")], nails = ["FRESH BOARDS", "#", Color("ffb070")]}
const CLAW := 950; const GILD := 4500; const TRAP := 750; const FERRY := 5000; const FERRY_FROM := 10; const HOLD := 90.0
var ring: Node; var man: Node3D; var war: Node3D; var pier: Node3D; var fx: Node3D; var sounds: Node; var hud: Control
var on := false; var round_ := 0; var phase := "calm"; var t := 0.0; var clock := 0.0; var tickets := 0; var earned := 0; var kills := 0; var heads := 0; var knifed := 0; var to_come := 0; var next_ := 0.0; var tide := false; var dead_wait := 0.0; var won := false; var whole := {}
var foes: Array = []; var cards: Array = []; var gilded: Array = []; var candles := 0; var ask := {}; var held := 0.0; var pops: Array = []; var timers := {}; var prizes: Array = []; var due := 0; var dropped := 0; var mended := 0; var trap_rest := 0.0; var bosses := 0; var lit := {}
var claw := {}; var strike := {}; var ferry := {}; var said_ := {}; var organ := 0.0; var white := 0.0; var best_before := 0; var luck := RandomNumberGenerator.new(); var low := false; var shot_n := 0; var card_t := 9.0; var card_id := ""
func build(r: Node, p: Node3D) -> void:
	_me_shock.night = self; ring = r; man = r.man; war = r.war; pier = p; fx = r.fx; sounds = r.sounds; hud = r.hud; luck.randomize()
	for w: String in ["hand", "lad", "band", "dancer"]: for i in 5: someone(w, i)
	for i in 2: someone("diver", i)
func someone(w: String, i: int) -> Node3D:
	var d := Drowned.new(); add_child(d); var dyes: Array = {hand = [Color.WHITE, Color(0.80, 0.86, 0.72), Color(1.0, 0.82, 0.70)], lad = [Color.WHITE, Color(0.62, 0.76, 0.86), Color(0.92, 0.72, 0.58)], band = [Color.WHITE, Color(0.55, 0.70, 0.95), Color(0.62, 0.62, 0.62)], dancer = [Color.WHITE, Color(1.0, 0.72, 0.55), Color(0.86, 0.80, 1.05)]}.get(w, [Color.WHITE]); d.build(war, self, pier, w, dyes[i % dyes.size()]); foes.append(d); return d
# ---- the evening begins
func begin() -> void:
	on = true; round_ = 0; phase = "calm"; t = 4.0; clock = 0.0; tickets = 500; earned = 0; kills = 0; heads = 0; knifed = 0; to_come = 0; tide = false; dead_wait = 0.0; won = false; whole = {}; cards.clear(); gilded.clear(); candles = 0; ask = {}; held = 0.0; pops.clear(); timers.clear(); due = 1800; dropped = 0; mended = 0; trap_rest = 0.0; bosses = 0; claw = {state = "idle", uses = 0, limit = luck.randi_range(4, 7)}; strike = {t = 9.0}; ferry = {state = "far", t = 0.0}; said_ = {}; white = 0.0; card_t = 9.0; low = ring.set_.low; best_before = ring.set_.night_best; organ = 0.0
	for q: Dictionary in prizes: q.node.queue_free()
	prizes.clear(); for d: Node3D in foes: d.off()
	war.night(self); pier.shut_all(); pier.power(false); pier.tide = 0.0; pier.tide_to = 0.0; pier.sharp = 0.0; pier.ferry.visible = false; pier.put_claw(0); show_gun("")
	pier.targets.clear(); for d: Node3D in foes: pier.targets.append(d)
	plain_guns(); man.role = ""; man.gift = {}; man.tuned = {}; man.spare = SPARE.duplicate(); man.spare.pistol = 75; man.shots = 0; man.hits = 0; man.heads = 0; man.downs = 0; man.put(pier.home(), 0.0); man.arm("pistol", "pistol"); war.me.live = true; war.me.full = 100.0; war.me.hp = 100.0; war.me.safe = 1.0; war.me.healed = 9.0; ring.alive(true); tune()
func stop() -> void:
	if not on: return
	on = false; for d: Node3D in foes: d.off()
	for q: Dictionary in prizes: q.node.queue_free()
	prizes.clear(); pier.targets.clear(); plain_guns(); man.gift = {}; man.tuned = {}; man.spare = {}; man.role = ring.set_.role; man.slots = [ring.set_.one, ring.set_.two]; man.hand = 0; man.fill(); man.alone = false; for k: String in ["organ", "sea", "tide"]: sounds.keep(k, -80.0)
	war.close(); show_gun("")
func plain_guns() -> void:
	for g: String in man.view.guns: paint(man.view.guns[g].paint, false)
static func paint(m: ShaderMaterial, gold: bool) -> void:
	if gold: m.set_shader_parameter("paint", Color(0.72, 0.47, 0.12)); m.set_shader_parameter("plastic", Color(0.16, 0.05, 0.10)); m.set_shader_parameter("trim", Color(0.10, 0.42, 0.40))
	else: for k: String in ["paint", "plastic", "trim"]: m.set_shader_parameter(k, null)
func tune() -> void:      # what every gun is worth tonight
	man.tuned = {}; var twin := "twin" in cards
	for g: String in Arsenal.ORDER:
		var it: Dictionary = Arsenal.ALL[g].duplicate(true); if twin: it.rate = float(it.rate) * 1.30; it.damage = it.damage.map(func (x: float) -> float: return x * 1.35)
		if g in gilded:
			it.name = GILDED[g][0]; var k: float = {pistol = 1.5, smg = 1.9, shotgun = 2.1, rifle = 2.1, sniper = 3.0}[g]; it.damage = it.damage.map(func (x: float) -> float: return x * k); it.mag = {pistol = 15, smg = 45, shotgun = 10, rifle = 50, sniper = 8}[g]
			if g == "rifle": it.side = float(it.side) * 0.6
		man.tuned[g] = it
	man.gift = {}; if "hare" in cards: man.gift.load = 1.8; man.gift.draw = 1.5
	if "swallow" in cards: man.gift.run = 1.10; man.gift.wind = 3.0
	war.me.full = 200.0 if "oak" in cards else 100.0; war.me.hp = minf(war.me.hp, war.me.full)
func most(g: String) -> int: return SPARE[g] * (2 if g in gilded else 1)
# ---- what the fight asks of whoever tells the story
func heard(_where: Vector3, _loud: float) -> void: pass
func fell() -> void: dead_wait = 0.001; man.gift = {}; sounds.play("lost", -3.0, 1.0, 0.0)
func saved() -> bool:      # THE CANDLE
	if candles <= 0 or not on or not "candle" in cards: return false
	cards.erase("candle"); war.me.hp = war.me.full * 0.6; war.me.healed = 9.0; war.me.safe = 3.0; white = 1.0; sounds.play("candle", -1.0, 1.0, 0.0); hud.shout("THE CANDLE", "It has burned down. Get up"); ring.buzz(1.0, 1.0, 0.5)
	for d: Node3D in foes: if d.live and d.position.distance_to(man.position) < 6.5: var v: Vector3 = d.position - man.position; v.y = 0; d.shove(v.normalized() * 7.0)
	return true
func worth(d: Node3D, much: float, with: String) -> float: return maxf(much, d.hp + 1.0) if timers.has("glass") and not d.boss else much * (1.6 if with == "knife" else 1.0)
func force(d: Node3D) -> float: return 55.0 if d.boss else 34.0 if round_ < 12 else 42.0
func earn(n: int, where := "") -> void:
	if timers.has("double"): n *= 2
	tickets += n; earned += n; pops.append({n = n, age = 0.0, x = luck.randf_range(-34, 34), why = where}); if pops.size() > 7: pops.pop_front()
func hurt_(_d: Node3D, with: String) -> void: if with != "fire" and with != "chain": earn(10)
func fell_(d: Node3D, h: Dictionary, with: String) -> void:
	kills += 1; if h.head: heads += 1
	if with == "knife": knifed += 1
	earn({knife = 130, floor = 0, fire = 50, chain = 50, blast = 50, lights = 0}.get(with, 100 if h.head else 60) * (5 if d.boss else 1)); sounds.at("drown", d.position + Vector3(0, 1, 0), war.lens(), -5.0, 0.7 if d.boss else 1.0)
	var c: RefCounted = ring.cups; c.add("downs"); if c.add("drowned") >= 500: c.win("night_500")
	if d.boss: c.win("night_diver"); prize(d.position, "pockets")
	elif with != "lights" and d.state in ["hunt", "hit", "reel"] and dropped < 4 and (luck.randf() < 0.025 or earned >= due): due = earned + 2200 + round_ * 350; prize(d.position, "")
func burst_(at: Vector3, dir: Vector3) -> void:      # what is left of a head is mostly sea
	for i in 12: fx.puff(at + fx.r3(0.07), dir * luck.randf_range(0.5, 3.4) + fx.r3(1.7) + Vector3(0, 1.4, 0), luck.randf_range(0.3, 0.8), 0.016, 0.03, 2.0, Color(0.16, 0.30, 0.26) if i % 2 == 0 else Color(0.22, 0.03, 0.03), 9.8, 0.4)
	for i in 3: fx.puff(at, dir * 0.8 + fx.r3(0.5), 0.55, 0.09, 0.34, 0.0, Color(0.30, 0.44, 0.40, 0.5), 1.0, 3.0)
	sounds.at("pulp", at, war.lens(), 0.0)
func splash(at: Vector3) -> void:
	sounds.at("splash", at + Vector3(0, -1, 0), war.lens(), -4.0); if at.distance_to(man.position) > 30.0: return
	for i in 7: fx.puff(at + fx.r3(0.3) + Vector3(0, -0.3, 0), fx.r3(0.9) + Vector3(0, luck.randf_range(1.5, 3.4), 0), 0.8, 0.05, 0.16, 0.0, Color(0.55, 0.70, 0.70, 0.45), 6.0, 1.0)
func crack(q: Dictionary) -> void:
	var at: Vector3 = q.at + Vector3(0, 1.5, 0); sounds.at("crack", at, war.lens(), 1.0); for i in 6: fx.puff(at + fx.r3(0.4), -q.n * luck.randf_range(0.6, 2.4) + fx.r3(0.8), 0.6, 0.012, 0.008, 2.0, Color(0.42, 0.34, 0.25), 9.8, 0.4)
	fx.puff(at, -q.n * 0.6, 0.7, 0.10, 0.45, 0.0, Color(0.52, 0.46, 0.38, 0.35), 0.4, 3.0)
func say(d: Node3D, what: String) -> void: if d.position.distance_to(man.position) < (26.0 if what == "moan" else 14.0): sounds.at(("bell_deep" if what == "moan" else "claw") if d.boss else what, d.eyes(), war.lens(), 2.0 if d.boss else -3.0 if what == "moan" else -2.0, {hand = 0.86, lad = 1.06, band = 0.95, dancer = 1.34, diver = 0.8}[d.who])
# ---- rounds
func many(r: int) -> int: return int(5 + r * 2.1 + r * r * 0.10)
func tough(r: int) -> float: return 90.0 + 48.0 * (r - 1) if r < 10 else 522.0 * pow(1.10, r - 9)
func quick(r: int) -> float:
	var x := luck.randf(); var run_ := clampf((r - 3) * 0.16, 0.0, 0.85); var fast := clampf((r - 7) * 0.10, 0.0, 0.7); return 4.0 if x < fast else 3.0 if x < run_ else 2.0 if x < run_ + clampf((r - 1) * 0.18, 0.0, 0.6) else 1.0
func next_round() -> void:
	round_ += 1; phase = "up"; t = 0.0; dropped = 0; mended = 0; tide = round_ % 5 == 0; to_come = many(round_) if not tide else 10 + round_; next_ = 1.0 if not tide else 3.5; pier.tide_to = 1.0 if tide else 0.0; bosses = (1 if round_ < 15 else 2) if tide else 0
	if tide: hud.shout("HIGH TIDE", "Something heavy is coming up with it"); sounds.play("horn", -3.0, 0.62); sounds.keep("tide", -7.0)
	else: hud.shout("ROUND %d" % round_, "They are coming up the piles" if round_ == 1 else ""); sounds.play("round", -4.0, 1.0, 0.0)
	var c: RefCounted = ring.cups; if round_ >= 5: c.win("night_5")
	if round_ >= 10: c.win("night_10")
	if round_ >= 20: c.win("night_20")
	if "candle" in cards: candles = 1
func alive() -> int: return foes.filter(func (d: Node3D) -> bool: return d.live).size()
func send() -> void:      # one more. From where: rooms you have opened, near you, not all the same place
	var open_: Dictionary = pier.reached(); var l := []; var here: String = pier.zone_of(man.position)
	for q: Dictionary in pier.windows + pier.climbs:
		if not open_.has(q.zone): continue
		var d: float = q.at.distance_to(man.position); if q.zone != here and d > 34.0: continue
		if not q.has("boards") and d < 5.0: continue
		var s := d + luck.randf() * 22.0 + (0.0 if q.zone == here else 9.0) + 14.0 * exp(-(clock - float(lit.get(q.at, -99.0))) * 0.35); l.append([s, q])
	if l.is_empty(): for q: Dictionary in pier.windows: if open_.has(q.zone): l.append([q.at.distance_to(man.position), q])
	l.sort_custom(func (x: Array, y: Array) -> bool: return x[0] < y[0]); var where: Dictionary = l[0][1]; lit[where.at] = clock; var boss := bosses > 0 and to_come <= (6 if bosses == 2 else 4)
	var free_ := foes.filter(func (d: Node3D) -> bool: return d.state == "off" and d.boss == boss); if free_.is_empty(): next_ = 0.4; for d: Node3D in foes: if d.state == "dead": d.hush()
	if free_.is_empty(): return
	if boss: bosses -= 1
	var d: Node3D = free_[luck.randi() % free_.size()]; d.come(where, tough(round_) * (7.0 if boss else 0.8 if tide else 1.0), 1.0 if boss else maxf(3.0, quick(round_)) if tide else quick(round_)); to_come -= 1
func rounds(dt: float) -> void:
	t += dt if phase == "up" else 0.0
	if phase == "calm":
		t -= dt; if t <= 0.0: next_round()
		return
	next_ -= dt; var room := mini(4 + round_, 9 if low else 13)
	if next_ <= 0.0 and to_come > 0 and alive() < room: next_ = maxf(0.45, 2.5 * pow(0.92, round_)) * (0.6 if tide else 1.0); send()
	if ferry.state == "called": if to_come < 6: to_come += 6
	if to_come <= 0 and alive() == 0:
		phase = "calm"; t = 8.0; sounds.play("round_end", -4.0, 1.0, 0.0); if tide: tide = false; pier.tide_to = 0.0; prize(man.position + man.ahead() * 2.5, "pockets"); hud.shout("THE TIDE GOES OUT", "")
	for d: Node3D in foes:      # left behind: it goes back into the sea and comes up nearer
		if d.live and d.state == "hunt" and d.far_ > 42.0 and not d.boss: d.seen_t += dt; if d.seen_t > 6.0: d.off(); to_come += 1
	var lying := foes.filter(func (d: Node3D) -> bool: return d.state == "dead" and d.t < 7.4); if lying.size() > (4 if low else 7): lying.sort_custom(func (x: Node3D, y: Node3D) -> bool: return x.t > y.t); lying[0].hush()
# Two bodies never share a place.
func part(dt: float) -> void:
	var l := foes.filter(func (d: Node3D) -> bool: return d.live and d.state in ["hunt", "hit", "reel"])
	for i in l.size():
		var x: Node3D = l[i]
		for j in range(i + 1, l.size()):
			var y: Node3D = l[j]; var d := x.position - y.position; d.y = 0; var want := 0.70 if not (x.boss or y.boss) else 0.86; var gap := want - d.length(); if gap <= 0.0: continue
			var out := d.normalized() if d.length() > 0.01 else Vector3(cos(i * 2.4), 0, sin(i * 2.4)); var far := minf(gap * 0.5, 3.0 * dt); x.move_by(out * far, dt, true); y.move_by(-out * far, dt, true)
		var me: Vector3 = x.position - man.position; me.y = 0; var close_ := (0.86 if not x.boss else 1.0) - me.length(); if close_ > 0.0 and absf(x.position.y - man.position.y) < 1.4 and war.me.live: x.move_by((me.normalized() if me.length() > 0.01 else -man.ahead()) * minf(close_, 4.0 * dt), dt, true)
# ---- what a gilded gun does beyond the hole it makes
func shot_at(e: Dictionary) -> void:
	var g: String = man.id(); if not g in gilded or e.get("bash", false) or not e.get("live", false): return
	var d: Node3D = e.target; var dir: Vector3 = (e.at - man.cam.global_position).normalized()
	match g:
		"pistol": blast(e.at - dir * 0.2, 2.6, 130.0 + round_ * 18.0)
		"smg":
			shot_n += 1; if shot_n % 3 != 0: return
			var from: Vector3 = d.middle(); var near_ := others(d, from, 4.2); for k in mini(2, near_.size()): var o: Node3D = near_[k]; spark(from, o.middle()); o.hit(70.0 + round_ * 9.0, {spot = "body", with = "chain", normal = Vector3.UP}, (o.middle() - from).normalized()); from = o.middle()
		"shotgun": if e.far < 9.0 and d.live: d.burning = 3.0; d.shove(dir.slide(Vector3.UP).normalized() * 6.0)
		"rifle", "sniper":
			var wall: float = pier.trace(e.at, dir, 90.0, true).d; if g == "sniper": spark(man.cam.global_position + dir * 1.5 - Vector3(0, 0.12, 0), e.at + dir * wall, Color(1.0, 0.94, 0.66), 5)
			for o: Node3D in foes:
				if o == d or not o.live: continue
				var h: Dictionary = o.ray(e.at, dir, wall); if h.is_empty(): continue
				fx.struck(h, dir); o.hit(e.damage / (3.0 if e.head else 1.0) * (2.2 if h.head else 0.85), h, dir)
func others(d: Node3D, at: Vector3, far: float) -> Array: var l := foes.filter(func (o: Node3D) -> bool: return o != d and o.live and o.middle().distance_to(at) < far); l.sort_custom(func (x: Node3D, y: Node3D) -> bool: return x.middle().distance_to(at) < y.middle().distance_to(at)); return l
func spark(a: Vector3, b: Vector3, tone := Color(0.55, 0.92, 1.0), n := 7) -> void:
	var p := a; for i in n: var q: Vector3 = a.lerp(b, float(i + 1) / n) + (fx.r3(0.16) if i < n - 1 and n > 5 else Vector3.ZERO); var v: Vector3 = q - p; fx.puff(p, v / 0.10, 0.10, 0.016, 0.010, 1.0, tone, 0.0, 0.0, maxf(1.0, v.length() * 26.0)); p = q
	fx.puff(b, Vector3.ZERO, 0.12, 0.10, 0.26, 3.0, tone, 0.0, 0.0); sounds.at("zap", b, war.lens(), -5.0)
func blast(at: Vector3, wide: float, much: float) -> void:
	fx.puff(at, Vector3.ZERO, 0.12, 0.7, 1.5, 3.0, Color(1.0, 0.78, 0.42, 1.0)); for i in 5: fx.puff(at + fx.r3(0.2), fx.r3(1.8) + Vector3(0, 1.4, 0), luck.randf_range(0.3, 0.6), 0.18, luck.randf_range(0.5, 0.9), 4.0, Color.WHITE, -1.2, 2.4)
	for i in 8: fx.puff(at, fx.r3(5.0) + Vector3(0, 2.0, 0), 0.7, 0.016, 0.010, 1.0, [Color(1.0, 0.5, 0.3), Color(0.5, 1.0, 0.7), Color(1.0, 0.85, 0.4)][i % 3], 6.0, 0.8, 4.0)
	sounds.at("pop", at, war.lens(), 1.0); for o: Node3D in others(null, at, wide): var v: Vector3 = o.middle() - at; o.hit(much * (1.0 - 0.6 * v.length() / wide), {spot = "body", with = "blast", normal = Vector3.UP}, (v.normalized() + Vector3(0, 0.5, 0)).normalized())
# ---- prizes left where one fell
func prize(at: Vector3, what: String) -> void:
	if what == "": var l := PRIZES.keys(); what = l[luck.randi() % l.size()]; if what == "nails" and not pier.windows.any(func (q: Dictionary) -> bool: return q.left < 5): what = "double"
	dropped += 1; var q: Array = PRIZES[what]; var n := Node3D.new(); add_child(n); n.position = pier.near(at) * Vector3(1, 0, 1) + Vector3(0, 1.0, 0); var g: MeshInstance3D = Raid.glow(q[2], 1.1, 0.95); n.add_child(g)
	for s in 2: var l := Label3D.new(); l.text = q[1]; l.font = Kit.big(); l.font_size = 120; l.pixel_size = 0.0036; l.modulate = q[2].lerp(Color.WHITE, 0.5); l.outline_modulate = q[2] * 0.6; l.outline_size = 22; l.rotation.y = PI * s; l.double_sided = false; n.add_child(l)
	prizes.append({node = n, what = what, t = 0.0}); sounds.at("prize", n.position, war.lens(), 2.0)
func take(what: String) -> void:
	hud.shout(PRIZES[what][0], {pockets = "Every gun is full", double = "Everything pays twice, half a minute", glass = "One hit is enough, half a minute", lights = "", nails = "Every window is boarded up again"}[what]); sounds.play("prize_take", -2.0, 1.0, 0.0); ring.cups.one_of("prizes", what); if ring.cups.one_of("prizes", what) >= 5: ring.cups.win("night_prizes")
	match what:
		"pockets": for g: String in Arsenal.ORDER: man.spare[g] = most(g)
		"double", "glass": timers[what] = 30.0
		"nails": earn(200); for q: Dictionary in pier.windows: while pier.board_on(q): pass
		"lights":
			white = 0.8; earn(400); for d: Node3D in foes: if d.live and not d.boss and d.state != "rise": kills += 1; d.char_(); d.die((d.position - man.position).normalized(), "body", 60.0, "lights")
	if what == "pockets": for g: String in man.slots: man.ammo[g] = int(man.tuned[g].mag)
# ---- what can be had where you stand: {text, cost, go, hold}
func card_of(s: Dictionary) -> Dictionary: return CARDS[s.id]
func offers() -> Dictionary:
	var best := {}; var score := 0.95; var me: Vector3 = man.position; var f: Vector3 = man.ahead()
	for q: Dictionary in pier.windows:
		if q.left >= pier.BOARDS: continue
		var p: Vector3 = q.at - q.n * 0.95; var d := Vector2(p.x - me.x, p.z - me.z).length(); if d < 1.15 and f.dot(q.n) > 0.35: return {text = "HOLD  BOARD IT UP", cost = 0, hold = 0.62, go = mend.bind(q), key = q.at}
	if claw.state == "up" and _near(CLAW_AT(), f): return {text = "TAKE THE " + (GILDED[claw.gun][0] if claw.gold else Arsenal.ALL[claw.gun].name), cost = 0, go = claw_take, key = "claw"}
	for s: Dictionary in pier.stands:
		var to: Vector3 = s.at - me; to.y = 0.0; var d := to.length(); if d > (2.4 if s.kind == "gate" else 1.45): continue
		var look: Vector3 = s.aim - me; look.y = 0.0; var w := f.angle_to(look) if look.length() > 0.2 else 0.0; if w > 0.9: continue
		var k := d * 0.3 + w * 0.5; if k > score: continue
		var o := offer(s); if o.is_empty(): continue
		score = k; best = o; o.key = s.kind + s.id
	return best
func CLAW_AT() -> Vector3: return pier.CLAWS[pier.claw_at]
func _near(p: Vector3, f: Vector3) -> bool: var d: Vector3 = p - man.position; d.y = 0; return d.length() < 2.3 and f.angle_to(d) < 0.8
func offer(s: Dictionary) -> Dictionary:
	match s.kind:
		"gun":
			var g: String = s.id; if g in man.slots: var c: int = (int(s.cost) / 2) if not g in gilded else 2500; return {text = "%s  FULL" % man.tuned[g].name, cost = -1} if man.spare[g] >= most(g) else {text = "ROUNDS FOR THE " + man.tuned[g].name, cost = c, go = func () -> void: man.spare[g] = most(g); sounds.play("mag_in", -2.0)}
			return {text = "THE " + Arsenal.ALL[g].name, cost = int(s.cost), go = func () -> void: get_gun(g, false)}
		"gate": var i := int(s.id); return {} if pier.gates[i].open else {text = "OPEN THE WAY TO " + pier.NAMES_[pier.gates[i].b if pier.reached().has(pier.gates[i].a) else pier.gates[i].a], cost = int(s.cost), go = func () -> void: pier.open_gate(i); sounds.play("gate", -1.0); opened()}
		"switch": return {} if pier.on else {text = "THROW THE SWITCH", cost = 0, go = power}
		"card":
			var c: Dictionary = CARDS[s.id]; if s.id in cards: return {text = c.name + "  IS YOURS", cost = -1}
			if s.id != "candle" and not pier.on: return {text = "THE FORTUNE TELLER IS DARK. NO POWER", cost = -1}
			return {text = c.name + "   " + c.text, cost = c.cost, go = card.bind(s.id)}
		"claw":
			if int(s.id) != pier.claw_at: return {}
			return {text = "THE CLAW   Any gun there is, if it holds on to one", cost = CLAW, go = claw_go} if claw.state == "idle" else {}
		"striker":
			if not pier.on: return {text = "THE HIGH STRIKER   No power", cost = -1}
			var g: String = man.id(); if strike.t < 4.0: return {}
			return {text = "%s   Nothing left to ring for" % GILDED[g][0], cost = -1} if g in gilded else {text = "RING THE BELL FOR THE %s   %s" % [Arsenal.ALL[g].name, GILDED[g][1]], cost = GILD, go = gild}
		"trap": return {text = "LIVE FLOOR   No power", cost = -1} if not pier.on else {text = "THE FLOOR IS COOLING", cost = -1} if trap_rest > 0.0 else {text = "LIVE FLOOR   Twenty seconds, and stay off it", cost = TRAP, go = trap}
		"bell": return {text = "THE FERRY BELL   No power, no lighthouse, no ferry", cost = -1} if not pier.on else {text = "THE FERRY BELL   Nobody sails before round %d" % FERRY_FROM, cost = -1} if round_ < FERRY_FROM else {text = "RING FOR THE LAST FERRY   Then hold the pier head", cost = FERRY, go = call_ferry} if ferry.state == "far" else {}
	return {}
func use(dt: float, wish: Dictionary) -> void:
	ask = offers() if war.me.live and man.climb.is_empty() else {}; man.alone = not ask.is_empty() and ask.cost >= 0
	if ask.is_empty() or ask.cost < 0: held = 0.0; return
	if ask.has("hold"):
		if wish.reload and man.view.clip in ["", "inspect", "draw"]: held += dt * (1.6 if "hare" in cards else 1.0); if held > ask.hold: held = 0.0; ask.go.call()
		elif not wish.reload: held = 0.0
		return
	if not wish.reloaded: return
	if tickets < ask.cost: sounds.play("bad", -8.0, 1.0, 0.0); hud.tell("%d MORE TICKETS" % (ask.cost - tickets), hud.BAD, 30); return
	tickets -= ask.cost; if ask.cost > 0: sounds.play("coins", -4.0); pops.append({n = -ask.cost, age = 0.0, x = 0.0, why = ""})
	ask.go.call()
func opened() -> void: if pier.reached().size() >= 5: ring.cups.win("night_doors")
func mend(q: Dictionary) -> void: if pier.board_on(q): sounds.play("nail", -3.0); ring.buzz(0.2, 0.3, 0.08); if mended < 8: mended += 1; earn(10)
func get_gun(g: String, gold: bool) -> void:
	var out: String = man.id(); if gold and not g in gilded: gilded.append(g)
	if man.slots[0] == man.slots[1]: man.slots[1 - man.hand] = g; man.hand = 1 - man.hand; man.ammo[g] = int(Arsenal.ALL[g].mag); man.view.take(g); man.view.empty = false; man.view.play("draw", man._draw()); man.cycle_in = -1.0; man.ads = 0.0
	elif not g in man.slots: gilded.erase(out); if man.view.guns.has(out): paint(man.view.guns[out].paint, false)
	if not g in man.slots: man.give(g)
	elif man.id() != g: man.swap(man.slots.find(g))
	tune(); man.spare[g] = most(g); man.ammo[g] = int(man.tuned[g].mag); if g in gilded: paint(man.view.ready_gun(g).paint, true)
	sounds.play("draw", -4.0); hud.tell(man.tuned[g].name, hud.HOT, 36); if g in gilded: ring.cups.win("night_gold")
func power() -> void:
	pier.power(true); sounds.play("lever", 0.0); sounds.soon(0.5, "power", -1.0); hud.shout("LET THERE BE LIGHT", "The cards are awake. So is the high striker"); organ = 0.001; ring.cups.win("night_power"); ring.buzz(0.7, 0.9, 0.4)
func card(id: String) -> void:
	cards.append(id); card_id = id; card_t = 0.0; sounds.play("card", -2.0, 1.0, 0.0); if id == "candle": candles = 1
	tune(); if id == "oak": war.me.hp = war.me.full
	if cards.size() >= 5: ring.cups.win("night_cards")
	if man.view.clip == "": man.view.play("inspect")
func trap() -> void: pier.sharp = 20.0; trap_rest = 50.0; sounds.play("lever", -3.0); sounds.play("power", -8.0, 1.3)
func gild() -> void: strike = {t = 0.0, gun = man.id(), done = false}; sounds.play("butt", 0.0, 0.7); sounds.soon(0.1, "riser", -8.0, 2.2)
# ---- THE CLAW
func show_gun(g: String, gold := false) -> void:
	var o: Node3D = claw.get("node") if claw.has("node") else null; if o: o.queue_free(); claw.erase("node")
	if g == "": return
	var n := Gun_.new(); pier.grab_.add_child(n); n.build(g); n.position = Vector3(0, -0.36, 0); n.rotation = Vector3(0, PI / 2, 0); if gold: paint(n.paint, true)
	for v: Node in n.find_children("*", "GeometryInstance3D", true, false): v.layers = 1
	claw.node = n
func claw_go() -> void: claw.uses += 1; claw.state = "roll"; claw.t = 0.0; claw.last = -1; claw.gun = ""; claw.gold = false; sounds.play("motor", -4.0, 1.2); sounds.play("claw_song", -6.0, 1.0, 0.0)
func claw_take() -> void: var g: String = claw.gun; var gold: bool = claw.gold; show_gun(""); claw.state = "rest"; claw.t = 0.0; get_gun(g, gold); if ring.cups.one_of("claw", g) >= 4: ring.cups.win("night_claw")
func claws(dt: float) -> void:
	if claw.state == "idle": pier.grab_.position = Vector3(0.10 * sin(clock * 0.7), 1.84, 0.08 * cos(clock * 0.53)); return
	claw.t += dt; var u: float = claw.t; var y := 1.84
	match claw.state:
		"roll":
			y = 1.84 - 0.62 * smoothstep(0.0, 1.1, u) + 0.62 * smoothstep(1.5, 3.2, u); pier.grab_.rotation.y = u * 1.5
			if u > 1.2: var i := int((1.0 - exp(-(u - 1.2) * 0.9)) * 15.0); if i != claw.last and u < 3.1: claw.last = i; show_gun(Arsenal.ORDER[i % 5]); sounds.at("tick", CLAW_AT() + Vector3(0, 1.4, 0), war.lens(), 0.0)
			if u > 3.2:
				if claw.uses >= claw.limit: claw.state = "empty"; claw.t = 0.0; show_gun(""); tickets += CLAW; hud.shout("IT LET GO", "Your tickets are back. The machine moves on"); sounds.play("lost", -8.0, 1.5, 0.0)
				else: var l := Arsenal.ORDER.filter(func (g: String) -> bool: return not g in man.slots); claw.gun = l[luck.randi() % l.size()]; claw.gold = luck.randf() < 0.16; claw.state = "up"; claw.t = 0.0; show_gun(claw.gun, claw.gold); sounds.play("prize", -6.0, 1.3)
		"up": y = 1.84 - 0.10 * smoothstep(7.0, 11.0, u); pier.grab_.rotation.y += dt * 0.6; if u > 11.0: claw.state = "rest"; claw.t = 0.0; show_gun("")
		"rest": if u > 1.6: claw.state = "idle"
		"empty": if u > 2.5: pier.put_claw(moved()); claw.state = "idle"; claw.uses = 0; claw.limit = luck.randi_range(4, 7)
	pier.grab_.position = Vector3(0, y, 0)
func moved() -> int: return (pier.claw_at + luck.randi_range(1, 3)) % 4
# ---- THE LAST FERRY
func call_ferry() -> void: ferry = {state = "called", t = 0.0}; pier.ferry.visible = true; sounds.play("bell", 0.0, 1.0, 0.0); sounds.soon(0.8, "bell", -1.0); sounds.soon(1.6, "bell", -2.0); sounds.soon(4.0, "horn", -10.0, 0.7); hud.shout("SHE HAS SEEN THE LIGHT", "Ninety seconds. Hold the pier head"); to_come += 14; phase = "up"
func sail(dt: float) -> void:
	if ferry.state == "far": return
	ferry.t += dt; var u: float = clampf(ferry.t / HOLD, 0.0, 1.0); var a := Vector3(20.5, 0, -205); var b := Vector3(20.5, 0, -70); pier.ferry.position.x = b.x + 9.0 * (1.0 - smoothstep(0.55, 1.0, u)); pier.ferry.position.z = lerpf(a.z, b.z, 1.0 - pow(1.0 - u, 1.7)); pier.ferry.rotation.y = -0.12 * (1.0 - u)
	if ferry.state == "called" and ferry.t >= HOLD: ferry.state = "here"; hud.shout("THE LAST FERRY", "Right side of the pier head. GO"); sounds.play("horn", -1.0, 0.75)
	if ferry.state == "here" and war.me.live and man.position.distance_to(Vector3(16.2, man.position.y, -70.0)) < 1.7: ferry.state = "gone"; won = true; ring.cups.win("night_ferry"); over()
# ---- one picture
func step(dt: float, wish: Dictionary) -> void:
	clock += dt; card_t += dt; white = maxf(0.0, white - dt * 0.9); trap_rest = maxf(0.0, trap_rest - dt); for q: Dictionary in pops: q.age += dt
	pops = pops.filter(func (q: Dictionary) -> bool: return q.age < 1.1); for k: String in timers.keys(): timers[k] -= dt; if timers[k] <= 0.0: timers.erase(k); sounds.play("prize_end", -8.0, 1.0, 0.0)
	if organ > 0.0: organ += dt; sounds.keep("organ", (-13.0 if phase == "calm" else -19.0) - (6.0 if tide else 0.0) + 8.0 * exp(-man.position.distance_to(pier.ROUND) * 0.10))
	sounds.keep("sea", -16.0); if not tide: sounds.keep("tide", -80.0)
	if war.me.live: use(dt, wish)
	else: ask = {}; dead_wait += dt; if dead_wait > 4.2: over(); return
	rounds(dt); for d: Node3D in foes: d.step(dt)
	part(dt); claws(dt); sail(dt)
	if strike.t < 9.0:
		strike.t += dt; var u: float = strike.t; pier.puck.position.y = 0.95 + 4.05 * (1.0 - pow(1.0 - clampf(u / 0.75, 0, 1), 2.4)) if u < 1.1 else maxf(0.95, 5.0 - 4.9 * pow(u - 1.1, 2.0)); if u > 0.72 and not strike.get("done", true): strike.done = true; rung()
	if pier.sharp > 0.0 and int(clock * 5.0) != int((clock - dt) * 5.0): shock()
	for q: Dictionary in prizes: q.t += dt; q.node.rotation.y += dt * 1.9; q.node.position.y = 1.0 + 0.09 * sin(clock * 2.6); q.node.visible = q.t < 18.0 or fmod(q.t, 0.4) < 0.24
	for q: Dictionary in prizes.duplicate():
		var got: bool = war.me.live and Vector2(q.node.position.x - man.position.x, q.node.position.z - man.position.z).length() < 1.15; if not got and q.t < 25.0: continue
		prizes.erase(q); q.node.queue_free(); if got: take(q.what)
func rung() -> void:
	var g: String = strike.gun; sounds.play("bell", 1.0, 1.25, 0.0); sounds.soon(0.2, "coins", -6.0); gilded.append(g); tune(); man.spare[g] = most(g); man.ammo[g] = int(man.tuned[g].mag); paint(man.view.ready_gun(g).paint, true); hud.shout(GILDED[g][0], GILDED[g][1]); ring.cups.win("night_gold"); ring.buzz(0.8, 0.6, 0.3); if man.id() == g and man.view.clip == "": man.view.play("inspect")
	var top: Vector3 = pier.puck.global_position; for i in 24: fx.puff(top, fx.r3(3.4) + Vector3(0, 2.0, 0), 1.1, 0.02, 0.012, 1.0, [Color(1, 0.8, 0.3), Color(1, 0.4, 0.5), Color(0.4, 1, 0.8)][i % 3], 5.0, 0.7, 3.0)
func on_floor(p: Vector3) -> bool: return p.x > 3.8 and p.x < 13.2 and p.z < -28.4 and p.z > -49.0
func shock() -> void:
	for d: Node3D in foes:
		if not d.live or not on_floor(d.position) or not d.state in ["hunt", "hit", "reel"]: continue
		spark(d.position + Vector3(0, 0.05, 0), d.middle())
		if d.boss: d.hp = maxf(1.0, d.hp - d.full * 0.05)
		else: kills += 1; d.char_(); d.die(Vector3.UP * 0.3 + fx.r3(0.4), "body", 40.0, "floor")
	if war.me.live and on_floor(man.position) and man.is_on_floor(): war.wound(18.0, _me_shock, Vector3.UP, "body", "floor", 0.0)
class Shock:
	var night: Node; var live := false
	func feet() -> Vector3: return night.man.position + Vector3(0, 0, 0.1)
	func chest() -> Vector3: return feet()
var _me_shock := Shock.new()
func over() -> void:
	if not whole.is_empty(): return
	whole = {round = round_, kills = kills, heads = heads, knifed = knifed, tickets = earned, time = clock, shots = man.shots, hits = man.hits, won = won, best = round_ > best_before}; var s: Dictionary = ring.set_; s.night_best = maxi(s.night_best, round_); s.night_kills = maxi(s.night_kills, kills); if won: s.night_sailed = true
	ring.night_over()
