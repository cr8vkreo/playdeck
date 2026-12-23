extends Control
# Plays a saved clip inside the launcher. The helper decodes it into a pipe;
# the sound is loaded first and is the clock the pictures follow.
signal closed
const Clips = preload("clips.gd")
const Look = preload("look.gd")
const AHEAD := 12
var path := ""
var size_now := Vector2i.ZERO
var total := 0.0
var from := 0.0               # where the running decoder started
var playing := false
var ended := false
var speaker := AudioStreamPlayer.new()
var picture := ColorRect.new()
var deck := Control.new()     # time, position and buttons, over the picture
var paint := ShaderMaterial.new()
var tex: ImageTexture
var reader: Thread
var sounder: Thread
var lock := Mutex.new()
var frames := []
var done := false
var quit_now := false
var shown := -1
var bold := FontVariation.new()

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.7
	paint.shader = preload("unpack.gdshader")
	picture.material = paint
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(picture)
	deck.mouse_filter = MOUSE_FILTER_IGNORE
	deck.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	deck.draw.connect(controls)
	add_child(deck)
	add_child(speaker)
	hide()

func open(file: String):
	path = file
	total = maxf(Clips.duration(path), 0.1)
	var real := Clips.shape(path)
	var by := minf(1.0, 720.0 / real.y)
	size_now = Vector2i(maxi(roundi(real.x * by / 8.0) * 8, 16), maxi(roundi(real.y * by / 8.0) * 8, 16))
	paint.set_shader_parameter("size", Vector2(size_now))
	speaker.stream = null
	show()
	sounder = Thread.new()
	sounder.start(load_sound.bind(Clips.helper(), path))
	seek(0.0)

func load_sound(tool: String, file: String) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = 48000
	var p := OS.execute_with_pipe(tool, PackedStringArray(["-nostdin", "-loglevel", "error", "-i", Clips.named(file), "-vn", "-ac", "2", "-ar", "48000", "-c:a", "pcm_s16le", "-f", "s16le", "pipe:1"]))
	if p.is_empty(): return wav
	var data := PackedByteArray()
	while not quit_now:
		var got: PackedByteArray = p.stdio.get_buffer(65536)
		if got.is_empty(): break
		data.append_array(got)
	p.stdio.close()
	wav.data = data
	return wav

func seek(to: float):
	halt()
	from = clampf(to, 0.0, maxf(0.0, total - 0.2))
	shown = -1
	ended = false
	done = false
	quit_now = false
	reader = Thread.new()
	reader.start(decode.bind(Clips.helper(), path, from, size_now))
	playing = true
	speaker.stop()

func decode(tool: String, file: String, at: float, dim: Vector2i):
	var p := OS.execute_with_pipe(tool, PackedStringArray(["-nostdin", "-loglevel", "error", "-ss", "%.2f" % at, "-i", Clips.named(file), "-an", "-vf", "scale=%d:%d" % [dim.x, dim.y], "-r", "30", "-pix_fmt", "yuv420p", "-f", "rawvideo", "pipe:1"]))
	if p.is_empty():
		done = true
		return
	var need := dim.x * dim.y * 3 / 2
	var data := PackedByteArray()
	while not quit_now:
		var got: PackedByteArray = p.stdio.get_buffer(mini(65536, need - data.size()))
		if got.is_empty(): break
		data.append_array(got)
		if data.size() < need: continue
		while not quit_now:
			lock.lock()
			var full := frames.size() >= AHEAD
			if not full: frames.append(data)
			lock.unlock()
			if not full: break
			OS.delay_msec(6)
		data = PackedByteArray()
	p.stdio.close()
	if OS.is_process_running(p.pid): OS.kill(p.pid)
	done = true

func halt():
	quit_now = true
	if reader: reader.wait_to_finish()
	reader = null
	# The sound is still being loaded: let it finish, it is for the same clip.
	if visible: quit_now = false
	frames.clear()

func close():
	hide()
	halt()
	quit_now = true
	if sounder: sounder.wait_to_finish()
	sounder = null
	speaker.stop()
	speaker.stream = null
	playing = false
	closed.emit()

func _exit_tree():
	quit_now = true
	if reader: reader.wait_to_finish()
	if sounder: sounder.wait_to_finish()

func now() -> float:
	if speaker.playing: return speaker.get_playback_position()
	return from + maxi(shown, 0) / 30.0

func _process(_dt):
	if not visible: return
	if sounder and not sounder.is_alive():
		speaker.stream = sounder.wait_to_finish()
		sounder = null
	if playing and not ended and not sounder:
		lock.lock()
		var ready := frames.size()
		lock.unlock()
		if not speaker.playing and shown < 0 and (ready >= 4 or done): speaker.play(from)
		var want := int((now() + AudioServer.get_time_since_last_mix() - from) * 30.0)
		var data := PackedByteArray()
		lock.lock()
		while not frames.is_empty() and shown < want:
			data = frames.pop_front()
			shown += 1
		var empty := frames.is_empty()
		lock.unlock()
		if not data.is_empty(): put(data)
		if done and empty and (not speaker.playing or now() > total - 0.1):
			ended = true
			playing = false
			speaker.stop()
	var room := Rect2(Vector2.ZERO, size)
	var by := minf(room.size.x / size_now.x, room.size.y / size_now.y)
	picture.size = Vector2(size_now) * by
	picture.position = (room.size - picture.size) / 2
	deck.queue_redraw()

func put(data: PackedByteArray):
	var image := Image.create_from_data(size_now.x, size_now.y * 3 / 2, false, Image.FORMAT_L8, data)
	if tex and tex.get_size() == Vector2(image.get_size()): tex.update(image)
	else:
		tex = ImageTexture.create_from_image(image)
		paint.set_shader_parameter("planes", tex)

func pause():
	if ended: return seek(0.0)
	playing = not playing
	speaker.stream_paused = not playing

func bar() -> Rect2:
	return Rect2(190, size.y - 62, size.x - 400, 10)

func handle(e) -> bool:
	if not visible: return false
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if not e.pressed or (e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT): return true
		if Rect2(size.x - 150, size.y - 84, 130, 54).has_point(e.position): close()
		elif bar().grow(18).has_point(e.position): skip_to((e.position.x - bar().position.x) / bar().size.x * total)
		else: pause()
		return true
	if not e.is_pressed(): return not e is InputEventMouseMotion
	if e.is_action_pressed("ui_cancel"): close()
	elif e.is_action_pressed("ui_accept"): pause()
	elif e.is_action_pressed("ui_left"): skip_to(now() - 5.0)
	elif e.is_action_pressed("ui_right"): skip_to(now() + 5.0)
	return true

func skip_to(at: float):
	speaker.stream_paused = false
	seek(at)

func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)

func controls():
	var ink := Color.WHITE
	deck.draw_rect(Rect2(0, size.y - 96, size.x, 96), Color(Look.dark, 0.72))
	var c := Vector2(56, size.y - 57)
	if playing: for x in [-9, 4]: deck.draw_rect(Rect2(c.x + x, c.y - 12, 6, 24), ink)
	else: deck.draw_colored_polygon([c + Vector2(-8, -13), c + Vector2(14, 0), c + Vector2(-8, 13)], ink)
	var at := now()
	var words := "%d:%02d / %d:%02d" % [int(at) / 60, int(at) % 60, int(total) / 60, int(total) % 60]
	deck.draw_string(bold, Vector2(84, size.y - 51), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	var b := bar()
	deck.draw_rect(b, Color(1, 1, 1, 0.25))
	deck.draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(at / total, 0, 1), b.size.y)), Look.accent)
	deck.draw_string(bold, Vector2(size.x - 136, size.y - 50), "◯  Close", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ink)
