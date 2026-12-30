extends SceneTree
var bad := 0
var lib
func expect(ok: bool, story: String):
	print("PASS " if ok else "FAIL ", story)
	bad += int(not ok)
func _initialize(): go.call_deferred()
func rest(ok: Callable, most := 15000) -> bool:
	var t := Time.get_ticks_msec()
	while not ok.call() and Time.get_ticks_msec() - t < most: await process_frame
	return ok.call()
func text(path): return FileAccess.get_file_as_string(path)
func words() -> String:
	var out := ""
	for n in lib.find_children("*", "Label", true, false) + lib.find_children("*", "Button", true, false):
		if not n.is_queued_for_deletion(): out += n.text + "\n"
	return out
func kept() -> Array: return Array(DirAccess.get_directories_at("user://cases"))
func go():
	var args := OS.get_cmdline_user_args()
	var tmp := args[0]
	var names: Dictionary = JSON.parse_string(text(tmp + "/names.json"))
	lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	var c = lib.cases
	var s = lib.store
	lib.releases.base = args[1]
	var tile: Dictionary = lib.home.current()
	expect(tile.key == "ringside" and tile.cover == lib.ART.ringside and tile.titled and tile.sub == lib.SUBS.ringside and tile.film == lib.FILMS.ringside, "a game without a case shows what it always did")
	expect(lib.releases.read_feed(text(tmp + "/first.json")), "feed is read")
	expect(not lib.releases.shelf.huge.has("case"), "a case above 32 MiB is not even asked for")
	lib.change(13); s.words = "pu"; lib.refresh(); await process_frame
	expect("Plain notes" in words() and "Puzzle" in words() and s.on_card == "puzzle", "the store works before any case is here")
	var e: Dictionary = s.entry("puzzle")
	expect(s.pitch(e) == "Plain notes" and lib.cover_of("puzzle", null) == null and s.shots(e).is_empty(), "with plain covers")
	var hero = s.hero
	lib.focus_target.grab_focus()
	var chosen = root.gui_get_focus_owner()
	c.online = true; c.next_step = 0
	expect(await rest(func (): return not c.own("small").is_empty() and c.waits.size() >= names.bad.size() - 1), "all cases were tried, one after another")
	await process_frame
	expect(not c.own("puzzle").is_empty() and c.own("puzzle").sha == names.one, "the good one is here")
	expect(root.gui_get_focus_owner() == chosen and s.on_card == "puzzle" and s.hero == hero, "drawn without moving the choice or making the page anew")
	expect(lib.cover_of("puzzle", null) is ImageTexture and lib.cover_of("puzzle").get_width() == 688 and lib.film_of("puzzle").file.ends_with("preview.ogv"), "with its cover and film")
	expect(s.pitch(e) == "Pitch from the case" and s.ink(e) == Color("12ab34") and s.shots(e).size() == 2 and lib.sub_of("puzzle") == "One", "its words, colour and pictures")
	expect(lib.told_of("puzzle").size() == 3 and lib.told_of("puzzle")[2].length() == 80 and s.history(e).any(func (p): return p[1] == "The very first one") and c.own("puzzle").past.size() == 1, "wrong kinds dropped, long lines cut")
	for name in names.bad: if not c.own(name).is_empty(): expect(false, "refused: " + name)
	expect(names.bad.all(func (n): return c.own(n).is_empty()), "wrong hash, wrong size, hostile names, no cover, no picture, too large unpacked, missing: none is used")
	expect(kept().size() == 2 and kept().has(names.one) and kept().has(names.small), "and nothing of them stays " + str(kept().size()))
	expect(Array(DirAccess.get_files_at("user://cases")).is_empty() and not FileAccess.file_exists("user://cases/%s/readme.txt" % names.small), "nor of files nobody asked for")
	expect(lib.tint_of("small") == lib.Look.accent and lib.sub_of("small") == "" and c.own("small").has("cover"), "a case with nonsense words still has its cover")
	expect(not text(tmp + "/asked").contains(names.hidden), "the case of a beta is not asked for without a code")
	s.look_at("puzzle"); await process_frame
	expect("Pitch from the case" in words() and "First line" in words(), "the page of the game")
	var before: Texture2D = lib.cover_of("ringside")
	await lib.studio.enter("BETA BETA BETA")
	c.next_step = 0
	expect(await rest(func (): return not c.own("hidden__next").is_empty()), "with a code it comes")
	# A home screen tile that gets its case while it is looked at.
	expect(lib.vault.commit_staged("user://nothing", {}) == false, "nothing else was installed")
	lib.vault.installed.puzzle = lib.releases.shelf.puzzle.duplicate(); lib.vault.installed.puzzle.path = "user://none"
	lib.change(0); await process_frame
	lib.home.select_key("games", "puzzle"); await process_frame
	tile = lib.home.current()
	expect(tile.key == "puzzle" and tile.sub == "One" and tile.titled and tile.told[0] == "First line" and tile.film != null, "the tile on the home screen")
	var face: String = tile.face
	lib.home.open_back(tile, "puzzle"); await process_frame
	expect(lib.home.back.get_child(0).film.stream == tile.film, "and its other side")
	lib.vault.installed.puzzle = lib.vault.metadata(JSON.parse_string(text(tmp + "/second.json")).games[0]); lib.vault.installed.puzzle.path = "user://none"
	expect(lib.releases.read_feed(text(tmp + "/second.json")), "a newer version with a new case")
	lib.refresh(); await process_frame
	lib.releases.read.emit(); c.next_step = 0
	expect(await rest(func (): return lib.home.current().get("sub") == "Two"), "shows by itself")
	expect(lib.home.current().key == "puzzle" and lib.home.current().face != face, "on a face drawn anew, the same game chosen")
	expect(lib.cover_of("ringside") == before, "the others stay")
	c.feed_read = true; c.next_step = 0
	expect(await rest(func (): return not names.one in kept() and not names.small in kept()), "cases no game uses any more are gone")
	expect(names.two in kept(), "the one in use is not")
	# Offline and a second start.
	lib.queue_free(); await process_frame
	lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	c = lib.cases
	lib.releases.base = "http://127.0.0.1:9/"
	c.online = true
	lib.vault.installed.puzzle = lib.vault.metadata(JSON.parse_string(text(tmp + "/second.json")).games[0]); lib.vault.installed.puzzle.path = "user://none"
	lib.vault.installed.other = lib.vault.metadata(JSON.parse_string(text(tmp + "/first.json")).games[0]).merged({id = "other"}, true); lib.vault.installed.other.path = "user://none"
	c.next_step = 0
	expect(await rest(func (): return not c.own("puzzle").is_empty()), "the next start has it without a connection")
	expect(await rest(func (): return c.waits.size() == 1) and lib.note == "" and lib.home.status == "", "a missing one says nothing")
	# Somebody spoilt the folder.
	var f := FileAccess.open("user://cases/" + names.two + "/cover.jpg", FileAccess.WRITE); f.store_string("spoilt"); f.close()
	c.ready_ones.clear(); c.next_step = 0
	expect(await rest(func (): return not DirAccess.dir_exists_absolute("user://cases/" + names.two)) and lib.cover_of("puzzle", null) == null, "a spoilt one is thrown away")
	lib.queue_free(); await process_frame
	print("Case failures ", bad)
	quit(bad)
