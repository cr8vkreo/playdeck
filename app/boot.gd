extends Control
# Start-up intro, about three seconds: light gathers into the Playdeck mark
# over white, with a soft chord. Any input skips it.
signal done
const TEAL := Color("13bfb2")
const LENGTH := 3.0
var t := 0.0
var font := FontVariation.new()
var chord := AudioStreamPlayer.new()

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
	draw_rect(Rect2(0, 0, 1280, 800), Color("f7fafb"))
	var c := Vector2(640, 380)
	# Motes spiral in toward the centre.
	var gather := clampf(t/1.4, 0.0, 1.0)
	for i in 40:
		var ang := i*0.157*TAU + t*0.9
		var r := lerpf(520.0, 6.0, ease(gather, 0.35)) + (i % 5)*8.0*(1.0-gather)
		var p := c + Vector2(cos(ang), sin(ang)*0.6)*r
		draw_circle(p, 3.0, Color(TEAL.r, TEAL.g, TEAL.b, 0.55*(1.0-gather*0.7)))
	# The mark: a play triangle that grows out of the gathered light.
	var grow := clampf((t-1.1)/0.6, 0.0, 1.0)
	if grow > 0.0:
		var s := 46.0*ease(grow, 0.4)
		for k in 3:
			draw_circle(c, s*2.4 - k*s*0.5, Color(TEAL.r, TEAL.g, TEAL.b, 0.06*grow))
		draw_colored_polygon(PackedVector2Array([c+Vector2(-s*0.6,-s*0.75), c+Vector2(s*0.85,0), c+Vector2(-s*0.6,s*0.75)]), TEAL)
	# Wordmark.
	var word := clampf((t-1.6)/0.5, 0.0, 1.0)
	if word > 0.0:
		draw_string(font, Vector2(0, 520 + (1.0-word)*10.0), "PLAYDECK", HORIZONTAL_ALIGNMENT_CENTER, 1280, 44, Color(0.08, 0.13, 0.17, word))
		draw_rect(Rect2(640 - 80*word, 545, 160*word, 2), Color(TEAL.r, TEAL.g, TEAL.b, word))
