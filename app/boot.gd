extends Control
# The start-up, and the shorter way back in from a game: out of black, light
# gathers, the emblem spins in from far away and lands with a ring of light.
# Any input skips it.
const Look = preload("look.gd")
signal done
var back := false
var quiet := false
var length := 3.6
var land := 1.35              # when the emblem arrives
var t := 0.0
var told := false
var emblem                    # emblem.gd, for its texture and turning
var display := FontVariation.new()
var chord := AudioStreamPlayer.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	display.base_font = preload("Display.ttf")
	if back:
		length = 2.0
		land = 0.62
	if not quiet:
		chord.stream = make_chord()
		chord.volume_db = -11
		add_child(chord)
		chord.play()

# A low swell that lifts into a chord as the emblem lands, then glitter.
func make_chord() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate*(length + 0.5))
	var data := PackedByteArray()
	data.resize(count*2)
	var notes := [130.81, 196.0, 261.63, 392.0, 493.88, 587.33]
	var bells := [1174.66, 1567.98, 1975.53, 2349.32]
	var noise := 0.0
	for i in count:
		var s := float(i)/rate
		var v := 0.0
		if s < land:
			var up := s/land
			noise = lerpf(noise, randf()*2.0 - 1.0, 0.02 + 0.16*up*up)
			v += noise*up*up*0.5 + sin(TAU*(48.0 + 30.0*up*up)*s)*0.30*up
		var e := s - land
		if e >= 0.0:
			v += sin(TAU*58.0*e*(1.0 - 0.12*minf(1.0, e)))*exp(-e*4.5)*0.55
			for k in notes.size():
				var f: float = notes[k]
				v += (sin(TAU*f*s) + 0.35*sin(TAU*f*1.003*s) + 0.2*sin(TAU*f*2.0*s)*exp(-e*3.0))*exp(-e*1.5)*minf(1.0, e*40.0)*0.105
			for k in bells.size():
				var b := e - 0.16 - k*0.10
				if b > 0.0: v += sin(TAU*bells[k]*s)*exp(-b*7.0)*0.07
		v *= minf(1.0, (count - i)/4000.0)
		data.encode_s16(i*2, int(clampf(v, -1, 1)*22000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _input(e):
	if t > 0.3 and e.is_pressed() and not (e is InputEventMouseMotion):
		t = maxf(t, length - 0.35)
		get_viewport().set_input_as_handled()

func _process(delta: float):
	t += minf(delta, 0.05)
	modulate.a = clampf((length - t)/0.35, 0.0, 1.0)
	# It comes out of the last turn just as it lands, facing us.
	if emblem: emblem.held = (2.0 if back else 4.0)*pow(1.0 - clampf(t/(land + 0.25), 0.0, 1.0), 2.2) if t < land + 0.25 else -1.0
	if t >= length - 0.35 and not told:
		told = true
		done.emit()
	if t >= length: queue_free()
	queue_redraw()

# The background itself is the launcher's; the home screen waits off-stage.
func _draw():
	var black := (1.0 if back else smoothstep(0.0, 0.2, t))*(1.0 - smoothstep(0.0 if back else 0.3, land*0.95, t))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, black))
	var c := size/2.0 - Vector2(0, 46)
	var gather := clampf(t/land, 0.0, 1.0)
	var spark := Look.accent.lerp(Color.WHITE, 0.5)
	for i in 90:
		var ang := i*0.157*TAU + t*1.5
		var r := lerpf(size.x*0.62, 0.0, ease(gather, 0.45)) + (i % 5)*16.0*(1.0 - gather)
		var p := c + Vector2(cos(ang), sin(ang)*0.6)*r
		var q := c + Vector2(cos(ang - 0.09), sin(ang - 0.09)*0.6)*(r*1.06)
		draw_line(p, q, Color(spark, 0.35*(1.0 - gather)), 1.0 + (i % 3)*0.7, true)
		draw_circle(p, 1.4 + (i % 3), Color(spark, 0.8*(1.0 - gather)), true, -1.0, true)
	var after := t - land
	var grow := clampf(t/land, 0.0, 1.0)
	if after > 0.0:
		# Rays, a ring racing outward and a flash as it lands.
		var burst := clampf(1.0 - after/1.0, 0.0, 1.0)
		for i in 28:
			var ang := i*TAU/28.0 + 0.4*sin(i*7.0)
			var reach := (160.0 + 520.0*ease(1.0 - burst, 0.4))*(0.6 + 0.4*sin(i*3.0))
			var way := Vector2.from_angle(ang)
			draw_line(c + way*120.0, c + way*reach, Color(spark, 0.30*burst), 2.0, true)
		for k in 2: draw_circle(c, 100.0 + (820.0 - 260.0*k)*ease(clampf(after/1.1, 0, 1), 0.5), Color(1, 1, 1, 0.45*burst), false, 4.0 - 2.0*k, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.55*maxf(0.0, 1.0 - after/0.22)))
	if emblem:
		var s := pow(grow, 3.0)
		var bump := 1.0 + 0.10*exp(-after*7.0)*float(after > 0.0)
		var w := 560.0*s*bump
		draw_texture_rect(emblem.get_texture(), Rect2(c - Vector2(w, w*0.7)/2, Vector2(w, w*0.7)), false, Color(1, 1, 1, minf(1.0, grow*1.6)))
	# The name lands letter by letter.
	var word := "CR8V STATION"
	var px := 56
	var gap := 9.0
	var wide := -gap
	for ch in word: wide += display.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + gap
	var x := size.x/2.0 - wide/2.0
	for i in word.length():
		var k := clampf((after - 0.12 - i*0.035)/0.28, 0.0, 1.0)
		if k > 0.0:
			var y := c.y + 214.0 + (1.0 - ease(k, 0.3))*50.0
			draw_string(display, Vector2(x, y + 3), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Look.dark, 0.6*k))
			draw_string(display, Vector2(x, y), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, k))
		x += display.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + gap
	var bar := clampf((after - 0.35)/0.5, 0.0, 1.0)
	if bar > 0.0: draw_rect(Rect2(size.x/2.0 - wide/2.0*ease(bar, 0.4), c.y + 234.0, wide*ease(bar, 0.4), 4), Look.accent)
