extends RefCounted
# Who somebody is: a line, a few words about themselves, what they play, their
# best trophies and when they were last here. One page for you and for every
# friend. It goes from launcher to launcher, sealed like every other note, and
# only to friends you accepted.
const Look = preload("look.gd")
const Keep = preload("keep.gd")
const Trophies = preload("trophies.gd")
const LINE := 48
const BIO := 160
const WHEN := ["", "Mornings", "Afternoons", "Evenings", "Late nights", "Weekends", "All the time"]

var lib
var who := ""                 # "" is you
var from := 0                 # the page to go back to
var editing := false
var draft := {}

func _init(library): lib = library

# ---- What is kept and sent --------------------------------------------------

# Our own: {line, bio, fav: a game's id or "", when, colour: -1 follows the theme, hide, games: shown}
func mine() -> Dictionary: return tidy(lib.wifi.config.get_value("friends", "card", {}))

static func tidy(v) -> Dictionary:
	var d: Dictionary = v if v is Dictionary else {}
	var F = load("res://friends.gd")
	return {line = F.clean(d.get("line"), LINE), bio = F.clean(d.get("bio"), BIO), fav = d.fav if d.get("fav") is String and (d.fav == "" or Trophies.fine(d.fav)) else "",
		when = whole(d.get("when"), 0, WHEN.size() - 1, 0), colour = whole(d.get("colour"), -1, Look.COLOURS.size() - 1, -1), hide = d.get("hide") is bool and d.hide, quiet = d.get("quiet") is bool and d.quiet}

static func whole(v, low: int, high: int, or_else: int) -> int:
	return clampi(int(v), low, high) if v is int or (v is float and is_finite(v)) else or_else

func write(d: Dictionary):
	if d == mine(): return
	lib.wifi.config.set_value("friends", "card", tidy(d))
	Keep.save(lib.wifi.config)
	lib.friends.share_card()

# What friends get.
func card() -> Dictionary:
	var me := mine()
	var out := {line = me.line, bio = me.bio, when = me.when, colour = me.colour if me.colour >= 0 else Look.colour, hide = me.hide, fav = "", games = []}
	if me.quiet: return out
	out.games = played()
	# When we played says when we were here.
	if me.hide:
		for g in out.games: g.last = 0
	var fav: String = me.fav
	if fav == "":
		var most := 0
		for g in played(99):
			if g.secs > most: most = g.secs; fav = g.id
	if lib.vault.installed.has(fav): out.fav = lib.studio.title_of(lib.vault.installed[fav])
	return out

func played(most := 3) -> Array:
	var out := []
	for id in lib.shown_games():
		var st: Dictionary = lib.stats(id)
		if int(st.get("last", 0)) > 0: out.append({id = lib.base_of(id), title = lib.studio.title_of(lib.vault.installed[id]), secs = int(st.seconds), last = int(st.last)})
	out.sort_custom(func (a, b): return a.last > b.last)
	return out.slice(0, most)

# A friend's, checked: it may hold anything.
static func clean(v) -> Dictionary:
	var d: Dictionary = v if v is Dictionary else {}
	var F = load("res://friends.gd")
	var out := tidy(d)
	out.erase("quiet")
	out.fav = F.clean(d.get("fav"), 24)
	out.colour = maxi(0, out.colour)
	out.games = []
	if d.get("games") is Array:
		var now := int(Time.get_unix_time_from_system())
		for g in d.games.slice(0, 3):
			if not g is Dictionary or not Trophies.fine(g.get("id")): continue
			var title: String = F.clean(g.get("title"), 24)
			if title != "": out.games.append({id = g.id, title = title, secs = whole(g.get("secs"), 0, 360000000, 0), last = whole(g.get("last"), 0, now, 0)})
	return out

static func ago(then: int, now := 0) -> String:
	var s := maxi(0, (now if now else int(Time.get_unix_time_from_system())) - then)
	if s < 120: return "just now"
	if s < 3600: return "%d minutes ago" % (s / 60)
	if s < 86400: return many(s / 3600, "hour")
	var d := s / 86400
	if d == 1: return "yesterday"
	if d < 14: return many(d, "day")
	if d < 60: return many(d / 7, "week")
	return many(d / 30, "month") if d < 365 else "over a year ago"

static func many(n: int, what: String) -> String: return "%d %s%s ago" % [n, what, "" if n == 1 else "s"]

static func first(s: String) -> String: return s.left(1).to_upper() + s.substr(1)

static func long(secs: int) -> String:
	return "%d h %02d min" % [secs / 3600, secs / 60 % 60] if secs >= 3600 else ("%d min" % (secs / 60) if secs >= 60 else "Just started")

# ---- Getting there and back --------------------------------------------------

func open(id := ""):
	lib.guide.close()
	if lib.tab != 14: from = lib.tab
	if editing: finish()
	who = id
	lib.change(14)

func back():
	if editing:
		finish()
		lib.refresh()
	else: lib.change(from if from != 14 else 0)

# Leaving the page keeps what was typed.
func finish():
	editing = false
	if not draft.is_empty(): write(draft)
	draft = {}

func start():
	editing = true
	draft = mine()
	lib.refresh()

func turn(key: String, value, x, y):
	draft[key] = value
	write(draft)
	lib.held_spot = Vector2(x, y)
	lib.refresh()

# ---- The page ----------------------------------------------------------------

func page():
	if who != "" and not lib.friends.peers.has(who): who = ""
	var own := who == ""
	if not own: editing = false
	var c: Dictionary = clean(card()) if own else clean(lib.friends.peers[who].get("card", {}))
	if editing: c.line = draft.line; c.bio = draft.bio
	var called: String = lib.friends.nickname if own else lib.friends.peers[who].name
	banner(c, own, called)
	if editing: form()
	else: about(c, own, called)
	games(c, own, called)

func banner(c: Dictionary, own: bool, called: String):
	var two := Look.swatch(c.colour)
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([two[1].darkened(0.25), two[0].darkened(0.32)])
	tex.width = 1190
	tex.height = 196
	tex.fill_to = Vector2(1, 0.4)
	var back_ = lib.image_at(tex, 45, 98, 1190, 196)
	back_.stretch_mode = TextureRect.STRETCH_SCALE
	lib.store.poster(back_, 1190, 196, 18.0, 0.0, 1190.0 / 196.0)
	lib.panel(73, 121, 150, 150, Color(1, 1, 1, 0.16), 75)
	lib.face_at(148, 196, 68, lib.friends.pic if own else lib.friends.picture_of(who), called)
	var disp: Font = preload("Display.ttf")
	var big := 46
	while big > 26 and disp.get_string_size(called.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 470: big -= 2
	lib.heading(250, 108, 520, 62, called.to_upper(), big)
	var peer: String = lib.friends.me if own else lib.friends.peers[who].peer
	lib.label(252, 166, 480, 26, lib.friends.tag_of(peer), 16, Color(1, 1, 1, 0.7), true)
	lib.label(252, 192, 520, 34, c.line if c.line != "" else ("Set a status so friends know what you’re up to." if own else ""), 20, Color(1, 1, 1, 0.95 if c.line != "" else 0.6))
	var here: bool = lib.friends.online if own else lib.friends.seen.has(who)
	lib.panel(253, 245, 12, 12, Color("3dffa0") if here else Color(1, 1, 1, 0.4), 6)
	lib.label(274, 234, 500, 34, lib.my_line().get_slice("   ·   #", 0) if own else lib.friend_line(who), 17, Color("8dffc8") if here else Color(1, 1, 1, 0.75), true)
	# How far they are.
	var whose: Dictionary = lib.trophies_by(who)
	var lvl := Trophies.level(lib.trophies.points(whose))
	lib.heading(800, 108, 130, 72, str(lvl), 58).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lib.label(800, 172, 130, 24, "LEVEL", 14, Color(1, 1, 1, 0.75), true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var many: Dictionary = lib.trophies.tally(whose)
	for i in 4:
		var kind: String = Trophies.RANK[i]
		lib.cup_at(978 + i * 68, 146, 21, kind, many[kind] > 0)
		lib.label(948 + i * 68, 172, 60, 26, str(many[kind]), 18, lib.TEXT, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := []
	if own: row = [["Done" if editing else "Edit profile", back if editing else start, 150], ["Avatar", lib.change.bind(11), 110], ["Trophies", lib.open_trophies.bind(""), 122]]
	else:
		if here and not lib.party.has_friend(who): row.append(["Cancel invite" if lib.party.invites.has(who) else "Invite", (lib.party.cancel if lib.party.invites.has(who) else lib.party.invite).bind(who), 134])
		row.append(["Message", lib.open_chat.bind(who), 122])
		row.append(["Trophies", lib.open_trophies.bind(who), 122])
	var x := 1212
	for i in range(row.size() - 1, -1, -1):
		x -= row[i][2]
		var b = lib.button(x, 224, row[i][2], 48, row[i][0], row[i][1], i == 0)
		b.add_theme_font_size_override("font_size", 17)
		if i == 0: lib.focus_target = b
		x -= 10

func about(c: Dictionary, own: bool, called: String):
	lib.panel(45, 310, 585, 448, lib.PANEL, 14)
	lib.badge(72, 326, "ABOUT " + ("YOU" if own else called.to_upper()))
	var none: String = "Nothing here yet. Press Edit profile and write a few words." if own else called + " hasn’t written anything yet."
	lib.label(72, 356, 530, 128, c.bio if c.bio != "" else none, 19, lib.TEXT if c.bio != "" else lib.MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var rows := []
	if c.fav != "": rows.append(["Favourite game", c.fav])
	if c.when > 0: rows.append(["Usually on", WHEN[c.when]])
	if own: rows.append(["Friends see", ("nothing about when you were here" if c.hide else "when you were last here") + ("" if c.games or c.fav != "" else ", but no games")])
	else:
		var p: Dictionary = lib.friends.peers[who]
		if lib.friends.seen.has(who): rows.append(["Now", lib.friend_line(who)])
		elif lib.friends.last_of(who) > 0:
			rows.append(["Last online", first(ago(lib.friends.last_of(who)))])
			if p.get("did", "") != "" and not c.games.is_empty(): rows.append(["Was playing", p.did])
		if int(p.get("since", 0)) > 0:
			var d := Time.get_date_dict_from_unix_time(int(p.since))
			rows.append(["Friends since", "%d %s %d" % [d.day, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][d.month - 1], d.year]])
	for i in rows.size():
		var y := 500 + i * 46
		lib.panel(72, y, 530, 1, Color(1, 1, 1, 0.12), 0)
		lib.label(72, y + 6, 160, 36, rows[i][0], 16, lib.MUTED)
		lib.label(226, y + 6, 380, 36, rows[i][1], 17, lib.TEXT, true)

func games(c: Dictionary, own: bool, called: String):
	lib.panel(650, 310, 585, 448, lib.PANEL, 14)
	lib.badge(677, 326, "RECENTLY PLAYED")
	if c.games.is_empty(): lib.label(677, 350, 530, 60, "Your games are hidden from friends." if own and mine().quiet else ("Play something and it shows up here." if own else "Nothing to show yet."), 17, lib.MUTED)
	for i in c.games.size():
		var g: Dictionary = c.games[i]
		var y: int = 354 + i * 70
		var cover = lib.cover_of(g.id, null)
		if cover: lib.art(cover, 677, y, 48, 60, 6.0)
		else: lib.panel(677, y, 48, 60, Look.accent.darkened(0.5), 6)
		lib.label(742, y + 3, 460, 28, g.title, 18, lib.TEXT, true)
		lib.label(742, y + 30, 460, 26, (long(g.secs) + "   ·   " + ago(g.last)) if g.last > 0 else long(g.secs), 15, lib.MUTED)
	lib.badge(677, 574, "BEST TROPHIES")
	var whose: Dictionary = lib.trophies_by(who)
	var best := []
	for g in whose:
		for t in lib.trophies.list_of(g):
			if t.id in whose[g]: best.append(t)
	best.sort_custom(func (a, b): return Trophies.WORTH[a.tier] > Trophies.WORTH[b.tier])
	if best.is_empty(): lib.label(677, 598, 530, 60, "None yet. They are won in the games.", 17, lib.MUTED)
	for i in mini(4, best.size()):
		var x := 677 + (i % 2) * 272
		var y := 604 + int(i / 2.0) * 72
		lib.panel(x, y, 262, 62, Color(1, 1, 1, 0.06), 10)
		lib.cup_at(x + 32, y + 31, 18, best[i].tier, true)
		var l = lib.label(x + 62, y + 8, 192, 24, best[i].name, 15, lib.TEXT, true)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l = lib.label(x + 62, y + 31, 192, 22, best[i].how, 12, lib.MUTED)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func field(y: int, name: String, key: String, hint: String, most: int):
	lib.badge(72, y, name)
	var left = lib.label(500, y - 4, 102, 26, "%d / %d" % [draft[key].length(), most], 14, lib.MUTED)
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var e = lib.edit(72, y + 26, 530, hint, draft[key], most)
	e.alignment = HORIZONTAL_ALIGNMENT_LEFT
	e.size.y = 52
	for look in ["normal", "focus"]:
		var frame: StyleBoxFlat = e.get_theme_stylebox(look)
		frame.content_margin_left = 16
		frame.content_margin_right = 16
	e.add_theme_font_size_override("font_size", 18)
	e.text_changed.connect(func (t):
		draft[key] = t
		left.text = "%d / %d" % [t.length(), most])
	e.text_submitted.connect(func (_t):
		write(draft)
		lib.get_viewport().gui_release_focus()
		lib.refresh())

func form():
	lib.panel(45, 310, 585, 448, lib.PANEL, 14)
	field(326, "STATUS", "line", "Up for a match", LINE)
	field(418, "ABOUT YOU", "bio", "A few words about yourself", BIO)
	var games_: Array = [""] + lib.shown_games()
	var at := maxi(0, games_.find(draft.fav))
	var fav: String = "Most played" if at == 0 else lib.studio.title_of(lib.vault.installed[games_[at]])
	small(72, 514, "Favourite:  " + fav, "fav", games_[(at + 1) % games_.size()])
	small(342, 514, "Usually on:  " + (WHEN[draft.when] if draft.when else "Not said"), "when", (int(draft.when) + 1) % WHEN.size())
	small(72, 566, "Last online:  " + ("Hidden" if draft.hide else "Shown"), "hide", not draft.hide)
	small(342, 566, "What I play:  " + ("Hidden" if draft.quiet else "Shown"), "quiet", not draft.quiet)
	lib.badge(72, 626, "BANNER")
	for i in Look.COLOURS.size():
		var x := 70 + i * 48.6
		lib.pick_button(x, 650, 44, 44, draft.colour == i, func (): turn("colour", -1 if draft.colour == i else i, x, 650), func (on):
			on.draw_circle(Vector2(22, 22), 17, Look.swatch(i)[0], true, -1.0, true), 22)
	lib.label(72, 704, 530, 44, "Only friends you accepted can see this.", 15, lib.MUTED)

func small(x: int, y: int, s: String, key: String, value):
	lib.button(x, y, 260, 44, s, turn.bind(key, value, x, y)).add_theme_font_size_override("font_size", 16)
