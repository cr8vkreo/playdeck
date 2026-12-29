extends SceneTree
var bad := 0
func expect(ok: bool, story: String):
	print("PASS " if ok else "FAIL ", story)
	bad += int(not ok)
func _initialize(): go.call_deferred()
func text(path): return FileAccess.get_file_as_string(path)
func go():
	var tmp: String = OS.get_cmdline_user_args()[0]
	var lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await process_frame
	var s = lib.studio
	const BETA := "ringside__mike"
	expect(lib.releases.read_feed(text(tmp + "/open.json")), "feed with betas is read")
	expect(s.betas.has(BETA) and not lib.releases.offers.has(BETA) and s.listed().is_empty(), "off: betas are neither shown nor installed")
	lib.change(9); await process_frame
	expect(is_instance_valid(lib.door_edit), "without any codes the page asks for one all the same")
	s.turn(true); await process_frame
	expect(not s.allowed() and s.listed().is_empty() and lib.store.entries("beta").is_empty(), "and nobody sees a beta")
	lib.releases.read_feed(text(tmp + "/codes.json"))
	expect(not s.allowed(), "once codes exist the switch is not enough")
	lib.refresh(); await process_frame
	expect(is_instance_valid(lib.door_edit), "the page asks for a code")
	await s.enter("WRONG-CODE-1234"); expect(not s.allowed(), "wrong code")
	await s.enter("short"); expect(not s.allowed(), "short code")
	await s.enter("SSSSSSSSSSSS"); expect(s.allowed() and s.listed().is_empty(), "a tester of another game sees nothing of this one")
	expect(lib.store.entries("beta").is_empty() and lib.store.entry(BETA).is_empty(), "in the store neither")
	var t0 := Time.get_ticks_msec()
	await s.enter("abcd1234 EFGH"); expect(s.allowed() and s.listed().size() == 1 and s.person().name == "Darius", "the right code, however it is typed (%d ms)" % (Time.get_ticks_msec() - t0))
	expect(not "ABCD" in text("user://wifi.cfg").to_upper().replace("-", ""), "the code itself is not kept")
	expect(not s.accept(JSON.parse_string(text(tmp + "/open.json")).access) and not s.people.is_empty(), "an older list is refused")
	DirAccess.make_dir_recursive_absolute("user://saves/ringside")
	s.put("user://saves/ringside/mark.txt", "hello".to_utf8_buffer())
	expect(lib.vault.install(FileAccess.get_file_as_bytes(tmp + "/beta.deck")), "beta installs")
	expect(lib.vault.installed.has(BETA) and lib.vault.installed.has("ringside") and lib.vault.installed.ringside.version == lib.vault.installed[BETA].version, "beside the stable game")
	expect(lib.shown_games().size() == 2 and lib.party_games().has(BETA) and lib.base_of(BETA) == "ringside", "on the home screen, and playable with friends")
	expect(not JSON.stringify(lib.vault.shared()).contains("__mike"), "not handed out over Wi-Fi")
	lib.change(9); await process_frame; lib.change(1); await process_frame; lib.change(0); await process_frame
	lib.select(BETA); lib.launch()
	for i in 200:
		await process_frame
		if lib.game: break
	expect(lib.game != null and lib.pad.ring, "beta plays")
	expect(text("user://saves/" + BETA + "/mark.txt") == "hello", "with a copy of the progress")
	lib.leave(); await process_frame; await process_frame
	var out: String = s.hand_out(BETA, tmp)
	expect(out.ends_with("Ringside II " + lib.vault.installed.ringside.version), "editable copy " + out.get_file())
	var left := 0
	for f in s.files_of(out):
		if f.get_extension() in s.TEXTS and "games/ringside" in text(out.path_join(f)): left += 1
	expect(left == 0 and JSON.parse_string(text(out + "/STARTED-FROM.json")).beta == "mike" and JSON.parse_string(text(out + "/game.json")).id == "ringside", "is a plain project that knows where it came from")
	var same := true
	for f in s.files_of(out):
		var real: String = tmp.path_join("../nothing")
		if f.get_extension() == "gd":
			real = OS.get_environment("REPO") + "/games/ringside/" + f
			if text(real) != text(out.path_join(f)): same = false
	expect(OS.get_environment("REPO") == "" or same, "scripts are the originals, letter for letter")
	var code := text(out + "/ring.gd").replace("func _ready():", "func _ready():\n\tset_meta(\"mine\", true)")
	s.put(out + "/ring.gd", code.to_utf8_buffer())
	s.bring_in(out); await process_frame
	expect(s.asking == out and lib.vault.local.is_empty(), "a changed copy waits for a yes")
	lib.change(9); await process_frame
	s.accept_copy(); await process_frame
	expect(lib.shown_games().has("ringside__mine") and not lib.party_games().has("ringside__mine"), "then it is on the home screen, for this player only")
	lib.change(9); await process_frame
	for round in 2:
		lib.select("ringside__mine"); lib.launch()
		for i in 200:
			await process_frame
			if lib.game: break
		expect(lib.game != null and lib.game.has_meta("mine") and (round == 0 or lib.game.has_meta("again")), "the change is in the game" if round == 0 else "an edit shows at the next start")
		lib.leave(); await process_frame; await process_frame
		s.put(out + "/ring.gd", code.replace("\"mine\", true)", "\"mine\", true)\n\tset_meta(\"again\", true)").to_utf8_buffer())
	s.save_copy(tmp + "/send.zip")
	s.forget_copy(); expect(not lib.vault.installed.has("ringside__mine"), "taken off again")
	s.bring_in(tmp + "/send.zip"); expect(s.asking != "" and s.look(s.asking).id == "ringside" and FileAccess.file_exists(s.asking + "/tex/pores.jpg"), "a zip opens the same way")
	var evil := ZIPPacker.new(); evil.open(tmp + "/evil.zip")
	for n in ["../../evil.gd", "/evil.gd", "a/../../evil.gd", "game.json"]: evil.start_file(n); evil.write_file("{}".to_utf8_buffer()); evil.close_file()
	evil.close(); s.asking = ""; s.bring_in(tmp + "/evil.zip")
	expect(s.asking == "" and not FileAccess.file_exists("user://evil.gd") and not FileAccess.file_exists("user://copies/evil.gd"), "a zip cannot write outside its folder")
	lib.releases.read_feed(text(tmp + "/changed.json"))
	expect(not s.allowed() and not lib.shown_games().has(BETA) and lib.vault.installed.has("ringside"), "a changed code locks betas again, the real game stays")
	expect(lib.store.entries("beta").is_empty() and not lib.store.entries("mine").any(func (e): return e.id == BETA) and FileAccess.file_exists("user://saves/" + BETA + "/mark.txt"), "gone from the store as well, its saves are kept")
	lib.refresh(); await process_frame
	print("Studio failures ", bad)
	quit(bad)
