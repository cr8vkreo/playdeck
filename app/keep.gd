extends RefCounted
# Settings, friends, messages and play time, written so that a power cut or a
# full disk in the middle of a save cannot lose them: the new file is finished
# first, then takes the place of the old one, which stays as a spare.
const FILE := "user://wifi.cfg"
static var shut := false     # a backup was put back: nothing old may be written over it

static func save(cfg: ConfigFile, path := FILE) -> bool:
	if shut: return false
	if cfg.save(path + ".new") != OK: return false
	# Friend keys and messages: for this user of the computer only.
	if OS.get_name() in ["Linux", "macOS"]: FileAccess.set_unix_permissions(path + ".new", 384)
	if FileAccess.file_exists(path): DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".new", path) == OK

static func open(cfg: ConfigFile, path := FILE) -> bool:
	for name in [path, path + ".bak"]:
		if FileAccess.file_exists(name) and cfg.load(name) == OK: return true
		cfg.clear()
	return false
