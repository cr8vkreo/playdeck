extends Control
# A trophy was won: a banner that comes in from the top, over any game. Several
# at once take turns, and more than three of them share one banner.
const Look = preload("look.gd")
const Trophies = preload("trophies.gd")
const LONG := 4.6
var waiting := []            # [{tier, name, line}]
var t := -1.0
var loud := true
var bell := AudioStreamPlayer.new()
var bold := FontVariation.new()
var display := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.75
	display.base_font = preload("Display.ttf")
	display.spacing_glyph = 1
	bell.volume_db = -11
	add_child(bell)
	set_process(false)
	hide()

func bring(fresh: Array, game := ""):
	if fresh.size() > 3:
		var best: Dictionary = fresh[0]
		for f in fresh:
			if Trophies.WORTH[f.tier] > Trophies.WORTH[best.tier]: best = f
		waiting.append({tier = best.tier, name = "%d trophies" % fresh.size(), line = "For what you did already"})
	else:
		for f in fresh: waiting.append({tier = f.tier, name = f.name, line = "Unlocked: " + Trophies.brings(game, f) if Trophies.brings(game, f) != "" else f.how})
	if t < 0.0: next()

func next():
	if waiting.is_empty():
		t = -1.0
		set_process(false)
		hide()
		return
	t = 0.0
	show()
	set_process(true)
	if loud and DisplayServer.get_name() != "headless":
		bell.stream = chime(waiting[0].tier)
		bell.play()

func _process(delta: float):
	t += delta
	if t > LONG:
		waiting.pop_front()
		next()
	queue_redraw()

# Three rising notes, one more for the better ones.
func chime(tier: String) -> AudioStreamWAV:
	var rate := 22050
	var notes := [659.3, 830.6, 987.8, 1318.5] if tier in ["gold", "crown"] else [659.3, 830.6, 987.8]
	var many := int(rate * 1.7)
	var data := PackedByteArray()
	data.resize(many * 2)
	for i in many:
		var at := float(i) / rate
		var v := 0.0
		for n in notes.size():
			var u: float = at - n * 0.085
			if u > 0.0: v += (sin(TAU * notes[n] * u) + 0.35 * sin(TAU * notes[n] * 2.0 * u) * exp(-u * 5.0)) * exp(-u * 3.4) * minf(1.0, u * 300.0)
		data.encode_s16(i * 2, int(clampf(v * 0.22, -1.0, 1.0) * 30000.0 * minf(1.0, (many - i) / 800.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _draw():
	if waiting.is_empty(): return
	var w: Dictionary = waiting[0]
	var k := ease(clampf(t / 0.45, 0, 1), 0.25) * ease(clampf((LONG - t) / 0.35, 0, 1), 0.4)
	var open := ease(clampf((t - 0.25) / 0.45, 0, 1), 0.25) * ease(clampf((LONG - 0.15 - t) / 0.35, 0, 1), 0.4)
	var name_wide := display.get_string_size(w.name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var line_wide := ThemeDB.fallback_font.get_string_size(w.line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var full := clampf(maxf(name_wide, line_wide) + 122.0, 330.0, 640.0)
	var wide := lerpf(86.0, full, open)
	var r := Rect2(size.x / 2 - wide / 2, 26.0 - (1.0 - k) * 130.0, wide, 86)
	var ink: Color = Trophies.METAL[w.tier]
	var back := StyleBoxFlat.new()
	back.bg_color = Color(Look.deep.darkened(0.25), 0.96)
	back.set_corner_radius_all(43)
	back.border_color = Color(ink, 0.9)
	back.set_border_width_all(2)
	back.shadow_color = Color(0, 0, 0, 0.45)
	back.shadow_size = 18
	draw_style_box(back, r)
	var c := r.position + Vector2(43, 43)
	draw_circle(c, 35, Color(ink, 0.16 + 0.10 * sin(t * 5.0)), true, -1.0, true)
	Trophies.cup(self, c, 24.0 + 3.0 * exp(-t * 3.0) * sin(t * 14.0), w.tier)
	if open > 0.85:
		var a := (open - 0.85) / 0.15
		var x := r.position.x + 92
		var room := full - 118.0
		draw_string(bold, Vector2(x, r.position.y + 24), "TROPHY WON", HORIZONTAL_ALIGNMENT_LEFT, room, 12, Color(ink, a))
		draw_string(display, Vector2(x, r.position.y + 50), w.name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, room, 28, Color(1, 1, 1, a))
		draw_string(ThemeDB.fallback_font, Vector2(x, r.position.y + 71), w.line, HORIZONTAL_ALIGNMENT_LEFT, room, 16, Color(1, 1, 1, 0.8 * a))
