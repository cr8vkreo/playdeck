extends SceneTree
# One device of a player with an account. tests/accounts.sh runs several, each
# with a folder of its own, against a real login server. STEP says what it does.
const Account = preload("res://account.gd")
const Bundle = preload("res://bundle.gd")
const Keep = preload("res://keep.gd")
var bad := 0
var a
var cfg := ConfigFile.new()
var playing := false
var came := []
var base := OS.get_environment("SERVER")

func _initialize(): run.call_deferred()
func ok(what: String, fine_: bool, more = ""):
	bad += int(not fine_)
	print(("PASS " if fine_ else "FAIL ") + what + ("" if fine_ else "   " + str(more)))

func code_for(who: String) -> String:
	var h := HTTPRequest.new()
	root.add_child(h)
	h.request(base + "/mail/" + who)
	var got = await h.request_completed
	h.queue_free()
	return JSON.parse_string(got[3].get_string_from_utf8()).get("code", "")

func quiet_down(yes: bool):
	var h := HTTPRequest.new()
	root.add_child(h)
	h.request(base + "/down/" + ("1" if yes else "0"))
	await h.request_completed
	h.queue_free()

func write(name: String, text: String):
	DirAccess.make_dir_recursive_absolute(("user://" + name).get_base_dir())
	var f := FileAccess.open("user://" + name, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func text_of(name: String) -> String: return FileAccess.get_file_as_string("user://" + name)
func settle():
	for i in 600:
		await process_frame
		if not a.syncing and not a.busy: return

func start_up():
	Keep.open(cfg)
	a = Account.new()
	root.add_child(a)
	a.busy_now = func (): return playing
	a.arrived.connect(func (same): came.append(same))
	a.setup(cfg, null)
	a.server = {url = base, key = "sb_publishable_test"}

func person(name: String, secret: String):
	cfg.set_value("friends", "name", name)
	cfg.set_value("friends", "secret", secret)
	cfg.set_value("friends", "code", "ABCD2345")
	cfg.set_value("friends", "token", "stays-here")
	cfg.set_value("friends", "contacts", {"aa": {name = "Marcus #AB", plain = "Marcus", peer = "cr8v-1", key = "k1", trophies = {x = [1]}}})
	cfg.set_value("look", "avatar", "3.1.4")
	cfg.set_value("studio", "key", "my-developer-code")
	cfg.set_value("stats", "ringside", {last = 5, seconds = 60, plays = 1})
	cfg.set_value("stats", "ringside__next", {last = 5, seconds = 60, plays = 1})
	Keep.save(cfg)

func run():
	if OS.get_environment("STEP") == "launcher":
		await launcher()
		print("launcher: failures %d" % bad)
		quit(bad)
		return
	start_up()
	a.next_look = 1 << 40       # only when a step says so
	a.next_send = 1 << 40
	match OS.get_environment("STEP"):
		"units": units()
		"first": await first()
		"second": await second()
		"later": await later()
		"both": await both()
		"reset": await reset()
		"shut_out": await shut_out()
		"gone": await gone()
	print("%s: failures %d" % [OS.get_environment("STEP"), bad])
	quit(bad)

func units():
	person("Darius", "s1")
	write("saves/ringside/career.cfg", "[a]\n\nx=1\n")
	write("saves/ringside__next/career.cfg", "[a]\n\nx=2\n")
	write("trophies.cfg", "[won]\n\nringside={\"a\": 1}\n")
	write("messages.cfg", "[chats]\n\naa=[\"hello\"]\n")
	var body := Bundle.make(cfg)
	ok("the bundle has saves, trophies, name and friends", "career.cfg" in body and "trophies.cfg" in body and "Marcus" in body and "Darius" in body)
	ok("and none of what stays here", not "hello" in body and not "my-developer-code" in body and not "stays-here" in body and not "__next" in body, body)
	var b := Bundle.read(body)
	ok("it reads back", b.error == "" and b.games == 1 and b.me.get_value("friends", "secret") == "s1", b.error)
	var was := Bundle.print_of(cfg)
	var c = cfg.get_value("friends", "contacts")
	c.aa.trophies = {x = [1, 2]}
	c.aa.pic = "f3"
	cfg.set_value("friends", "contacts", c)
	ok("what friends show of themselves is no change", Bundle.print_of(cfg) == was)
	c.bb = {name = "Tay", peer = "cr8v-2", key = "k2"}
	ok("a new friend is one", Bundle.print_of(cfg) != was)
	var evil := func (change: Callable) -> bool:
		var d = JSON.parse_string(body)
		change.call(d)
		return Bundle.read(JSON.stringify(d)).error != ""
	ok("no files outside the saves", evil.call(func (d): d.files["../../x.cfg"] = "") and evil.call(func (d): d.files["saves/ringside/../../lock.cfg"] = "") and evil.call(func (d): d.files["lock.cfg"] = "") and evil.call(func (d): d.files["wifi.cfg"] = "") and evil.call(func (d): d.files["account.cfg"] = "") and evil.call(func (d): d.files["saves/ringside/x.gd"] = ""))
	ok("no scripts inside", evil.call(func (d): d.files["saves/ringside/career.cfg"] = "[a]\nx=Object(GDScript,\"script/source\":\"\")\n") and evil.call(func (d): d.me += "\n[look]\nz=Resource(\"res://x.gd\")\n"))
	ok("no odd kinds of values", evil.call(func (d): d.me = "[friends]\nname=5\n") and evil.call(func (d): d.me = "[friends]\ncontacts={\"a\": 1}\n") and evil.call(func (d): d.me = "[stats]\nringside=1\n") and evil.call(func (d): d.files["trophies.cfg"] = 5.0))
	ok("rubbish is refused", Bundle.read("{").error != "" and Bundle.read(null).error != "" and Bundle.read("[]").error != "" and "Update" in Bundle.read("{\"format\": 2}").error)
	var d2 = JSON.parse_string(body)
	d2.me += "\n[studio]\n\nkey=\"other\"\n\n[relay]\n\nhide=false\n"
	Bundle.take(Bundle.read(JSON.stringify(d2)), cfg)
	ok("settings that do not belong to it are left alone", cfg.get_value("studio", "key") == "my-developer-code" and not cfg.has_section("relay"))
	ok("codes and names are looked at first", Account.good_name("Darius 2.0") and not Account.good_name("x") and not Account.good_name("bad\nname") and not Account.good_name(" lead") and Account.looks_like_email("a@b.co") and not Account.looks_like_email("a@b") and not Account.looks_like_email("a b@c.de"))
	ok("the letters for a pad fill their grid", load("res://typer.gd").PAGES.all(func (p): return p.length() == 40), load("res://typer.gd").PAGES.map(func (p): return p.length()))
	# Where the service is comes signed.
	var v = load("res://vault.gd").new()
	v.crypto = Crypto.new()
	v.key = CryptoKey.new()
	v.key.load_from_string(OS.get_environment("PUB"), true)
	a.vault = v
	a.accept(OS.get_environment("LINE"))
	ok("the signed address is taken", a.exists() and a.server.url == "https://abcdefghijklmnopqrst.supabase.co", a.server)
	a.accept(OS.get_environment("LINE").left(20) + "A" + OS.get_environment("LINE").substr(21))
	ok("a changed one is not", not a.exists())
	a.accept(OS.get_environment("ELSEWHERE"))
	ok("nor any other place", not a.exists())

# The whole launcher, with its page.
func launcher():
	var lib = load("res://Library.tscn").instantiate()
	root.add_child(lib)
	for i in 5: await process_frame
	a = lib.account
	cfg = lib.wifi.config
	a.server = {url = base, key = "sb_publishable_test"}
	a.next_look = 1 << 40
	a.next_send = 1 << 40
	lib.change(12)
	a.turn("new")
	await process_frame
	var fill := {"Name, for everybody to see": "Eve One", "Email": "eve@example.com", "Password, 8 characters or more": "correct horse 9"}
	for k in fill: lib.ui.get_node(k).text = fill[k]
	lib.ui.get_node("Password, 8 characters or more").text_submitted.emit("")
	await settle()
	ok("the page signs up", a.stage == "code", a.word)
	ok("and does not keep the password", lib.ui.get_children().all(func (n): return not n is LineEdit or not "horse" in n.text) and not "horse" in str(a.typed))
	await process_frame
	lib.ui.get_node("Code").text = await code_for("eve@example.com")
	lib.ui.get_node("Code").text_submitted.emit("")
	await settle()
	ok("the code gets in, and the name is the player's name", a.inside() and lib.friends.nickname == "Eve One" and a.version >= 1, [a.word, lib.friends.nickname, a.version])
	lib.friends.peers["zz"] = {name = "Old", plain = "Old", peer = "cr8v-9", key = "k9"}
	lib.friends.save()
	await a.sync()
	lib.ui.get_node("Name").text = "Half a na"
	lib.ui.get_node("Name").grab_focus()
	await a.sync()
	ok("saving does not wipe what somebody types", lib.ui.has_node("Name") and lib.ui.get_node("Name").text == "Half a na")
	# The same player drops a friend, adds another and wins something on another computer.
	var there = JSON.parse_string(Bundle.make(cfg))
	var me := ConfigFile.new()
	me.parse(there.me)
	me.set_value("friends", "contacts", {"bb": {name = "Tay", plain = "Tay", peer = "cr8v-2", key = "k2"}})
	there.me = me.encode_to_text()
	there.files["trophies.cfg"] = "[won]\n\nringside={\"first_win\": 1}\n"
	await a.ask(HTTPClient.METHOD_POST, "/rest/v1/rpc/put_save", {base = a.version, made_on = "Mac", body = JSON.stringify(there)}, true)
	var same := []
	a.arrived.connect(func (s): same.append(s))
	await a.sync()
	ok("news come into the open launcher", same == [true] and lib.friends.peers.keys() == ["bb"] and lib.trophies.won.get("ringside", {}).has("first_win") and not Keep.shut, [same, lib.friends.peers.keys(), lib.trophies.won, a.word])
	for page in 13:
		lib.change(page)
		await process_frame
	lib.change(12)
	await lib.account.sign_out()
	ok("signing out leaves the friends", lib.friends.peers.has("bb") and a.stage == "start")
	cfg.set_value("friends", "contacts", {})
	cfg.set_value("friends", "secret", "somebody-else")
	for name in Bundle.save_names(): DirAccess.remove_absolute("user://" + name)
	await a.sign_in("eve@example.com", "correct horse 9")
	await settle()
	ok("somebody else's things start the launcher again, with nothing written in between", Keep.shut and same == [true, false], [same, a.word])
	lib.queue_free()
	await process_frame

func first():
	person("Darius", "s1")
	write("saves/ringside/career.cfg", "[a]\n\nx=1\n")
	await a.sign_up("x", "ann@example.com", "correct horse 1")
	ok("a name that is too short is caught here", not a.good and a.stage == "start")
	await a.sign_up("Da Rius", "ANN@example.com ", "correct horse 1")
	ok("a code is on its way", a.stage == "code" and not a.inside(), a.word)
	var code: String = await code_for("ann@example.com")
	await a.give_code("000000" if code != "000000" else "111111")
	ok("a wrong code does not get in", a.stage == "code" and not a.inside() and "wrong" in a.word, a.word)
	await a.give_code(" " + code.left(3) + " " + code.substr(3))
	await settle()
	ok("the right one does, spaces and all", a.stage == "in" and a.inside() and a.name_ == "Da Rius", [a.stage, a.word])
	ok("everything went up at once", a.version == 1 and a.sent == Bundle.print_of(cfg), a.version)
	var f := text_of("account.cfg")
	ok("no password on the disk", not "correct horse" in f and a.refresh_ in f)
	ok("only the owner may read the ticket", FileAccess.get_unix_permissions("user://account.cfg") == 384)
	await a.sync()
	ok("nothing new, nothing sent", a.version == 1)
	write("saves/ringside/career.cfg", "[a]\n\nx=2\n")
	playing = true
	a.next_send = 0
	for i in 60: await process_frame
	ok("not in the middle of a game", a.version == 1 and not a.syncing)
	playing = false
	a.next_send = 0
	for i in 20: await process_frame
	await settle()
	ok("after it, by itself", a.version == 2, a.version)

func second():
	ok("a new device has no account yet", a.stage == "start" and not a.inside())
	await a.sign_in("ann@example.com", "not this one")
	ok("a wrong password", not a.inside() and "do not belong" in a.word, a.word)
	await a.sign_in("ann@example.com", "correct horse 1")
	await settle()
	ok("signing in brings everything", text_of("saves/ringside/career.cfg") == "[a]\n\nx=2\n" and cfg.get_value("friends", "name") == "Darius" and cfg.get_value("friends", "contacts").aa.key == "k1" and cfg.get_value("look", "avatar") == "3.1.4", a.word)
	ok("we are who we were, so it starts afresh", came == [false] and a.name_ == "Da Rius" and a.version == 2, came)
	var saved := ConfigFile.new()
	Keep.open(saved)
	ok("it is on the disk", saved.get_value("friends", "secret") == "s1")
	write("saves/ringside/career.cfg", "[a]\n\nx=3\n")
	await a.last_call()
	ok("closing sends the last changes", a.version == 3, a.version)

func later():
	ok("still signed in after a restart", a.stage == "in" and a.version == 2)
	a.next_look = 0
	for i in 20: await process_frame
	await settle()
	ok("news from the other device arrive by themselves", a.version == 3 and text_of("saves/ringside/career.cfg") == "[a]\n\nx=3\n" and came == [true], [a.version, came, a.word])
	ok("the old save has a copy", text_of("before_account/saves/ringside/career.cfg") == "[a]\n\nx=2\n")
	await quiet_down(true)
	write("saves/ringside/career.cfg", "[a]\n\nx=4\n")
	await a.sync()
	ok("without the service nothing is lost", a.inside() and a.version == 3 and text_of("saves/ringside/career.cfg") == "[a]\n\nx=4\n")
	a.pass_ = ""
	await a.sync()
	ok("and nobody is signed out", a.inside() and a.stage == "in", [a.stage, a.word])
	await quiet_down(false)
	await a.sync()
	ok("it catches up", a.version == 4, a.version)

func both():
	write("saves/ringside/career.cfg", "[a]\n\nx=100\n")
	write("saves/other/s.cfg", "[a]\n\ny=1\n")
	await a.sync()
	ok("both changed: it asks", a.stage == "pick" and a.choice.version == 4 and text_of("saves/ringside/career.cfg") == "[a]\n\nx=100\n", [a.stage, a.choice])
	a.next_look = 0
	for i in 20: await process_frame
	ok("and waits", a.stage == "pick" and a.version == 3)
	if OS.get_environment("PICK") == "here":
		await a.pick(false)
		ok("this device goes on", a.stage == "in" and a.version == 5 and text_of("saves/ringside/career.cfg") == "[a]\n\nx=100\n", [a.version, a.word])
	else:
		await a.pick(true)
		ok("the account goes on", a.stage == "in" and a.version == 4 and text_of("saves/ringside/career.cfg") == "[a]\n\nx=4\n" and text_of("before_account/saves/ringside/career.cfg") == "[a]\n\nx=100\n", [a.version, a.word])
		ok("a save it does not know stays", text_of("saves/other/s.cfg") != "")

func reset():
	await a.forgot("ann@example.com")
	ok("a forgotten password", a.stage == "code" and a.purpose == "recovery", a.word)
	var code: String = await code_for("ann@example.com")
	await a.give_code(code)
	ok("the code asks for a new one", a.stage == "pass", a.word)
	ok("and nothing is kept until then", FileAccess.file_exists("user://account.cfg") == false)
	await a.new_password("a brand new 2", "something else")
	ok("typed twice", a.stage == "pass" and not a.good)
	await a.new_password("a brand new 2", "a brand new 2")
	await settle()
	ok("the new password works", a.inside() and a.version > 0, [a.stage, a.word])
	await a.give_code(code)
	ok("a code works once", "wrong" in a.word, a.word)

func shut_out():
	await a.sync()
	ok("other devices are signed out", not a.inside() and a.stage == "start" and "signed out" in a.word, [a.stage, a.word])
	ok("with everything still here", text_of("saves/ringside/career.cfg") != "")
	await a.sign_in("ann@example.com", "correct horse 1")
	ok("the old password is dead", not a.inside())
	await a.sign_in("ann@example.com", "a brand new 2")
	await settle()
	ok("the new one works here too", a.inside(), a.word)

func gone():
	if a.stage == "pick": await a.pick(true)
	a.turn("in")
	await a.rename("Champ")
	ok("a new name", a.name_ == "Champ", a.word)
	await a.delete("not this")
	ok("deleting wants the password", a.inside() and a.stage == "drop")
	await a.delete("a brand new 2")
	ok("the account is gone, the saves here are not", not a.inside() and not FileAccess.file_exists("user://account.cfg") and text_of("saves/ringside/career.cfg") != "", a.word)
	await a.sign_in("ann@example.com", "a brand new 2")
	ok("really gone", not a.inside())
