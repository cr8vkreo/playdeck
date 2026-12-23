extends Node
# Clips. While a game is open the last stretch of it is kept in short pieces
# on this device; saving joins them into one MP4. Nothing here uses the
# network, and the pieces are deleted when the game closes.
#
# Pictures are laid out by the graphics card (pack.gdshader) and go with the
# sound through one pipe to a small helper program (see tools/clipper), which
# this launcher carries inside its own signed pack.
signal saved(path: String, seconds: int)
signal failed(why: String)
signal changed

const LENGTHS := [15, 30, 45, 60, 90, 120, 180, 300]
const FPS := 30
const PIECE := 2                                  # seconds
const ROOM := 700 * 1024 * 1024                   # keep this much disk free
const HELPERS := {"Linux": "linux.bin", "Windows": "windows.bin"}
const LIVE := "user://clip_live"
const THUMBS := "user://clip_thumbs"

var config: ConfigFile
var keep: Callable
var on := true
var seconds := 30
var tall := 1080
var voices := false          # friends' voices in the recording
var running := false
var trouble := ""
var saving := false
var game := ""
var began := 0
var size := Vector2i.ZERO
var stage: SubViewport
var paint: ShaderMaterial
var due := 0.0
var shot_at := -1
var proc := {}
var thread: Thread
var lock := Mutex.new()
var bell := Semaphore.new()
var queue := []
var stop_now := false
var broken := false
var lost := 0
var given := 0
var judged := 0
var ears_all: AudioEffectCapture
var ears_voice: AudioEffectCapture
var heard := 0
var tidy_at := 0
var worst := 0

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)

func setup(settings: ConfigFile, store: Callable):
	config = settings
	keep = store
	on = config.get_value("clips", "on", true)
	seconds = config.get_value("clips", "seconds", 30)
	tall = config.get_value("clips", "tall", 1080)
	voices = config.get_value("clips", "voices", false)
	wipe()

func set_option(what: String, value):
	set(what, value)
	config.set_value("clips", what, value)
	keep.call()
	changed.emit()

func change_length(way: int):
	set_option("seconds", LENGTHS[clampi(LENGTHS.find(seconds) + way, 0, LENGTHS.size() - 1)])

# About what a clip takes up, in MB.
func weight() -> int:
	return roundi(seconds * (rate(tall) + 128) / 8000.0)

static func rate(high: int) -> int:
	return 4500 if high > 800 else 2500

# ---- The helper ------------------------------------------------------------

static func can() -> bool:
	return HELPERS.has(OS.get_name()) and Engine.get_architecture_name() == "x86_64" and FileAccess.file_exists("res://clipper/" + HELPERS[OS.get_name()])

# The helper is copied out of the signed pack. A copy that differs in any way
# is replaced before it is run.
static func helper() -> String:
	if not can(): return ""
	var from: String = "res://clipper/" + HELPERS[OS.get_name()]
	var to := "user://clipper" + (".exe" if OS.get_name() == "Windows" else "")
	var good := FileAccess.get_sha256(from)
	if FileAccess.get_sha256(to) != good:
		var f := FileAccess.open(to, FileAccess.WRITE)
		if not f: return ""
		f.store_buffer(FileAccess.get_file_as_bytes(from))
		f.close()
		if FileAccess.get_sha256(to) != good: return ""
	if OS.get_name() != "Windows": FileAccess.set_unix_permissions(to, 448)
	return ProjectSettings.globalize_path(to)

static func run(args: Array) -> int:
	var tool := helper()
	return OS.execute(tool, PackedStringArray(["-nostdin", "-loglevel", "error", "-y"] + args)) if tool != "" else -1

# "file:" keeps a name from ever being read as an option or an address.
static func named(path: String) -> String:
	return "file:" + ProjectSettings.globalize_path(path)

# ---- Recording -------------------------------------------------------------

func start(title: String):
	stop()
	game = title
	trouble = ""
	if not on: return
	if not can(): trouble = "Clips are not available on this system yet."
	elif DisplayServer.get_name() == "headless": trouble = "No picture to record."
	else: begin()

func begin():
	DirAccess.make_dir_recursive_absolute(LIVE)
	wipe()
	var dir := DirAccess.open(LIVE)
	if not dir or dir.get_space_left() < ROOM:
		trouble = "Clips need more free disk space."
		return
	var tool := helper()
	if tool == "":
		trouble = "The recorder could not be set up."
		return
	size = fitting()
	var bits := rate(size.y)
	var live := ProjectSettings.globalize_path(LIVE)
	proc = OS.execute_with_pipe(tool, PackedStringArray(["-loglevel", "error", "-fflags", "nobuffer", "-probesize", "32", "-analyzeduration", "0", "-f", "matroska", "-i", "pipe:0",
		"-map", "0:v", "-map", "0:a", "-c:v", "libopenh264", "-threads", "2", "-r", str(FPS), "-fps_mode", "cfr", "-g", str(FPS * PIECE), "-b:v", "%dk" % bits, "-maxrate", "%dk" % (bits * 2),
		"-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
		"-c:a", "aac", "-b:a", "128k", "-ar", "48000", "-af", "aresample=async=1000",
		"-f", "segment", "-segment_time", str(PIECE), "-segment_format", "mpegts", "-flush_packets", "1", "file:" + live + "/%06d.ts"]))
	if proc.is_empty():
		trouble = "The recorder could not be started."
		return
	stage = SubViewport.new()
	stage.size = Vector2i(size.x / 4, size.y * 3 / 2)
	stage.transparent_bg = true
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var rect := ColorRect.new()
	rect.size = Vector2(stage.size)
	paint = ShaderMaterial.new()
	paint.shader = preload("pack.gdshader")
	paint.set_shader_parameter("shot", get_tree().root.get_texture())
	paint.set_shader_parameter("size", Vector2(size))
	rect.material = paint
	stage.add_child(rect)
	add_child(stage)
	listen()
	began = Time.get_ticks_msec()
	heard = -1
	due = 0.0
	shot_at = -1
	lost = 0
	given = 0
	worst = 0
	judged = began
	stop_now = false
	broken = false
	queue = [head()]
	thread = Thread.new()
	thread.start(feed.bind(proc.stdio))
	bell.post()
	running = true
	set_process(true)
	changed.emit()

# The game's own shape, never larger than asked for and never blown up.
func fitting() -> Vector2i:
	var from := Vector2(get_tree().root.get_texture().get_size())
	var by := minf(1.0, minf(tall / from.y, tall * 16.0 / 9.0 / from.x))
	return Vector2i(maxi(roundi(from.x * by / 16.0) * 16, 160), maxi(int(from.y * by / 8.0) * 8, 96))

func stop():
	if not running: return
	running = false
	set_process(false)
	stop_now = true
	bell.post()
	thread.wait_to_finish()
	proc = {}
	stage.queue_free()
	deafen()
	# A save that is still copying keeps its pieces until it is done.
	if not saving: wipe()
	changed.emit()

func _exit_tree():
	stop()

func wipe():
	if not DirAccess.dir_exists_absolute(LIVE): return
	for f in DirAccess.get_files_at(LIVE): DirAccess.remove_absolute(LIVE + "/" + f)

func listen():
	ears_all = AudioEffectCapture.new()
	ears_voice = AudioEffectCapture.new()
	for e in [ears_all, ears_voice]: e.buffer_length = 0.5
	var bus := voice_bus()
	AudioServer.lock()
	AudioServer.add_bus_effect(0, ears_all, 0)
	AudioServer.add_bus_effect(bus, ears_voice)
	AudioServer.unlock()

func deafen():
	for bus in AudioServer.bus_count:
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) in [ears_all, ears_voice]: AudioServer.remove_bus_effect(bus, i)

# Friends' voices have a channel of their own, so they can be left out.
static func voice_bus() -> int:
	var at := AudioServer.get_bus_index("Friends")
	if at < 0:
		at = AudioServer.bus_count
		AudioServer.add_bus(at)
		AudioServer.set_bus_name(at, "Friends")
		AudioServer.set_bus_send(at, "Master")
	return at

func _process(delta: float):
	if broken:
		stop()
		trouble = "The recorder stopped."
		changed.emit()
		return
	var now := Time.get_ticks_msec()
	# The picture asked for in the frame before is ready now, without waiting.
	if shot_at >= 0:
		var t := Time.get_ticks_usec()
		var image := stage.get_texture().get_image()
		worst = maxi(worst, Time.get_ticks_usec() - t)
		if image: give(1, shot_at, image.get_data())
		shot_at = -1
	due += delta
	if due >= 1.0 / FPS - 0.002:
		due = fmod(due, 1.0 / FPS) if due < 0.1 else 0.0
		stage.render_target_update_mode = SubViewport.UPDATE_ONCE
		shot_at = now - began
	take_sound(now - began)
	if now - judged > 5000:
		# A device that cannot keep up gets a smaller picture, for this game.
		var slow := lost * 3 > given
		judged = now
		lost = 0
		given = 0
		if slow and size.y > 720:
			stop()
			var asked := tall
			tall = 720
			begin()
			tall = asked
			return
		tidy()
	var full := Vector2(get_tree().root.get_texture().get_size())
	if absf(full.aspect() - Vector2(size).aspect()) > 0.03:
		stop()
		begin()

func take_sound(now: int):
	var n := mini(ears_all.get_frames_available(), ears_voice.get_frames_available())
	if n <= 0: return
	var sound := ears_all.get_buffer(n)
	var talk := ears_voice.get_buffer(n)
	if not voices and AudioServer.get_bus_peak_volume_left_db(voice_bus(), 0) > -79.0:
		for i in n: sound[i] -= talk[i]
	var mix := AudioServer.get_mix_rate()
	# Counted in samples, so it runs evenly; set right again after a gap.
	var at := now - int(1000.0 * n / mix)
	if heard < 0 or absi(at - int(1000.0 * heard / mix)) > 120: heard = maxi(0, int(at * mix / 1000.0))
	give(2, int(1000.0 * heard / mix), sound.to_byte_array())
	heard += n

func give(track: int, at: int, data: PackedByteArray):
	if track == 1: given += 1
	lock.lock()
	var waiting := queue.size()
	if track == 1 and waiting > 12: lost += 1
	else: queue.append([track, at, data])
	lock.unlock()
	bell.post()

# Pieces older than the longest clip that could be asked for right now.
func tidy():
	var files := pieces()
	for i in files.size() - (seconds / PIECE + 4):
		if not saving: DirAccess.remove_absolute(LIVE + "/" + files[i])

func pieces() -> Array:
	var files := Array(DirAccess.get_files_at(LIVE)).filter(func (f): return f.ends_with(".ts") and f != "whole.ts")
	files.sort()
	return files

# ---- The pipe: a Matroska stream, made by hand -----------------------------

func feed(pipe: FileAccess):
	while true:
		bell.wait()
		lock.lock()
		var item = queue.pop_front() if not queue.is_empty() else null
		lock.unlock()
		if item == null:
			if stop_now: break
			continue
		if stop_now or broken: continue
		if item is PackedByteArray: pipe.store_buffer(item)
		else:
			pipe.store_buffer(cluster(item[0], item[1], item[2].size()))
			pipe.store_buffer(item[2])
		if pipe.get_error() != OK or not OS.is_process_running(proc.pid): broken = true
	pipe.close()

static func part(id: String, body: PackedByteArray) -> PackedByteArray:
	return id.hex_decode() + length(body.size()) + body

static func length(n: int) -> PackedByteArray:
	var out := PackedByteArray([1])
	for i in range(6, -1, -1): out.append((n >> (i * 8)) & 255)
	return out

static func whole(n: int) -> PackedByteArray:
	var out := PackedByteArray()
	for i in range(3, -1, -1): out.append((n >> (i * 8)) & 255)
	return out

func head() -> PackedByteArray:
	var freq := PackedByteArray()
	freq.resize(4)
	freq.encode_float(0, AudioServer.get_mix_rate())
	freq.reverse()
	var video := part("ae", part("d7", whole(1)) + part("73c5", whole(1)) + part("83", whole(1)) + part("86", "V_UNCOMPRESSED".to_ascii_buffer())
		+ part("e0", part("b0", whole(size.x)) + part("ba", whole(size.y)) + part("2eb524", "I420".to_ascii_buffer())))
	var audio := part("ae", part("d7", whole(2)) + part("73c5", whole(2)) + part("83", whole(2)) + part("86", "A_PCM/FLOAT/IEEE".to_ascii_buffer())
		+ part("e1", part("b5", freq) + part("9f", whole(2)) + part("6264", whole(32))))
	return part("1a45dfa3", part("4282", "matroska".to_ascii_buffer()) + part("4287", whole(4)) + part("4285", whole(2))) + "1853806701ffffffffffffff".hex_decode() \
		+ part("1549a966", part("2ad7b1", whole(1000000)) + part("4d80", "clips".to_ascii_buffer()) + part("5741", "clips".to_ascii_buffer())) + part("1654ae6b", video + audio)

static func cluster(track: int, at: int, bytes: int) -> PackedByteArray:
	var inner := part("e7", whole(at)) + "a3".hex_decode() + length(bytes + 4) + PackedByteArray([128 | track, 0, 0, 128])
	return "1f43b675".hex_decode() + length(inner.size() + bytes) + inner

# ---- Saving ----------------------------------------------------------------

static func folder() -> String:
	var films := OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
	return (films if films != "" else OS.get_user_data_dir()).path_join("CR8V Clips")

func save():
	if saving or not running: return
	if Time.get_ticks_msec() - began < 2500:
		failed.emit("Nothing to clip yet.")
		return
	saving = true
	# What was on screen when the button went down has to reach the file.
	await get_tree().create_timer(0.5, true, false, true).timeout
	var files := pieces()
	files = files.slice(maxi(0, files.size() - ceili(float(seconds) / PIECE) - 1))
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-")
	var path := folder().path_join("%s %s.mp4" % [game.validate_filename(), stamp])
	var work := Thread.new()
	work.start(join.bind(files, path))
	while work.is_alive(): await get_tree().process_frame
	var good: bool = work.wait_to_finish()
	saving = false
	if not running: wipe()
	if good:
		saved.emit(path, roundi(duration(path)))
		changed.emit()
	else: failed.emit("The clip could not be saved. Check the free disk space.")

func join(files: Array, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(folder())
	var whole_path := LIVE + "/whole.ts"
	var out := FileAccess.open(whole_path, FileAccess.WRITE)
	if not out: return false
	for f in files: out.store_buffer(FileAccess.get_file_as_bytes(LIVE + "/" + f))
	out.close()
	# The newest piece ends in the middle of a picture, so the last one is left
	# off. Finished under another name first: a half made clip never shows up.
	var part_path := path + ".part"
	var rough := LIVE + "/rough.mp4"
	var code := run(["-i", named(whole_path), "-map", "0", "-c", "copy", "-bsf:a", "aac_adtstoasc", "-movflags", "+faststart", "-f", "mp4", named(rough)])
	if code == 0: code = run(["-i", named(rough), "-map", "0", "-c", "copy", "-t", "%.3f" % (duration(rough) - 0.1), "-movflags", "+faststart", "-f", "mp4", named(part_path)])
	DirAccess.remove_absolute(rough)
	DirAccess.remove_absolute(whole_path)
	if code != 0 or DirAccess.rename_absolute(part_path, path) != OK:
		DirAccess.remove_absolute(part_path)
		return false
	thumb(path)
	return true

# ---- What was saved --------------------------------------------------------

static func list() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(folder()): return out
	for f in DirAccess.get_files_at(folder()):
		if f.ends_with(".mp4"): out.append(folder().path_join(f))
	out.sort_custom(func (a, b): return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return out

static func thumb_path(path: String) -> String:
	return THUMBS.path_join((path + str(FileAccess.get_modified_time(path))).md5_text() + ".jpg")

static func thumb(path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(THUMBS)
	return run(["-ss", str(snappedf(duration(path) * 0.7, 0.1)), "-i", named(path), "-frames:v", "1", "-vf", "scale=320:-2,format=yuvj420p", "-c:v", "mjpeg", "-update", "1", "-f", "image2", named(thumb_path(path))]) == 0

# Length and picture size, read from the file's own header.
static func duration(path: String) -> float:
	var at := header(path)
	var where := find(at, "mvhd")
	if where < 0 or at.size() < where + 24: return 0.0
	return float(big(at, where + 20)) / maxf(1.0, big(at, where + 16))

static func shape(path: String) -> Vector2i:
	var at := header(path)
	# The name also stands in the list of formats at the very top.
	at = at.slice(maxi(0, find(at, "stsd")))
	var where := find(at, "avc1")
	if where < 0 or at.size() < where + 32: return Vector2i(1280, 720)
	return Vector2i(clampi(at[where + 28] * 256 + at[where + 29], 16, 7680), clampi(at[where + 30] * 256 + at[where + 31], 16, 4320))

static func header(path: String) -> PackedByteArray:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_buffer(mini(f.get_length(), 262144)) if f else PackedByteArray()

static func find(data: PackedByteArray, word: String) -> int:
	var key := word.to_ascii_buffer()
	var at := data.find(key[0])
	while at >= 0:
		if data.slice(at, at + 4) == key: return at
		at = data.find(key[0], at + 1)
	return -1

static func big(data: PackedByteArray, at: int) -> int:
	return data[at] << 24 | data[at + 1] << 16 | data[at + 2] << 8 | data[at + 3]

static func remove(path: String):
	if not path in list(): return
	DirAccess.remove_absolute(thumb_path(path))
	if OS.move_to_trash(path) != OK: DirAccess.remove_absolute(path)

# ---- Taking them elsewhere -------------------------------------------------

# Flash drives and other disks that are plugged in: [[name, folder]].
static func drives() -> Array:
	var out := []
	match OS.get_name():
		"Linux":
			for base in ["/media/" + OS.get_environment("USER"), "/run/media/" + OS.get_environment("USER")]:
				if not DirAccess.dir_exists_absolute(base): continue
				for d in DirAccess.get_directories_at(base): out.append([d, base.path_join(d)])
		"Windows":
			for i in DirAccess.get_drive_count():
				var d := DirAccess.get_drive_name(i)
				if d != "" and not d.begins_with(OS.get_environment("SystemDrive")): out.append([d, d + "/"])
	return out

# A copy that shows up under its real name only once it is complete.
static func copy(path: String, to: String) -> bool:
	if not path in list(): return false
	if not to.get_file().to_lower().ends_with(".mp4"): to += ".mp4"
	if to.simplify_path() == path.simplify_path(): return true
	var part_path := to + ".part"
	if DirAccess.copy_absolute(path, part_path) != OK or FileAccess.get_sha256(part_path) != FileAccess.get_sha256(path):
		DirAccess.remove_absolute(part_path)
		return false
	if FileAccess.file_exists(to): DirAccess.remove_absolute(to)
	return DirAccess.rename_absolute(part_path, to) == OK
