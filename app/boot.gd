extends Control
# Start-up intro, about three seconds: light gathers into the CR8V mark
# on a dark background, with a soft chord. Any input skips it.
signal done
const TEAL := Color("13bfb2")
const LENGTH := 3.0
var t := 0.0
var font := FontVariation.new()
var chord := AudioStreamPlayer.new()
var logo: Texture2D = preload("logo.png")

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	font.base_font = preload("Display.ttf")
	font.spacing_glyph = 14
	chord.stream = make_chord()
	chord.volume_db = -14
	add_child(chord)
	chord.play()

func make_chord() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate*2.6)
	var data := PackedByteArray()
	data.resize(count*2)
	var notes := [261.63, 392.0, 523.25, 659.25, 987.77]
	for i in count:
		var s := float(i)/rate
		var v := 0.0
		for k in notes.size():
			var start: float = k*0.12
			if s < start: continue
			var e := s - start
			v += sin(TAU*notes[k]*s)*exp(-e*1.6)*minf(1.0, e*30.0)*0.2
		v *= minf(1.0, (count-i)/2000.0)
		data.encode_s16(i*2, int(clampf(v, -1, 1)*22000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _input(e):
	if t > 0.3 and e.is_pressed() and not (e is InputEventMouseMotion):
		t = maxf(t, LENGTH - 0.35)
		get_viewport().set_input_as_handled()

func _process(delta: float):
	t += delta
	modulate.a = clampf((LENGTH - t)/0.35, 0.0, 1.0)
	if t >= LENGTH:
		done.emit()
		queue_free()
	queue_redraw()

func _draw():
	var c := Vector2(640, 360)
	quad_bg()
	# Light spirals in toward the centre.
	var gather := clampf(t/1.4, 0.0, 1.0)
	for i in 40:
		var ang := i*0.157*TAU + t*0.9
		var r := lerpf(520.0, 6.0, ease(gather, 0.35)) + (i % 5)*8.0*(1.0-gather)
		var p := c + Vector2(cos(ang), sin(ang)*0.6)*r
		draw_circle(p, 2.6, Color(0.7, 0.88, 1.0, 0.6*(1.0-gather*0.7)))
	# The CR8V mark blooms out of it.
	var grow := clampf((t-1.1)/0.7, 0.0, 1.0)
	if grow > 0.0:
		for k in 3:
			draw_circle(c, 150.0*grow - k*34.0, Color(0.6, 0.8, 1.0, 0.04*grow))
		var w := 250.0*lerpf(0.85, 1.0, ease(grow, 0.4))
		var h := w*logo.get_height()/logo.get_width()
		draw_texture_rect(logo, Rect2(c - Vector2(w, h)/2, Vector2(w, h)), false, Color(1, 1, 1, grow))
	var word := clampf((t-1.7)/0.5, 0.0, 1.0)
	if word > 0.0:
		draw_string(font, Vector2(0, 540 + (1.0-word)*10.0), "CR8V GAMES", HORIZONTAL_ALIGNMENT_CENTER, 1280, 40, Color(1, 1, 1, word))

func quad_bg():
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1280, 0), Vector2(1280, 800), Vector2(0, 800)]), PackedColorArray([Color("10243a"), Color("10243a"), Color("03050a"), Color("03050a")]))
