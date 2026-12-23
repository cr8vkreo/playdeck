extends Control
# Between the home screen and a game: its case stands up, the disc slides out,
# spins and is read while the game loads behind it, then everything goes dark
# and the game's own start-up takes over.
const Look = preload("look.gd")
const LEAST := 2.1            # long enough to see the disc spin
var cover: Texture2D
var case_face: Texture2D
var title := ""
var line := ""
var ink := Color("ffb347")
var loaded := false           # set by the library
var gone := false             # dark now, the game may appear
var quiet := false
var t := 0.0
var out := 0.0
var spin := 0.0
var speed := 0.0
var share := 0.0
var display := FontVariation.new()
var hum := AudioStreamPlayer.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	display.base_font = preload("Display.ttf")
	display.spacing_glyph = 1
	if quiet: return
	hum.stream = whir()
	hum.volume_db = -15
	add_child(hum)
	hum.play()

# A drive waking up: a click, a rising whir and the head seeking.
func whir() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate*2.4)
	var data := PackedByteArray()
	data.resize(count*2)
	var low := 0.0
	var turn := 0.0
	for i in count:
		var s := float(i)/rate
		var up := smoothstep(0.35, 1.5, s)
		low = lerpf(low, randf()*2.0 - 1.0, 0.03 + 0.22*up)
		turn += TAU*(40.0 + 170.0*up)/rate
		var v := low*0.30*up + sin(turn)*0.10*up + sin(turn*2.0)*0.05*up
		for k in [0.02, 0.36, 1.18, 1.27, 1.52, 1.60, 1.68]:
			var e: float = s - k
			if e > 0.0 and e < 0.08: v += sin(TAU*(190.0 if k < 0.5 else 720.0)*e)*exp(-e*70.0)*0.5
		v *= minf(1.0, (count - i)/6000.0)
		data.encode_s16(i*2, int(clampf(v, -1, 1)*21000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _process(delta: float):
	delta = minf(delta, 0.05)
	t += delta
	speed = lerpf(speed, 13.0 if t > 0.5 else 0.0, 1.0 - exp(-delta*1.7))
	spin += speed*delta
	# Never quite full until it really is.
	share = lerpf(share, 1.0 if loaded else 0.85, 1.0 - exp(-delta*(7.0 if loaded else 1.1)))
	if loaded and t > LEAST: out = minf(1.0, out + delta/0.35)
	if out >= 1.0: gone = true
	queue_redraw()

func ring(c: Vector2, r: float, inner: float, tex: Texture2D, turn: float, squeeze: float, a: float):
	const N := 72
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var ids := PackedInt32Array()
	var tall := tex.get_width()/float(tex.get_height()) if tex else 1.0
	for k in N + 1:
		var ang := k*TAU/N
		var way := Vector2.from_angle(ang)
		var spun := Vector2.from_angle(ang - turn)
		for q in [inner, r]:
			pts.append(c + Vector2(way.x*squeeze, way.y)*q)
			var u: Vector2 = spun*(q/r)*0.5
			uvs.append(Vector2(0.5 + u.x, 0.40 + u.y*tall))
			# Light catches the disc in two opposite fans.
			var fan := pow(maxf(0.0, absf(cos(ang + 0.7))), 14.0)
			cols.append(Color(1, 1, 1, a).lerp(Color(1.5, 1.5, 1.5, a), fan))
		if k < N: ids.append_array([k*2, k*2 + 1, k*2 + 2, k*2 + 2, k*2 + 1, k*2 + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ids, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid() if tex else RID())
	# Rainbow sheen.
	for k in 26:
		var ang := 0.55 + k*0.022
		for side in 2:
			var way := Vector2.from_angle(ang + side*PI)
			draw_line(c + Vector2(way.x*squeeze, way.y)*inner, c + Vector2(way.x*squeeze, way.y)*r, Color(Color.from_hsv(k/26.0, 0.55, 1.0), 0.10*a), r*0.026, true)

func _draw():
	var a := clampf(t/0.25, 0.0, 1.0)
	var hide := 1.0 - out
	draw_rect(Rect2(Vector2.ZERO, size), Color(ink.darkened(0.93), a))
	var c := size/2.0 - Vector2(0, 40)
	for k in 9: draw_circle(c, 640.0 - k*62.0, Color(ink, 0.020*a*hide), true, -1.0, true)
	# Slow rays in the game's own colour.
	for i in 18:
		var ang := i*TAU/18.0 + t*0.12
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(ang)*1200.0, c + Vector2.from_angle(ang + 0.15)*1200.0]), Color(ink, 0.035*a*hide))
	var open := ease(clampf((t - 0.40)/0.55, 0.0, 1.0), 0.3)
	var case_x := c.x - 190.0*open
	var disc := Vector2(c.x + 200.0*open, c.y)
	var big := 1.0 + 0.9*ease(out, 2.0)
	if open > 0.0:
		draw_circle(disc + Vector2(0, 10), 186.0*big, Color(0, 0, 0, 0.35*hide), true, -1.0, true)
		ring(disc, 180.0*big, 30.0*big, cover, spin, 1.0, hide)
		draw_circle(disc, 180.0*big, Color(1, 1, 1, 0.55*hide), false, 2.0, true)
		draw_circle(disc, 31.0*big, Color(0.86, 0.9, 0.96, 0.9*hide), false, 9.0, true)
	if case_face:
		var s := 1.0 - 0.10*(1.0 - a)
		var r := Rect2(Vector2(case_x, c.y) - Vector2(150, 208)*s, Vector2(300, 416)*s)
		draw_rect(Rect2(r.position + Vector2(8, 14), r.size), Color(0, 0, 0, 0.35*a*hide))
		draw_texture_rect(case_face, r, false, Color(1, 1, 1, a*hide))
	var y := c.y + 292.0
	draw_string(display, Vector2(0, y), title.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 46, Color(1, 1, 1, a*hide))
	draw_string(ThemeDB.fallback_font, Vector2(0, y + 30), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(ink.lerp(Color.WHITE, 0.5), a*hide))
	var w := 360.0
	draw_rect(Rect2(size.x/2.0 - w/2.0, y + 52, w, 5), Color(1, 1, 1, 0.16*a*hide))
	draw_rect(Rect2(size.x/2.0 - w/2.0, y + 52, w*share, 5), Color(ink, a*hide))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, ease(out, 1.6)))
