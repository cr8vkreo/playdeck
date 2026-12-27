extends RefCounted
# The picture CR8V Station wears outside its own window: in the dock, the
# taskbar and the folder or desktop it lies in.
#
# An update from inside only brings a new pack; the program around it stays
# the one that was once downloaded, with the picture of that day. So the
# window is given today's picture at every start, and on a Mac the program's
# file is too, the way Get Info does when a picture is pasted onto it: the
# program itself is not touched, and a copy that has the picture built in
# (BUILT_IN or newer) is left alone.
const Keep = preload("keep.gd")
const PICTURE = preload("icon.png")
const NUMBER := 1                 # raise it with a new picture
const BUILT_IN := "0.37.4"        # the first program that carries this one
const TRIES := 3                  # a folder that cannot be written stays as it is
const FILE := "user://launcher/icon.png"
const PASTE := [
	'use framework "AppKit"',
	'on run argv',
	"set art to (current application's NSImage's alloc()'s initWithContentsOfFile:(item 1 of argv))",
	'if art is missing value then return false',
	"return (current application's NSWorkspace's sharedWorkspace()'s setIcon:art forFile:(item 2 of argv) options:0) as boolean",
	'end run']

static func wear(settings: ConfigFile):
	if DisplayServer.get_name() == "headless": return
	DisplayServer.set_icon(PICTURE.get_image())
	if OS.get_name() != "macOS" or not OS.has_feature("template"): return
	var app := bundle(OS.get_executable_path())
	var tries := due(settings, app, str(ProjectSettings.get_setting("application/config/built", "0.0.0")))
	if tries == 0: return
	settings.set_value("badge", "number", NUMBER)
	settings.set_value("badge", "tries", tries)
	Keep.save(settings)
	if PICTURE.get_image().save_png(FILE) != OK: return
	OS.create_process("/usr/bin/osascript", order(ProjectSettings.globalize_path(FILE), app))

# "/Applications/Playdeck.app" from the program inside it, "" when it does not
# lie in one, or lies in the hidden copy a Mac makes of a fresh download.
static func bundle(exe: String) -> String:
	var app := exe.get_base_dir().get_base_dir().get_base_dir()
	return app if app.ends_with(".app") and app.begins_with("/") and not "/AppTranslocation/" in app else ""

# Which try this start is, or 0 when there is nothing to do.
static func due(settings: ConfigFile, app: String, built: String) -> int:
	if app == "" or not older(built, BUILT_IN): return 0
	var same: bool = int(settings.get_value("badge", "number", 0)) == NUMBER
	# The Mac keeps a pasted picture in a hidden file of this name.
	if same and FileAccess.file_exists(app + "/Icon\r"): return 0
	var tries := int(settings.get_value("badge", "tries", 0)) if same else 0
	return tries + 1 if tries < TRIES else 0

static func order(picture: String, app: String) -> PackedStringArray:
	var list := PackedStringArray()
	for line in PASTE: list.append_array(["-e", line])
	list.append_array([picture, app])
	return list

static func older(a: String, b: String) -> bool:
	for i in 3:
		if int(a.get_slice(".", i)) != int(b.get_slice(".", i)): return int(a.get_slice(".", i)) < int(b.get_slice(".", i))
	return false
