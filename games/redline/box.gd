extends RefCounted
# The black box. While a race runs, one line on disk says what is going on. It goes away when the race ends or the game is left. If it is still there the
# next time, the computer closed the game in the middle of that: the picture is then drawn in a simpler way, and the menu says what happened.
const FILE := "user://redline_box.txt"; const BUILD := 11
var line := ""; var found := ""; var since := 0.0; var place := ""; var step := 0
func wake() -> bool:
	if not FileAccess.file_exists(FILE): return false
	var f := FileAccess.open(FILE, FileAccess.READ); if f: found = f.get_buffer(mini(f.get_length(), 300)).get_string_from_utf8().strip_edges(); f = null
	close(); if not found.ends_with("build %d" % BUILD): found = ""          # an older build fell over: this one starts afresh
	return found != ""
func begin(what: String) -> void: place = what; since = 0.0; step = 0; note("starting")
func note(what: String) -> void:
	if place == "": return
	var l := "%s, %s, %d s, picture %d, build %d" % [place, what, int(since), safe, BUILD]; if l == line: return
	line = l; var f := FileAccess.open(FILE, FileAccess.WRITE); if f: f.store_string(l); f.close()
var safe := 0
const STEPS := [0.05, 1.0, 3.0, 5.0, 10.0, 20.0, 40.0, 80.0, 160.0]
func beat(dt: float) -> void:
	since += dt; if step < STEPS.size() and since >= STEPS[step]: step += 1; note("driving")
func close() -> void:
	place = ""; line = ""; if FileAccess.file_exists(FILE): DirAccess.remove_absolute(FILE)
