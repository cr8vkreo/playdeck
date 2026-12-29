extends SceneTree
var bad := 0
var lib
func expect(ok: bool, story: String):
	print("PASS " if ok else "FAIL ", story)
	bad += int(not ok)
func _initialize(): go.call_deferred()
func rest(ok: Callable, most := 8000) -> bool:
	var t := Time.get_ticks_msec()
	while not ok.call() and Time.get_ticks_msec() - t < most: await process_frame
	return ok.call()
func ids(which) -> Array: return lib.store.entries(which).map(func (e): return e.id)
func press(key: int):
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = true
	return lib.store.handle(e)
func words() -> String:
	var out := ""
	for n in lib.find_children("*", "Label", true, false) + lib.find_children("*", "Button", true, false):
		if not n.is_queued_for_deletion(): out += n.text + "\n"
	return out
func go():
	var args := OS.get_cmdline_user_args()
	lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	var r = lib.releases
	var s = lib.store
	r.base = args[1]
	r.set_auto(true)
	expect(ids("mine").has("ringside"), "what came with the launcher is in the library")
	expect(r.read_feed(FileAccess.get_file_as_string(args[0] + "/first.json")), "feed is read")
	r.read.emit()     # as check() does
	r.install_next()
	await process_frame
	expect(not r.busy and not lib.vault.installed.has("puzzle"), "new games do not install by themselves")
	expect(ids("games").has("puzzle") and ids("games").has("racer") and not ids("games").has("clash__next"), "the games shelf shows them")
	expect(ids("beta").is_empty() and s.entry("clash__next").is_empty() and not lib.studio.allowed(), "without a code there are no betas")
	expect(s.unseen() == 2, "and the icon does not count them")
	lib.change(13); await process_frame
	expect(not "Beta" in words() and not "Clash" in words(), "the store does not mention them")
	press(KEY_PAGEDOWN); await process_frame
	expect(s.shelf == "mine", "R1 goes past them")
	s.shelf = "beta"; lib.refresh(); await process_frame
	expect(s.shelf == "games", "the shelf cannot be opened")
	s.look_at("clash__next"); await process_frame
	expect(s.open == "" and not "Clash" in words(), "nor the page of one")
	await lib.studio.enter("ELSE-ELSE-ELSE")
	expect(lib.studio.allowed() and ids("beta").is_empty(), "a code for another game does not show this one")
	lib.studio.turn(false)
	await lib.studio.enter("beta beta beta")
	expect(ids("beta") == ["clash__next"], "the right code brings the shelf")
	expect(s.unseen() == 1, "the icon counts what is new")
	lib.change(13); await process_frame
	expect(lib.focus_target != null and "Puzzle Box" in words() and s.unseen() == 0, "the page is drawn and the count is gone")
	press(KEY_PAGEDOWN); await process_frame
	expect(s.shelf == "beta" and "Clash" in words(), "R1 goes to the betas")
	press(KEY_PAGEUP); await process_frame
	s.look_at("puzzle"); await process_frame
	for sheet in ["about", "new", "keys", "facts"]:
		s.sheet = sheet; lib.refresh(); await process_frame
		expect({about = "Notes of 1.0.0", new = "Version 1.0.0", keys = "J jabs", facts = "Signed"}[sheet] in words(), "page of a game nobody drew: " + sheet)
	s.sheet = "about"
	s.install(s.entry("puzzle")); s.install(s.entry("racer"))
	expect(s.getting("puzzle") and s.waiting("racer"), "one downloads, one waits")
	lib.refresh(); await process_frame
	expect("Cancel" in words(), "it can be stopped")
	r.unwant("racer")
	expect(await rest(func (): return s.is_here("puzzle") and not r.busy), "installed")
	expect(not lib.vault.installed.has("racer") and not r.offers.has("racer"), "what was stopped does not come")
	expect(lib.shown_games().has("puzzle") and "Play" in words(), "ready to play")
	# A download stopped halfway.
	s.install(s.entry("racer")); r.unwant("racer")
	await process_frame
	expect(not r.busy and not s.getting("racer"), "stopped while it was coming")
	s.install(s.entry("racer"))
	expect(await rest(func (): return s.is_here("racer")), "and it can be asked for again")
	s.install(s.entry("clash__next"))
	s.play(s.entry("puzzle"))
	expect(not lib.playing and lib.chat.toasts.any(func (t): return t.who == "One moment"), "play during a download waits and says so")
	await rest(func (): return s.is_here("clash__next"))
	s.remove(s.entry("clash__next")); s.remove(s.entry("clash__next"))
	lib.studio.turn(false)
	expect(ids("beta").is_empty(), "signed out: no betas")
	# Removing: one that was downloaded, one that came with the launcher.
	s.remove(s.entry("puzzle")); expect(s.is_here("puzzle"), "removing asks first")
	s.remove(s.entry("puzzle")); expect(not s.is_here("puzzle") and not FileAccess.file_exists("user://modules/puzzle-1.deck"), "removed")
	s.remove(s.entry("ringside")); s.remove(s.entry("ringside"))
	expect(not lib.shown_games().has("ringside") and not lib.party_games().has("ringside") and not s.is_here("ringside"), "a game that came along is put away")
	lib.change(1); await process_frame
	expect(not "Ringside II\n" in words(), "and is not on the Updates page")
	s.install(s.entry("ringside"))
	expect(s.is_here("ringside") and lib.shown_games().has("ringside"), "and comes back at once")
	# The beta, and the day it is finished.
	await lib.studio.enter("BETA-BETA-BETA")
	lib.change(13); s.look_at("clash__next"); await process_frame
	expect("Get the beta" in words(), "a beta can be had")
	s.follow(s.entry("clash__next"))
	s.install(s.entry("clash__next"))
	expect(await rest(func (): return s.is_here("clash__next")), "the beta is installed and shown")
	expect(lib.shown_games().has("clash__next"), "it is on the home screen")
	r.read_feed(FileAccess.get_file_as_string(args[0] + "/second.json"))
	r.read.emit()
	expect(not "clash" in s.ledger("follow", []) and ids("games").has("clash"), "told when it left beta")
	expect(s.history(s.entry("clash"))[0][0] == "1.0.0" and s.ledger("past", {}).racer[0][0] == "1.0.0", "notes are kept")
	# The case on the shelf says that something newer is there, for a beta too.
	r.set_auto(false)
	var tile := func (): return lib.home.tiles.filter(func (q): return q.key == "clash__next")[0]
	lib.change(0); await process_frame
	var plain = tile.call().face
	expect(tile.call().get("ribbon") == "UPDATED" or tile.call().get("ribbon") == "", "no update, no word of one")
	r.read_feed(FileAccess.get_file_as_string(args[0] + "/third.json")); r.read.emit(); lib.refresh(); await process_frame
	expect(tile.call().ribbon == "UPDATE" and tile.call().badge == "BETA" and tile.call().face != plain, "the case shows an update, and still that it is a beta")
	expect(tile.call().buttons.any(func (b): return b[0] == "update") and "v0.6.0" in tile.call().news, "with a button for it")
	lib.change(13); s.show_shelf("beta"); await process_frame
	expect("UPDATE\n" in words(), "so does the store")
	lib.change(0); lib.home_option("games", "clash__next", "update"); lib.refresh()
	expect(tile.call().ribbon == "UPDATING", "it says when it is on its way")
	await rest(func (): return not r.busy); lib.refresh(); await process_frame
	expect(tile.call().ribbon == "UPDATED" and lib.vault.installed["clash__next"].build == 29000001, "and when it is in")
	r.set_auto(true); lib.change(13)
	r.install_next(); await process_frame
	expect(not s.getting("puzzle") and not s.getting("clash"), "removed and new games stay out of automatic updates")
	s.install(s.entry("puzzle"))
	expect(await rest(func (): return s.is_here("puzzle")) and lib.vault.installed.puzzle.build == 2, "installs the newest build")
	expect(s.history(s.entry("puzzle")).map(func (p): return p[0]) == ["1.1.0", "1.0.0"], "both versions in the history")
	# Many games: pages and search.
	s.open = ""; s.show_shelf("games"); await process_frame
	expect(s.shown().size() == 13 and "Page 1 of 3" in words(), "three pages")
	s.words = "racer"; lib.refresh(); await process_frame
	expect(s.shown().size() == 1 and is_instance_valid(s.find), "search")
	s.words = "zzz"; lib.refresh(); await process_frame
	expect("No game called" in words(), "nothing found")
	s.words = ""
	# A game that cannot be downloaded.
	s.install(s.entry("game1"))
	expect(await rest(func (): return not r.busy) and not s.waiting("game1") and not r.offers.has("game1"), "a failed download gives up")
	for t in ["ribbon", "edge", "station"]:
		lib.wifi.config.set_value("look", "theme", t); lib.change(0); await process_frame
		lib.change(13); await process_frame
		expect(lib.focus_target != null, "opens from the theme " + t)
	# Your profile, and a friend's.
	var now_ := int(Time.get_unix_time_from_system())
	var pf = lib.profile
	lib.change(3); pf.open(); pf.start(); await process_frame
	var fields = lib.ui.get_children().filter(func (n): return n is LineEdit)
	expect(fields.size() == 2, "the profile can be written")
	fields[1].text = "I like racers."; fields[1].text_changed.emit("I like racers.")
	pf.turn("when", 3, 0, 0); await process_frame
	pf.back(); await process_frame
	expect(not pf.editing and "I like racers." in words() and "Evenings" in words(), "and shows what was written")
	var kept := ConfigFile.new(); kept.load("user://wifi.cfg")
	expect(kept.get_value("friends", "card", {}).get("bio") == "I like racers.", "it is kept on disk")
	pf.back(); await process_frame
	expect(lib.tab == 3, "back goes where we came from")
	lib.wifi.config.set_value("stats", "puzzle", {last = now_ - 50, seconds = 700, plays = 2})
	expect(pf.card().games.size() == 1 and pf.card().games[0].last == now_ - 50 and pf.card().fav != "", "friends get what we play")
	pf.write(pf.mine().merged({hide = true}, true))
	expect(pf.card().hide and pf.card().games[0].last == 0, "hidden: no times at all")
	pf.write(pf.mine().merged({quiet = true}, true))
	expect(pf.card().games.is_empty() and pf.card().fav == "", "hidden: no games")
	lib.friends.peers["f"] = {name = "Tay", plain = "Tay", peer = "p", key = "k", last = now_ - 7200, card = {line = "yo", bio = "hello there", when = 1}}
	lib.change(3); await process_frame
	expect("Last online 2 hours ago" in words(), "the friends page says when they were last online")
	pf.open("f"); await process_frame
	expect("hello there" in words() and "Mornings" in words() and "Last online 2 hours ago" in words(), "a friend's profile opens")
	lib.friends.peers.erase("f"); lib.refresh(); await process_frame
	expect(pf.who == "", "a removed friend's profile closes")
	# One turning logo, in the corner, on every page.
	var turning: Texture2D = lib.emblem.get_texture()
	var most := 0
	for t in [1, 2, 3, 5, 6, 7, 8, 9, 10, 13, 14, 15, 16]:
		lib.change(t); await process_frame
		var n := 0
		for q in lib.ui.get_children(): n += int(q is TextureRect and q.texture == turning)
		most = maxi(most, n)
	expect(most == 1, "no page turns a second logo")
	lib.change(16); await process_frame
	expect(lib.STARTUPS.filter(func (q): return q[1] in words()).size() == 8, "every start-up screen is on its page")
	var nodes: int = lib.get_child_count()
	lib.show_startup(5); await process_frame
	expect(lib.startup_live != null and lib.startup_live.kind == "depth" and lib.get_child_count() == nodes, "it plays inside the page")
	lib.set_startup("trace"); await process_frame
	expect(lib.startup_now() == "trace" and lib.startup_live.kind == "trace" and lib.tab == 16, "choosing one keeps it and stays there")
	lib.set_startup("off"); await process_frame
	expect(lib.startup_now() == "off" and lib.startup_live == null, "or none at all")
	lib.set_startup(""); await process_frame
	lib.change(0); await process_frame
	print("Store failures ", bad)
	quit(bad)
