extends Control
# Picture quality and the on-screen performance readout.
# AUTO walks a ladder of render scales and effect tiers. It steps down when
# frames miss the 60 Hz deadline and probes one step up after a long clean
# run. A level that failed a probe becomes the ceiling for the session.

# RETRO is a PS1-style look: low resolution, 15-bit colour, wobbly vertices.
enum {AUTO, CINEMATIC, PERFORMANCE, RETRO}
const NAMES := ["AUTO", "CINEMATIC", "PERFORMANCE", "RETRO"]
# [3D render scale, reduced effects]. 0.667 of 1920 x 1200 is 1280 x 800.
const LADDER := [[1.0, false], [0.85, false], [0.75, false], [0.667, false], [0.667, true], [0.55, true]]
const DEADLINE := 1.0/60.0*1.45
const MISS_LIMIT := 6
const PROBE_AFTER := 10.0
const SETTLE := 2.5

var scene
var quality := AUTO
var level := 0
var ceiling := 0
var shown := false
var settle := SETTLE
var clean := 0.0
var probing := 0.0
var window := 0.0
var misses := 0
var last_misses := 0
var worst := 0.0
var last_worst := 0.0
var frames := 0
var last_avg := 0.0
var spent := 0.0
var log_file: FileAccess
var log_rows := 0

func _ready():
	scene = get_parent().get_parent()
	mouse_filter = MOUSE_FILTER_IGNORE
	if OS.has_feature("mobile"): level = 3
	quality = clampi(scene.circuit.quality, AUTO, RETRO)
	apply()

func active() -> bool:
	return DisplayServer.get_name() != "headless"

func label() -> String:
	if quality == AUTO: return "AUTO  %d%%" % roundi(LADDER[level][0]*100)
	return NAMES[quality]

func cycle():
	set_quality((quality+1)%NAMES.size())

func set_quality(value:int):
	quality = value
	scene.circuit.quality = value
	scene.circuit.store_record()
	settle = SETTLE
	clean = 0
	probing = 0
	apply()

func apply():
	scene.set_retro(quality == RETRO)
	match quality:
		CINEMATIC: scene.set_reduced(false)
		PERFORMANCE: scene.set_reduced(true)
		RETRO:
			scene.set_reduced(true)
			get_viewport().scaling_3d_scale = 0.5
		AUTO:
			scene.set_reduced(LADDER[level][1])
			get_viewport().scaling_3d_scale = LADDER[level][0]

func step(delta:int):
	var next := clampi(level+delta, ceiling, LADDER.size()-1)
	if next == level: return
	level = next
	settle = SETTLE
	clean = 0
	apply()

# Hitches while loading or changing scenes should not cost quality.
func hold():
	settle = SETTLE

func _process(delta:float):
	if not active(): return
	frames += 1
	spent += delta
	window += delta
	worst = maxf(worst, delta)
	if delta > DEADLINE: misses += 1
	if window >= 1.0:
		last_misses = misses
		last_worst = worst
		last_avg = spent/maxi(1, frames)
		write_log()
		misses = 0
		worst = 0
		frames = 0
		spent = 0
		window = 0
		if quality == AUTO: adapt()
	settle -= delta
	if shown: queue_redraw()

func adapt():
	if settle > 0: return
	if probing > 0:
		probing -= 1
		if last_misses > MISS_LIMIT:
			ceiling = level+1
			probing = 0
			step(1)
			return
	if last_misses > MISS_LIMIT:
		step(1)
		return
	clean += 1
	if clean >= PROBE_AFTER and level > ceiling:
		step(-1)
		probing = 3

func toggle_stats():
	shown = not shown
	visible = shown
	if shown and log_file == null:
		log_file = FileAccess.open("user://performance_log.csv", FileAccess.WRITE)
		if log_file:
			log_file.store_line("# " + device_line())
			log_file.store_line("seconds,fps,avg_ms,worst_ms,missed,scale,reduced,draw_calls,primitives,video_mb,available_mb")
	queue_redraw()

func device_line() -> String:
	return "%s | %s | %s | %s" % [OS.get_model_name(), OS.get_name()+" "+OS.get_version(),
		RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()]

func available_mb() -> float:
	var info := OS.get_memory_info()
	return info.get("available", -1)/1048576.0

func write_log():
	if not shown or log_file == null: return
	log_rows += 1
	log_file.store_line("%d,%d,%.2f,%.2f,%d,%.3f,%s,%d,%d,%.1f,%.0f" % [log_rows, Engine.get_frames_per_second(),
		last_avg*1000, last_worst*1000, last_misses, get_viewport().scaling_3d_scale, scene.reduced,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0, available_mb()])
	if log_rows % 10 == 0: log_file.flush()

func _draw():
	if not shown: return
	var real := DisplayServer.window_get_size()
	var render := Vector2i(roundi(real.x*get_viewport().scaling_3d_scale), roundi(real.y*get_viewport().scaling_3d_scale))
	var lines := [
		"%d FPS   avg %.1f ms   worst %.1f ms   missed %d/s" % [Engine.get_frames_per_second(), last_avg*1000, last_worst*1000, last_misses],
		"%s   3D %d x %d of %d x %d   effects %s" % [label(), render.x, render.y, real.x, real.y, "reduced" if scene.reduced else "full"],
		"draw calls %d   primitives %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)],
		"video %.0f MB   static %s   system free %.0f MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
			("%.0f MB" % (Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)) if Performance.get_monitor(Performance.MEMORY_STATIC) > 0 else "n/a", available_mb()],
		RenderingServer.get_video_adapter_name()+"   "+RenderingServer.get_video_adapter_api_version(),
		"pads %d   %s" % [Input.get_connected_joypads().size(), ", ".join(Input.get_connected_joypads().map(func(d): return Input.get_joy_name(d)))],
	]
	draw_rect(Rect2(12, 12, 610, 20+lines.size()*21), Color("05080ee0"))
	for i in lines.size():
		draw_string(ThemeDB.fallback_font, Vector2(24, 34+i*21), lines[i], HORIZONTAL_ALIGNMENT_LEFT, 590, 14, Color("ffca64") if i == 0 else Color("d7e0ec"))
