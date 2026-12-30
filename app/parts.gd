extends RefCounted
# A completed .part prefix survives a disconnect. Never expose it to the loader.
const PIECE := 16 * 1024 * 1024
const ROOT := "user://download/"
var file := ""
var prefix := ""
var total := 0
var done := 0
var split := false
var extra := false
var tag := ""
var url := ""
var spec := {}

func start(d: Dictionary, optional: bool, base: String, downloads: String) -> bool:
	spec = d
	extra = optional
	split = optional or d.get("delivery") == "parts-v1"
	var body: Dictionary = d.extra if optional else d
	total = int(body.size)
	prefix = "" if optional or not split else str(d.header) + "\n"
	tag = d.id + "-" + str(d.build)
	file = ROOT + tag + ("-media" if optional else "-game") + ".part"
	# Every build that names a base can go on with what is here of it.
	if optional and d.get("format") == 2: file = ROOT + "base-" + body.sha256 + ".part"
	done = 0
	if not split:
		url = base + "decks/" + tag + ".deck"
		total += d.header.length() + 1
		return true
	url = downloads + "content-" + body.sha256 + "/"
	if FileAccess.file_exists(file):
		var src := FileAccess.open(file, FileAccess.READ)
		if not src: return false
		var n := src.get_length() - prefix.length()
		if n > 0 and n <= total and (n == total or n % PIECE == 0) and src.get_buffer(prefix.length()) == prefix.to_ascii_buffer():
			done = n
			return true
	var dst := FileAccess.open(file, FileAccess.WRITE)
	if not dst: return false
	if prefix != "": dst.store_buffer(prefix.to_ascii_buffer())
	return dst.get_position() == prefix.length()

func next_url() -> String:
	return url + ("part-%03d.bin" % int(done / PIECE)) if split else url

func next_file() -> String:
	return file + ".piece" if split else file

func next_size() -> int:
	return mini(PIECE, total - done) if split else total

func accept() -> bool:
	var src := FileAccess.open(next_file(), FileAccess.READ)
	if not src or src.get_length() != next_size(): return false
	if split:
		var dst := FileAccess.open(file, FileAccess.READ_WRITE)
		if not dst or dst.get_length() != prefix.length() + done: return false
		dst.seek_end()
		while src.get_position() < src.get_length():
			var n := mini(262144, src.get_length() - src.get_position())
			var buf := src.get_buffer(n)
			if buf.size() != n or not dst.store_buffer(buf): return false
		dst.close()
		src.close()
		DirAccess.remove_absolute(next_file())
	done += next_size()
	return true

func interrupt():
	if FileAccess.file_exists(next_file()): DirAccess.remove_absolute(next_file())
