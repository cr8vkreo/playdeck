extends RefCounted
# Starting the program again and going straight to one game. Godot chooses its
# renderer when a program starts, so a game that asks for another one gets a
# program of its own, and leaving it brings the launcher back the same way.
# A note says what for. It is read once and taken away first, so whatever goes
# wrong in the game, the next start is an ordinary one.
const NOTE := "user://straight"
const FRESH := 60            # seconds a note counts
# What we tell the new program, and how many words follow. It must not add up.
const SAID := {"--rendering-method": 1, "--rendering-driver": 1, "--screen": 1, "--position": 1, "--resolution": 1, "--fullscreen": 0, "--windowed": 0, "--maximized": 0}
const QUIET := "--straight"      # for start.gd: open at once, do not look for updates

static func take() -> Dictionary:
	if not FileAccess.file_exists(NOTE): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(NOTE))
	if DirAccess.remove_absolute(NOTE) != OK or not d is Dictionary: return {}
	var age = Time.get_unix_time_from_system() - float(d.get("at", 0))
	return d if d.get("game") is String and age >= 0.0 and age < FRESH else {}

# Gives the number of the new program, or -1. Its window opens where ours is.
static func start(game: String, play: bool, renderer: String, window: Window, share := "") -> int:
	var f := FileAccess.open(NOTE, FileAccess.WRITE)
	if not f: return -1
	f.store_string(JSON.stringify({game = game, play = play, share = share, at = Time.get_unix_time_from_system()}))
	f.close()
	var args := []
	var skip := 0
	for word in OS.get_cmdline_args():
		if skip > 0: skip -= 1
		elif SAID.has(word): skip = SAID[word]
		else: args.append(word)
	if renderer != "": args.append_array(["--rendering-method", renderer])
	args.append_array(["--screen", str(window.current_screen)])
	match window.mode:
		Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN: args.append("--fullscreen")
		Window.MODE_MAXIMIZED: args.append("--maximized")
		_: args.append_array(["--windowed", "--position", "%d,%d" % [window.position.x, window.position.y], "--resolution", "%dx%d" % [window.size.x, window.size.y]])
	args.append("--")
	for word in OS.get_cmdline_user_args():
		if word != QUIET: args.append(word)
	args.append(QUIET)
	return OS.create_instance(args)
