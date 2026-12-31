extends RefCounted
# The CR8V Store: every game there is, the betas, and what is on this device.
# It draws with the helpers of library.gd. What can be had comes from the
# signed feed (releases.gd) and is installed by the vault, so nothing gets in
# here that was not signed. A game brings its own pictures, film and words
# (cases.gd). The tables below are for the games from before that; one with
# neither gets a plain cover with its name.
const Look = preload("look.gd")
const Flipside = preload("flipside.gd")
const Keep = preload("keep.gd")
const Studio = preload("studio.gd")
const SHELVES := [["games", "Games"], ["beta", "Beta"], ["mine", "My library"]]
const PAGES := [["about", "About"], ["new", "What’s new"], ["keys", "Controls"], ["facts", "Details"]]
const SIX := 6
const PITCH := {
	"runback": "Cass has one night, one sampler and nobody to call. So she does every part herself: record a take, run it back, and work beside your own echoes.",
	"post": "Lights out in a giant bedroom. The cardboard Block wakes up without its song: run, roll and climb Knox to all eight gold records.",
	"lantern": "Somebody took the five lanterns of the Row. Walk up the street and ask for them back with your hands: turn blows aside, break their balance, throw them through the furniture.",
	"vigil": "Light the lamp again. A drowned bell town, three weapons, breath that runs out and three great foes who punish every careless swing.",
	"wheelies": "Whoever wins the Cup holds the keys to every road on the Block. Knox wants to throw them away. Slick has had them four years running.",
	"redline": "Run until they stop you, win your rivals' cars and build them up, or pin on the badge and do the chasing. Five roads, and a mountain pass to drift.",
	"scraps": "One to four friends in a world of felt and cardboard. Ten levels, a level maker with stickers and codes to give your levels away, and a board game with six small games in between.",
	"recoil": "A small desert town, two teams and five weapons with real weight. Fight the bots street by street, then sharpen up on the range and the course.",
	"ringside": "Boxing with your hands on the stick. Draw the punch, read the other corner, and settle it after dark: gloves or bare knuckle, alone or online.",
	"clash": "Knock them off the stage. Eight heroes, gangsters and warriors, two stages, and all the movement a platform fighter should have.",
	"brutal": "Two worlds crashed into the same rooftop. Launch them, keep them in the air, bounce them off the crack between the worlds and finish with a super.",
	"hoops": "Street ball with the handle on your stick. Break ankles, let the shot go at the top for a green, and turn the lights out when you have earned it."}
const SHOTS := {
	"runback": [preload("shop/runback_1.jpg"), preload("shop/runback_2.jpg"), preload("shop/runback_3.jpg")],
	"post": [preload("shop/post_1.jpg"), preload("shop/post_2.jpg"), preload("shop/post_3.jpg")],
	"lantern": [preload("shop/lantern_1.jpg"), preload("shop/lantern_2.jpg"), preload("shop/lantern_3.jpg")],
	"vigil": [preload("shop/vigil_1.jpg"), preload("shop/vigil_2.jpg"), preload("shop/vigil_3.jpg")],
	"wheelies": [preload("shop/wheelies_1.jpg"), preload("shop/wheelies_2.jpg"), preload("shop/wheelies_3.jpg")],
	"redline": [preload("shop/redline_1.jpg"), preload("shop/redline_2.jpg"), preload("shop/redline_3.jpg")],
	"scraps": [preload("shop/scraps_1.jpg"), preload("shop/scraps_2.jpg"), preload("shop/scraps_3.jpg")],
	"recoil": [preload("shop/recoil_1.jpg"), preload("shop/recoil_2.jpg"), preload("shop/recoil_3.jpg")],
	"ringside": [preload("shop/ringside_1.jpg"), preload("shop/ringside_2.jpg"), preload("shop/ringside_3.jpg")],
	"clash": [preload("shop/clash_1.jpg"), preload("shop/clash_2.jpg"), preload("shop/clash_3.jpg")],
	"brutal": [preload("shop/brutal_1.jpg"), preload("shop/brutal_2.jpg"), preload("shop/brutal_3.jpg")],
	"hoops": [preload("shop/hoops_1.jpg"), preload("shop/hoops_2.jpg"), preload("shop/hoops_3.jpg")]}
# What came before the version the feed tells about. Later ones are kept as they pass.
const PAST := {
	"redline": [["0.12.0", "Ironworks: a steelworks on the night shift."], ["0.11.0", "White Hollow: a snow road with avalanches."], ["0.10.0", "Big scenes in the endless run: a plane, a tanker, falling logs."], ["0.9.0", "A garage with upgrades, rivals' cars to win, and a mode where you are the police."], ["0.8.0", "Damage that builds slowly, more pieces flying, calmer steering."], ["0.6.0", "A mountain pass to drift on, alone or in tandem."], ["0.1.0", "First playable: three roads, race, pursuit and time trial."]],
	"vigil": [["0.4.0", "Every movement is new, and a stab from behind."], ["0.1.0", "First playable: the whole night, three weapons, three great foes and single fights."]],
	"wheelies": [["0.1.0", "First playable: four tracks, eight drivers, ten items, cup, race and time trial."]],
	"scraps": [["0.1.0", "First playable: ten levels, the level maker and the party board."]],
	"recoil": [["0.1.0", "First playable: the range, the course and five weapons."]],
	"ringside": [["0.9.20", "Skipping the scenes between rounds online no longer stops the match."], ["0.9.17", "Twenty-three trophies, and eleven of them unlock something for your own fighter."], ["0.9.16", "Every fighter has an edge only they can use, and every edge has an answer."], ["0.9.15", "New sound: heavy punches, footsteps, breath, and a voice for every fighter. Quick play and lobbies inside the game."], ["0.9.14", "New look for every fighter: real shoulders, sweat, leather and cloth."], ["0.9.13", "Draw your punches on the right stick, taunts, sore spots, a backyard arena and four new fighters."], ["0.9.12", "Watch your party fight, live."]],
	"clash": [["0.4.0", "Pepper, Mako, Wren and Pip join: eight fighters in all."], ["0.3.0", "A roster screen: carry your coin to a portrait."], ["0.2.1", "No more L-cancel: aerials land short by themselves."], ["0.2.0", "Sculpted fighters with real animation, and two stages: The Apex and Sky Terrace."], ["0.1.0", "First test build: four fighters and the whole set of mechanics."]],
	"hoops": [["0.1.1", "Big words stay off the hoop, cleaner dunks."], ["0.1.0", "First playable: one on one to three on three, ten players, two courts."]]}

var lib
var shelf := "games"
var open := ""               # the game whose page is up
var sheet := "about"
var shot := 0
var genre := ""
var words := ""
var turn := 0                # page of the row
var turned_at := 0
var past_at := 0
var on_card := ""
var hero: Control
var hero_film: VideoStreamPlayer
var film_in := 0.0
var bar: Control
var asked_at := -1000        # a second press of the same button must not cancel
var bar_word: Label
var speed := 0.0
var last_bytes := 0
var last_time := 0
var find: LineEdit
var drawn := []              # [game, holder, what draws its cover]

func _init(library): lib = library

# ---- What there is ---------------------------------------------------------

func ledger(key: String, or_else): return lib.wifi.config.get_value("store", key, or_else)
func write(key: String, value):
	lib.wifi.config.set_value("store", key, value)
	Keep.save(lib.wifi.config)

func is_here(id: String) -> bool: return lib.vault.installed.has(id) and lib.studio.shows(lib.vault.installed[id]) and not id in lib.removed()

# The beta shelf is only there for somebody with a code.
func on_offer(which: String) -> bool: return which != "beta" or lib.studio.allowed()

func entry(id: String) -> Dictionary:
	var had: Dictionary = lib.vault.installed.get(id, {})
	var offer: Dictionary = lib.releases.shelf.get(id, lib.studio.betas.get(id, {}))
	if had.is_empty() and offer.is_empty(): return {}
	# Without a code for it a beta does not exist: not on a shelf, not in a count, not as a page.
	if not lib.studio.shows(offer if had.is_empty() else had): return {}
	var newer: bool = not offer.is_empty() and lib.vault.newer(offer)
	var d: Dictionary = offer if newer or had.is_empty() else had
	var beta: bool = d.has("beta")
	return {id = id, base = Studio.base_of(d), d = d, here = is_here(id), beta = beta, newer = newer, offer = offer, title = Studio.title_of(d)}

func entries(which: String) -> Array:
	var ids := []
	for id in lib.vault.installed.keys() + lib.releases.shelf.keys() + lib.studio.betas.keys():
		if not id in ids and not lib.vault.local.has(id): ids.append(id)
	var out := []
	for id in ids:
		var e := entry(id)
		if e.is_empty() or id in lib.vault.RETIRED: continue
		if which == "mine" and (not e.here or not lib.studio.shows(e.d)): continue
		if which != "mine" and e.beta != (which == "beta"): continue
		out.append(e)
	# What is newest in the feed's own order; ours first, then by name.
	var order: Array = lib.ART.keys()
	order.reverse()
	out.sort_custom(func (a, b):
		var x := order.find(a.base)
		var y := order.find(b.base)
		if x != y: return x != -1 and (y == -1 or x < y)
		return a.title.naturalnocasecmp_to(b.title) < 0)
	return out

func shown() -> Array:
	return entries(shelf).filter(func (e): return (genre == "" or e.d.genre == genre) and (words == "" or e.title.containsn(words) or str(e.d.genre).containsn(words)))

# Games nobody has looked at yet: the number on the store's icon.
func unseen() -> int:
	var seen: Array = ledger("seen", [])
	return (entries("games") + entries("beta")).filter(func (e): return not e.here and not e.id in seen).size()

func see_all():
	var seen: Array = ledger("seen", [])
	var before := seen.size()
	for e in entries("games") + entries("beta"):
		if not e.id in seen: seen.append(e.id)
	if seen.size() != before: write("seen", seen)

# Called whenever the feed was read: keeps old notes, and tells about games
# somebody waited for.
func news():
	var past: Dictionary = ledger("past", {})
	var told := false
	for d in lib.releases.shelf.values() + lib.studio.betas.values():
		var list: Array = past.get(d.id, [])
		if list.is_empty() or list[0][0] != d.version:
			list.push_front([str(d.version), str(d.notes)])
			past[d.id] = list.slice(0, 12)
			told = true
	if told: write("past", past)
	var follow: Array = ledger("follow", [])
	for base in follow.duplicate():
		if not lib.releases.shelf.has(base): continue
		follow.erase(base)
		write("follow", follow)
		lib.chat.toast(lib.releases.shelf[base].title, "It is out. Find it in the store.")

func history(e: Dictionary) -> Array:
	var out: Array = ledger("past", {}).get(e.id, []).duplicate()
	if out.is_empty(): out = [[str(e.d.version), str(e.d.notes)]]
	for p in lib.shown(e.id, "past", PAST, []):
		if not out.any(func (q): return q[0] == p[0]): out.append(p)
	return out

static func size_word(bytes) -> String:
	var mb := float(bytes) / 1048576.0
	return "%.1f MB" % maxf(0.1, mb) if mb < 100.0 else ("%d MB" % mb if mb < 1000.0 else "%.1f GB" % (mb / 1024.0))

func getting(id: String) -> bool: return lib.releases.stage == "game" and lib.releases.current == id
func waiting(id: String) -> bool: return lib.releases.wanted.has(id) and not getting(id)

# ---- Doing something -------------------------------------------------------

func show_shelf(which: String):
	shelf = which
	open = ""
	genre = ""
	words = ""
	turn = 0
	on_card = ""
	lib.refresh()

func look_at(id: String):
	open = id
	sheet = "about"
	shot = 0
	past_at = 0
	lib.confirm_id = ""
	lib.refresh()
	lib.slide_in()

func leave() -> bool:
	if open == "": return false
	open = ""
	lib.confirm_id = ""
	lib.refresh()
	return true

func install(e: Dictionary):
	if not lib.studio.shows(e.d): return lib.change(9)
	if lib.vault.installed.has(e.id): lib.bring_back(e.id)
	asked_at = Time.get_ticks_msec()
	if e.newer: lib.releases.want(e.offer)
	lib.refresh()

func play(e: Dictionary):
	lib.select(e.id)
	lib.launch()
	if not lib.playing: lib.chat.toast("One moment", "Play works after this download." if lib.releases.stage != "" else lib.note)

func remove(e: Dictionary):
	if lib.confirm_id != e.id: lib.confirm_id = e.id
	else:
		lib.confirm_id = ""
		lib.put_away(e.id)
	lib.refresh()

func follow(e: Dictionary):
	var list: Array = ledger("follow", [])
	if e.base in list: list.erase(e.base)
	else: list.append(e.base)
	write("follow", list)
	lib.refresh()

# L1 and R1 go through the shelves, or through the pictures of a game.
func handle(ev) -> bool:
	if ev.is_action_pressed("ui_cancel"): return leave()
	if open == "" and turned(ev): return true
	var way := 0
	if ev is InputEventJoypadButton: way = int(ev.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(ev.button_index == JOY_BUTTON_LEFT_SHOULDER)
	if ev is InputEventKey: way = int(ev.keycode == KEY_PAGEDOWN) - int(ev.keycode == KEY_PAGEUP)
	if way == 0: return false
	if open != "":
		var e := entry(open)
		var n: int = pictures(e).size()
		if n > 1: show_shot(posmod(shot + way, n))
	else:
		var keys := SHELVES.map(func (s): return s[0]).filter(on_offer)
		show_shelf(keys[posmod(keys.find(shelf) + way, keys.size())])
	return true

# Right on the last case brings the next page of the shelf, left on the first
# one the page before.
func turned(ev) -> bool:
	var way := int(ev.is_action_pressed("ui_right")) - int(ev.is_action_pressed("ui_left"))
	var at = lib.get_viewport().gui_get_focus_owner()
	if way == 0 or at == null or not at.has_meta("game"): return false
	# A stick tells of one push many times.
	if ev is InputEventJoypadMotion and Time.get_ticks_msec() - turned_at < 250: return true
	var list := shown()
	var i: int = list.find_custom(func (e): return e.id == at.get_meta("game"))
	var next := i + way
	if i < 0 or next < 0 or next >= list.size() or next / SIX == i / SIX: return false
	turned_at = Time.get_ticks_msec()
	on_card = list[next].id
	turn = next / SIX
	lib.refresh()
	return true

# ---- Drawing ---------------------------------------------------------------

# Draws into something else than the page.
func within(on: Control, what: Callable):
	var before = lib.ui
	lib.ui = on
	what.call()
	lib.ui = before

func ink(e: Dictionary) -> Color: return lib.tint_of(e.id)
func pitch(e: Dictionary) -> String: return lib.shown(e.id, "pitch", PITCH, e.d.notes)
func shots(e: Dictionary) -> Array:
	var own: Array = lib.cases.shots(lib.cases.own(e.id))
	if not own.is_empty(): return own
	return SHOTS[e.base] if SHOTS.has(e.base) else lib.cases.shots(lib.cases.kin(e.base))

# A cover that is drawn anew by itself when the game's case comes in.
func fill(e: Dictionary, holder: Control, what: Callable):
	drawn.append([e.id, holder, what])
	within(holder, what.bind(e))

# Only what has changed: the film goes on and the chosen game stays chosen.
func redraw(ids: Array):
	if open != "":
		var e := entry(open)
		if e.is_empty() or not ids.any(func (id): return id.get_slice("__", 0) == e.base): return
		var at = lib.get_viewport().gui_get_focus_owner()
		if at is Button and at.get_parent() == lib.ui: lib.held_spot = at.position
		return lib.on_change()
	for one in drawn:
		var e := entry(one[0])
		if not is_instance_valid(one[1]) or e.is_empty() or not ids.any(func (id): return id.get_slice("__", 0) == e.base): continue
		for n in one[1].get_children(): n.queue_free()
		within(one[1], one[2].bind(e))
	if is_instance_valid(hero) and hero.has_meta("game") and on_card in ids:
		hero.remove_meta("game")
		show_hero(entry(on_card))

func cover(e: Dictionary, x, y, w, h, r := 12.0):
	var pic = lib.cover_of(e.id, null)
	if pic: return lib.art(pic, x, y, w, h, r)
	# A game the launcher has no picture of.
	lib.panel(x, y, w, h, ink(e).darkened(0.55), int(r))
	lib.panel(x, y + h * 0.62, w, h * 0.38, Color(0, 0, 0, 0.35), int(r))
	var px := int(w * 0.15)
	var l = lib.heading(x + w * 0.08, y + h * 0.16, w * 0.84, h * 0.5, e.title.to_upper(), px)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var g = lib.label(x + w * 0.06, y + h * 0.76, w * 0.88, 24, e.d.genre, int(maxf(10, w * 0.07)), lib.TEXT, true)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func chip(x, y, s: String, back: Color, fore := Color.WHITE) -> float:
	var w: float = lib.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24.0
	lib.panel(x, y, w, 27, back, 13)
	lib.label(x, y, w, 26, s, 14, fore, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return x + w + 8.0

func state_word(e: Dictionary) -> Array:
	if getting(e.id): return ["Downloading…", Look.accent]
	if waiting(e.id): return ["Waiting…", Look.accent]
	if e.here: return ["Update ready" if e.newer else "Installed", Look.accent if e.newer else Color("59d99a")]
	return ["Free   ·   " + size_word(lib.vault.cost(e.d)), Look.muted]

func poster(on: Control, w: float, h: float, r: float, fade: float, ratio: float):
	on.material = ShaderMaterial.new()
	on.material.shader = preload("poster.gdshader")
	var frame := w / h
	var part := Vector2(1.0, ratio / frame) if frame > ratio else Vector2(frame / ratio, 1.0)
	for p in [["size", Vector2(w, h)], ["inside", part], ["radius", r], ["fade", fade]]: on.material.set_shader_parameter(p[0], p[1])

func still(tex: Texture2D, x, y, w, h, r := 16.0, fade := 0.0) -> TextureRect:
	var img = lib.image_at(tex, x, y, w, h)
	img.stretch_mode = TextureRect.STRETCH_SCALE
	poster(img, w, h, r, fade, float(tex.get_width()) / tex.get_height())
	return img

func moving(stream: VideoStream, x, y, w, h, r := 16.0, fade := 0.0) -> VideoStreamPlayer:
	var f := VideoStreamPlayer.new()
	f.stream = stream
	f.loop = true
	f.volume = 0.0
	f.expand = true
	f.position = Vector2(x, y)
	f.size = Vector2(w, h)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poster(f, w, h, r, fade, 528.0 / 336.0)
	lib.ui.add_child(f)
	return f

func films_run() -> bool: return not lib.low and DisplayServer.get_name() != "headless"

func page():
	bar = null
	bar_word = null
	hero = null
	hero_film = null
	find = null
	drawn.clear()
	if not SHELVES.any(func (s): return s[0] == shelf and on_offer(s[0])): shelf = "games"
	see_all()
	if open != "" and entry(open).is_empty(): open = ""
	if open != "": return game_page(entry(open))
	lib.heading(45, 90, 330, 58, "STORE", 40)
	var x := 372
	for s in SHELVES:
		if not on_offer(s[0]): continue
		var n: int = entries(s[0]).size()
		var word: String = s[1] + ("   %d" % n if n else "")
		var w := int(lib.font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x) + 48
		lib.button(x, 98, w, 44, word, show_shelf.bind(s[0]), shelf == s[0])
		x += w + 10
	if entries(shelf).size() > SIX or words != "":
		find = lib.edit(975, 98, 260, "Search", words, 30)
		find.add_theme_font_size_override("font_size", 18)
		for kind in ["normal", "focus"]:
			var b: StyleBoxFlat = find.get_theme_stylebox(kind).duplicate()
			b.set_corner_radius_all(22)
			b.content_margin_top = 4
			b.content_margin_bottom = 4
			find.add_theme_stylebox_override(kind, b)
		find.size = Vector2(260, 44)
		find.text_submitted.connect(func (t):
			words = t.strip_edges()
			turn = 0
			lib.refresh())
	else:
		var hint = lib.label(955, 98, 280, 44, "L1 / R1   switch shelves", 15, lib.MUTED)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var list := shown()
	hero = Control.new()
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lib.ui.add_child(hero)
	var about: String = {games = "Everything you can install", beta = "Early versions to try. They keep their own saves, so nothing you have can break.", mine = "On this device"}[shelf]
	var start := kinds()
	if start < 900: about = {games = "Everything here", beta = "Early versions", mine = "On this device"}[shelf]
	if start > 200: lib.label(45, 437, start - 55, 34, about, 18, lib.TEXT, true)
	if list.is_empty():
		lib.panel(45, 156, 1190, 268, lib.PANEL, 18)
		lib.label(80, 190, 1100, 180, {games = "The store fills up as soon as this device is online.", beta = "Nothing to try right now. New betas show up here by themselves.", mine = "Nothing installed yet. Pick something under Games."}[shelf] if words == "" else "No game called “" + words + "”.", 22, lib.MUTED, false, true)
	var pages := maxi(1, ceili(list.size() / float(SIX)))
	turn = clampi(turn, 0, pages - 1)
	var part := list.slice(turn * SIX, turn * SIX + SIX)
	if not part.any(func (e): return e.id == on_card): on_card = part[0].id if not part.is_empty() else ""
	for i in part.size(): card(part[i], 45 + i * 200, 482)
	if on_card != "": show_hero(entry(on_card))
	if part.size() <= 3: lately(45 + part.size() * 200)
	foot(pages)

# Beside a short row: what changed last.
func lately(x: int):
	var list := entries("games") + entries("beta")
	if list.is_empty(): return
	if x < 445: x = 445
	lib.panel(x, 482, 1235 - x, 262, lib.PANEL, 14)
	lib.badge(x + 26, 498, "LATEST UPDATES")
	for i in mini(3, list.size()):
		var e: Dictionary = list[i]
		var y := 530 + i * 70
		var small := Control.new()
		small.mouse_filter = Control.MOUSE_FILTER_IGNORE
		small.position = Vector2(x + 26, y)
		lib.ui.add_child(small)
		fill(e, small, func (g): cover(g, 0, 0, 47, 59, 5.0))
		lib.label(x + 90, y - 2, 700, 24, e.title + "   " + e.d.version, 16, lib.TEXT, true)
		note(x + 90, y + 20, 1235 - x - 116, e.d.notes, 14, 2)

# Kinds of games, once there are several. Gives back where they begin.
func kinds() -> int:
	var list := []
	for e in entries(shelf):
		if not e.d.genre in list: list.append(e.d.genre)
	var x := 1235
	if list.size() < 2: return x
	var all := [""] + list
	all.reverse()
	# A long row loses its air first, then the size of its words.
	var size := 15
	var air := 32
	var wide := func (): return all.reduce(func (sum, k): return sum + lib.font.get_string_size(str(k).capitalize() if k != "" else "All", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + air + 8, 0.0)
	while wide.call() > 1050 and size > 12:
		if air > 20: air -= 4
		else: size -= 1
	if wide.call() > 1050: x = mini(1235, 45 + int(wide.call()))
	for k in all:
		var word: String = str(k).capitalize().replace("3d", "3D") if k != "" else "All"
		var w := int(lib.font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + air
		x -= w + 8
		var b = lib.button(x, 437, w, 34, word, func ():
			genre = k
			turn = 0
			lib.refresh(), genre == k)
		b.add_theme_font_size_override("font_size", size)
	return x

func card(e: Dictionary, x: int, y: int):
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = Vector2(x, y)
	holder.size = Vector2(172, 262)
	holder.pivot_offset = Vector2(86, 108)
	lib.ui.add_child(holder)
	fill(e, holder, func (e):
		var state := state_word(e)
		cover(e, 0, 0, 172, 217, 10.0)
		var at := 8.0
		if e.beta: at = chip(at, 8, "BETA", Color("ff3f5e"))
		if e.here and e.newer: chip(at, 8, "UPDATE", Color("ffd23f"), Color("20160a"))
		lib.label(2, 221, 170, 24, e.title, 17, lib.TEXT, true)
		lib.label(2, 243, 170, 20, state[0], 14, state[1], true))
	var hit = lib.link(x - 9, y - 9, 190, 283, look_at.bind(e.id))
	hit.set_meta("game", e.id)
	var rise := func (up: bool):
		if is_instance_valid(holder): holder.create_tween().tween_property(holder, "scale", Vector2.ONE * (1.035 if up else 1.0), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	hit.focus_entered.connect(func ():
		rise.call(true)
		show_hero(entry(e.id)))
	hit.mouse_entered.connect(func (): show_hero(entry(e.id)))
	hit.focus_exited.connect(rise.bind(false))
	if e.id == on_card: lib.focus_target = hit

func show_hero(e: Dictionary):
	if not is_instance_valid(hero) or e.is_empty() or hero.get_meta("game", "") == e.id: return
	on_card = e.id
	hero.set_meta("game", e.id)
	hero_film = null
	for n in hero.get_children(): n.queue_free()
	film_in = 0.7
	within(hero, func ():
		lib.panel(45, 156, 1190, 268, ink(e).darkened(0.72), 18)
		var pics := shots(e)
		if not pics.is_empty(): still(pics[0], 565, 156, 670, 268, 18.0, 1.0)
		var x := 78.0
		if e.beta: x = chip(x, 178, "BETA", Color("ff3f5e"))
		x = chip(x, 178, e.d.genre, Color(1, 1, 1, 0.16))
		chip(x, 178, e.d.players, Color(1, 1, 1, 0.16))
		var big := 50
		var disp: Font = preload("Display.ttf")
		while big > 24 and disp.get_string_size(e.title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 560: big -= 2
		lib.heading(78, 212, 600, 68, e.title.to_upper(), big)
		lib.label(79, 279, 545, 96, pitch(e), 17, Color(1, 1, 1, 0.88), false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
		var state := state_word(e)
		lib.label(79, 382, 520, 30, state[0] + "      v" + e.d.version, 17, state[1], true))
	hero.modulate.a = 0.35
	hero.create_tween().tween_property(hero, "modulate:a", 1.0, 0.22)

func foot(pages: int):
	var bytes := 0
	var mine := entries("mine")
	var bases := {}      # one can belong to a game and its beta
	for e in mine:
		var d: Dictionary = lib.vault.installed[e.id]
		bytes += int(d.size)
		if lib.vault.two_part(d) and not bases.has(d.extra.sha256): bytes += int(d.extra.size)
		if lib.vault.two_part(d): bases[d.extra.sha256] = true
	lib.label(47, 757, 620, 34, "%d %s installed   ·   %s on this device" % [mine.size(), "game" if mine.size() == 1 else "games", size_word(bytes)], 15, lib.MUTED)
	var auto = lib.button(925, 755, 310, 38, "Automatic updates   ·   " + ("On" if lib.releases.auto else "Off"), func (): lib.releases.set_auto(not lib.releases.auto))
	auto.add_theme_font_size_override("font_size", 16)
	if pages > 1: lib.button(765, 755, 150, 38, "Page %d of %d" % [turn + 1, pages], func ():
		turn = (turn + 1) % pages
		lib.refresh())

# ---- One game --------------------------------------------------------------

func pictures(e: Dictionary) -> Array:
	var out := []
	var film = lib.film_of(e.id)
	if film and films_run(): out.append(film)
	return out + shots(e)

func show_shot(i: int):
	shot = i
	lib.held_spot = Vector2(590 + i * 163, 515)
	lib.refresh()

func game_page(e: Dictionary):
	# The colour of the game behind everything.
	lib.gradient(0, 80, 1280, 720, [Color(ink(e).darkened(0.6), 0.85), Color(ink(e).darkened(0.85), 0.55)], [0.0, 1.0], true)
	var back = lib.button(45, 92, 128, 40, "‹   Store", leave, false, true)
	back.add_theme_font_size_override("font_size", 17)
	var pics := pictures(e)
	lib.panel(588, 98, 649, 407, Color(0, 0, 0, 0.45), 17)
	if pics.is_empty(): cover(e, 788, 110, 304, 383, 12.0)
	else:
		shot = clampi(shot, 0, pics.size() - 1)
		if pics[shot] is VideoStream:
			if not shots(e).is_empty(): still(shots(e)[0], 590, 100, 645, 403)
			moving(pics[shot], 590, 100, 645, 403).play()
		else: still(pics[shot], 590, 100, 645, 403)
		for i in pics.size():
			var film: bool = pics[i] is VideoStream
			var thumb = still((shots(e) + [lib.ICON])[0] if film else pics[i], 594 + i * 163, 519, 147, 92, 9.0)
			thumb.modulate = Color.WHITE if i == shot else Color(0.6, 0.6, 0.66)
			if film: lib.mark("play", 654 + i * 163, 551, 28, Color.WHITE)
			lib.link(590 + i * 163, 515, 155, 100, show_shot.bind(i))
	cover(e, 45, 142, 150, 189, 10.0)
	var disp: Font = preload("Display.ttf")
	var big := 46
	while big > 22 and disp.get_string_size(e.title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > 350: big -= 2
	lib.heading(215, 142, 360, 58, e.title.to_upper(), big)
	lib.label(216, 200, 360, 26, "by CR8V Games", 16, lib.MUTED)
	var x := 215.0
	if e.beta: x = chip(x, 236, "BETA", Color("ff3f5e"))
	x = chip(x, 236, e.d.genre, Color(1, 1, 1, 0.16))
	chip(215, 270, e.d.players, Color(1, 1, 1, 0.16))
	var state := state_word(e)
	var message: String = lib.releases.info
	if lib.releases.current == e.id and (message.begins_with("Download interrupted") or message.begins_with("Update rejected") or "storage" in message):
		lib.label(216, 299, 360, 48, message, 15, Color("ff8a8a"), false, true)
	else:
		lib.label(216, 303, 360, 28, state[0] + "      v" + e.d.version, 16, state[1], true)
	buttons(e)
	x = 45
	for p in PAGES:
		var w := int(lib.font.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) + 34
		var b = lib.button(x, 462, w, 38, p[1], func ():
			sheet = p[0]
			past_at = 0
			lib.held_spot = Vector2(lib.get_viewport().gui_get_focus_owner().position) if lib.get_viewport().gui_get_focus_owner() else Vector2.INF
			lib.refresh(), sheet == p[0])
		b.add_theme_font_size_override("font_size", 16)
		x += w + 8
	lib.panel(45, 512, 525, 266, lib.PANEL, 14)
	call("sheet_" + sheet, e)
	yours(e)

func buttons(e: Dictionary):
	var r = lib.releases
	if getting(e.id) or waiting(e.id):
		lib.panel(45, 352, 370, 54, Color(0, 0, 0, 0.4), 14)
		bar = lib.panel(49, 356, 10, 46, Look.accent.darkened(0.45), 11)
		bar_word = lib.label(45, 352, 370, 54, "Waiting for the other download…", 17, Color.WHITE, true)
		bar_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar_word.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		bar_word.add_theme_constant_override("outline_size", 6)
		lib.focus_target = lib.button(425, 352, 145, 54, "Cancel", func (): if Time.get_ticks_msec() - asked_at > 700: r.unwant(e.id))
		return
	var x := 45
	if e.here:
		if e.newer: lib.focus_target = lib.button(x, 352, 190, 54, "Update", install.bind(e), true); x += 200
		var go = lib.button(x, 352, 190 if not e.newer else 130, 54, "Play", play.bind(e), not e.newer)
		if not e.newer: lib.focus_target = go
		x += 200 if not e.newer else 140
		if lib.party_games().has(e.id) and not e.newer: lib.button(x, 352, 215, 54, "Play with friends", lib.bring_party.bind(e.id))
	else:
		var word: String = ("Get the beta" if e.beta else "Install") + ("   ·   " + size_word(lib.vault.cost(e.d)) if e.newer else "")
		lib.focus_target = lib.button(x, 352, 300, 54, word, install.bind(e), true)
	x = 45
	if e.beta:
		var on: bool = e.base in ledger("follow", [])
		var b = lib.button(x, 414, 300, 38, "✓   We will tell you" if on else "Tell me when it is out", follow.bind(e))
		b.add_theme_font_size_override("font_size", 16)
		x += 310
	if e.here:
		var b = lib.button(x, 414, 215, 38, "Sure? Saves stay" if lib.confirm_id == e.id else "Remove", remove.bind(e))
		b.add_theme_font_size_override("font_size", 16)
		x += 225

func sheet_about(e: Dictionary):
	lib.label(68, 520, 480, 78, pitch(e), 16, lib.TEXT, false, true)
	var y := 602
	var told: Array = lib.told_of(e.id)
	for line in told if not told.is_empty() else Flipside.TOLD.get(e.base, ["", []])[1]:
		lib.panel(70, y + 9, 8, 8, ink(e), 2)
		lib.label(92, y, 460, 27, line, 15, Color(1, 1, 1, 0.9))
		y += 31

func sheet_new(e: Dictionary):
	# The newest version in full, then the older ones, three to a page.
	var all := history(e)
	var many := 3
	var pages := 1 + ceili((all.size() - 1) / float(many))
	past_at = mini(past_at, pages - 1)
	var part := all.slice(0, 1) if past_at == 0 else all.slice(1 + (past_at - 1) * many, 1 + past_at * many)
	for i in part.size():
		var y := 522 + i * 71
		lib.label(68, y, 300, 22, "Version " + part[i][0], 15, Look.accent, true)
		note(68, y + 22, 480, part[i][1], 15, 8 if past_at == 0 else 2)
	if pages > 1:
		var b = lib.button(388, 736, 170, 34, "Older versions   ▸" if past_at == 0 else "%d of %d   ▸" % [past_at + 1, pages], func ():
			past_at = (past_at + 1) % pages
			lib.held_spot = Vector2(388, 736)
			lib.refresh())
		b.add_theme_font_size_override("font_size", 15)

# A few lines of text that end in dots when there is more.
func note(x, y, w, what: String, px: int, lines: int):
	var l = lib.label(x, y, w, lines * (px + 9), what, px, Color(1, 1, 1, 0.86), false, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.max_lines_visible = lines
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func sheet_keys(e: Dictionary):
	lib.label(68, 522, 480, 246, e.d.controls, 16, lib.TEXT, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP

func sheet_facts(e: Dictionary):
	var rows := [["Version", "%s   (build %d)" % [e.d.version, e.d.build]], ["On this device", size_word(int(e.d.size) + (int(e.d.extra.size) if lib.vault.two_part(e.d) else 0))] if e.here and not e.newer else ["Download", size_word(lib.vault.cost(e.d))], ["Genre", str(e.d.genre).capitalize().replace("3d", "3D")], ["Players", str(e.d.players).capitalize()], ["Made by", "CR8V Games"], ["Safety", "Signed, and checked when it arrives"], ["Saves", "Kept, even if you remove the game"]]
	if e.here and not e.newer and e.d.has("extra") and not lib.vault.two_part(e.d):
		rows.pop_back()
		var ready: bool = lib.vault.has_media(e.d)
		var caption: String = "Extras installed" if ready else "Get optional extras  ·  " + size_word(e.d.extra.size)
		var action = lib.button(68, 729, 465, 41, caption, lib.releases.get_media.bind(e.id))
		action.disabled = ready or lib.releases.busy
	for i in rows.size():
		lib.label(68, 521 + i * 35, 130, 32, rows[i][0], 15, lib.MUTED)
		lib.label(190, 521 + i * 35, 365, 32, rows[i][1], 15, lib.TEXT, true)

static func ago(then: int, now: int) -> String:
	if then <= 0: return "Never"
	var days := int((now - then) / 86400.0)
	return "Today" if days < 1 else ("Yesterday" if days == 1 else ("%d days ago" % days if days < 60 else "%d months ago" % (days / 30)))

# What this has to do with you and your friends.
func yours(e: Dictionary):
	lib.panel(590, 625, 645, 153, lib.PANEL, 14)
	var st: Dictionary = lib.stats(e.id)
	var mins := int(st.seconds / 60)
	var facts := [["PLAYED", "%dh %02dm" % [mins / 60, mins % 60] if mins >= 60 else ("%d min" % mins if mins or st.plays else "Not yet")], ["LAST TIME", ago(int(st.get("last", 0)), int(Time.get_unix_time_from_system()))]]
	var cups: Array = lib.trophies.list_of(e.id) if lib.vault.installed.has(e.id) and not e.beta else []
	if not cups.is_empty(): facts.append(["TROPHIES", "%d of %d" % [lib.trophies.told().get(e.id, []).size(), cups.size()]])
	for i in facts.size():
		lib.badge(614 + i * 205, 638, facts[i][0], lib.MUTED)
		lib.label(614 + i * 205, 660, 195, 34, facts[i][1], 21, lib.TEXT, true)
	var on := []
	var name_of: String = e.d.title
	for id in lib.friends.peers:
		if lib.friends.seen.has(id) and str(lib.friends.seen[id].game) == name_of: on.append(id)
	if on.is_empty(): lib.label(614, 712, 600, 48, "No friends are playing it right now.", 16, lib.MUTED)
	else:
		for i in mini(3, on.size()): lib.face_at(634 + i * 34, 737, 17, lib.friends.picture_of(on[i]), lib.friends.peers[on[i]].name)
		var names: Array = on.slice(0, 2).map(func (id): return lib.friends.peers[id].name)
		lib.label(640 + mini(3, on.size()) * 34, 712, 460, 48, " and ".join(names) + (" and %d more" % (on.size() - 2) if on.size() > 2 else "") + (" is" if on.size() == 1 else " are") + " playing now", 17, Color("59d99a"), true)

# Every frame while the store is up.
func tick(delta: float):
	if open == "" and is_instance_valid(hero) and film_in > 0.0:
		film_in -= delta
		if film_in <= 0.0 and films_run() and not lib.guide.showing:
			var e := entry(on_card)
			var film = null if e.is_empty() else lib.film_of(e.id)
			if film:
				within(hero, func (): hero_film = moving(film, 565, 156, 670, 268, 18.0, 1.0))
				hero_film.play()
				hero_film.modulate.a = 0.0
				hero_film.create_tween().tween_property(hero_film, "modulate:a", 1.0, 0.5)
	if not is_instance_valid(bar): return
	var r = lib.releases
	if not getting(open): return
	var all: int = r.get_body_size()
	var now: int = r.get_downloaded_bytes()
	var t := Time.get_ticks_msec()
	if now < last_bytes: last_bytes = 0
	if t - last_time > 400:
		speed = lerpf(speed, (now - last_bytes) * 1000.0 / maxf(1, t - last_time), 0.5)
		last_bytes = now
		last_time = t
	var k := clampf(now / float(all), 0.0, 1.0) if all > 0 else 0.0
	bar.size.x = lerpf(bar.size.x, 22.0 + 340.0 * k, minf(1.0, delta * 9.0))
	if r.checking: bar_word.text = "Checking   ·   %d%%" % int(k * 100)
	else: bar_word.text = "%d%%   ·   %s of %s   ·   %s/s" % [int(k * 100), size_word(now), size_word(all), size_word(int(speed))] if all > 0 else "Starting…"
