extends SceneTree
const Vault = preload("vault.gd")
const Releases = preload("releases.gd")
const Parts = preload("parts.gd")
const Studio = preload("studio.gd")
const Wifi = preload("wifi.gd")
class Host extends Node:
	var table = self
	var playing := false
	var wifi := {peer = null, pending = {}}
	var home := {tiles = [1]}
	func on(): return false

func _initialize():
	create_timer(185.0).timeout.connect(func (): quit(1))
	run.call_deferred()

func wait_for(r):
	for i in 24500:
		await process_frame
		if not r.busy: return
	assert(false, "HTTP request timed out")

func run():
	var args := OS.get_cmdline_user_args()
	var tmp := args[0]
	var host := Host.new()
	root.add_child(host)
	var v := Vault.new()
	var r := Releases.new()
	host.add_child(r)
	var s := Studio.new()
	host.add_child(s)
	var cfg := ConfigFile.new()
	s.setup(cfg, v)
	r.setup(cfg, v)
	r.studio = s
	r.base = args[1]
	r.downloads = args[1] + "releases/"
	r.set_auto(false)
	assert(s.open_zip(tmp + "/demo.zip") != "")
	for size in [0, -1, 1e300, NAN, "5", null]: assert(not Vault.valid_content({size = size, sha256 = "a".repeat(64)}))
	assert(Vault.valid_content({size = 60.0 * 1024**3, sha256 = "a".repeat(64)}))
	# Past piece 899 the next release has them.
	var far := Parts.new()
	assert(far.start({id = "far", build = 1, size = 40 * 1024**3, sha256 = "b".repeat(64), header = "x", delivery = "parts-v1"}, false, "", "D/"))
	var tag := "D/content-" + "b".repeat(64)
	for n in [[0, "/part-000.bin"], [899, "/part-899.bin"], [900, "-1/part-900.bin"], [1000, "-1/part-1000.bin"], [1800, "-2/part-1800.bin"]]:
		far.done = n[0] * Parts.PIECE
		assert(far.next_url() == tag + n[1])
	DirAccess.remove_absolute(far.file)
	var legacy := v.inspect(tmp + "/out/decks/toy-1.deck")
	r.want(legacy)
	await wait_for(r)
	assert(v.installed.toy.build == 1)
	print("PASS legacy install and 72 MiB expanded developer ZIP")
	r.check()
	await wait_for(r)
	assert(r.offers.has("toy"))
	r.want(r.offers.toy)
	await wait_for(r)
	assert(v.installed.toy.build == 1 and r.parts.done == Parts.PIECE)
	print("PASS interrupted release leaves current build and first part intact")
	r.want(r.offers.toy)
	await wait_for(r)
	assert(v.installed.toy.build == 2)
	v.scan()
	assert(v.installed.toy.build == 2)
	var node = v.open_game("toy")
	assert(node != null and not FileAccess.file_exists(node.media))
	node.free()
	assert(preload("demo_media.gd").texture("res://games/toy/2/sample.png") != null)
	print("PASS resumed install, rescan, mounted game and PNG")
	r.get_media("toy")
	await wait_for(r)
	assert(v.has_media(v.installed.toy))
	node = v.open_game("toy")
	assert(FileAccess.get_file_as_string(node.media) == "bonus")
	node.free()
	print("PASS optional PCK downloaded and mounted")
	var bad := "user://modules/corrupt.part"
	var out := FileAccess.open(bad, FileAccess.WRITE)
	out.store_buffer("wrong".to_ascii_buffer())
	out.close()
	assert(not v.install_media(bad, v.installed.toy))
	var path: String = v.installed.toy.path
	var changed := FileAccess.open(path, FileAccess.READ_WRITE)
	changed.seek_end(-1)
	var byte := changed.get_8()
	changed.seek_end(-1)
	changed.store_8(byte ^ 1)
	changed.close()
	assert(v.verify_file(path).is_empty())
	v.rollback("toy")
	assert(v.installed.toy.build == 1)
	print("PASS tamper rejection and rollback")
	var sender := Wifi.new()
	var receiver := Wifi.new()
	host.add_child(sender)
	host.add_child(receiver)
	sender.vault = v
	receiver.vault = Vault.new()
	receiver.vault.installed.clear()
	sender.host_code = "123456"
	sender.share("127.0.0.1")
	receiver.pair("127.0.0.1","123456")
	for i in 800:
		await process_frame
		if not receiver.peer: break
	assert(receiver.pending.has("toy"))
	receiver.check("toy")
	for i in 800:
		await process_frame
		if not receiver.peer: break
	assert(receiver.vault.installed.has("toy"))
	print("PASS streamed Wi-Fi")
	receiver.vault.installed.clear()
	assert(receiver.vault.install_path(tmp + "/out/decks/toy-1.deck"))
	print("PASS local file install")
	print("All package checks passed")
	quit()
