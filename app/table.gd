extends Node
# What the party plays. The host picks a game (party.gd carries the choice to
# everybody) and this seats each member: in the match, among those who watch,
# or, in a game for many, with everybody else.
#
# game.json says how many a game takes:
#   "seats": {"least": 2, "most": 2, "watch": true}
# Two players get a connection of their own that runs in lockstep (duel.gd).
# Games for more share the party's connections (crowd.gd). Whoever watches gets
# what the two players press and plays the same match from it (gallery.gd).
signal called                # the host picked something new for us
signal ready_now             # the open game can go to its online pages
signal troubled(why)
const TRIES := 5
var party
var duel
var gallery
var crowd
var catalog := func (): return {}   # id -> {build, title, least, most, watch}
var here := ""               # the open game, when it can be played together
var game
var layer
var n := 0                   # the table we sit at
var part := ""               # "play", "watch" or ""
var staying := false         # chose to stay in the launcher this time
var tries := 0
var again := 0

func setup(p, d, g, c):
	party = p
	duel = d
	gallery = g
	crowd = c
	party.moved.connect(update)
	party.changed.connect(update)
	party.note.connect(hear)
	party.games = func ():
		var out := {}
		var all: Dictionary = catalog.call()
		for id in all: out[id] = all[id].build
		return out
	party.doing = doing
	duel.link.introduce.connect(func (note):
		if part == "play" and duel.peer != "": party.tell(duel.peer, note.merged({type = "rtc", k = n})))
	duel.closed.connect(func (_why): again = Time.get_ticks_msec() + 3000)
	duel.changed.connect(func ():
		if duel.together(): tries = 0
		tell_ready())
	gallery.changed.connect(tell_ready)
	crowd.changed.connect(tell_ready)

# ---- What is on ------------------------------------------------------------

func on() -> bool: return not party.table.is_empty()

func many() -> bool: return on() and party.table.most > 2

func role() -> String:
	if not on(): return ""
	if party.table.seats.has(party.friends.me): return "play"
	return "watch"

# The room the open game talks to.
func room():
	return gallery if part == "watch" else crowd if many() else duel

func other() -> String:
	for s in party.table.get("seats", []):
		if s != party.friends.me: return s
	return ""

# Empty when we can go; otherwise what is in the way.
func obstacle() -> String:
	if not on(): return "Nothing is on."
	var mine: Dictionary = catalog.call().get(party.table.game, {})
	if mine.is_empty(): return "You need %s for this. Look under Updates." % party.table.title
	if mine.build != party.table.build: return "Your %s is a different version. Look under Updates." % party.table.title
	if role() == "watch" and not party.table.watch: return "%s cannot be watched yet." % party.table.title
	return ""

func same_game() -> bool: return on() and here == party.table.game

func doing() -> String:
	if not on(): return ""
	if not same_game(): return "stay" if staying else ""
	return part

func versus() -> String:
	return " vs ".join(party.table.seats.map(party.name_of)) if on() else ""

# ---- The host's side -------------------------------------------------------

# Everybody who could sit down, the host first.
func able(id: String) -> Array:
	var info: Dictionary = catalog.call().get(id, {})
	if info.is_empty(): return []
	var out := [party.friends.me]
	for peer in party.members:
		if party.members[peer].heard and party.members[peer].games.get(id, "") == info.build: out.append(peer)
	return out

# Why this cannot start with these players; empty when it can.
func refusal(id: String, seats: Array) -> String:
	var info: Dictionary = catalog.call().get(id, {})
	if info.is_empty(): return "This game cannot be played together yet."
	if not party.host(): return "%s is the host and picks the game." % party.name_of(party.boss)
	for s in seats:
		if s != party.friends.me and not party.members.has(s): return "Somebody you picked has left."
		if not s in able(id): return "%s needs the same version of %s. Both of you: look under Updates." % [party.name_of(s), info.title]
	if seats.size() < info.least: return "Pick %d players." % info.least if info.least == info.most else "Pick at least %d players." % info.least
	if seats.size() > info.most: return "%s takes %d players." % [info.title, info.most]
	return ""

func start(id: String, seats: Array) -> String:
	var why := refusal(id, seats)
	if why != "": return why
	var info: Dictionary = catalog.call()[id]
	staying = false
	party.set_table({game = id, build = info.build, title = info.title, seats = seats.duplicate(), least = info.least, most = info.most, watch = info.watch})
	return ""

func end():
	if party.host() and on(): party.set_table({})

# ---- Sitting down ----------------------------------------------------------

func update():
	if not party.live() or not on():
		if n: stand_up()
		return
	# A seat is empty: the host closes this one and picks again.
	if party.host():
		for s in party.table.seats:
			if s != party.friends.me and not party.members.has(s):
				if party.table.seats.size() - 1 < party.table.least or party.table.most == 2: return party.set_table({})
				var rest: Array = party.table.seats.filter(func (x): return x == party.friends.me or party.members.has(x))
				return party.set_table(party.table.merged({seats = rest}, true))
	if party.table.n == n:
		if part == "watch": gallery.look()
		if many(): crowd.look()
		return
	n = party.table.n
	staying = false
	tries = 0
	part = role()
	if part == "watch" or many(): duel.close()
	if part != "watch": gallery.close()
	if part == "watch" or not many(): crowd.close()
	if obstacle() == "": sit()
	called.emit()

func sit():
	if part == "watch": gallery.begin(n, party.table)
	elif many(): crowd.begin(n, party.table)
	else: pair()
	attach()

func pair():
	var who := other()
	if who == "" or (duel.phase != "idle" and duel.peer == who and duel.side == party.table.seats.find(party.friends.me)): return
	duel.close()
	duel.offer(party.games.call())
	duel.begin(party.table.seats[0] == party.friends.me, who, party.name_of(who), party.friends.nickname)

func stand_up():
	n = 0
	part = ""
	staying = false
	duel.close()
	gallery.close()
	crowd.close()
	called.emit()

func _process(_dt):
	# A connection that failed is tried again, a few times.
	if part != "play" or many() or duel.phase != "idle" or obstacle() != "" or not party.members.has(other()): return
	if tries >= TRIES or Time.get_ticks_msec() < again: return
	tries += 1
	again = Time.get_ticks_msec() + 8000
	pair()
	if tries == TRIES: troubled.emit("Couldn’t connect you and %s directly. Some routers and mobile networks block it." % party.name_of(other()))

func retry():
	tries = 0
	again = 0

func hear(src: String, p: Dictionary):
	if not p.get("k") is float or int(p.k) != n or n == 0: return
	match p.type:
		"rtc":
			if part == "play" and not many() and src == other():
				if duel.phase == "idle":
					# They started over before we noticed.
					again = 0
					pair()
				duel.link.introduced(p)
		"see": gallery.hear(src, p)
		"crowd": crowd.hear(src, p)

# ---- The open game ---------------------------------------------------------

func enter(id: String, opened, where):
	here = id
	game = opened
	layer = where
	staying = false
	duel.enter(id, opened if role() != "watch" and not many() else null, where)
	attach()
	party.hello_all()

func attach():
	if not is_instance_valid(game) or not same_game() or obstacle() != "": return
	if part == "watch": gallery.enter(here, game, layer)
	elif many(): crowd.enter(here, game, layer)
	elif duel.game != game: duel.enter(here, game, layer)
	tell_ready()

func tell_ready():
	if is_instance_valid(game) and same_game() and room().together(): ready_now.emit()

func leave_game():
	duel.leave_game()
	gallery.leave_game()
	crowd.leave_game()
	here = ""
	game = null
	layer = null
	staying = on()
	party.hello_all()

func in_fight() -> bool: return duel.in_fight() or gallery.in_fight()
