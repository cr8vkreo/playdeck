extends SceneTree
var bad := 0
var tmp := ""
var lib
func expect(ok: bool, story: String):
	print("PASS " if ok else "FAIL ", story)
	bad += int(not ok)
var worst := 0          # longest frame in ms since it was set to 0
var last := 0
func _initialize(): go.call_deferred()
func _process(_dt):
	var now := Time.get_ticks_msec()
	if last: worst = maxi(worst, now - last)
	last = now
	return false
func text(path): return FileAccess.get_file_as_string(path)
func keys() -> Array: return InputMap.action_get_events("ui_accept").map(func (e): return e.as_text())
func play(id: String):
	lib.select(id)
	lib.launch()
	for i in 300:
		await process_frame
		if lib.game or not lib.playing: break
	for i in 3: await process_frame
func leave():
	lib.leave()
	for i in 3: await process_frame
func asked() -> Array: return Array(text(tmp + "/asked").split("\n", false))
func rest(ok: Callable, most := 20000) -> bool:
	var t := Time.get_ticks_msec()
	while not ok.call() and Time.get_ticks_msec() - t < most: await process_frame
	return ok.call()
func bases() -> Array: return Array(DirAccess.get_files_at("user://modules")).filter(func (f): return f.begins_with("base-"))

# The big part comes once; after that an update is only what changed.
func two_parts():
	var v = lib.vault
	expect(v.surplus(["a-9.deck", "a-10.deck", "a-11.deck", "a-12.deck", "a__next-1.deck", "base-x.zip", "a-1.part"]) == ["a-9.deck"], "three builds of a game stay on the device")
	var r = lib.releases
	var b: Array = JSON.parse_string(text(tmp + "/bases.json"))
	r.base = OS.get_cmdline_user_args()[1]
	r.downloads = r.base + "releases/"
	r.read_feed(text(tmp + "/duo1.json"))
	var d: Dictionary = r.shelf.duo
	expect(v.cost(d) == int(d.size) + int(b[0].size) and lib.store.state_word(lib.store.entry("duo"))[0].ends_with(lib.store.size_word(v.cost(d))), "the store tells the size of both parts")
	r.want(d)
	expect(r.get_body_size() == v.cost(d), "and so does the bar")
	await rest(func (): return not r.busy)
	expect(not v.installed.has("duo") and bases().is_empty(), "cut off in the middle: not installed, " + r.info)
	r.want(d)
	expect(r.get_downloaded_bytes() == 16 * 1024 * 1024, "asked for again it goes on from there")
	await rest(func (): return not r.busy)
	var list := asked()
	expect(v.installed.has("duo") and list.filter(func (p): return "part-000" in p).size() == 1 and list.filter(func (p): return "part-001" in p).size() == 2 and list[-1] == "/decks/duo-1.deck", "the big part first, no piece twice, then the deck")
	await play("duo")
	var got: Array = lib.game.answer() if lib.game else []
	expect(got == [1, 2, true, 1.0, 32, true, 90], "it opens " + str(got))
	expect(lib.trophies.list_of("duo").size() == 1, "trophies are found in either part")
	await leave()
	r.read_feed(text(tmp + "/duo2.json"))
	expect(v.cost(r.offers.duo) == int(r.offers.duo.size) and r.offers.duo.size < 20000, "an update is only its deck: %d bytes instead of %d" % [r.offers.duo.size, int(b[0].size)])
	r.install_next()
	await rest(func (): return not r.busy)
	expect(asked().size() == list.size() + 1 and asked()[-1] == "/decks/duo-2.deck" and bases().size() == 1, "and nothing else is asked for")
	await play("duo")
	got = lib.game.answer() if lib.game else []
	expect(got == [2, 4, true, 2.0, 64, true, 120], "played in the same session it is wholly the new one " + str(got))
	await leave()
	v.rollback("duo"); await play("duo")
	got = lib.game.answer() if lib.game else []
	expect(got == [1, 2, true, 1.0, 32, true, 90] and asked().size() == list.size() + 1, "back to the one before, without a connection " + str(got))
	await leave()
	expect(v.install_path(tmp + "/www/decks/duo-2.deck"), "a deck from a stick needs no big part that is here already")
	r.read_feed(text(tmp + "/duo3.json"))
	r.install_next()
	await rest(func (): return not r.busy)      # cut off, as above
	r.install_next()
	await rest(func (): return not r.busy)
	expect(v.installed.duo.build == 3 and bases().size() == 2, "a new big part comes along, the old one stays for going back")
	await play("duo")
	got = lib.game.answer() if lib.game else []
	expect(got == [2, 4, true, 2.0, 64, true, 120], "it opens " + str(got))
	await leave()
	v.held.clear(); v.mounted.clear()      # as after a new start
	v.rollback("duo")
	expect(bases() == ["base-" + b[0].sha256 + ".zip"], "going back drops the big part nobody needs")
	await play("duo")
	expect(lib.game != null and v.installed.duo.build == 2, "and opens with the other one")
	await leave()
	# Something happened to it.
	v.held.clear(); v.mounted.clear()
	var f := FileAccess.open(v.base_path(v.installed.duo), FileAccess.READ_WRITE)
	f.seek(5000000); f.store_string("damaged"); f.close()
	var n := asked().size()
	await play("duo")
	expect(lib.game == null and not lib.playing and r.busy, "a damaged big part is not opened but fetched again: " + r.info)
	await rest(func (): return not r.busy)
	expect(asked().size() == n + 2 and not v.needs_base(v.installed.duo), "without the deck: " + r.info)
	await play("duo")
	expect(lib.game != null, "then it plays")
	await leave()
	v.held.clear(); v.mounted.clear()
	DirAccess.remove_absolute(v.base_path(v.installed.duo))
	expect(not v.shared().any(func (q): return q.id == "duo"), "a game with a part missing is not handed out")
	var real: String = r.downloads
	r.downloads = "http://127.0.0.1:9/"
	await play("duo")
	expect(lib.game == null and not lib.playing, "nothing opens without it")
	await rest(func (): return not r.busy)
	r.downloads = real
	r.broken.clear(); r.install_next()
	await rest(func (): return not r.busy)
	expect(not v.needs_base(v.installed.duo), "it comes by itself later")
	lib.put_away("duo")
	expect(bases().is_empty() and not v.installed.has("duo") and not Array(DirAccess.get_files_at("user://modules")).any(func (q): return "duo" in q), "taken off, nothing of it stays")
	expect(not v.install_path(tmp + "/alone/duo.deck") and "two parts" in v.error and not v.installed.has("duo"), "a deck alone is refused: " + v.error)
	expect(v.install_path(tmp + "/usb/duo.deck") and not v.needs_base(v.installed.duo), "with the other part beside it it installs")
	lib.put_away("duo")
	n = asked().size()
	lib.wifi.pair("127.0.0.1", "123456")
	await rest(func (): return lib.wifi.peer == null)
	expect(lib.wifi.pending.has("duo"), "another device on the Wi-Fi has it: " + lib.wifi.status)
	if lib.wifi.pending.has("duo"): lib.wifi.check("duo")
	await rest(func (): return lib.wifi.peer == null)
	expect(v.installed.has("duo") and not v.needs_base(v.installed.duo) and asked().size() == n, "both parts come over the Wi-Fi: " + lib.wifi.status)
	await play("duo")
	expect(lib.game != null, "and it plays")
	await leave()
	# What a new start clears away.
	for name in ["duo-1.zip", "natty-9.zip"]: FileAccess.open("user://" + name, FileAccess.WRITE).store_string("x")
	v.sweep()
	expect(not FileAccess.file_exists("user://duo-1.zip") and not FileAccess.file_exists("user://natty-9.zip") and FileAccess.file_exists(v.zip_of("duo")), "a start clears old unpacked games away")
	var project := tmp + "/project"
	DirAccess.make_dir_recursive_absolute(project)
	lib.studio.put(project + "/game.json", '{"id":"duo","title":"Duo","version":"1","native":true}'.to_utf8_buffer())
	lib.studio.put(project + "/Ring.tscn", "x".to_utf8_buffer())
	lib.studio.bring_in(project)
	expect(lib.studio.asking == "" and "press F5" in lib.studio.word, "a Godot project as own copy: " + lib.studio.word)

func took(what: String, from: int):
	print("TIME %s: %.1f s, longest frame %d ms" % [what, (Time.get_ticks_msec() - from) / 1000.0, worst])
	worst = 0

# Waits until the new launcher has drawn, so that opening it is not in the times.
func start_anew():
	lib.free()
	lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	lib.releases.base = OS.get_cmdline_user_args()[1]
	lib.releases.downloads = lib.releases.base + "releases/"
	lib.releases.parts.piece = 5 * 1024 * 1024
	for i in 5: await process_frame
	worst = 0

func numbers_right(folder: String) -> bool:
	var data := FileAccess.get_file_as_bytes(folder + "last.bin")
	if data.size() != 800000: return false
	for i in 100000:
		if data.decode_u64(i * 8) != i: return false
	var f := FileAccess.open(folder + "huge.bin", FileAccess.READ)
	return f != null and f.get_length() == 4700 * 1048576 and f.get_64() == 0

func memory() -> String:
	var out := []
	OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], out)
	for line in "".join(out).split("\n"): if line.begins_with("VmHWM"): return line.trim_prefix("VmHWM:").strip_edges()
	return "unknown"

# HUGE=1: one game of 4.7 GB, in 940 pieces.
func huge():
	print("TIME memory at the start: ", memory())
	await start_anew()
	var r = lib.releases
	var size := int(JSON.parse_string(text(tmp + "/bases.json"))[0].size)
	expect(r.read_feed(text(tmp + "/duo1.json")), "a feed with a game of %s" % lib.store.size_word(size))
	r.want(r.shelf.duo)
	worst = 0
	var t := Time.get_ticks_msec()
	await rest(func (): return not r.busy, 900000)
	took("download up to piece 925", t)
	var list := asked()
	expect(not lib.vault.installed.has("duo") and list[-1].ends_with("-1/part-925.bin") and FileAccess.get_size(r.parts.file) == 925 * 5 * 1048576, "cut off past 4 GB, in the second release: " + r.info)
	# The program ended while it was adding a piece.
	var f := FileAccess.open(r.parts.file, FileAccess.READ_WRITE)
	f.seek_end(); f.store_string("half a piece"); f.close()
	await start_anew(); r = lib.releases
	r.read_feed(text(tmp + "/duo1.json"))
	r.want(r.shelf.duo)
	expect(r.get_downloaded_bytes() == 925 * 5 * 1048576, "after a new start it goes on from there")
	worst = 0
	t = Time.get_ticks_msec()
	await rest(func (): return r.checking, 200000)
	took("the rest", t)
	t = Time.get_ticks_msec()
	var before := -1
	var rises := true
	while r.checking:
		var now: int = r.get_downloaded_bytes()
		rises = rises and now >= before and r.get_body_size() == size
		before = now
		await process_frame
	took("checking", t)
	expect(rises and before > 0, "the bar shows the checking")
	await rest(func (): return not r.busy)
	var v = lib.vault
	expect(v.installed.has("duo") and asked().size() == list.size() + (ceili(size / 5242880.0) - 925) + 1, "installed, and no other piece came twice")
	for n in ["first", "second"]:
		t = Time.get_ticks_msec(); worst = 0
		await play("duo")
		took(n + " start of the game", t)
		expect(lib.game != null and lib.game.answer()[0] == 1 and numbers_right("res://games/duo/live/"), "it opens, and its last file is right")
		await leave()
	t = Time.get_ticks_usec()
	load("res://vault.gd").new()
	print("TIME reading the installed games at a start: %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	r.read_feed(text(tmp + "/duo2.json"))
	expect(v.cost(r.offers.duo) < 20000, "an update of %d bytes" % v.cost(r.offers.duo))
	r.install_next()
	await rest(func (): return not r.busy)
	await play("duo")
	expect(lib.game != null and lib.game.answer()[0] == 2 and numbers_right("res://games/duo/live/"), "the update plays")
	await leave()
	v.rollback("duo")
	await play("duo")
	expect(lib.game != null and lib.game.answer()[0] == 1 and numbers_right("res://games/duo/live/"), "and the build before it")
	await leave()
	lib.put_away("duo")
	await start_anew(); v = lib.vault
	expect(bases().is_empty() and not FileAccess.file_exists("user://duo-1.zip"), "taken off, its space is free with the next start")
	worst = 0; t = Time.get_ticks_msec()
	var stick := tmp + "/stick/duo.deck"
	expect(await lib.take_in(stick, v.inspect(stick)) and not v.needs_base(v.installed.duo), "from a stick " + v.error)
	took("copying and checking from a stick", t)
	lib.put_away("duo")
	expect(bases().is_empty(), "taken off without having been played, it is gone at once")
	await rest(func (): return FileAccess.file_exists(tmp + "/host-ready"), 200000)
	lib.wifi.pair("127.0.0.1", "123456")
	await rest(func (): return lib.wifi.peer == null)
	worst = 0; t = Time.get_ticks_msec()
	if lib.wifi.pending.has("duo"): lib.wifi.check("duo")
	await rest(func (): return lib.wifi.peer == null, 900000)
	took("over the Wi-Fi", t)
	expect(v.installed.has("duo") and not v.needs_base(v.installed.duo), "over the Wi-Fi: " + lib.wifi.status)
	await play("duo")
	expect(lib.game != null and numbers_right("res://games/duo/live/"), "and it plays")
	await leave()
	print("TIME most memory: ", memory())

func host():
	lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	print("Host ", lib.vault.install_path(tmp + ("/stick" if DirAccess.dir_exists_absolute(tmp + "/stick") else "/usb") + "/duo.deck"), " ", lib.vault.error)
	lib.wifi.host_code = "123456"
	lib.wifi.share("127.0.0.1")
	FileAccess.open(tmp + "/host-ready", FileAccess.WRITE).store_string("x")
	while not FileAccess.file_exists(tmp + "/stop"): await process_frame
	quit()

func go():
	tmp = OS.get_cmdline_user_args()[0]
	if "--host" in OS.get_cmdline_user_args(): return await host()
	lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	if "--huge" in OS.get_cmdline_user_args():
		await huge()
		print("Native failures ", bad)
		quit(bad)
		return
	var v = lib.vault
	var before := [Engine.physics_ticks_per_second, keys(), InputMap.get_actions().size()]
	print("Engine ", Engine.get_version_info().string, ", template ", OS.has_feature("template"), ", release ", not OS.is_debug_build())
	expect(v.install_path(tmp + "/one.deck") and v.installed.natty.format == 2, "a game made with Godot's export installs")
	await play("natty")
	expect(lib.game != null and lib.game.has_method("answer"), "it opens")
	if not lib.game:
		quit(1)
		return
	var got: Array = lib.game.answer()
	expect(got.slice(0, 5) == [1, 2, true, 1.0, 32], "classes, raw files and pictures work " + str(got))
	expect(got[5] and got[6] == 90, "with its keys and its physics rate")
	expect(Engine.max_fps == 0, "and as many pictures a second as the screen shows")
	expect(is_equal_approx(InputMap.action_get_deadzone("natty_jump"), 0.35) and InputMap.action_get_events("natty_jump")[0].physical_keycode == KEY_J, "as its project has them")
	expect(keys().size() == before[1].size() + 1, "the launcher's own keys stay beside the game's")
	expect(text("user://saves/natty/mark.txt") == "1", "it saves in its own folder")
	expect(lib.trophies.list_of("natty").size() == 1, "its trophies are read from the package")
	var numbers: Dictionary = v.native.uids.duplicate()
	expect(numbers.size() >= 5 and numbers.keys().all(func (id): return ResourceUID.get_id_path(id).begins_with("res://games/natty/1/")) and numbers.keys().any(func (id): return load(ResourceUID.id_to_text(id)) is Texture2D), "its files are found by their uid:// numbers")
	await leave()
	expect(not numbers.keys().any(func (id): return ResourceUID.has_id(id)), "which are gone with it")
	var own := ResourceUID.create_id()
	ResourceUID.add_id(own, "res://icon.png")
	v.native.name_files({"res://games/natty/1/pic.png": own, "res://library.gd": 77, "res://games/natty/1/../x.gd": 78}, "res://games/natty/1/")
	expect(ResourceUID.get_id_path(own) == "res://icon.png" and v.native.uids.is_empty() and not ResourceUID.has_id(77), "a number of the launcher's or a file elsewhere is not touched")
	ResourceUID.remove_id(own)
	expect(lib.game == null and not InputMap.has_action("natty_jump") and [Engine.physics_ticks_per_second, keys(), InputMap.get_actions().size()] == before and v.native.shared.is_empty(), "everything is given back")
	await play("natty")
	expect(lib.game != null and lib.game.answer()[0] == 1 and Engine.physics_ticks_per_second == 90, "it opens again")
	await leave()
	expect(lib.releases.read_feed(text(tmp + "/feed.json")) and lib.releases.shelf.has("natty") and lib.releases.offers.natty.build == 2, "an update in the feed is offered, a format from the future passed over")
	expect(not lib.releases.read_feed(text(tmp + "/forged.json")), "a feed with a forged line is refused")
	expect(v.install_path(tmp + "/two.deck"), "a higher build installs in the same session")
	await play("natty")
	got = lib.game.answer() if lib.game else []
	expect(got == [2, 4, true, 2.0, 64, true, 120], "and is what opens, classes included " + str(got))
	await leave()
	v.rollback("natty")
	await play("natty")
	got = lib.game.answer() if lib.game else []
	expect(got == [1, 2, true, 1.0, 32, true, 90], "going back brings the earlier one " + str(got))
	await leave()
	expect(text("user://saves/natty/mark.txt") == "1121", "all with the same progress")
	for file in ["ahead", "other"]:
		expect(not v.install_path(tmp + "/" + file + ".deck") and "needs a newer CR8V Station" in v.error and v.installed.natty.build == 1, "made with a newer Godot: " + v.error)
	expect(lib.releases.read_feed(text(tmp + "/ahead.json")) and lib.releases.offers.is_empty() and not lib.releases.shelf.has("natty") and "newer CR8V Station" in lib.releases.info, "nor is it offered: " + lib.releases.info)
	expect(not v.install_path(tmp + "/later.deck") and not v.install_path(tmp + "/at.deck"), "an unknown format and a folder outside are refused")
	expect(v.install_path(tmp + "/past.deck"), "one made with an older Godot 4 is fine")
	await play("natty")
	expect(lib.game != null and lib.game.answer()[0] == 2, "and opens from the folder its line names")
	await leave()
	expect(v.install_path(tmp + "/odd.deck"), "a package with a file too many")
	await play("odd")
	expect(lib.game == null and not lib.playing, "does not open")
	DirAccess.make_dir_absolute("user://fps")
	FileAccess.open("user://fps/settings.cfg", FileAccess.WRITE).store_string("[display]\nmax_fps=144\n")
	var own_rate := Engine.max_fps
	v.native.lend("user://fps/")
	var lent := Engine.max_fps
	v.native.put_back()
	expect(lent == 144 and Engine.max_fps == own_rate, "a game that names a frame rate gets it, and the launcher its own back")
	# A file is read through once, then only when it is not what it was.
	v.held.clear(); v.mounted.clear()
	var was: int = v.seen
	await play("natty"); await leave()
	expect(v.seen == was, "another start reads nothing of the package again")
	var top: int = v.installed.natty.build
	var spoilt := FileAccess.open(v.installed.natty.path, FileAccess.READ_WRITE)
	spoilt.seek(3000); spoilt.store_string("damaged"); spoilt.close()
	DirAccess.remove_absolute(v.zip_of("natty"))
	v.held.clear(); v.mounted.clear()
	await play("natty")
	expect(lib.game == null and not lib.playing and v.installed.natty.build < top, "a damaged package does not open, and the build before it is back")
	await play("natty")
	expect(lib.game != null, "which plays")
	await leave()
	# A game with another renderer: the program is started again for it, see app/over.gd.
	expect(v.inspect(tmp + "/bright.deck").get("renderer") == "forward_plus" and not v.inspect(tmp + "/strange.deck").has("renderer"), "a game may name its renderer, one that Godot has")
	var over = load("res://over.gd")
	var now := Time.get_unix_time_from_system()
	for n in [[{game = "natty", play = true, at = now}, true, "a note says where to go"], [{game = "natty", play = true, at = now - 100}, false, "an old one does not count"], [{game = "natty", play = true, at = now + 100}, false, "nor one from later"], [{game = 5, at = now}, false, "nor one that names no game"], [[1], false, "nor something else"]]:
		var f := FileAccess.open(over.NOTE, FileAccess.WRITE)
		f.store_string(JSON.stringify(n[0]))
		f.close()
		expect(over.take().is_empty() != n[1] and not FileAccess.file_exists(over.NOTE) and over.take().is_empty(), n[2] + ", and is gone once read")
	# Two builds with one folder.
	v.install_path(tmp + "/fixed1.deck")
	await play("fixed")
	expect(lib.game != null and lib.game.answer()[0] == 1, "a folder with a name of its own")
	await leave()
	v.install_path(tmp + "/fixed2.deck")
	await play("fixed")
	got = lib.game.answer() if lib.game else []
	expect(got.slice(0, 5) == [2, 4, true, 2.0, 64], "the next build in the same folder is wholly the new one " + str(got))
	await leave()
	v.rollback("fixed")
	await play("fixed")
	got = lib.game.answer() if lib.game else []
	expect(got.slice(0, 5) == [1, 2, true, 1.0, 32], "and back " + str(got))
	await leave()
	await two_parts()
	expect(v.install_path(tmp + "/old.deck"), "the old kind of package installs")
	await play("sample")
	expect(lib.game != null and "thrown" in lib.game and Engine.max_fps == 60 and Engine.physics_ticks_per_second == before[0] and v.native.actions.is_empty(), "and opens as before")
	await leave()
	expect(not lib.studio.workable().has("natty") and lib.studio.hand_out("natty", tmp) == "" and "project folder" in lib.studio.word, "no editable copy of a finished game, and it says why")
	print("Native failures ", bad)
	quit(bad)
