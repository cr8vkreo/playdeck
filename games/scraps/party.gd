extends RefCounted
# The board game: roll, walk, see what the space does, play a small game, and buy a golden spool when you can. No picture in here.
const Games := preload("games.gd")
const PRICE := 20; const SPACES := 28
const KINDS := "+-+?+-+>+?-+!+-+?+-+>+-?++-!"             # + three buttons, - three lost, ? surprise, > spring, ! take from a friend
signal said(what: String, more: Variant)
var men: Array = []; var rounds := 5; var round_ := 1; var now := 0; var state := "intro"; var t := 0.0; var die := 1; var left := 0; var spool := 12; var game := ""; var old: Array = []; var luck := RandomNumberGenerator.new(); var line := ""; var sub := ""; var paid: Array = []; var yes := true; var prizes: Array = []; var auto := false
func start(seats: Array, many: int) -> void:
	luck.randomize(); rounds = many; for s: Dictionary in seats: men.append({cpu = s.cpu, at = 0, buttons = 10, spools = 0, wins = 0, sum = 10, last = 0, hopped = 9.0, from = 0})
	spool = luck.randi_range(8, 18); to("intro")
func to(s: String) -> void: state = s; t = 0.0; said.emit(s, null)
func kind(i: int) -> String: return KINDS[posmod(i, SPACES)]
func give(i: int, n: int) -> void:
	var m: Dictionary = men[i]; var was: int = m.buttons; m.buttons = clampi(m.buttons + n, 0, 999); m.sum += maxi(0, n); said.emit("plus" if n >= 0 else "minus", [i, m.buttons - was])
func rank() -> Array:
	var o: Array = range(men.size()); o.sort_custom(func (a: int, b: int) -> bool: return men[a].spools * 1000 + men[a].buttons > men[b].spools * 1000 + men[b].buttons); return o
func place(i: int) -> int: var mine: int = men[i].spools * 1000 + men[i].buttons; return men.filter(func (m: Dictionary) -> bool: return m.spools * 1000 + m.buttons > mine).size()
# press: the one whose turn it is pressed jump. way: left or right on the stick, for yes and no.
func step(dt: float, press: bool, way: int) -> void:
	t += dt; var m: Dictionary = men[now]; for q: Dictionary in men: q.hopped += dt
	var cpu: bool = m.cpu or auto
	match state:
		"intro": if t > 2.6 or (press and t > 0.5): to("roll")
		"roll":
			die = 1 + int(t * 17.0) % 6
			if (press and t > 0.35) or (cpu and t > 0.9 + 0.25 * now): die = luck.randi_range(1, 6); left = die; to("rolled")
		"rolled": if t > 0.75: to("walk")
		"walk":
			if t < 0.30: return
			t = 0.0
			if left <= 0: land(); return
			m.from = m.at; m.at = (m.at + 1) % SPACES; m.hopped = 0.0; left -= 1; said.emit("hop", now); if m.at == 0: give(now, 5); said.emit("lap", now)
			if m.at == spool:
				if m.buttons >= PRICE: yes = true; to("offer")
				else: line = "A golden spool!"; sub = "It costs %d buttons. You have %d." % [PRICE, m.buttons]; said.emit("poor", now)
		"offer":
			if t < 0.4: return
			if way != 0 and not cpu: yes = way < 0
			if press and not cpu or cpu and t > 1.2:
				if yes: m.buttons -= PRICE; m.spools += 1; said.emit("spool", now); spool = posmod(spool + luck.randi_range(7, SPACES - 7), SPACES); to("bought")
				else: to("walk")
		"bought": if t > 2.2: to("walk")
		"land": if t > 1.7: next()
		"wheel": if t > 2.4: to("card")
		"card": if t > 3.0 or (press and t > 0.8): to("mini")
		"pay": if t > 4.0 or (press and t > 1.2): after()
		"prize":
			if t < 0.9 or (t < 2.6 and not press): return
			prizes.pop_front()
			if prizes.is_empty(): to("end")
			else: award()
func land() -> void:
	var m: Dictionary = men[now]; var k := kind(m.at); var last := round_ == rounds; to("land"); var big := 6 if last else 3
	match k:
		"+": line = "+%d buttons" % big; sub = "Everything counts twice in the last round" if last else ""; give(now, big)
		"-": line = "-%d buttons" % mini(big, m.buttons); sub = ""; give(now, -big)
		">": line = "Spring!"; sub = "Three spaces further"; left = 3; said.emit("spring", now)
		"!":
			var o := richest(); if o < 0: line = "Nobody has anything"; sub = ""; return
			var n := mini(5, men[o].buttons); line = "Helping hands"; sub = "%d buttons from player %d" % [n, o + 1]; give(o, -n); give(now, n)
		"?": surprise()
func richest() -> int:
	var best := -1; for i in men.size(): if i != now and men[i].buttons > 0 and (best < 0 or men[i].buttons > men[best].buttons): best = i
	return best
func surprise() -> void:
	var m: Dictionary = men[now]; said.emit("present", now)
	match luck.randi_range(0, 5):
		0: line = "A full pocket"; sub = "+10 buttons"; give(now, 10)
		1: line = "A hole in the pocket"; sub = "Half of your buttons are gone"; give(now, -(m.buttons / 2))
		2:
			var o := (now + luck.randi_range(1, men.size() - 1)) % men.size(); line = "Swap!"; sub = "You and player %d change places" % (o + 1); var a: int = m.at; m.at = men[o].at; men[o].at = a; m.from = m.at; men[o].from = men[o].at; said.emit("swap", [now, o])
		3: line = "Birthday"; sub = "Two buttons from everybody"; for i in men.size(): if i != now: var n := mini(2, men[i].buttons); give(i, -n); give(now, n)
		4: line = "Buttons for all"; sub = "+5 each"; for i in men.size(): give(i, 5)
		5: line = "The spool rolls away"; sub = "It has a new place"; spool = posmod(spool + luck.randi_range(7, SPACES - 7), SPACES); said.emit("moved", spool)
func next() -> void:
	if kind(men[now].at) == ">" and left > 0: to("walk"); return
	left = 0; now += 1
	if now < men.size(): to("roll"); return
	now = 0; var free: Array = Games.LIST.map(func (q: Array) -> String: return q[0]).filter(func (g: String) -> bool: return not g in old); game = free[luck.randi() % free.size()]; old.append(game); if old.size() > 4: old.pop_front()
	to("wheel")
func result(places: Array) -> void:
	paid = []
	for i in men.size():
		var n: int = [10, 6, 3, 1][clampi(places[i], 0, 3)]; paid.append([places[i], n]); if places[i] == 0: men[i].wins += 1
		give(i, n)
	to("pay")
func after() -> void:
	round_ += 1; if round_ <= rounds: to("roll"); return
	round_ = rounds; prizes = []
	for q: Array in [["wins", "Most small games won"], ["sum", "Most buttons collected"]]:
		var best := 0; for m: Dictionary in men: best = maxi(best, m[q[0]])
		var who := range(men.size()).filter(func (i: int) -> bool: return men[i][q[0]] == best and best > 0); if who.size() > 0 and who.size() < men.size(): prizes.append([q[1], who])
	if prizes.is_empty(): to("end")
	else: award()
func award() -> void:
	line = prizes[0][0]; sub = "A golden spool for " + " and ".join(prizes[0][1].map(func (i: int) -> String: return "player %d" % (i + 1))); for i: int in prizes[0][1]: men[i].spools += 1
	to("prize"); said.emit("spool", prizes[0][1][0])
