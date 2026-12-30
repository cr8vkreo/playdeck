extends RefCounted
# The fight itself. step(left, right) is one tick of 1/60 s; the same presses always give the same fight. It knows nothing of pictures and sounds, it
# only fills  events  (EVENTS.txt). keep() and back() copy and restore everything that matters. All numbers come from moves/*.json (DESIGN.md).
const Fighter := preload("fighter.gd")
# what somebody presses in a tick, one bit each. Left and right are those of the screen.
const LEFT := 1; const RIGHT := 2; const UP := 4; const DOWN := 8
const L := 16; const M := 32; const H := 64; const S := 128; const T := 256; const D := 512
const BIT := {"L": 0, "M": 1, "H": 2, "S": 3, "T": 4, "D": 5}
const UP_AT := 6             # the place of "up" in Fighter.age
const LEVELS := {"L": 0, "M": 1, "H": 2}
# Only what system.json has no word for
const LATER_ROUND := 40      # ticks before the call from the second round on
const WIN_POSE := 180        # ticks from the end of a round to the next one
const KO_REST := 40          # ticks the beaten one lies there before the round is over
const FINISHER := 300; const FINISHER_GAP := 1400
const KO_PUSH := Vector2i(45, 120)
const NEAR := 500            # the one-button combo jumps straight up from here
const DIRS := 24             # how many directions are remembered

static var files := {}
var sys := {}
var p: Array[Fighter] = []
var shots: Array = []
var events: Array = []
var rules := {auto = [false, false], endless = false, refill = false, full = true}
var tick := 0; var clock := 0; var phase := "intro"; var count := 0; var stop := 0; var round_number := 1; var winner := -1; var luck := 1; var shot_id := 0; var perfect := false; var last_round := false; var last_word := false
var spill := [0, 0]             # how far somebody was pushed into the wall; only used within a tick
var fury := [100, 100]          # damage in a rage, both read before anybody is hurt; only used within a tick

# ---- Setting up ------------------------------------------------------------
static func whole(v: Variant) -> Variant:          # JSON knows no whole numbers
	if v is float: return int(v)
	if v is Array: return (v as Array).map(func(q: Variant) -> Variant: return whole(q))
	if v is Dictionary:
		var o := {}
		for k: String in v: o[k] = whole(v[k])
		return o
	return v
static func file(id: String) -> Dictionary:
	if not files.has(id):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://moves/" + id + ".json"))
		if not v is Dictionary: push_error("moves/" + id + ".json cannot be read"); v = {}
		files[id] = whole(v)
	return files[id]

func setup(left: String, right: String, seed_ := 1, rules_ := {}) -> void:
	sys = file("system"); luck = maxi(1, seed_); rules.merge(rules_, true); p = []
	for i in 2:
		var f := Fighter.new(); f.who = i; f.id = [left, right][i]; f.d = file(f.id); f.moves = f.d.moves; f.auto = rules.auto[i]
		f.order = f.moves.keys().filter(func(k: String) -> bool: return not f.moves[k].input.press.is_empty()); f.meter = sys.meter.start
		var rank := func(k: String) -> int: return f.moves[k].input.press.size() * 100 + (0 if f.moves[k].input.dir in ["any", "neutral"] else 10)
		var place := {}
		for k in f.order.size(): place[f.order[k]] = k
		f.order.sort_custom(func(a: String, b: String) -> bool: return rank.call(a) > rank.call(b) or rank.call(a) == rank.call(b) and place[a] < place[b])
		p.append(f)
	round_number = 1; last_round = false; tick = 0; events = []; new_round()

func new_round() -> void:
	shots = []; stop = 0; last_word = false; phase = "intro"; winner = -1; clock = -1 if rules.endless else sys.round.seconds * 60
	count = (sys.round.intro_ticks if round_number == 1 else LATER_ROUND) + sys.round.fight_call_ticks
	for f in p:
		var fresh := Fighter.new(); var kept := {wins = f.wins, meter = f.meter if sys.meter.keep_between_rounds or round_number == 1 else sys.meter.start}
		f.undump(fresh.dump()); f.wins = kept.wins; f.meter = kept.meter
		f.hp = f.d.health * (sys.round.last_round_health_percent if last_round else 100) / 100
		f.red = f.hp; f.x = [sys.stage.start_left, sys.stage.start_right][f.who]; f.px = f.x; f.face = 1 - 2 * f.who; refresh(f)
	say("round", -1, {number = round_number})

func other(f: Fighter) -> Fighter: return p[1 - f.who]
func moves_of(side: int) -> Dictionary: return p[side].moves
func say(kind: String, who: int, more := {}) -> void:
	more.kind = kind; more.who = who; more.tick = tick; events.append(more)
func spot(kind: String, f: Fighter, more := {}) -> void: more.x = f.x; more.y = f.y; more.face = f.face; say(kind, f.who, more)
func rand(n: int) -> int:          # own numbers, part of the state
	luck = (luck * 1103515245 + 12345) & 0x7fffffff; return (luck >> 8) % n

func keep() -> Array:
	return [tick, clock, phase, count, stop, round_number, winner, luck, shot_id, perfect, last_round, last_word, shots.map(func(q: Dictionary) -> Dictionary: return q.duplicate()), p[0].dump(), p[1].dump()]
func back(from: Array) -> void:
	tick = from[0]; clock = from[1]; phase = from[2]; count = from[3]; stop = from[4]; round_number = from[5]; winner = from[6]; luck = from[7]; shot_id = from[8]; perfect = from[9]; last_round = from[10]; last_word = from[11]
	shots = from[12].map(func(q: Dictionary) -> Dictionary: return q.duplicate()); p[0].undump(from[13]); p[1].undump(from[14]); events = []
func check() -> int: return hash(keep())

# ---- One tick --------------------------------------------------------------
func step(left: int, right: int) -> void:
	events = []; tick += 1
	listen(p[0], left); listen(p[1], right)
	if phase == "ko" and count > 0:
		count -= 1
		if winner >= 0 and not last_word and p[winner].wins + 1 >= sys.round.wins_needed and asks_last_word(p[winner]): last_word = true
		if tick % sys.round.ko_slow_divider != 0: return
	if stop > 0: stop -= 1; return
	if phase == "intro":
		count -= 1
		if count <= 0: phase = "fight"; say("fight", -1)
	elif phase == "over":
		count -= 1
		if count == 0: next()
	var froze := [p[0].stop > 0, p[1].stop > 0]
	# Nobody may gain from being asked first: both decide, both move, and only then follows what depends on the other one (check: mirror).
	var turns := [p[1], p[0]] if p[0].reeling() and not p[1].reeling() else [p[0], p[1]]
	for f: Fighter in turns:
		if froze[f.who]:
			f.stop -= 1
			if f.stop == 0 and f.state == "move" and f.follow == "": f.frame += 1          # the tick of the contact is over, it is not played twice
			if f.stop == 0 and f.follow != "": var n := f.follow; f.follow = ""; begin(f, n)
		else: decide(f)
	if stop > 0: return          # a super stops everything at once
	for f in p: f.px = f.x
	spill = [0, 0]
	for f in p: if not froze[f.who]: travel(f)
	for f in p: if spill[f.who] != 0 and not other(f).air and not other(f).reeling(): other(f).x += spill[f.who]
	var spots := [Vector2i(p[0].x, p[0].y), Vector2i(p[1].x, p[1].y)]
	for f in p: if not froze[f.who] and vanishes(f): vanish(f, f.m().teleport, spots[1 - f.who])
	for f in p: if f.held: carry(f)
	settle()
	for f in p: if not froze[f.who]: throw_shots(f)
	fly()
	strike(froze)
	for f in p: if f.breakable > 0 and f.held and f.stop == 0 and not froze[f.who]: struggle(f)
	for f: Fighter in ([p[1], p[0]] if p[0].held else [p[0], p[1]]): if not froze[f.who]: age(f)          # who is held comes last
	watch()

func next() -> void:
	if phase == "done": return
	var a := p[0].wins; var b := p[1].wins
	if maxi(a, b) >= sys.round.wins_needed and a == b and not last_round: last_round = true; round_number += 1; new_round(); return          # a tie: one short round decides
	if maxi(a, b) >= sys.round.wins_needed or round_number >= sys.round.max_rounds:
		phase = "done"; say("match_end", -1, {winner = 0 if a > b else 1 if b > a else -1}); return
	round_number += 1; new_round()

func watch() -> void:          # who has won?
	if phase == "fight":
		if clock > 0:
			clock -= 1
			if clock == 0:
				say("time", -1); var a: int = p[0].hp * p[1].d.health; var b: int = p[1].hp * p[0].d.health; finish(0 if a > b else 1 if b > a else -1); return
		var out := p.filter(func(f: Fighter) -> bool: return f.hp <= 0 and not f.held)
		if out.is_empty() or p.any(func(f: Fighter) -> bool: return f.held): return
		for f: Fighter in out:
			spot("ko", f, {by = 1 - f.who, both = out.size() == 2})
			if not f.air: f.air = true; f.y = maxi(f.y, 1); f.vx = -f.face * KO_PUSH.x; f.vy = KO_PUSH.y
			put(f, "airhit"); f.hard = true; f.stun = 600; f.bounce = ""
		phase = "ko"; count = sys.round.ko_slow_ticks; winner = -1 if out.size() == 2 else 1 - out[0].who; clock = maxi(clock, -1)
	elif phase == "ko" and count == 0:
		if p.all(func(f: Fighter) -> bool: return f.hp > 0 and (f.able() or f.state == "land") or f.hp <= 0 and f.state == "down" and f.frame >= KO_REST):
			if last_word: finisher(p[winner])
			else: finish(winner)
	elif phase == "finisher":
		count -= 1
		if count <= 0: finish(winner)

func asks_last_word(f: Fighter) -> bool: return f.age[2] <= 3 and f.age[3] <= 3
func finisher(f: Fighter) -> void:          # the last word: only a picture, nothing is decided any more
	var v := other(f); phase = "finisher"; count = FINISHER; turn(f); f.air = false; f.y = 0
	v.x = clampi(f.x + f.face * FINISHER_GAP, sys.stage.wall_left, sys.stage.wall_right); f.x = v.x - f.face * FINISHER_GAP; v.air = false; v.y = 0; v.vx = 0; v.vy = 0; v.face = -f.face
	put(f, "finisher"); put(v, "finished"); spot("finisher", f, {by = v.who})
func finish(w: int) -> void:
	winner = w; perfect = w >= 0 and p[w].hp == p[w].d.health
	for f in p: if w < 0 or f.who == w: f.wins += 1
	phase = "over"; count = WIN_POSE; shots = []
	for f in p:
		if f.state in ["down", "finished"]: continue
		if f.held or f.follow != "": f.held = false; f.follow = ""
		if not f.air: put(f, "win" if f.who == w else "tired")
	say("round_end", -1, {winner = w, perfect = perfect, wins = [p[0].wins, p[1].wins]})

# ---- What the hands say ----------------------------------------------------
func listen(f: Fighter, now: int) -> void:
	if now & LEFT and now & RIGHT: now &= ~(LEFT | RIGHT)
	if now & UP and now & DOWN: now &= ~DOWN
	var dir := 5 + (1 if now & RIGHT else -1 if now & LEFT else 0) + (3 if now & UP else -3 if now & DOWN else 0)
	var held_up := f.stop > 0 or stop > 0          # presses do not get old while everything stands still
	if not held_up:
		for i in 7: f.age[i] = mini(f.age[i] + 1, Fighter.NEVER); f.raw[i] = mini(f.raw[i] + 1, Fighter.NEVER)
	for i in Fighter.BUTTONS: if now & (L << i) and not f.old & (L << i): f.age[i] = 0; f.raw[i] = 0; f.at[i] = dir
	if (now & ~f.old) & (L | M) and now & T == 0 and maxi(f.raw[0], f.raw[1]) <= sys.input.press_together: f.age[BIT.T] = 0; f.raw[BIT.T] = 0; f.at[BIT.T] = dir; f.pair = true          # L and M together are the throw
	elif now & T: f.pair = false
	if now & UP and not f.old & UP: f.age[UP_AT] = 0; f.at[UP_AT] = dir
	if f.tap_age < Fighter.NEVER and not held_up: f.tap_age += 1
	var side := 1 if dir == 6 else -1 if dir == 4 else 0
	if side != 0 and (f.dirs.is_empty() or f.dirs[-1] != dir):
		var k := f.dirs.size() - 1; var most := maxi(0, f.dirs.size() - sys.input.dash_double_tap)
		while k >= most and f.dirs[k] == 5: k -= 1
		if k >= most and k < f.dirs.size() - 1 and f.dirs[k] == dir: f.tap = side; f.tap_age = 0
	f.dirs.append(dir)
	if f.dirs.size() > DIRS: f.dirs = f.dirs.slice(1)
	f.old = now
func pad(dir: int, face: int) -> int:          # the number pad seen by somebody who looks right
	return dir if face > 0 or dir % 3 == 2 else dir - 2 if dir % 3 == 0 else dir + 2
func now_dir(f: Fighter) -> int: return pad(f.dirs[-1], f.face) if not f.dirs.is_empty() else 5
func low_now(f: Fighter) -> bool: return now_dir(f) <= 3
func fresh(f: Fighter, i: int) -> bool: return f.age[i] <= sys.input.buffer
func motion(f: Fighter, digits: String) -> bool:
	var k := digits.length() - 1; var i := f.dirs.size() - 1; var least := maxi(0, f.dirs.size() - sys.input.motion_window)
	while i >= least and k >= 0:
		if pad(f.dirs[i], f.face) == int(digits[k]) and (k == digits.length() - 1 or digits[k] != digits[k + 1] or pad(f.dirs[i + 1], f.face) != int(digits[k])): k -= 1
		i -= 1
	return k < 0
# Was this move asked for a moment ago? Chords and directions first, then the old motions ("236L": quarter circle and L).
func asked(f: Fighter, id: String) -> bool:
	var q: Dictionary = f.moves[id].input; var newest := 0; var least := Fighter.NEVER; var most := 0
	var ages := f.raw if f.state == "move" and f.frame <= sys.input.press_together and q.press.size() > 1 else f.age
	for b: String in q.press:
		var i: int = BIT[b]
		if ages[i] < least: least = ages[i]; newest = i
		most = maxi(most, ages[i])
	if least <= sys.input.buffer and most - least <= sys.input.press_together:
		var dir := pad(f.at[newest], f.face)
		match q.dir:
			"any": return true
			"neutral": if dir > 3 and (dir < 7 or f.air or q.press.size() > 1): return true
			"down": if dir <= 3: return true
			"up": if dir >= 7: return true
			"forward": if dir == 6: return true
			"back": if dir == 4: return true
	if q.motion != "":
		var digits := ""; var press := ""
		for c: String in q.motion:
			if c.is_valid_int(): digits += c
			else: press += c
		var ok := true; var last := Fighter.NEVER; var first := 0
		for c in press: last = mini(last, f.age[BIT[c]]); first = maxi(first, f.age[BIT[c]])
		ok = last <= sys.input.press_together and first - last <= sys.input.press_together
		if ok and motion(f, digits): return true
	return false
func used(f: Fighter) -> void: for i in 6: f.age[i] = Fighter.NEVER

# ---- Deciding --------------------------------------------------------------
func put(f: Fighter, state: String) -> void:
	f.state = state; f.frame = 0
	if state != "move": f.move = ""
	if state != "airhit": f.bounce = ""
func refresh(f: Fighter) -> void: f.djumps = f.d.double_jumps; f.adashes = f.d.air_dashes
func turn(f: Fighter) -> void:
	f.face = turned(f)

func turned(f: Fighter) -> int:          # where it will look when it starts something now
	return f.face if other(f).x == f.x else 1 if other(f).x > f.x else -1
func may(f: Fighter, act: String) -> bool:
	var is_move := f.moves.has(act)
	if is_move:
		var m: Dictionary = f.moves[act]
		if m.kind == "follow" or m.meter_cost > f.meter: return false
		if not ("air" in m.state if f.air else "ground" in m.state or "crouch" in m.state): return false
		if not m.projectiles.is_empty() and shots.filter(func(q: Dictionary) -> bool: return q.who == f.who).size() >= sys.projectile.limit_per_fighter: return false
		if m.kind == "super" and other(f).reeling() and other(f).uses.get(act, 0) >= sys.combo.super1_uses: return false
	elif act == "air_dash" and (not f.air or f.adashes < 1): return false
	elif act == "jump" and f.air and f.djumps < 1: return false
	elif act in ["super_jump", "dash"] and f.air: return false
	if f.able(): return true
	match f.state:
		"dash": return f.frame >= f.d.dash_cancel_from and (is_move or act in ["jump", "super_jump"])
		"airdash": return f.frame >= f.d.air_dash_cancel_from and is_move
		"squat": return is_move and (f.moves[act].input.dir == "up" or f.moves[act].kind == "super")
		"move":
			var m := f.m()
			for c: Dictionary in m.cancels:
				if c.from <= f.frame and f.frame <= c.to and act in c.into and (c.on == "always" or c.on == "contact" and f.touched or c.on == "hit" and f.landed): return true
			# two buttons are never pressed at quite the same time
			return is_move and f.frame <= sys.input.press_together and not f.touched and m.meter_cost == 0 and m.kind in ["normal", "launcher"] and (f.moves[act].input.press.size() > m.input.press.size() or f.pair and f.moves[act].kind == "throw")
	return false

func decide(f: Fighter) -> void:
	if phase != "fight" or f.hp <= 0:
		if (f.state == "land" and f.frame >= f.lag or f.able()) and not f.air and f.state != "idle": put(f, "idle")
		return
	if fresh(f, BIT.T) and fresh(f, BIT.D) and absi(f.age[BIT.T] - f.age[BIT.D]) <= sys.input.press_together and outbreak(f): return
	if f.state == "block" and f.frame <= sys.guard.push_block_window and not f.spent and fresh(f, BIT.T): shove(f)
	if f.able() and not f.air: turn(f)
	if f.auto and fresh(f, 0) and auto_combo(f): return
	var spent: bool = f.auto and f.air and f.auto_at >= f.d.auto_combo.size() - 1          # the one-button combo is over: more L does nothing until the floor
	for id: String in f.order:
		if spent and f.moves[id].input.press == ["L"]: continue
		if asked(f, id) and may(f, id):
			if f.state == "move": say("cancel", f.who, {move = f.move, into = id})
			used(f); var list: Array = f.d.auto_combo; var on: bool = f.auto and f.auto_at >= 0 and f.auto_at + 1 < list.size() and id == list[f.auto_at + 1] and f.air
			begin(f, id); f.by_auto = on or f.auto and id == list[0]; f.auto_at = f.auto_at + 1 if on else 0 if f.auto and id == list[0] else -1; return
	var dir := now_dir(f); var up := dir >= 7; var tapped: bool = f.age[UP_AT] <= sys.input.buffer
	if f.tap_age <= sys.input.buffer or fresh(f, BIT.D):
		var act := "air_dash" if f.air else "dash"
		if may(f, act) and f.state != "dash":
			var side := f.tap * f.face
			if f.tap_age > sys.input.buffer: side = -1 if pad(f.at[BIT.D], f.face) % 3 == 1 else 1
			f.tap_age = Fighter.NEVER; f.age[BIT.D] = Fighter.NEVER; dash(f, side); return
	if up and not f.air:
		var deep := false
		for i in range(maxi(0, f.dirs.size() - sys.input.super_jump_window - 1), f.dirs.size()): if f.dirs[i] <= 3: deep = true
		if f.state == "move":
			if may(f, "super_jump"): jump(f, "super_jump"); return
			if may(f, "jump"): jump(f, "jump"); return
		elif may(f, "jump"): jump(f, "super_jump" if deep else "jump"); return
	elif tapped and f.air and may(f, "jump"): f.age[UP_AT] = Fighter.NEVER; jump(f, "jump"); return
	if f.state == "dash" and f.frame >= f.d.dash_cancel_from and (dir <= 3 or f.dash_dir > 0 and dir == 4): put(f, "idle"); f.vx = 0
	if f.able() and not f.air:
		var want := "crouch" if dir <= 3 else "walk" if dir == 6 else "back" if dir == 4 else "idle"
		if want != f.state: put(f, want)
		f.low = want == "crouch"

func auto_combo(f: Fighter) -> bool:
	var list: Array = f.d.auto_combo
	if f.state != "move" or f.auto_at < 0 or not f.touched: return false
	var k := f.auto_at + 1
	if k >= list.size(): return false
	var act: String = list[k]
	if act == "super_jump":
		if not may(f, act): return false
		used(f); jump(f, act); f.auto_at = k; return true
	if not may(f, act): return false
	say("cancel", f.who, {move = f.move, into = act}); used(f); begin(f, act); f.by_auto = true; f.auto_at = k; return true

func begin(f: Fighter, id: String) -> void:
	var m: Dictionary = f.moves[id]
	if m.kind != "follow": turn(f)
	f.low = not f.air and m.state == ["crouch"]
	put(f, "move"); f.move = id; f.struck = 0; f.counted = false; f.touched = m.kind == "follow"; f.landed = f.touched; f.armor_used = 0
	if m.meter_cost > 0:
		f.meter -= m.meter_cost; stop = maxi(stop, m.flash); f.vx = 0; f.vy = 0
		spot("super", f, {move = id, level = m.meter_cost / sys.meter.bar, stop = m.flash}); say("meter", f.who, {amount = f.meter, bars = f.meter / sys.meter.bar})
	elif m.kind == "special": earn(f, sys.meter.whiff_special)
	if not f.air: f.vx = 0
	spot("move", f, {move = id, type = m.kind})
func jump(f: Fighter, how: String) -> void:
	if f.air:
		f.djumps -= 1; f.vy = f.d.double_jump_vy; f.vx = aim(f) * f.d.jump_vx; var at_ := f.auto_at; put(f, "jump"); f.auto_at = at_; f.leap = how; turn(f)
		spot("jump", f, {"super": false, "air": true})
	else: put(f, "squat"); f.leap = how; f.vx = 0; f.low = false
func aim(f: Fighter) -> int: return [-1, 0, 1][(f.dirs[-1] - 1) % 3] if not f.dirs.is_empty() else 0
func dash(f: Fighter, dir: int) -> void:
	f.dash_dir = dir; f.low = false
	if f.air: f.adashes -= 1; f.vy = 0; put(f, "airdash")
	else:
		put(f, "dash" if dir > 0 else "backdash")
		if dir < 0: f.inv = maxi(f.inv, f.d.back_dash_invincible)
	spot("dash", f, {dir = dir, air = f.air})

# ---- Moving ----------------------------------------------------------------
func travel(f: Fighter) -> void:
	if f.held: return
	var fall := f.air; var g: int = sys.gravity.base
	match f.state:
		"idle", "crouch", "land", "win", "tired", "finisher", "finished", "rise", "down": if not f.air: f.vx = 0
		"walk": f.vx = f.d.walk_forward * f.face
		"back": f.vx = -f.d.walk_back * f.face
		"dash": f.vx = f.d.dash_vx * f.face
		"backdash": f.vx = f.d.back_dash_vx * f.face
		"airdash": f.vx = f.d.air_dash_vx * f.face * f.dash_dir; f.vy = 0; fall = false
		"roll": f.vx = sys.knockdown.roll_vx * f.dash_dir
		"squat":
			f.vx = 0
			if f.frame >= f.d.prejump:
				var big := f.leap == "super_jump"; f.vy = f.d.super_jump_vy if big else f.d.jump_vy; f.vx = (f.d.super_jump_vx if big else f.d.jump_vx) * aim(f)
				if f.auto_at >= 0: f.vx = f.d.super_jump_vx * f.face if absi(other(f).x - f.x) > NEAR else 0
				f.air = true; f.y = 1; fall = true; f.age[UP_AT] = Fighter.NEVER; var at_ := f.auto_at; put(f, "jump"); f.auto_at = at_; spot("jump", f, {"super": big, "air": false})
		"airhit": g += f.strain / sys.gravity.strain_per_step
		"hit", "block":
			if not f.air: f.vx = 0
		"move":
			var m := f.m(); var pushed := false
			for q: Dictionary in m.motion:
				if q.from <= f.frame and f.frame <= q.to:
					pushed = true; f.vx = q.vx * f.face
					if q.vy != 0: f.vy = q.vy; f.air = true; f.y = maxi(f.y, 1); fall = false
			if not pushed and not f.air: f.vx = 0
			if m.kind == "follow" or m.kind == "super" and f.air: fall = false; f.vy = 0; if not pushed: f.vx = 0
			if vanishes(f): fall = false; f.vx = 0; f.vy = 0
	if f.slide != 0:          # pushed back: a quarter of what is left in every tick
		var s: int = (absi(f.slide) + sys.ground_push.divider - 1) / sys.ground_push.divider * signi(f.slide); f.slide -= s
		var to: int = f.x + s; var edge := clampi(to, sys.stage.wall_left, sys.stage.wall_right); f.x = edge
		if f.state in ["hit", "block"]: spill[f.who] = edge - to          # with the wall behind, the other one is pushed
	if fall: f.vy = maxi(sys.gravity.max_fall, f.vy - g)
	f.x += f.vx
	if not f.air: return
	f.y += f.vy if f.state != "airdash" else 0
	if f.state == "airhit" and f.bounce == "wall" and f.wall_used < sys.combo.wall_bounces:
		if (f.x - f.bounce_from) * f.bounce_dir >= sys.combo.wall_distance or f.x <= sys.stage.wall_left or f.x >= sys.stage.wall_right:
			f.wall_used += 1; f.bounce = ""; f.vx = f.bounce_vx * f.bounce_dir; f.vy = f.bounce_vy; f.x = clampi(f.x, sys.stage.wall_left, sys.stage.wall_right); spot("wall", f)
	if f.y <= 0: touch(f)
func vanishes(f: Fighter) -> bool: return f.state == "move" and not f.m().teleport.is_empty() and f.frame == f.m().teleport.tick
func vanish(f: Fighter, t: Dictionary, o: Vector2i) -> void:
	var from := Vector2i(f.x, f.y); f.x = clampi(o.x - t.x * f.face, sys.stage.wall_left, sys.stage.wall_right)
	var high := f.air or o.y > 0; f.y = maxi(o.y, 1) if high else 0; f.air = high; f.vx = 0; f.vy = 60 if high else 0; f.face = f.face if o.x == f.x else 1 if o.x > f.x else -1
	say("teleport", f.who, {x = from.x, y = from.y, to_x = f.x, to_y = f.y})
func touch(f: Fighter) -> void:          # the floor
	f.y = 0
	if f.state == "airhit":
		if f.bounce == "ground" and f.ground_used < sys.combo.ground_bounces:
			f.ground_used += 1; f.bounce = ""; f.vx = f.bounce_vx * f.bounce_dir; f.vy = f.bounce_vy; f.y = 1; spot("ground", f); return
		f.air = false; f.vx = 0; f.vy = 0; f.slide = 0; put(f, "down"); f.slip = false; f.stun = 0; spot("down", f, {hard = f.hard}); return
	f.air = false; f.vy = 0; refresh(f)
	if f.state == "block": f.vx = 0; f.low = low_now(f); return
	var wait: int = f.d.land
	if f.state == "move": wait = maxi(wait, f.m().landing)
	f.vx = 0; put(f, "land"); f.lag = wait; f.auto_at = -1; f.low = false; spot("land", f)
func carry(f: Fighter) -> void:          # somebody holds him
	var o := other(f); var m := o.m()
	if m.is_empty(): return
	for q: Dictionary in m.hold:
		if q.from <= o.frame and o.frame <= q.to:
			f.x = o.x + q.x * o.face; f.y = o.y + q.y; f.air = f.y > 0
			var edge := clampi(f.x, sys.stage.wall_left, sys.stage.wall_right); o.x += edge - f.x; f.x = edge
func settle() -> void:          # walls, bodies, the edge of the picture
	var a := p[0]; var b := p[1]; var lo: int = sys.stage.wall_left; var hi: int = sys.stage.wall_right
	a.x = clampi(a.x, lo, hi); b.x = clampi(b.x, lo, hi)
	if absi(a.x - b.x) > sys.stage.max_distance:
		var more: int = absi(a.x - b.x) - sys.stage.max_distance; var way := signi(a.x - b.x)
		var am := maxi(0, (a.x - a.px) * way); var bm := maxi(0, (b.px - b.x) * way)
		var half := (more + 1) / 2          # an odd millimetre is given to both
		a.x -= (half if am == bm else more if am > bm else 0) * way; b.x += (half if am == bm else more if am < bm else 0) * way
	if a.held or b.held or a.state in ["down", "roll", "finished"] or b.state in ["down", "roll", "finished"]: return
	if a.air or b.air: return          # bodies only push each other on the floor
	var need: int = (a.body()[2] + b.body()[2]) / 2; var d := b.x - a.x
	for f: Fighter in [a, b]:          # who lands on somebody in the corner comes out on the open side
		var o := other(f); var wall := lo if absi(o.x - lo) < absi(o.x - hi) else hi
		if f.state == "land" and f.frame == 0 and absi(o.x - wall) < need and absi(f.x - wall) <= absi(o.x - wall) + need / 2 and o.state != "land": f.x = o.x + (need if wall == lo else -need); return
	if absi(d) >= need: return
	var side := 1 if d > 0 or d == 0 and (b.px > a.px or b.px == a.px and a.face > 0) else -1
	var gap := need - absi(d); b.x += (gap + 1) / 2 * side; a.x -= (gap + 1) / 2 * side
	var bx := clampi(b.x, lo, hi); a.x += bx - b.x; b.x = bx
	var ax := clampi(a.x, lo, hi); b.x = clampi(b.x + ax - a.x, lo, hi); a.x = ax

# ---- Hitting ---------------------------------------------------------------
static func meets(ax: int, ay: int, af: int, a: Array, bx: int, by: int, bf: int, b: Array) -> bool:
	var l: int = ax + a[0] if af > 0 else ax - a[0] - a[2]; var r: int = bx + b[0] if bf > 0 else bx - b[0] - b[2]
	return l < r + b[2] and r < l + a[2] and ay + a[1] < by + b[1] + b[3] and by + b[1] < ay + a[1] + a[3]
func reach(x: int, y: int, face: int, boxes: Array, v: Fighter) -> Vector2i:          # where they meet, or x = -1000000
	for h: Array in v.boxes():
		for a: Array in boxes:
			if meets(x, y, face, a, v.x, v.y, v.face, h):
				var l: int = x + a[0] if face > 0 else x - a[0] - a[2]; var r: int = v.x + h[0] if v.face > 0 else v.x - h[0] - h[2]
				return Vector2i((maxi(l, r) + mini(l + a[2], r + h[2])) / 2, (maxi(y + a[1], v.y + h[1]) + mini(y + a[1] + a[3], v.y + h[1] + h[3])) / 2)
	return Vector2i(-1000000, 0)
func open_to(v: Fighter, h: Dictionary, a: Fighter) -> bool:
	if h.level == "locked": return v.held
	if v.held or v.hp <= 0 or v.safe_from(h.level, a.air): return false
	if h.level == "grab": return not v.air and not v.state in ["hit", "block", "down", "squat"] and v.safe == 0
	if h.level == "grab_air" and not v.air: return false
	if v.strain >= sys.strain.limit and h.then == "" and v.reeling(): return false
	if v.state == "down": return h.otg > 0 and v.otg_used < sys.combo.otg and v.frame < sys.knockdown.otg_until
	return true
func strike(froze: Array) -> void:
	var due := []
	if phase == "fight":
		for f in p:
			if froze[f.who] or f.state != "move": continue
			var v := other(f); var m := f.m()
			for i in m.hits.size():
				var h: Dictionary = m.hits[i]
				if f.struck & (1 << i) or f.frame < h.from or f.frame > h.to or not open_to(v, h, f): continue
				var at_ := Vector2i(v.x, v.y + v.d.height / 2) if h.level == "locked" else reach(f.x, f.y, f.face, h.boxes, v)
				if at_.x > -1000000: due.append([f, v, h, i, at_, f.move, i == m.hits.size() - 1]); break
			if f.frame == m.startup and m.startup > 0: spot("active", f, {move = f.move, sound = m.sound, fx = m.fx})
		if due.size() == 2:          # both at once: a grip loses against a blow, two grips cancel out
			var g := due.map(func(q: Array) -> bool: return q[2].level.begins_with("grab"))
			if g[0] and g[1]: part(p[0], p[1]); due = []
			elif g[0]: due.remove_at(0)
			elif g[1]: due.remove_at(1)
			elif due[0][2].then != "" and due[1][2].then != "": part(p[0], p[1]); due = []
			elif due[0][2].then != "": due.remove_at(1)          # a blow that takes hold wins against one that does not
			elif due[1][2].then != "": due.remove_at(0)
		var faces := [p[0].face, p[1].face]; fury = [rage_damage(p[0]), rage_damage(p[1])]
		for q: Array in due: q[0].struck |= 1 << q[3]; land(q[0], q[1], q[2], q[5], faces[q[0].who], q[4], false, q[6])
	for f: Fighter in p.filter(func(q: Fighter) -> bool: return q.state == "burst"):
		var w: Dictionary = sys.outbreak.burst; var v := other(f)
		if f.frame >= w.startup and f.frame < w.startup + w.active and f.struck == 0 and not v.held and reach(f.x, f.y, f.face, [w.box], v).x > -1000000:
			f.struck = 1
			if v.state in ["hit", "airhit", "down", "thrown"]: continue
			if v.state == "move": v.follow = ""
			v.stun = w.stun; v.slide = w.push * (1 if v.x > f.x else -1); put(v, "airhit" if v.air else "hit"); v.hard = false
			if v.air: v.vx = v.slide / w.stun; v.slide = 0
	for s: Dictionary in shots.duplicate():
		var f := p[s.who]; var v := other(f); var h: Dictionary = f.moves[s.move].projectiles[s.n].hit
		if phase == "fight" and not v.held and open_to(v, h, f):
			var at_ := reach(s.x, s.y, s.face, h.boxes, v)
			if at_.x > -1000000: f.touched = f.touched or f.move == s.move; end_shot(s, true); land(f, v, h, s.move, s.face, at_, true, true)

func guards(v: Fighter, h: Dictionary, a: Fighter) -> bool:
	if h.level in ["grab", "grab_air", "locked"]: return false
	if not (v.able() or v.state == "block" or v.state == "land" and v.frame >= v.lag - sys.guard.land_block_grace): return false
	var dir: int = v.dirs[-1] if not v.dirs.is_empty() else 5; var side := (dir - 1) % 3 - 1; var away := -1 if a.x > v.x else 1
	if side != away and v.state != "block": return false
	return v.air or h.level == "mid" or h.level == ("low" if dir <= 3 else "high")

func land(a: Fighter, v: Fighter, h: Dictionary, src: String, face: int, at_: Vector2i, shot: bool, last: bool) -> void:
	var m: Dictionary = a.moves[src]; var level: int = 4 if m.kind == "super" or src.begins_with("super") else 3 if m.kind in ["special", "launcher", "follow", "throw"] else LEVELS.get(m.input.press[0], 2)
	if not shot: a.touched = true
	if guards(v, h, a):
		v.low = not v.air and v.dirs[-1] <= 3; var again := v.state == "block"; put(v, "block"); v.stun = h.blockstun; v.level = level; v.spent = v.spent and again; v.slide = h.push_block * face; v.face = -face
		if v.air: v.vx = 20 * face; v.slide = 0
		var chip: int = 0 if v.rage > 0 and sys.outbreak.rage.no_chip else h.chip
		if chip > 0: v.hp = maxi(0 if h.floor in sys.guard.chip_can_ko else 1, v.hp - chip); v.red = v.hp
		freeze(a, v, h.hitstop, shot); earn(a, h.meter * sys.meter.block_percent / 100)
		say("block", v.who, {by = a.who, move = src, x = at_.x, y = at_.y, face = face, chip = chip, guard = "air" if v.air else "crouch" if v.low else "stand", level = level, stop = h.hitstop}); return
	if v.state == "move" and not h.level in ["grab", "grab_air", "locked"]:
		for w: Dictionary in v.m().armor:
			if w.from <= v.frame and v.frame <= w.to and v.armor_used < w.hits:
				v.armor_used += 1; hurt(v, h.damage); a.landed = a.landed or not shot; freeze(a, v, h.hitstop, shot); earn(a, h.meter); v.red = v.hp
				say("armor", v.who, {by = a.who, move = src, x = at_.x, y = at_.y, damage = h.damage}); return
	if not shot: a.landed = true
	var fresh_ := not v.reeling(); var was_down := v.state == "down"; var in_air := v.air or was_down
	if fresh_: v.strain = 0; v.combo = 0; v.combo_damage = 0; v.uses = {}; v.wall_used = 0; v.ground_used = 0; v.otg_used = 0; v.counter = v.state == "move" and v.frame < v.m().startup + v.m().active and h.damage > 0
	if was_down: v.otg_used += 1; spot("otg", v, {by = a.who})
	# strain: every combo gets heavier until nothing hits any more (DESIGN.md)
	var more: int = h.juggle
	if shot or not a.counted:
		if h.level != "locked": more += sys.strain.repeat_extra * v.uses.get(src, 0)
		v.uses[src] = v.uses.get(src, 0) + 1
		if not shot: a.counted = true
	if a.rage > 0: more = (more + sys.outbreak.rage.strain_divider - 1) / sys.outbreak.rage.strain_divider
	var lifted: bool = in_air or h.react != "stagger"
	var pct := maxi(sys.strain.stun_min_percent, 100 - v.strain * sys.strain.stun_loss_num / sys.strain.stun_loss_den)
	v.stun = maxi(1, (h.air_hitstun if lifted else h.hitstun) * pct / 100) + (sys.combo.counter_hit_stun_bonus if fresh_ and v.counter else 0)
	var damage := 0
	if h.damage > 0:
		v.combo += 1; var start: int = sys.scaling.throw_start_percent if v.uses.has("throw") else 100
		v.scale = maxi(sys.scaling.floor[h.floor], start - sys.scaling.loss_per_hit * maxi(0, v.combo - 1 - sys.scaling.free_hits))
		damage = h.damage * (v.scale * sys.scaling.auto_combo_percent / 100 if a.by_auto and not shot else v.scale) / 100
		if fresh_ and v.counter: damage = damage * sys.combo.counter_hit_damage_percent / 100
		if a.rage > 0: damage = damage * fury[a.who] / 100
		damage = maxi(1, damage); hurt(v, damage); v.combo_damage += damage
	v.strain += more; freeze(a, v, h.hitstop, shot); earn(a, h.meter); earn(v, h.meter * sys.meter.victim_percent / 100)
	v.level = level; v.face = -face; v.slide = 0; v.follow = ""
	say("hit", v.who, {by = a.who, move = src, x = at_.x, y = at_.y, face = face, damage = damage, total = v.combo_damage, combo = v.combo, level = level, counter = fresh_ and v.counter, air = in_air, otg = was_down, sound = h.sound, fx = h.fx, stop = h.hitstop})
	if h.then != "":
		v.held = true; v.vx = 0; v.vy = 0; put(v, "thrown"); a.follow = h.then; v.breakable = sys.throw.break_window if h.level == "grab" else 0
		if a.stop == 0: a.stop = 1
		if h.level.begins_with("grab"): say("throw", v.who, {by = a.who, x = at_.x, y = at_.y, move = src})
		return
	if h.level == "locked" and not last: return
	v.held = false; v.breakable = 0
	if lifted:
		v.air = true; v.y = maxi(v.y, 1); put(v, "airhit"); v.hard = h.react == "knockdown"; v.vx = h.launch[0] * face; v.vy = h.launch[1]
		if h.bounce != "": v.bounce = h.bounce; v.bounce_vx = h.bounce_launch[0]; v.bounce_vy = h.bounce_launch[1]; v.bounce_from = v.x; v.bounce_dir = face
		if h.react == "launch" and not in_air: say("launch", v.who, {by = a.who, move = src, x = v.x, y = v.y})
	else: v.low = v.state == "crouch" or v.low and v.state != "move"; put(v, "hit"); v.slide = h.push * face
	if not shot and a.state == "move" and a.air and not h.self_launch.is_empty(): a.vx = h.self_launch[0] * face; a.vy = h.self_launch[1]
func freeze(a: Fighter, v: Fighter, ticks: int, shot: bool) -> void:
	v.stop = maxi(v.stop, ticks) if a.stop > 0 and not shot else ticks
	if not shot: a.stop = maxi(a.stop, ticks)
func hurt(v: Fighter, n: int) -> void: v.hp = maxi(0, v.hp - n)
func earn(f: Fighter, n: int) -> void:
	var was: int = f.meter / sys.meter.bar; f.meter = mini(sys.meter.max, f.meter + n)
	if f.meter / sys.meter.bar != was: say("meter", f.who, {amount = f.meter, bars = f.meter / sys.meter.bar})
func part(a: Fighter, b: Fighter) -> void:          # a throw is broken
	for f: Fighter in [a, b]:
		f.held = false; f.follow = ""; f.stop = 0; f.air = false; f.y = 0; f.vx = 0; f.vy = 0; put(f, "hit"); f.stun = sys.throw.break_ticks; f.combo = 0; f.strain = 0; f.uses = {}
		f.slide = (1 if f.x > other(f).x or f.x == other(f).x and f.who == 1 else -1) * sys.throw.break_push
	spot("throw_tech", a, {by = b.who})
func shove(f: Fighter) -> void:          # push block
	f.spent = true; f.stun = maxi(f.stun, sys.guard.push_block_ticks); var o := other(f); o.slide = sys.guard.push_block_distance * (1 if o.x > f.x else -1); used(f); spot("push_block", f, {by = o.who})

# ---- Projectiles -----------------------------------------------------------
func throw_shots(f: Fighter) -> void:
	if f.state != "move" or f.stop > 0: return
	var m := f.m()
	for n in m.projectiles.size():
		var q: Dictionary = m.projectiles[n]
		if q.tick != f.frame or f.struck & (1 << (20 + n)): continue
		f.struck |= 1 << (20 + n); shot_id += 1; var high := f.air
		var s := {id = shot_id, who = f.who, move = f.move, n = n, x = f.x + q.x * f.face, y = q.y + (f.y if high else 0), vx = (q.air_vx if high else q.vx) * f.face, vy = q.air_vy if high else q.vy, face = f.face, age = 0, life = q.life, power = q.durability, fx = q.fx}
		shots.append(s); say("shot", f.who, {id = s.id, move = s.move, x = s.x, y = s.y, face = s.face, fx = s.fx})
func fly() -> void:
	for s: Dictionary in shots.duplicate():
		s.age += 1; s.x += s.vx; s.y += s.vy
		if s.age >= s.life or s.y < -200 or absi(s.x) > sys.stage.wall_right + 1500: end_shot(s, false)
	for a: Dictionary in shots.duplicate():
		for b: Dictionary in shots.duplicate():
			if a.who != 0 or b.who != 1 or not a in shots or not b in shots: continue
			var ha: Dictionary = p[0].moves[a.move].projectiles[a.n].hit; var hb: Dictionary = p[1].moves[b.move].projectiles[b.n].hit
			if meets(a.x, a.y, a.face, ha.boxes[0], b.x, b.y, b.face, hb.boxes[0]):
				a.power -= sys.projectile.clash_costs; b.power -= sys.projectile.clash_costs; say("clash", -1, {x = (a.x + b.x) / 2, y = (a.y + b.y) / 2 + 200})
				for s: Dictionary in [a, b]: if s.power <= 0: end_shot(s, false)
func end_shot(s: Dictionary, hit: bool) -> void: shots.erase(s); say("shot_end", s.who, {id = s.id, x = s.x, y = s.y, hit = hit, fx = s.fx})

# ---- Getting older ---------------------------------------------------------
func age(f: Fighter) -> void:
	if f.inv > 0: f.inv -= 1
	if f.safe > 0: f.safe -= 1
	if f.rage > 0:
		f.rage -= 1
		if f.rage == 0: spot("rage_end", f)
	if f.stop > 0: return          # it was hit, or has hit, in this very tick
	if f.held:
		f.frame += 1
		if other(f).state != "move" or not other(f).move.ends_with("_hit") and other(f).follow == "": release(f)
		return
	f.frame += 1
	match f.state:
		"move":
			var m := f.m()
			if f.frame >= m.startup + m.active + m.recovery:
				if other(f).held: release(other(f))
				f.follow = ""; put(f, "jump" if f.air else "idle")
				if not f.air or f.auto_at < f.d.auto_combo.size() - 1: f.auto_at = -1; f.low = false
				if not f.air: f.vx = 0
		"dash": if f.frame >= f.d.dash_ticks: put(f, "idle"); f.vx = 0
		"backdash": if f.frame >= f.d.back_dash_ticks: put(f, "idle"); f.vx = 0
		"airdash": if f.frame >= f.d.air_dash_ticks: put(f, "jump")
		"land": if f.frame >= f.lag: put(f, "idle")
		"burst": if f.frame >= sys.outbreak.burst.startup + sys.outbreak.burst.active + sys.outbreak.burst.recovery: put(f, "jump" if f.air else "idle")
		"hit":
			f.stun -= 1
			if f.stun <= 0: loose(f); f.safe = sys.throw.safe_after_stun; put(f, "idle"); f.low = false
		"block":
			f.stun -= 1
			if f.stun <= 0: f.spent = false; f.safe = sys.throw.safe_after_stun; put(f, "jump" if f.air else "idle")
		"airhit":
			f.stun -= 1
			if f.stun == 0 and f.hp > 0:
				if f.hard: f.slip = true          # falls to the floor, but nothing reaches him any more
				else: loose(f); put(f, "recover"); f.inv = sys.knockdown.air_recover_invincible; f.vx = f.d.jump_vx * aim(f); f.vy = maxi(f.vy, 40); spot("tech", f)
		"recover": if f.frame >= sys.knockdown.air_recover_ticks: put(f, "jump"); refresh(f)
		"down":
			if f.hp > 0 and f.frame >= sys.knockdown.down_ticks and phase != "over":
				loose(f); var side := aim(f); f.hard = false; f.inv = sys.knockdown.rise_invincible
				if side != 0: f.dash_dir = side; put(f, "roll")
				else: put(f, "rise"); f.lag = sys.knockdown.quick_rise_ticks if low_now(f) else sys.knockdown.rise_ticks
				spot("rise", f)
		"rise": if f.frame >= f.lag: put(f, "idle"); f.safe = sys.throw.safe_after_stun
		"roll": if f.frame >= sys.knockdown.roll_ticks: put(f, "idle"); f.vx = 0; turn(f); f.safe = sys.throw.safe_after_stun
func struggle(f: Fighter) -> void:          # out of a throw
	f.breakable -= 1
	if f.age[BIT.T] <= sys.throw.break_window: part(f, other(f))
func release(f: Fighter) -> void:          # the hold ended without a last blow
	f.held = false; f.breakable = 0; f.air = f.y > 0; f.stun = 20; put(f, "airhit" if f.air else "hit")
func loose(f: Fighter) -> void:          # a combo is over
	if f.combo > 0: spot("combo_end", f, {by = 1 - f.who, hits = f.combo, damage = f.combo_damage})
	f.combo = 0; f.combo_damage = 0; f.strain = 0; f.scale = 100; f.uses = {}; f.stun = 0; f.slide = 0; f.wall_used = 0; f.ground_used = 0; f.otg_used = 0; f.slip = false; f.counter = false; f.red = f.hp
	if rules.refill:          # training room
		f.hp = f.d.health; f.red = f.hp
		if rules.full: other(f).meter = sys.meter.max; f.meter = sys.meter.max

# ---- Outbreak: once a round, out of trouble (burst) or into a rage ----------
func outbreak(f: Fighter) -> bool:
	if f.bursts >= sys.outbreak.uses_per_round or f.held: return false
	var o: Dictionary = sys.outbreak; var idle: bool = f.able() or f.state == "move" and f.touched and f.m().kind in ["normal", "launcher"]
	if not idle and not f.state in ["hit", "airhit", "block"]: return false
	f.bursts += 1; used(f)
	if idle:
		f.rage = o.rage.ticks_over_half if f.hp * 2 > f.d.health else o.rage.ticks_under_half if f.hp * 4 > f.d.health else o.rage.ticks_under_quarter; stop = maxi(stop, o.rage.flash)
		spot("outbreak", f, {type = "rage", stop = stop, ticks = f.rage}); return true
	loose(f); f.stop = 0; put(f, "burst"); f.struck = 0; f.inv = o.burst.invincible; f.vx = 0; f.vy = 0; f.low = false; spot("outbreak", f, {type = "burst", stop = 0, ticks = 0}); return true
func rage_damage(f: Fighter) -> int:
	var o: Dictionary = sys.outbreak.rage; return o.damage_over_half if f.hp * 2 > f.d.health else o.damage_under_half if f.hp * 4 > f.d.health else o.damage_under_quarter
