extends RefCounted
# Online matches need the WebRTC library beside the program. In-app updates on
# Linux replace only the program, so it carries a copy and puts it back when
# the one in the folder is missing or does not load.
const ADDON = "res://addons/webrtc_native/webrtc_native.gdextension"
const COPY = "res://addons/webrtc_native/linux.bin"
const NAME = "libwebrtc_native.linux.template_release.x86_64.so"

static func ready() -> bool:
	return GDExtensionManager.is_extension_loaded(ADDON)

static func repair() -> bool:
	if ready(): return true
	if not OS.has_feature("template") or not FileAccess.file_exists(COPY): return false
	var path = OS.get_executable_path().get_base_dir().path_join(NAME)
	var f = FileAccess.open(path + ".new", FileAccess.WRITE)
	if not f: return false
	f.store_buffer(FileAccess.get_file_as_bytes(COPY))
	f.close()
	if DirAccess.rename_absolute(path + ".new", path) != OK: return false
	GDExtensionManager.load_extension(ADDON)
	return ready()
