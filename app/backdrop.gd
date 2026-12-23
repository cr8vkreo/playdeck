extends Control
# Moving background for the whole launcher. The library feeds it the
# home screen's scroll position; light specks at different depths slide past
# with it and stretch into streaks when it moves fast. Lives outside the
# library's rebuilt UI so the animation never restarts.
const Look = preload("look.gd")
var t := 0.0
var light := false       # fewer specks on small devices
var scroll := 0.0
var speed := 0.0
var sky := ColorRect.new()
var dust := Control.new()
var motes := []
var shown := {}

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sky.material = ShaderMaterial.new()
	sky.material.shader = preload("aurora.gdshader")
	for c in [sky, dust]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dust.draw.connect(draw_dust)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# x and y as fractions of the screen, depth, phase.
	for i in 70: motes.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.25, 1.0), rng.randf()*TAU))

func _process(delta: float):
	if not is_visible_in_tree(): return
	t += delta
	var m: ShaderMaterial = sky.material
	m.set_shader_parameter("time", t)
	m.set_shader_parameter("pattern", Look.pattern())
	for k in [["top", Look.top], ["low", Look.low], ["glow_col", Look.glow], ["sheet_col", Look.sheet]]:
		# Colours melt into each other when a new one is chosen.
		shown[k[0]] = shown.get(k[0], k[1]).lerp(k[1], 1.0 - exp(-delta*5.0))
		m.set_shader_parameter(k[0], shown[k[0]])
	m.set_shader_parameter("scroll", scroll)
	m.set_shader_parameter("energy", clampf(absf(speed)/8.0, 0.0, 1.0))
	m.set_shader_parameter("aspect", size.x/maxf(1.0, size.y))
	dust.queue_redraw()

func draw_dust():
	var span := size.x + 160.0
	var spark := Look.accent.lerp(Color.WHITE, 0.55)
	for i in motes.size():
		if light and i % 3: continue
		var m: Vector4 = motes[i]
		var x := fposmod(m.x*span + t*7.0*m.z - scroll*150.0*m.z, span) - 80.0
		var y := fposmod(m.y*size.y - t*9.0*m.z, size.y + 40.0) - 20.0 + sin(t*0.6 + m.w)*10.0
		var a := (0.10 + 0.28*m.z)*(0.6 + 0.4*sin(t*1.1 + m.w))
		var r := 0.8 + 2.4*m.z
		var trail := clampf(speed*7.0*m.z, -110.0, 110.0)
		if absf(trail) > 4.0: dust.draw_line(Vector2(x, y), Vector2(x + trail, y), Color(spark, a*0.6), r, true)
		dust.draw_circle(Vector2(x, y), r, Color(spark, a), true, -1.0, true)
