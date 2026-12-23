extends RefCounted
# What an account carries from one device to the next: who we are (name,
# picture, avatar, friends), how the launcher looks, trophies and game saves.
#
# Not in it: messages, clips, the PIN, developer codes, party and screen
# settings, saves of beta builds. What comes back in is checked like a backup.
const Keep = preload("keep.gd")
const Backup = preload("backup.gd")
const FRIENDS := ["name", "picture", "code", "secret", "contacts", "asked", "card"]
const LARGEST := 1400000
const SPARE := "user://before_account/"

static func save_names() -> Array:
	var out := Backup.save_names().filter(func (n): return not "__" in n)
	if FileAccess.file_exists("user://trophies.cfg"): out.append("trophies.cfg")
	out.sort()
	return out

static func settings(cfg: ConfigFile) -> ConfigFile:
	var me := ConfigFile.new()
	for k in FRIENDS:
		if cfg.has_section_key("friends", k): me.set_value("friends", k, cfg.get_value("friends", k))
	for part in ["look", "stats"]:
		if not cfg.has_section(part): continue
		var keys := Array(cfg.get_section_keys(part))
		keys.sort()
		for k in keys:
			if k != "startup_last" and not "__" in k: me.set_value(part, k, cfg.get_value(part, k))
	if cfg.has_section_key("display", "favorites"): me.set_value("display", "favorites", cfg.get_value("display", "favorites"))
	return me

static func make(cfg: ConfigFile) -> String:
	var files := {}
	for name in save_names(): files[name] = FileAccess.get_file_as_string("user://" + name)
	return JSON.stringify({format = 1, me = settings(cfg).encode_to_text(), files = files})

# Changes when there is something worth sending. What friends tell us about
# themselves comes and goes by itself, so it does not count.
static func print_of(cfg: ConfigFile) -> String:
	var me := settings(cfg)
	var people := []
	var contacts = me.get_value("friends", "contacts", {})
	for id in contacts: people.append([str(id), str(contacts[id].get("plain", contacts[id].get("name", ""))), str(contacts[id].get("key", ""))])
	people.sort()
	me.set_value("friends", "contacts", {})
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	sum.update((me.encode_to_text() + JSON.stringify(people)).to_utf8_buffer())
	for name in save_names(): sum.update((name + FileAccess.get_file_as_string("user://" + name)).to_utf8_buffer())
	return sum.finish().hex_encode()

# Nothing here yet that anybody would miss.
static func empty(cfg: ConfigFile) -> bool:
	return save_names().is_empty() and cfg.get_value("friends", "contacts", {}).is_empty()

# {error, me: ConfigFile, files: {name -> text}, games}
static func read(text) -> Dictionary:
	var out := {error = "What is in your account cannot be read. Nothing was changed.", me = ConfigFile.new(), files = {}, games = 0}
	if not text is String or text.length() > LARGEST * 2: return out
	var d = JSON.parse_string(text)
	if not d is Dictionary: return out
	if d.get("format") is float and d.format > 1.0:
		out.error = "Your account was used with a newer CR8V Station. Update first."
		return out
	if d.get("format") != 1.0 or not d.get("me") is String or not d.get("files") is Dictionary or d.files.size() > Backup.MOST: return out
	if not Backup.plain(d.me.to_utf8_buffer()): return out
	out.me.parse(d.me)
	if not fits(out.me): return out
	for name in d.files:
		if not name is String or not Backup.fine(name) or name in ["wifi.cfg", "messages.cfg"] or not d.files[name] is String or not Backup.plain(d.files[name].to_utf8_buffer()): return out
		out.files[name] = d.files[name]
		if name.begins_with("saves/"): out.games += 1
	out.error = ""
	return out

# The kinds of values the launcher counts on when it starts.
static func fits(me: ConfigFile) -> bool:
	for k in ["name", "picture", "code", "secret"]:
		if not me.get_value("friends", k, "") is String: return false
	for k in ["contacts", "asked"]:
		var all = me.get_value("friends", k, {})
		if not all is Dictionary: return false
		for id in all:
			if not id is String or not all[id] is Dictionary: return false
			for part in ["name", "peer", "key"] if k == "contacts" else ["peer", "key"]:
				if not all[id].get(part) is String: return false
	if not me.get_value("friends", "card", {}) is Dictionary: return false
	if me.has_section("stats"):
		for k in me.get_section_keys("stats"):
			if not me.get_value("stats", k) is Dictionary: return false
	return me.get_value("display", "favorites", []) is Array

# Puts it in place, keeping a copy of what was there. Saves of games the
# account does not know stay. Empty when it worked.
static func take(b: Dictionary, cfg: ConfigFile) -> String:
	if b.error != "": return b.error
	for name in b.files.keys() + ["wifi.cfg"]:
		if not FileAccess.file_exists("user://" + name): continue
		DirAccess.make_dir_recursive_absolute((SPARE + name).get_base_dir())
		if DirAccess.copy_absolute("user://" + name, SPARE + name) != OK: return "Nothing was changed: the disk may be full."
	if OS.get_name() in ["Linux", "macOS"] and FileAccess.file_exists(SPARE + "wifi.cfg"): FileAccess.set_unix_permissions(SPARE + "wifi.cfg", 384)
	for name in b.files:
		var to: String = "user://" + name
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		var f := FileAccess.open(to + ".new", FileAccess.WRITE)
		if not f or not f.store_string(b.files[name]): return "The disk may be full. Your old files are in the folder before_account."
		f.close()
		if FileAccess.file_exists(to): DirAccess.remove_absolute(to)
		if DirAccess.rename_absolute(to + ".new", to) != OK: return "Could not write a save. Your old files are in the folder before_account."
	# Only what we would have sent ourselves is taken over.
	var me := settings(b.me)
	for part in me.get_sections():
		for k in me.get_section_keys(part): cfg.set_value(part, k, me.get_value(part, k))
	return "" if Keep.save(cfg) else "The disk may be full. Your old files are in the folder before_account."
