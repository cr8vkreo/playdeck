extends Control
# The way back from a game. The last picture of the game lifts off, turns over
# and is the game's case, which settles where it stands on the home screen.
# Every other time the picture comes apart in blinds instead. Any input skips.
const Look = preload("look.gd")
signal done
const TURN := 0.62            # when the case faces us
var shot: Texture2D           # the last picture of the game
var cover: Texture2D          # the front of its case
var blinds := false
var quiet := false
var length := 1.55
var t := 0.0
var told := false
var goal := Vector2(288, 400) # size of the case at home
var tone := AudioStreamPlayer.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	if blinds or not cover:
		blinds = true
		length = 1.15
	if quiet: return
	tone.stream = whoosh()
	tone.volume_db = -14
	add_child(tone)
	tone.play()

# Air, falling, and a soft click as the case lands.
func whoosh() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate*1.5)
	var data := PackedByteArray()
	data.resize(count*2)
	var a := 0.0
	var b := 0.0
	for i in count:
		var s := float(i)/rate
		var body := sin(PI*clampf(s/0.85, 0.0, 1.0))
		a = lerpf(a, randf()*2.0 - 1.0, 0.05 + 0.30*body)
		b = lerpf(b, a, 0.35)
		var v := (a - b*0.5)*body*body*0.55
		var e := s - (0.35 if blinds else 0.95)
		if e > 0.0: v += sin(TAU*92.0*e)*exp(-e*22.0)*0.5 + (sin(TAU*392.0*e) + 0.6*sin(TAU*587.33*e))*exp(-e*6.0)*(1.0 - exp(-e*50.0))*0.14
		v *= minf(1.0, (count - i)/3000.0)
		data.encode_s16(i*2, int(clampf(v, -1, 1)*21000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _input(e):
	if t > 0.2 and e.is_pressed() and not (e is InputEventMouseMotion):
		t = maxf(t, length - 0.3)
		get_viewport().set_input_as_handled()

func _process(delta: float):
	t += minf(delta, 0.05)
	if t >= length - 0.3 and not told:
		told = true
		done.emit()
	if t >= length: queue_free()
	queue_redraw()

func _draw():
	if blinds: apart()
	else: over()

func apart():
	var many := 12
	var w := size.x/many
	for i in many:
		var k := ease(clampf((t - 0.05*absf(i - (many - 1)/2.0)*0.9)/0.62, 0.0, 1.0), 2.4)
		var way := -1.0 if i % 2 else 1.0
		var part := Rect2(i*w, way*k*size.y*1.08, w + 0.5, size.y)
		if shot: draw_texture_rect_region(shot, part, Rect2(shot.get_width()*float(i)/many, 0, float(shot.get_width())/many, shot.get_height()))
		else: draw_rect(part, Color.BLACK)
		draw_rect(Rect2(part.position, Vector2(2, size.y)), Color(Look.accent.lerp(Color.WHITE, 0.5), 0.9*sin(PI*k)))

# One flat sheet turning about its upright middle, drawn in strips so that
# the near side is larger.
func over():
	var k := smoothstep(0.0, 1.0, clampf(t/(length - 0.35), 0.0, 1.0))
	var c := (size/2.0).lerp(Vector2(size.x/2.0, size.y*0.355), k)
	var half := (size/2.0).lerp(goal/2.0, smoothstep(0.0, 0.8, k))
	var turn := PI*smoothstep(0.08, 0.95, k)
	var front := turn < PI/2.0
	var tex := shot if front else cover
	var a := 1.0 - smoothstep(length - 0.18, length, t)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.dark, 0.75*(1.0 - k)))
	for i in 5: draw_circle(c, half.length()*(0.75 + i*0.16), Color(Look.accent.lerp(Color.WHITE, 0.4), 0.05*sin(PI*k)))
	var cuts := 20
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var ids := PackedInt32Array()
	for i in cuts + 1:
		var u := float(i)/cuts
		var s := (u - 0.5)*2.0
		var p := 1.0/(1.0 - s*half.x*sin(turn)/1500.0)
		var x := c.x + s*half.x*cos(turn)*p
		var lit := 1.0 - 0.45*absf(sin(turn))
		for v in 2:
			pts.append(Vector2(x, c.y + (v*2 - 1)*half.y*p))
			uvs.append(Vector2(u if front else 1.0 - u, v))
			cols.append(Color(lit, lit, lit, a))
		if i < cuts: ids.append_array([i*2, i*2 + 1, i*2 + 2, i*2 + 1, i*2 + 3, i*2 + 2])
	if absf(cos(turn)) < 0.01: return
	if not tex:
		for i in cols.size(): cols[i] = Color(0, 0, 0, a)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ids, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid() if tex else RID())
