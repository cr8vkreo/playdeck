extends Node
# What a game shows of itself in the launcher: its cover, a clip, pictures and
# words. A signed game names one small ZIP by its hash, its case. They come in
# the background, one at a time, and stay on this device for as long as a game
# that is known here uses them. Without one nothing is said: the launcher has
# pictures of its own for older games, and an icon for the rest.
signal arrived(ids)          # what these games show has changed
const Studio = preload("studio.gd")
const Releases = preload("releases.gd")
const ROOT := "user://cases/"
const PART := ROOT + "part"
const MB := 1024 * 1024
# Everything a case may hold, and how large it may be.
const FILES := {"cover.jpg": 8 * MB, "preview.ogv": 32 * MB, "shot1.jpg": 8 * MB, "shot2.jpg": 8 * MB, "shot3.jpg": 8 * MB, "about.json": 65536}
const MOST := 64 * MB        # all of it, unpacked
const AGAIN := 10 * 60 * 1000
const BATCH := 4             # opened together, so many games do not stop a frame
const LOOSE := 4             # games whose store pictures stay in memory
var lib
var online := DisplayServer.get_name() != "headless"
var client := HTTPRequest.new()
var sizes := {}              # sha -> size, all that is wanted, first come first
var by_id := {}              # game -> its cases, the newest build first
var by_base := {}            # the same with a game's betas behind it
var ready_ones := {}         # sha -> {cover, film, sub, tint, pitch, told, past, shots}
var fresh := {}              # opened, and nobody was told yet
var coming := ""             # on its way from the network
var job: Thread
var waits := {}              # sha -> [when to try again, how often it failed]
var next_step := 0
var feed_read := false       # only then it is known what is not needed any more
var loose := []

func setup(library):
	lib = library
	DirAccess.make_dir_recursive_absolute(ROOT)
	client.timeout = 600
	client.max_redirects = 4
	client.download_file = PART
	Releases.through_proxy(client)
	add_child(client)
	client.request_completed.connect(came)
	lib.releases.read.connect(func (): feed_read = true)

func _exit_tree():
	if job: job.wait_to_finish()
	job = null

# ---- What is asked for -----------------------------------------------------

# Betas count only for who may see them.
func look():
	sizes.clear()
	by_id.clear()
	by_base.clear()
	for list in [lib.vault.installed, lib.studio.betas, lib.releases.shelf]:
		for d in list.values():
			if not d.has("case") or not lib.studio.shows(d): continue
			var one := {sha = str(d.case.sha256), build = int(d.build), beta = d.has("beta")}
			if not sizes.has(one.sha): sizes[one.sha] = int(d.case.size)
			for at in [[by_id, d.id], [by_base, Studio.base_of(d)]]:
				if not at[0].has(at[1]): at[0][at[1]] = []
				at[0][at[1]].append(one)
	for list in by_id.values() + by_base.values():
		list.sort_custom(func (a, b): return a.build > b.build if a.beta == b.beta else b.beta)

func first(list: Array) -> Dictionary:
	for one in list:
		if ready_ones.has(one.sha): return ready_ones[one.sha]
	return {}

# The case of exactly this game, and of any version of it.
func own(id: String) -> Dictionary: return first(by_id.get(id, []))
func kin(base: String) -> Dictionary: return first(by_base.get(base, []))

# The store's pictures, read when somebody looks at them.
func shots(case: Dictionary) -> Array:
	if case.is_empty(): return []
	if not case.has("shots"):
		case.shots = []
		for i in 3:
			var img := picture(ROOT + case.sha + "/shot%d.jpg" % (i + 1))
			if img: case.shots.append(ImageTexture.create_from_image(img))
	loose.erase(case.sha)
	loose.append(case.sha)
	if loose.size() > LOOSE: ready_ones.get(loose.pop_front(), {}).erase("shots")
	return case.shots

# ---- Bringing them in ------------------------------------------------------

func _process(_dt):
	if job:
		if not job.is_alive():
			var made = job.wait_to_finish()
			job = null
			take(made)
		return
	if lib.playing:
		if coming != "":
			client.cancel_request()
			coming = ""
		return
	if coming != "" or Time.get_ticks_msec() < next_step: return
	look()
	step()

func step():
	var here := []
	for sha in sizes:
		if not ready_ones.has(sha) and DirAccess.dir_exists_absolute(ROOT + sha): here.append(sha)
	if not here.is_empty():
		job = Thread.new()
		job.start(open.bind(here.slice(0, BATCH)))
		return
	if not fresh.is_empty(): tell()
	next_step = Time.get_ticks_msec() + 2000
	if feed_read:
		feed_read = false
		clear_out()
	if not online or lib.releases.busy or lib.table.on() or lib.wifi.peer != null: return
	for sha in sizes:
		if ready_ones.has(sha) or waits.get(sha, [0])[0] > Time.get_ticks_msec() or not lib.vault.room(sizes[sha] * 3): continue
		client.body_size_limit = sizes[sha] + 1
		if client.request(lib.releases.base + "cases/" + sha + ".case", ["User-Agent: Playdeck/" + lib.releases.installed]) == OK: coming = sha
		else: later(sha)
		return

func came(result: int, status: int, _headers, _body):
	var sha := coming
	coming = ""
	if sha == "": return
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		later(sha)
		# Without a connection the others will not come either.
		if not result in [HTTPRequest.RESULT_SUCCESS, HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED]: next_step = Time.get_ticks_msec() + 60000
		return
	job = Thread.new()
	job.start(receive.bind(sha, sizes.get(sha, 0)))

func later(sha: String):
	var n: int = waits.get(sha, [0, 0])[1]
	waits[sha] = [Time.get_ticks_msec() + AGAIN * (1 << mini(n, 6)), n + 1]

func take(made: Dictionary):
	for sha in made:
		if made[sha].is_empty():
			later(sha)
			continue
		made[sha].cover = ImageTexture.create_from_image(made[sha].cover)
		ready_ones[sha] = made[sha]
		fresh[sha] = true
		waits.erase(sha)
	next_step = 0

func tell():
	var ids := []
	for id in by_id:
		if by_id[id].any(func (one): return fresh.has(one.sha)): ids.append(id)
	fresh.clear()
	if not ids.is_empty(): arrived.emit(ids)

func clear_out():
	for sha in ready_ones.keys():
		if not sizes.has(sha): ready_ones.erase(sha)
	for name in DirAccess.get_directories_at(ROOT):
		if not sizes.has(name): wipe(ROOT + name)

# ---- On a thread: nothing here touches the tree ----------------------------

static func receive(sha: String, size: int) -> Dictionary:
	var ok := unpack(PART, sha, size, ROOT + sha)
	DirAccess.remove_absolute(PART)
	return open([sha]) if ok else {sha: {}}

# Puts a downloaded case in its folder, if it is the one that was signed.
static func unpack(file: String, sha: String, size: int, to: String) -> bool:
	var f := FileAccess.open(file, FileAccess.READ)
	if not f or f.get_length() != size: return false
	f.close()
	if FileAccess.get_sha256(file) != sha: return false
	var whole := Studio.expanded_size(file)
	var zip := ZIPReader.new()
	if whole < 0 or whole > MOST or zip.open(file) != OK: return false
	var names := zip.get_files()
	# No folders and no way out of this one.
	for n in names:
		if n != n.get_file() or n.contains("\\") or n.contains(":") or n.contains(".."): return false
	var dir := to + ".new"
	wipe(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	for n in FILES:
		if not n in names: continue
		var data := zip.read_file(n)
		var out := FileAccess.open(dir + "/" + n, FileAccess.WRITE)
		if data.is_empty() or data.size() > FILES[n] or not out or not out.store_buffer(data):
			if out: out.close()
			wipe(dir)
			return false
	wipe(to)
	return DirAccess.rename_absolute(dir, to) == OK

# The cover goes first: a folder without one is not used, whatever is left in it.
static func wipe(dir: String):
	if not DirAccess.dir_exists_absolute(dir): return
	if FileAccess.file_exists(dir + "/cover.jpg"): DirAccess.remove_absolute(dir + "/cover.jpg")
	for n in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir + "/" + n)
	DirAccess.remove_absolute(dir)

static func open(list: Array) -> Dictionary:
	var out := {}
	for sha in list:
		out[sha] = read(ROOT + sha)
		if out[sha].is_empty(): wipe(ROOT + sha)
		else: out[sha].sha = sha
	return out

static func picture(path: String) -> Image:
	if not FileAccess.file_exists(path): return null
	var img := Image.new()
	return img if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK and not img.is_empty() else null

static func read(dir: String) -> Dictionary:
	var cover := picture(dir + "/cover.jpg")
	if not cover: return {}
	var out := words(FileAccess.get_file_as_string(dir + "/about.json") if FileAccess.file_exists(dir + "/about.json") else "")
	out.cover = cover
	if FileAccess.file_exists(dir + "/preview.ogv"):
		out.film = VideoStreamTheora.new()
		out.film.file = dir + "/preview.ogv"
	return out

# Only what is there and of the right kind, and never longer than its place.
static func words(text: String) -> Dictionary:
	var out := {}
	var json := JSON.new()
	if text == "" or json.parse(text) != OK or not json.data is Dictionary: return out
	var d: Dictionary = json.data
	for part in [["sub", 60], ["pitch", 240]]:
		if d.get(part[0]) is String and d[part[0]].strip_edges() != "": out[part[0]] = line(d[part[0]], part[1])
	if d.get("tint") is String and RegEx.create_from_string("^[0-9a-fA-F]{6}$").search(d.tint): out.tint = Color(d.tint)
	if d.get("told") is Array:
		var told: Array = d.told.filter(func (s): return s is String and s.strip_edges() != "").slice(0, 5).map(func (s): return line(s, 80))
		if not told.is_empty(): out.told = told
	if d.get("past") is Array:
		out.past = d.past.filter(func (p): return p is Array and p.size() == 2 and p[0] is String and p[1] is String).slice(0, 20).map(func (p): return [line(p[0], 16), line(p[1], 400)])
	return out

static func line(s: String, most: int) -> String: return s.replace("\n", " ").replace("\t", " ").strip_edges().left(most)
