extends RefCounted
# Backups by hand: one file with settings, friends, messages and game saves,
# written where the player says. Nothing is ever sent anywhere.
#
# The file holds the key that makes us us towards friends, so whoever has it
# can appear as us. The page says so. What comes back in is checked like
# anything from outside: known names only, plain settings only.
const Keep = preload("keep.gd")
const ENDING := "cr8vbackup"
const MOST := 200
const LARGEST := 4 * 1024 * 1024
const OWN := ["wifi.cfg", "messages.cfg", "trophies.cfg"]

static func save_names() -> Array:
	var out := []
	for id in DirAccess.get_directories_at("user://saves"):
		for file in DirAccess.get_files_at("user://saves/" + id):
			var name := "saves/%s/%s" % [id, file]
			if fine(name): out.append(name)
	return out

static func fine(name: String) -> bool:
	if name in OWN: return true
	var rule := RegEx.create_from_string("^saves/[a-z][a-z0-9_]{0,31}/[A-Za-z0-9_-]{1,60}\\.cfg$")
	return rule.search(name) != null

static func file_name() -> String:
	return "CR8V Station %s.%s" % [Time.get_date_string_from_system(), ENDING]

# Empty when it worked, else what went wrong.
static func make(path: String, version: String) -> String:
	if not path.ends_with("." + ENDING): path += "." + ENDING
	var part := path + ".part"
	var zip := ZIPPacker.new()
	if zip.open(part) != OK: return "That place cannot be written to."
	var names := OWN + save_names()
	var good := zip.start_file("backup.json") == OK and zip.write_file(JSON.stringify({format = 1, version = version, made = Time.get_datetime_string_from_system(false, true)}).to_utf8_buffer()) == OK
	zip.close_file()
	for name: String in names:
		if not FileAccess.file_exists("user://" + name): continue
		good = good and zip.start_file(name) == OK and zip.write_file(FileAccess.get_file_as_bytes("user://" + name)) == OK
		zip.close_file()
	good = zip.close() == OK and good
	if good: good = look(part).error == ""
	if not good:
		DirAccess.remove_absolute(part)
		return "The backup could not be written. The drive may be full."
	if OS.get_name() in ["Linux", "macOS"]: FileAccess.set_unix_permissions(part, 384)
	# Straight over an older one of the same name works on Linux only.
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	return "" if DirAccess.rename_absolute(part, path) == OK else "The backup could not be written there."

# What a backup holds: {error, made, files: {name -> bytes}, games}
static func look(path: String) -> Dictionary:
	var bad := {error = "That is not a CR8V Station backup.", files = {}, made = "", games = 0}
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() > 32 * 1024 * 1024: return bad
	f.close()
	var zip := ZIPReader.new()
	if zip.open(path) != OK: return bad
	var names := zip.get_files()
	if names.size() > MOST or not "backup.json" in names: return bad
	var about = JSON.parse_string(zip.read_file("backup.json").get_string_from_utf8())
	if not about is Dictionary: return bad
	if about.get("format") != 1.0:
		bad.error = "This backup is from a newer CR8V Station. Update first."
		return bad
	var out := {error = "", files = {}, made = str(about.get("made", "")).left(19), games = 0}
	for name: String in names:
		if name == "backup.json" or name.ends_with("/"): continue
		if not fine(name): return bad
		var data := zip.read_file(name)
		if data.size() > LARGEST or not plain(data): return bad
		out.files[name] = data
		if name.begins_with("saves/"): out.games += 1
	return out if not out.files.is_empty() else bad

# Settings can describe whole objects, scripts included. Ours never do, so a
# file with one was not made by us and is not even opened.
static func plain(data: PackedByteArray) -> bool:
	var text := data.get_string_from_utf8()
	if text == "" and data.size() > 0: return false
	var outside := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"").sub(text, "s", true)
	# A comment could hide a quote mark from the line above. We never write any.
	if ";" in outside: return false
	if RegEx.create_from_string("(?i)\\b(object|resource|extresource|subresource|callable|signal|rid)\\b\\s*\\(").search(outside): return false
	return ConfigFile.new().parse(text) == OK

# Puts it back. What was there goes to user://before_restore first.
static func put_back(path: String, everything: bool) -> String:
	var b := look(path)
	if b.error != "": return b.error
	var names: Array = b.files.keys().filter(func (n): return everything or n.begins_with("saves/"))
	if names.is_empty(): return "There are no game saves in this backup."
	for name: String in names:
		var old: String = "user://before_restore/" + name
		DirAccess.make_dir_recursive_absolute(old.get_base_dir())
		if FileAccess.file_exists("user://" + name) and DirAccess.copy_absolute("user://" + name, old) != OK: return "Nothing was changed: the disk may be full."
	for name: String in names:
		var to: String = "user://" + name
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		var f := FileAccess.open(to + ".new", FileAccess.WRITE)
		if not f or not f.store_buffer(b.files[name]): return "The disk may be full. Your old files are in the folder before_restore."
		f.close()
		if name in OWN and OS.get_name() in ["Linux", "macOS"]: FileAccess.set_unix_permissions(to + ".new", 384)
		if FileAccess.file_exists(to): DirAccess.remove_absolute(to)
		if DirAccess.rename_absolute(to + ".new", to) != OK: return "Could not write %s. Your old files are in the folder before_restore." % name
	Keep.shut = everything
	return ""
