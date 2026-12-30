extends SceneTree
# The rules of the fight, without a picture:   godot --headless --path COPY -s check_brutal.gd [-- part ...]
# Parts: same moves combos corner clash sides meter throw ko guard long pads. Every line begins with ok or FAIL.
const Sim := preload("res://sim.gd")
const F := preload("res://fighter.gd")
const Brain := preload("res://brain.gd")
const Combo := preload("res://combo.gd")
const PARTS := ["same", "moves", "trials", "combos", "corner", "clash", "sides", "meter", "throw", "ko", "guard", "bounce", "outbreak", "auto", "mirror", "advantage", "brain", "long", "time"]
var bad := 0
var dice := RandomNumberGenerator.new()

func _initialize() -> void:
	var want := OS.get_cmdline_user_args()
	for part: String in PARTS if want.is_empty() else Array(want):
		dice.seed = 7; call("part_" + part)
	print("PASS" if bad == 0 else "FAIL %d checks" % bad); quit(1 if bad else 0)
func ok(good: bool, what: String) -> void:
	if not good: bad += 1
	print(("ok   " if good else "FAIL ") + what)

# ---- helpers ----
func fight(a := "ninja", b := "thunder", gap := 1500, at := 0, seed_ := 1) -> Sim:
	var s := Sim.new(); s.setup(a, b, seed_, {endless = true})
	while s.phase != "fight": s.step(0, 0)
	s.p[0].x = at - gap / 2; s.p[1].x = at + gap / 2; s.p[0].meter = 5000; s.p[1].meter = 5000; return s
func wait(s: Sim, n: int, l := 0, r := 0) -> Array:
	var got := []
	for i in n: s.step(l, r); got.append_array(s.events)
	return got
func press(s: Sim, l: int, n := 40, r := 0) -> Array:          # a short press, then hands off
	var got := wait(s, 2, l, r); got.append_array(wait(s, n, 0, r)); return got
func kinds(got: Array, kind: String) -> Array: return got.filter(func(e: Dictionary) -> bool: return e.kind == kind)
func keys_for(s: Sim, side: int, id: String) -> int: return Combo.keys(s.p[side], id)
func random_hands(n: int) -> int:
	var b := 0
	if dice.randi() % 3: b |= [0, 1, 2, 4, 8, 5, 6, 9, 10][dice.randi() % 9]
	for i in 6: if dice.randi() % (8 if i < 5 else 200) == 0: b |= 16 << i
	return b
func sane(s: Sim) -> String:
	for f in s.p:
		if f.x < -8000 or f.x > 8000: return "outside: x %d" % f.x
		if f.y < 0 or f.y > 12000: return "height %d" % f.y
		if f.air == (f.y == 0) and not f.held and f.state != "move": return "air %s y %d in %s" % [f.air, f.y, f.state]
		if f.hp < 0 or f.hp > f.d.health or f.meter < 0 or f.meter > 5000: return "hp %d meter %d" % [f.hp, f.meter]
		if f.frame > 1200 and not f.state in ["idle", "crouch", "walk", "back", "down", "win", "tired"]: return "stuck in %s %s" % [f.state, f.move]
	return ""

# ---- parts ----
func part_same() -> void:
	var hands := range(6000).map(func(_i: int) -> Array: return [random_hands(0), random_hands(0)]); var sums := [[], []]
	for turn in 2:
		var s := Sim.new(); s.setup("ninja", "thunder", 5)
		for i in hands.size(): s.step(hands[i][0], hands[i][1]); if i % 100 == 0: sums[turn].append(s.check())
	ok(sums[0] == sums[1], "same presses, same fight (6000 ticks, %d sums)" % sums[0].size())
	var a := Sim.new(); a.setup("thunder", "ninja", 9); var wrong := 0; var tries := 0
	for i in 4000:
		a.step(hands[i][0], hands[i][1])
		if i % 40 == 0:
			var here := a.keep(); var next := []
			for k in 15: a.step(hands[(i + k * 7) % 6000][0], hands[(i + k * 3) % 6000][1]); next.append(a.check())
			var end := a.keep(); var log := a.events.duplicate(true); a.back(here)
			for k in 15: a.step(hands[(i + k * 7) % 6000][0], hands[(i + k * 3) % 6000][1]); if next[k] != a.check(): wrong += 1
			if str(log) != str(a.events): wrong += 1
			var other := Sim.new(); other.setup("thunder", "ninja", 1); other.back(end); if other.check() != next[14]: wrong += 1
			a.back(here); tries += 1
	ok(wrong == 0, "put back and played again: the same, %d times 15 ticks (%d differ)" % [tries, wrong])
	var floats := []
	var look := func(v: Variant, me: Callable) -> void:
		if v is float: floats.append(v)
		if v is Array: for q: Variant in v: me.call(q, me)
		if v is Dictionary: for q: Variant in v.values(): me.call(q, me)
	look.call(a.keep(), look); ok(floats.is_empty(), "only whole numbers in the state")

func part_moves() -> void:
	for id: String in ["thunder", "ninja"]:
		var broken := []; var never := []
		for mv: String in Sim.file(id).moves:
			var m: Dictionary = Sim.file(id).moves[mv]
			if m.kind == "follow": continue
			for where: String in m.state:
				var s := fight(id, "thunder", 3000); var f := s.p[0]
				if where == "crouch": wait(s, 3, Sim.DOWN)
				if where == "air": wait(s, 2, Sim.UP); wait(s, 12)
				var keys := keys_for(s, 0, mv) | (Sim.DOWN if where == "crouch" and m.input.dir in ["any", "neutral"] else 0)
				if where == "crouch" and m.input.dir != "down": continue          # down and S is another move
				var got := press(s, keys, 1); var began := got.any(func(e: Dictionary) -> bool: return e.kind == "move" and e.move == mv)
				if not began: never.append(mv + " " + where); continue
				var n := 0
				while not (f.able() and not f.air) and n < 700: s.step(0, 0); n += 1
				if n >= 700: broken.append(mv + " " + where)
		ok(never.is_empty(), id + ": every move starts with its buttons " + str(never)); ok(broken.is_empty(), id + ": every move ends " + str(broken))
		var dead := []
		for mv: String in Sim.file(id).moves:          # does it hit somebody who stands near?
			var m: Dictionary = Sim.file(id).moves[mv]
			if m.kind == "follow": continue
			var hit := false
			for gap: int in [900, 1100, 1400, 1800, 2600]:
				var s := fight(id, "ninja", gap); var f := s.p[0]
				if m.state == ["air"]: wait(s, 2, Sim.UP); wait(s, 20 + gap / 90)
				if mv == "sp_u" and id == "thunder": wait(s, 2, 0, Sim.UP); wait(s, 14)
				if m.kind == "throw" or mv == "super2": gap = 900
				if press(s, keys_for(s, 0, mv), 130).any(func(e: Dictionary) -> bool: return e.kind == "hit" and e.who == 1): hit = true
			if not hit and mv != "sp_b" or not hit and id == "thunder": dead.append(mv)
		ok(dead.is_empty(), id + ": every attack can hit " + str(dead))

func part_trials() -> void:          # the stored combos, pressed button by button
	for id: String in ["thunder", "ninja"]:
		for c: Dictionary in Sim.file(id).combos:
			var s := fight(id, c.against, c.distance, -3000 + c.distance / 2); s.p[0].auto = c.auto > 0; var play := Combo.new(); play.start(c.steps); var hits := 0; var damage := 0; var list := []; var ended := false
			for i in 1500:
				var b := play.read(s, 0) if not c.auto else (Sim.L if i % 4 < 2 else 0) | (Sim.RIGHT if s.p[0].state == "idle" and s.p[1].combo > 0 and false else 0)
				s.step(b, 0)
				for e in s.events:
					if e.kind == "hit" and e.who == 1: hits = e.combo; damage = e.total; list.append("%s/%d" % [e.move, s.p[1].strain])
					if e.kind == "combo_end": ended = true
				if ended: break
			ok(ended and (hits == c.hits and absi(damage - c.damage) <= 2 or c.auto and hits >= c.hits), "%s %s: %d hits %d damage, stored %d hits %d damage" % [id, c.id, hits, damage, c.hits, c.damage])
			if hits != c.hits: print("     ", " ".join(list), " | step ", play.at, " of ", c.steps.size())

# Plays one combo by the rules of the game: at every tick somebody presses one of the moves. Returns the hits, damage and length.
func combo(att: String, vic: String, gap: int, at: int, pick: Callable) -> Dictionary:
	var s := fight(att, vic, gap, at); var f := s.p[0]; var v := s.p[1]; v.hp = 1000000; var best := {hits = 0, damage = 0, ticks = 0, list = []}; var list := []; var began := -1; var up := 0
	for i in 1500:
		var bits := 0
		if up > 0: up -= 1; bits = Sim.UP
		elif f.stop == 0 and (f.able() or f.state in ["move", "dash", "airdash"]):
			var act: String = pick.call(s)
			if act == "jump" or act == "super_jump": bits = Sim.UP; up = 1
			elif act in ["dash", "air_dash"]: bits = Sim.D; f.age.fill(99); f.old = 0
			elif act == "walk": bits = Sim.RIGHT if v.x > f.x else Sim.LEFT
			elif act != "": bits = keys_for(s, 0, act); f.age.fill(99); f.old = 0
		s.step(bits, 0)
		for e in s.events:
			if e.kind == "move" and e.who == 0: list.append(e.move)
			if e.kind == "hit" and e.who == 1:
				if began < 0: began = i
				if e.combo > best.hits: best = {hits = e.combo, damage = v.combo_damage, ticks = i - began, list = list.duplicate()}
			if e.kind == "combo_end" and e.who == 1: return best
		if i > 90 and began < 0: return best
	best.endless = true; return best
func part_combos() -> void:
	var tops := {}
	for pair: Array in [["ninja", "thunder"], ["ninja", "ninja"], ["thunder", "ninja"], ["thunder", "thunder"]]:
		var longest := {hits = 0, damage = 0, ticks = 0, list = []}; var hardest := longest; var slowest := longest; var endless := 0; var n := 0; var t0 := Time.get_ticks_msec()
		var ids: Array = Sim.file(pair[0]).moves.keys().filter(func(k: String) -> bool: return Sim.file(pair[0]).moves[k].kind != "follow"); ids.append_array(["jump", "super_jump", "air_dash", "dash"])
		while Time.get_ticks_msec() - t0 < 11000:
			n += 1; var lazy := dice.randi() % 5; var love: String = ids[dice.randi() % ids.size()]; var chain := []; var supers := dice.randi() % 3
			for k in 1 + dice.randi() % 4: chain.append(ids[dice.randi() % ids.size()])
			var step_ := [0]; var greedy := n % 2 == 0
			var pick := func(s: Sim) -> String:
				var f := s.p[0]
				if f.state == "move" and not f.touched and f.frame < 60 and f.move != "sp_b": return ""
				if lazy > 0 and dice.randi() % (lazy * 2) != 0: return ""
				if greedy:          # the same loop over and over, whatever still connects
					var c: String = chain[step_[0] % chain.size()]
					if s.may(f, c) and (supers > 0 or not c.begins_with("super")): step_[0] += 1; return c
					if f.able() and dice.randi() % 4 == 0: return "walk"
				if s.may(f, love) and dice.randi() % 3 == 0: return love
				var can := ids.filter(func(c: String) -> bool: return s.may(f, c) and (supers > 1 or not c.begins_with("super")))
				return "" if can.is_empty() else can[dice.randi() % can.size()]
			var got := combo(pair[0], pair[1], 900 + dice.randi() % 900, 0 if n % 3 else 7000, pick)
			if got.has("endless"): endless += 1; print("     endless: ", got.list.slice(0, 40))
			if got.hits > longest.hits: longest = got
			if got.damage > hardest.damage: hardest = got
			if got.ticks > slowest.ticks: slowest = got
		tops[pair] = longest
		ok(endless == 0 and longest.hits > 9 and longest.hits < 90 and slowest.ticks < 1200, "%s on %s: %d tries, longest %d hits (%d damage), hardest %d damage, slowest %.1f s" % [pair[0], pair[1], n, longest.hits, longest.damage, hardest.damage, slowest.ticks / 60.0])
		print("     longest: ", " ".join(longest.list)); print("     hardest: ", " ".join(hardest.list))

func part_corner() -> void:
	for side: int in [-1, 1]:
		var s := fight("thunder", "ninja", 1200, 7000 * side)
		if side < 0: var x := s.p[0].x; s.p[0].x = s.p[1].x; s.p[1].x = x
		s.p[1].x = 7990 * side; var x0 := s.p[0].x; var got := press(s, keys_for(s, 0, "s_l"), 40); var push := absi(s.p[0].x - x0)
		ok(not kinds(got, "hit").is_empty() and absi(s.p[1].x) <= 8000 and push > 100, "corner %d: the victim stays inside and the attacker is pushed back %d mm" % [side, push])
	var s := fight("ninja", "ninja", 3000, 6500); wait(s, 240, Sim.RIGHT)
	ok(s.p[0].x < s.p[1].x and s.p[1].x <= 8000, "nobody walks through somebody in the corner (%d, %d)" % [s.p[0].x, s.p[1].x])
	s = fight("ninja", "ninja", 900); wait(s, 300, Sim.LEFT, Sim.RIGHT); ok(absi(s.p[0].x - s.p[1].x) <= 7000, "never further apart than the picture is wide (%d)" % absi(s.p[0].x - s.p[1].x))
func part_clash() -> void:
	var s := fight("ninja", "ninja", 1000); var got := press(s, Sim.M, 30, 0); s = fight("ninja", "ninja", 1000)
	got = wait(s, 2, Sim.M, Sim.M); got.append_array(wait(s, 40)); var h := kinds(got, "hit")
	ok(h.size() == 2 and h[0].tick == h[1].tick and s.p[0].hp == s.p[1].hp, "both hit in the same tick: both are hurt the same")
	s = fight("ninja", "ninja", 900); got = wait(s, 2, Sim.T, Sim.T); got.append_array(wait(s, 40)); ok(kinds(got, "throw_tech").size() == 1 and kinds(got, "hit").is_empty(), "two throws at once cancel out")
	s = fight("ninja", "ninja", 4000); got = wait(s, 2, Sim.S | Sim.RIGHT, Sim.S | Sim.LEFT); got.append_array(wait(s, 60)); ok(kinds(got, "clash").size() == 1 and kinds(got, "shot_end").size() == 2, "two projectiles meet and are gone")
func part_sides() -> void:
	var s := fight("ninja", "thunder", 1300); var got := wait(s, 3, Sim.UP | Sim.RIGHT); got.append_array(wait(s, 9)); got.append_array(wait(s, 3, Sim.UP | Sim.RIGHT)); got.append_array(wait(s, 90))
	ok(s.p[0].x > s.p[1].x and s.p[0].face == -1 and s.p[1].face == 1, "jumped over: both turn round (%d over %d)" % [s.p[0].x, s.p[1].x])
	s = fight("ninja", "thunder", 2500); got = press(s, keys_for(s, 0, "sp_b"), 60); ok(kinds(got, "teleport").size() == 1 and s.p[0].x > s.p[1].x and s.p[0].face == -1, "teleport comes out behind")
	s = fight("ninja", "thunder", 2500); s.p[1].x = 8000; s.p[0].x = 6000; press(s, keys_for(s, 0, "sp_b"), 60); ok(s.p[0].x <= 8000 and s.p[0].x != s.p[1].x, "teleport into the corner stays inside (%d, %d)" % [s.p[0].x, s.p[1].x])
	s = fight("ninja", "thunder", 3000); for i in 3: wait(s, 2, Sim.LEFT, Sim.LEFT)
	wait(s, 3); wait(s, 3, Sim.RIGHT); wait(s, 3); got = wait(s, 3, Sim.RIGHT); ok(kinds(got, "dash").size() == 1 and got.filter(func(e: Dictionary) -> bool: return e.kind == "dash")[0].dir == 1, "twice to the side is a dash")
func part_meter() -> void:
	var s := fight(); s.p[0].meter = 0; press(s, keys_for(s, 0, "super1"), 30); ok(s.p[0].meter < 1000 and s.p[0].move != "super1", "no super without a bar")
	s = fight("thunder", "ninja", 1300); s.p[0].meter = 1000; var got := press(s, keys_for(s, 0, "super1"), 200); ok(kinds(got, "super").size() == 1 and s.p[0].meter < 1000, "a super costs its bar")
	ok(kinds(got, "hit").size() == Sim.file("thunder").moves.super1_hit.hits.size() + 1, "all of its blows hit (%d)" % kinds(got, "hit").size())
	s = fight("ninja", "ninja", 1000); s.p[0].meter = 0; s.p[1].meter = 0; press(s, Sim.L, 30); ok(s.p[0].meter == 30 and s.p[1].meter == 15, "a hit fills both meters (%d, %d)" % [s.p[0].meter, s.p[1].meter])
	s = fight("ninja", "ninja", 1000); s.p[0].meter = 0; wait(s, 2, Sim.H); wait(s, 1); var early := wait(s, 1, Sim.S); early.append_array(wait(s, 30)); s = fight("ninja", "ninja", 2000); early = wait(s, 1, Sim.S); early.append_array(wait(s, 1, Sim.S | Sim.H)); early.append_array(wait(s, 2)); ok(kinds(early, "super").size() == 1, "two buttons a tick apart still make the super")
	s = fight("ninja", "ninja", 2500); got = []
	for d: int in [Sim.DOWN, Sim.DOWN | Sim.RIGHT, Sim.RIGHT]: got.append_array(wait(s, 3, d))
	got.append_array(wait(s, 2, Sim.RIGHT | Sim.L)); ok(got.any(func(e: Dictionary) -> bool: return e.kind == "move" and e.move == "sp_f"), "the old quarter circle works as well")
func part_throw() -> void:
	for id: String in ["ninja", "thunder"]:
		var s := fight(id, "ninja", 850); var got := press(s, Sim.T, 120); ok(kinds(got, "throw").size() == 1 and kinds(got, "down").size() >= 1 and s.p[1].hp < s.p[1].d.health, id + ": throw holds, hurts and puts down")
		s = fight(id, "ninja", 850); got = wait(s, 6, Sim.T, Sim.LEFT); got.append_array(wait(s, 3)); got.append_array(wait(s, 3, 0, Sim.T)); got.append_array(wait(s, 60)); ok(kinds(got, "throw_tech").size() == 1 and s.p[1].hp == s.p[1].d.health, id + ": the victim can break it")
func part_ko() -> void:
	var s := Sim.new(); s.setup("ninja", "thunder", 1); var got := []; var rounds := 0
	for i in 6000:
		if s.phase == "fight": s.p[1].hp = 100; s.p[0].x = s.p[1].x - 900
		s.step(Sim.L if i % 20 < 2 else 0, 0); got.append_array(s.events)
		if s.phase == "done": break
	ok(kinds(got, "ko").size() == 2 and kinds(got, "round_end").size() == 2 and kinds(got, "match_end").size() == 1 and kinds(got, "match_end")[0].winner == 0, "two rounds won is a match won")
	ok(kinds(got, "round_end")[0].perfect, "without a scratch is called perfect")
	s = fight("ninja", "ninja", 1000); s.p[0].hp = 100; s.p[1].hp = 100; got = wait(s, 2, Sim.M, Sim.M); got.append_array(wait(s, 700)); ok(kinds(got, "ko").size() == 2 and kinds(got, "round_end")[0].winner == -1, "both fall: a draw"); ok(kinds(got, "round").size() == 1, "after a draw there is another round")
	s = Sim.new(); s.setup("ninja", "thunder", 1); while s.phase != "fight": s.step(0, 0)
	s.p[1].hp -= 500; got = wait(s, 99 * 60 + 5); ok(kinds(got, "time").size() == 1 and kinds(got, "round_end")[0].winner == 0, "time is up: the healthier one wins")
	s = fight("ninja", "ninja", 1300); s.p[1].hp = 50; got = press(s, keys_for(s, 0, "sp_f"), 60, Sim.RIGHT); ok(s.p[1].hp == 1 and kinds(got, "ko").is_empty(), "guard damage of a special leaves one point")
func part_guard() -> void:
	var tries := [["s_m", Sim.RIGHT, true, "mid, standing"], ["s_m", Sim.RIGHT | Sim.DOWN, true, "mid, crouching"], ["c_m", Sim.RIGHT, false, "low, standing"], ["c_m", Sim.RIGHT | Sim.DOWN, true, "low, crouching"]]
	for q: Array in tries:
		var s := fight("ninja", "ninja", 1000); wait(s, 2, 0, 0); var got := wait(s, 2, keys_for(s, 0, q[0]), q[1]); got.append_array(wait(s, 25, 0, q[1])); ok((kinds(got, "hit").is_empty() and kinds(got, "block").size() == 1) == q[2], "guard: " + q[3])
	for q: Array in [[Sim.RIGHT, true], [Sim.RIGHT | Sim.DOWN, false]]:
		var s := fight("ninja", "ninja", 700); wait(s, 2, Sim.UP, 0); wait(s, 32); var got := wait(s, 2, Sim.H, q[0]); got.append_array(wait(s, 25, 0, q[0])); ok(kinds(got, "hit").is_empty() == q[1] and kinds(got, "hit").size() + kinds(got, "block").size() == 1, "guard: from above, " + ("standing" if q[1] else "crouching"))
	var s := fight("ninja", "ninja", 1000); var got := wait(s, 2, keys_for(s, 0, "s_m"), Sim.RIGHT); got.append_array(wait(s, 18, 0, Sim.RIGHT)); got.append_array(wait(s, 2, 0, Sim.RIGHT | Sim.T)); got.append_array(wait(s, 20)); ok(kinds(got, "push_block").size() == 1 and s.p[1].x - s.p[0].x > 2500, "throw button while guarding pushes the other away (%d)" % (s.p[1].x - s.p[0].x))
func part_bounce() -> void:
	var s := fight("thunder", "ninja", 1500); var got := press(s, keys_for(s, 0, "sp_f"), 120); ok(kinds(got, "wall").size() == 1, "Stormwalk throws against the wall")
	s = fight("ninja", "thunder", 1000); var play := Combo.new(); play.start([["launcher", 0], ["super_jump", 0], ["a_l", 0], ["a_m", 0], ["a_s", 0]]); got = []
	for i in 260: s.step(play.read(s, 0), 0); got.append_array(s.events)
	ok(kinds(got, "ground").size() == 1, "launcher, super jump, and thrown to the floor with a bounce")
	ok(kinds(got, "down").size() == 1 and kinds(got, "combo_end").size() == 1 and kinds(got, "rise").size() == 1, "lies, gets up, the combo is over")
	s = fight("ninja", "ninja", 1100); s.p[1].strain = 100; s.p[1].state = "airhit"; s.p[1].air = true; s.p[1].y = 500; s.p[1].stun = 60; got = press(s, Sim.M, 20); ok(kinds(got, "hit").is_empty(), "at full strain nothing hits any more")
func part_outbreak() -> void:
	var s := fight("thunder", "ninja", 1300); var got := press(s, Sim.H, 20); got.append_array(wait(s, 20, 0, Sim.T | Sim.D)); ok(kinds(got, "hit").size() == 1 and kinds(got, "outbreak").size() == 1 and kinds(got, "outbreak")[0].type == "burst", "outbreak out of a hit"); wait(s, 60); ok(s.p[1].x - s.p[0].x > 2500, "it pushes the attacker away (%d)" % (s.p[1].x - s.p[0].x))
	got = press(s, Sim.T | Sim.D, 40, Sim.T | Sim.D); ok(kinds(got, "outbreak").size() == 1 and got.any(func(e: Dictionary) -> bool: return e.kind == "outbreak" and e.type == "rage" and e.who == 0), "outbreak when free is a rage, and only once a round")
func part_auto() -> void:          # exactly the stored combo, however fast somebody hammers
	for id: String in ["ninja", "thunder"]:
		for c: Dictionary in Sim.file(id).combos.filter(func(q: Dictionary) -> bool: return q.auto == 1):
			for pace: int in [2, 3, 4, 5, 6, 8, 10]:
				var s := Sim.new(); s.setup(id, c.against, 1, {auto = [true, false], endless = true}); while s.phase != "fight": s.step(0, 0)
				s.p[0].x = -c.distance / 2; s.p[1].x = c.distance / 2; var hits := 0; var damage := 0; var list := []
				for i in 500:
					s.step(Sim.L if i % pace < maxi(1, pace / 2) else 0, 0)
					for e in s.events: if e.kind == "hit": hits = e.combo; damage = e.total; list.append(e.move)
					if not kinds(s.events, "combo_end").is_empty(): break
				ok(hits == c.hits and damage == c.damage, "%s on %s, L every %d ticks: %d hits, %d damage, stored %d and %d  %s" % [id, c.against, pace, hits, damage, c.hits, c.damage, "" if hits == c.hits else str(list)])
# The same fight seen in a mirror must be the same fight: nobody gains by standing on the left.
func part_mirror() -> void:
	var flip := func(b: int) -> int: return b & ~3 | (2 if b & 1 else 0) | (1 if b & 2 else 0)
	for pair: Array in [["ninja", "ninja"], ["thunder", "thunder"], ["ninja", "thunder"], ["thunder", "ninja"]]:
		var bad := 0; var first := ""; var what := {}
		for n in 60:
			var a := fight(pair[0], pair[1]); var b := fight(pair[1], pair[0]); var l := 0; var r := 0
			for i in 900:
				l = random_hands(l); r = random_hands(r); a.step(l, r); b.step(flip.call(r), flip.call(l)); var no := ""
				for k in 2:
					var f := a.p[k]; var g := b.p[1 - k]
					for q: String in ["y", "hp", "state", "move", "frame", "meter", "strain", "stun"]: if f.get(q) != g.get(q): no = q
					if absi(f.x + g.x) > 0: no = "x" if no == "" else no
				if no != "":
					bad += 1; what[no] = what.get(no, 0) + 1
					if first == "": first = "fight %d tick %d %s: %s %s x %d and %s %s x %d | %s %s x %d and %s %s x %d" % [n, i, no, a.p[0].state, a.p[0].move, a.p[0].x, a.p[1].state, a.p[1].move, a.p[1].x, b.p[1].state, b.p[1].move, b.p[1].x, b.p[0].state, b.p[0].move, b.p[0].x]
					break
		ok(bad == 0, "mirrored %s and %s: %d of 60 fights differ %s %s" % [pair[0], pair[1], bad, what, first])
# Who can move first after a light, medium or heavy that hits on its first tick (DESIGN.md, Counting frames): stun - (active + recovery - 1).
func part_advantage() -> void:
	for id: String in ["ninja", "thunder"]:
		for mv: String in ["s_l", "s_m", "c_l", "c_m"]:
			var s := fight(id, "thunder", 1000); var m: Dictionary = s.p[0].moves[mv]; var free := [-1, -1]; var hit := false
			for i in 120:
				s.step(keys_for(s, 0, mv) if i == 0 else 0, 0)
				if not kinds(s.events, "hit").is_empty(): hit = true
				for k in 2: if hit and free[k] < 0 and s.p[k].able(): free[k] = i
			var got: int = free[1] - free[0]; var want: int = m.hits[0].hitstun - (m.active + m.recovery - 1)
			ok(hit and got == want, "%s %s: %+d on hit, by the rules %+d" % [id, mv, got, want])
# Who wins between equal computer players. Long: not in the normal run. SEED and LEVEL come from the environment.
func part_balance() -> void:
	var from := int(OS.get_environment("SEED")); var level := maxi(1, int(OS.get_environment("LEVEL"))); var t0 := Time.get_ticks_msec(); var n := 0; var count := {}
	while Time.get_ticks_msec() - t0 < 95000:
		var pair: Array = [["ninja", "ninja"], ["thunder", "thunder"], ["thunder", "ninja"], ["ninja", "thunder"]][n % 4]; var q := from * 1000 + n; n += 1
		var s := Sim.new(); s.setup(pair[0], pair[1], q + 1); var a := Brain.new(); a.setup(level, hash("left%d" % q)); var b := Brain.new(); b.setup(level, hash("right%d" % q))
		for i in 30000:
			s.step(a.read(s, 0), b.read(s, 1))
			if s.phase == "done": break
		var key := "%s-%s" % pair
		if not count.has(key): count[key] = [0, 0, 0]
		count[key][2 if s.p[0].wins == s.p[1].wins else 0 if s.p[0].wins > s.p[1].wins else 1] += 1
	print("BALANCE ", level, " ", JSON.stringify(count))
func part_brain() -> void:
	for level: int in [1, 3, 4]:
		var won := [0, 0]; var hits := 0
		for n in 6:
			var s := Sim.new(); s.setup(["ninja", "thunder"][n % 2], ["thunder", "ninja"][n % 2], n + 1); var a := Brain.new(); a.setup(level, n * 3 + 1); var b := Brain.new(); b.setup(maxi(1, level - 1), n * 5 + 2)
			for i in 12000:
				s.step(a.read(s, 0), b.read(s, 1)); hits += kinds(s.events, "hit").size()
				if s.phase == "done": break
			var e := 0 if s.p[0].wins > s.p[1].wins else 1; won[e] += 1
		ok(hits > 100 and (level == 1 or won[0] > won[1]), "computer level %d against %d: %d to %d matches, %d hits" % [level, maxi(1, level - 1), won[0], won[1], hits])
func part_long() -> void:
	var seen := {}; var wrong := ""; var ticks := 0; var t0 := Time.get_ticks_msec(); var matches := 0
	while Time.get_ticks_msec() - t0 < 25000 and wrong == "":
		var s := Sim.new(); s.setup(["ninja", "thunder"][dice.randi() % 2], ["ninja", "thunder"][dice.randi() % 2], matches + 1, {auto = [matches % 2 == 0, false]}); var hands := [0, 0]; matches += 1
		for i in 12000:
			for k in 2: if dice.randi() % 4 == 0: hands[k] = random_hands(0)
			s.step(hands[0], hands[1]); ticks += 1
			for e in s.events: seen[e.kind] = seen.get(e.kind, 0) + 1
			wrong = sane(s)
			if wrong != "": break
			if s.phase == "done": break
	ok(wrong == "", "random play, %d matches, %d ticks %s" % [matches, ticks, wrong]); print("     events: ", seen)
func part_time() -> void:
	var s := Sim.new(); s.setup("ninja", "thunder", 1); var a := Brain.new(); a.setup(4, 1); var b := Brain.new(); b.setup(4, 2); var hands := []
	for i in 3000: hands.append([a.read(s, 0), b.read(s, 1)]); s.step(hands[i][0], hands[i][1])
	s.setup("ninja", "thunder", 1); var t0 := Time.get_ticks_usec(); for h: Array in hands: s.step(h[0], h[1])
	var one := (Time.get_ticks_usec() - t0) / 3000.0; t0 = Time.get_ticks_usec(); var k: Array
	for i in 1000: k = s.keep()
	var kept := (Time.get_ticks_usec() - t0) / 1000.0; t0 = Time.get_ticks_usec(); for i in 1000: s.back(k)
	var put := (Time.get_ticks_usec() - t0) / 1000.0; ok(one < 1000.0, "one tick takes %.0f microseconds, a copy %.0f, putting back %.0f" % [one, kept, put])
