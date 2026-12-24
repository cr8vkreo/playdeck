extends Control
# The start-up. Six of them, and a different one each time unless one is
# chosen under Personalize. All but the big landing end the same way: the
# logo with its trademark, still, on black. Any input skips it.
const Look = preload("look.gd")
signal done
const KINDS := {still = "Just the logo", landing = "Landing", trace = "Light beam", shards = "Shards", depth = "Deep space", retro = "Old television"}
const LOGO := preload("logo_white.png")
const OUT := 0.45             # the fade into the home screen
var kind := "still"
var quiet := false
var small := false           # a preview inside a page: no input, over and over
var frozen := -1.0           # one picture out of it, for a button
var mixed := false           # the preview goes through all of them
var job := -1                # the sound of a preview is made on the side
var made: AudioStreamWAV
var length := 2.9
var land := 0.9               # when the logo is whole
var t := 0.0
var told := false
var emblem                    # emblem.gd, for its texture and turning
var display := FontVariation.new()
var sound := AudioStreamPlayer.new()
var glow := Control.new()     # light: drawn on top, added to what is there
var dice := RandomNumberGenerator.new()

func _ready():
	if not small: set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE if small else MOUSE_FILTER_STOP
	set_process_input(not small)
	display.base_font = preload("Display.ttf")
	dice.seed = 7
	glow.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	glow.material = CanvasItemMaterial.new()
	glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.draw.connect(light)
	add_child(glow)
	timing()
	if frozen >= 0.0: t = land*frozen
	add_child(sound)
	sound.volume_db = -13 if kind == "still" else -11
	if quiet or small: return
	sound.stream = voice()
	sound.play()

func timing():
	var way: Array = {still = [2.9, 0.9], landing = [3.6, 1.35], trace = [3.5, 1.7], shards = [3.5, 1.55], depth = [3.7, 1.75], retro = [3.3, 1.15]}[kind]
	length = way[0]
	land = way[1]

# A preview is heard once, when it is chosen. Its sound takes a moment to
# make, so that happens beside the page and the picture starts over with it.
func hear():
	if quiet or job >= 0: return
	job = WorkerThreadPool.add_task(func (): made = voice())

func _exit_tree():
	if job >= 0: WorkerThreadPool.wait_for_task_completion(job)
	job = -1

# ---- Sound -----------------------------------------------------------------

# A swell until the logo is there, a low hit, a chord and some glitter. How
# much of each is what makes the six sound different.
func voice() -> AudioStreamWAV:
	var mix: Dictionary = {
		still = {swell = 0.0, hit = 0.0, soft = 1.0, notes = [196.0, 293.66, 493.88], gap = 0.25, from = 0.15, bells = []},
		landing = {swell = 1.0, hit = 0.55, soft = 0.0, notes = [130.81, 196.0, 261.63, 392.0, 493.88, 587.33], gap = 0.0, from = land, bells = [1174.66, 1567.98, 1975.53, 2349.32]},
		trace = {swell = 0.35, hit = 0.2, soft = 0.6, notes = [146.83, 220.0, 369.99, 554.37], gap = 0.42, from = 0.1, bells = [1479.98, 2217.46]},
		shards = {swell = 0.5, hit = 0.6, soft = 0.0, notes = [110.0, 220.0, 329.63, 440.0, 659.26], gap = 0.0, from = land, bells = [1318.51, 1760.0, 2637.02, 1975.53, 3135.96]},
		depth = {swell = 0.8, hit = 0.5, soft = 0.5, notes = [98.0, 146.83, 233.08, 349.23, 587.33], gap = 0.05, from = land, bells = [1174.66]},
		retro = {swell = 0.0, hit = 0.0, soft = 0.0, notes = [523.25, 659.26, 783.99, 1046.5], gap = 0.11, from = 0.35, bells = []}}[kind]
	var rate := 22050
	var count := int(rate*(length + 0.5))
	var data := PackedByteArray()
	data.resize(count*2)
	var noise := 0.0
	var attack := lerpf(60.0, 12.0, mix.soft)
	for i in count:
		var s := float(i)/rate
		var v := 0.0
		if s < land and mix.swell > 0.0:
			var up := s/land
			noise = lerpf(noise, randf()*2.0 - 1.0, 0.02 + 0.16*up*up)
			v += (noise*up*up*0.5 + sin(TAU*(48.0 + 30.0*up*up)*s)*0.30*up)*mix.swell
		var e := s - land
		if e >= 0.0: v += sin(TAU*58.0*e*(1.0 - 0.12*minf(1.0, e)))*exp(-e*4.5)*mix.hit
		for k in mix.notes.size():
			var at: float = s - mix.from - k*mix.gap
			if at <= 0.0: continue
			var f: float = mix.notes[k]
			if kind == "retro": v += signf(sin(TAU*f*s))*exp(-at*5.0)*0.10 + sin(TAU*f*s)*exp(-at*2.0)*0.12
			else: v += (sin(TAU*f*s) + 0.35*sin(TAU*f*1.003*s) + 0.2*sin(TAU*f*2.0*s)*exp(-at*3.0))*exp(-at*1.4)*(1.0 - exp(-at*attack))*(0.62/mix.notes.size())
		for k in mix.bells.size():
			var b: float = e - 0.12 - k*0.10
			if b > 0.0: v += sin(TAU*mix.bells[k]*s)*exp(-b*7.0)*0.07
		if kind == "retro" and s < 0.35: v += sin(TAU*lerpf(60.0, 2400.0, s/0.35)*s)*0.05 + (randf() - 0.5)*0.22*(1.0 - s/0.35)
		v *= minf(1.0, (count - i)/4000.0)
		data.encode_s16(i*2, int(clampf(v, -1, 1)*22000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# ---- Running ---------------------------------------------------------------

func _input(e):
	if t > 0.3 and e.is_pressed() and not (e is InputEventMouseMotion):
		t = maxf(t, length - OUT)
		get_viewport().set_input_as_handled()

func _process(delta: float):
	if frozen >= 0.0: return
	if small:
		if job >= 0 and WorkerThreadPool.is_task_completed(job):
			WorkerThreadPool.wait_for_task_completion(job)
			job = -1
			t = 0.0
			sound.stream = made
			sound.play()
		t += minf(delta, 0.05)
		modulate.a = 1.0 - smoothstep(length - OUT, length, t)
		if t >= length + 0.5:
			t = 0.0
			if mixed:
				kind = KINDS.keys()[(KINDS.keys().find(kind) + 1) % KINDS.size()]
				timing()
		queue_redraw()
		glow.queue_redraw()
		return
	t += minf(delta, 0.05)
	modulate.a = 1.0 - smoothstep(length - OUT, length, t)
	# In the landing the emblem comes out of its last turn as it arrives.
	if emblem and kind == "landing": emblem.held = 4.0*pow(1.0 - clampf(t/(land + 0.25), 0.0, 1.0), 2.2) if t < land + 0.25 else -1.0
	if t >= length - OUT and not told:
		told = true
		done.emit()
	if t >= length: queue_free()
	queue_redraw()
	glow.queue_redraw()

# ---- Picture ---------------------------------------------------------------

# Where the logo rests.
func spot() -> Rect2:
	var w := minf(size.x, size.y*1.6)*0.27
	var h := w*LOGO.get_height()/LOGO.get_width()
	return Rect2((size - Vector2(w, h))/2.0, Vector2(w, h))

func trademark(a: float):
	var r := spot()
	var px := maxi(9, int(r.size.x*0.052))
	draw_string(display, Vector2(r.end.x + px*0.35, r.position.y + px*0.9), "TM", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, 0.85*a))

func _draw():
	if kind == "landing": return landing()
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var r := spot()
	match kind:
		"still": draw_texture_rect(LOGO, r, false, Color(1, 1, 1, smoothstep(0.15, 1.05, t)))
		"trace":
			# The beam leaves the logo white behind it.
			var part := clampf((beam() - r.position.x)/r.size.x, 0.0, 1.0)
			draw_texture_rect(LOGO, r, false, Color(Look.accent, 0.16*smoothstep(0.1, 0.8, t)))
			if part > 0.0: draw_texture_rect_region(LOGO, Rect2(r.position, Vector2(r.size.x*part, r.size.y)), Rect2(0, 0, LOGO.get_width()*part, LOGO.get_height()))
		"shards": pieces(r)
		"depth":
			var k := clampf(t/land, 0.0, 1.0)
			var s := lerpf(0.02, 1.0, pow(k, 2.6)) if k < 1.0 else 1.0 + 0.05*exp(-(t - land)*5.0)*sin((t - land)*9.0)
			draw_texture_rect(LOGO, Rect2(r.get_center() - r.size*s/2.0, r.size*s), false, Color(1, 1, 1, smoothstep(0.15, 0.9, k)))
		"retro":
			# A picture tube warming up: a dot, a line, then the picture.
			var wide := smoothstep(0.05, 0.28, t)
			var tall := smoothstep(0.30, 0.52, t)
			if t < 0.60: draw_rect(Rect2(size.x*(0.5 - 0.5*wide), size.y*(0.5 - 0.5*tall) - 1.5, size.x*wide, size.y*tall + 3.0), Color(0.80, 0.92, 1.0, 0.95*(1.0 - smoothstep(0.42, 0.60, t))))
			if t > land: draw_texture_rect(LOGO, r, false, Color(1, 1, 1, smoothstep(land, land + 0.25, t)))
	trademark(smoothstep(land, land + 0.5, t))

func beam() -> float:
	var r := spot()
	return lerpf(r.position.x - 160.0, r.end.x + 220.0, ease(clampf((t - 0.35)/(land - 0.35), 0.0, 1.0), -1.7))

# The logo in 14 x 9 pieces, flying in from all around and turning flat.
func pieces(r: Rect2):
	if t > land + 0.02:
		draw_texture_rect(LOGO, r, false)
		return
	var cut := Vector2(LOGO.get_width()/14.0, LOGO.get_height()/9.0)
	var part := Vector2(r.size.x/14.0, r.size.y/9.0)
	dice.seed = 7
	for y in 9:
		for x in 14:
			var late := dice.randf()*0.55
			var ang := dice.randf()*TAU
			var far := dice.randf_range(0.5, 1.1)*size.x
			var turn := dice.randf_range(-7.0, 7.0)
			var k := 1.0 - pow(1.0 - clampf((t - late)/(land - 0.55), 0.0, 1.0), 3.0)
			var home := r.position + part*(Vector2(x, y) + Vector2(0.5, 0.5))
			var at := home + Vector2.from_angle(ang + (1.0 - k)*1.6)*far*(1.0 - k)
			draw_set_transform(at, turn*(1.0 - k), Vector2.ONE*(1.0 + 2.2*(1.0 - k)))
			draw_texture_rect_region(LOGO, Rect2(-part/2.0, part + Vector2.ONE*0.6), Rect2(cut*Vector2(x, y), cut), Color(Look.accent.lerp(Color.WHITE, k), smoothstep(0.0, 0.35, k)))
	draw_set_transform(Vector2.ZERO)

func light():
	if kind in ["still", "landing"]: return
	var r := spot()
	var c := r.get_center()
	var after := t - land
	var tint := Look.accent.lerp(Color.WHITE, 0.35)
	match kind:
		"trace":
			var x := beam()
			var on := smoothstep(0.30, 0.5, t)*(1.0 - smoothstep(land - 0.15, land + 0.1, t))
			for k in 14:
				var wide := 4.0 + k*k*0.9
				glow.draw_rect(Rect2(x - wide/2.0, c.y - r.size.y*(1.15 - k*0.045), wide, r.size.y*(2.3 - k*0.09)), Color(tint, 0.085*on))
			glow.draw_rect(Rect2(x - 1.0, c.y - r.size.y*1.2, 2.0, r.size.y*2.4), Color(1, 1, 1, 0.9*on))
			for k in 26:
				var life := fposmod(t*1.7 + k*0.137, 1.0)
				glow.draw_circle(Vector2(x - life*150.0, c.y + sin(k*12.9)*r.size.y*0.6 + life*life*70.0), 2.4*(1.0 - life), Color(tint, on*(1.0 - life)), true, -1.0, true)
		"shards":
			if after > 0.0: glow.draw_circle(c, 90.0 + 900.0*ease(clampf(after, 0, 1), 0.4), Color(tint, 0.5*maxf(0.0, 1.0 - after*1.4)), false, 3.0, true)
			if after > 0.0 and after < 0.3: glow.draw_texture_rect(LOGO, r.grow(after*90.0), false, Color(tint, 0.7*(1.0 - after/0.3)))
		"depth":
			var go := 1.0 - smoothstep(land - 0.1, land + 0.5, t)
			for k in 16:
				var z := fposmod(k/16.0 + pow(t, 1.8)*0.34, 1.0)
				var s := pow(z, 3.0)
				glow.draw_arc(c, 30.0 + s*size.x*0.8, 0, TAU, 72, Color(Look.accent.lerp(Color.WHITE, 0.6*z), 0.55*z*go*smoothstep(0.0, 0.4, t)), 1.0 + 7.0*s, true)
			dice.seed = 11
			for k in 110:
				var way := Vector2.from_angle(dice.randf()*TAU)
				var z := fposmod(dice.randf() + pow(t, 1.8)*0.5, 1.0)
				var s := pow(z, 2.4)*size.x*0.75
				glow.draw_line(c + way*(s + 24.0), c + way*(s*1.10 + 26.0), Color(1, 1, 1, 0.8*z*go), 0.8 + 1.6*z, true)
			if after > 0.0: glow.draw_rect(Rect2(Vector2.ZERO, size), Color(tint, 0.4*maxf(0.0, 1.0 - after/0.35)))
		"retro":
			# The three colours find each other.
			var on := smoothstep(0.42, 0.70, t)*(1.0 - smoothstep(land, land + 0.25, t))
			var off := 46.0*pow(1.0 - clampf((t - 0.42)/(land - 0.42), 0.0, 1.0), 2.0)*(1.0 + 0.25*sin(t*47.0))
			for k in 3: glow.draw_texture_rect(LOGO, Rect2(r.position + Vector2(off*(k - 1), 0.4*off*sin(k*2.1)), r.size), false, Color([Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 1)][k], on))
			var lines := smoothstep(0.42, 0.6, t)*(1.0 - smoothstep(land + 0.3, land + 1.0, t))
			for y in range(0, int(size.y), 4): glow.draw_rect(Rect2(0, y, size.x, 1.5), Color(0.25, 0.55, 1.0, 0.075*lines))
			glow.draw_rect(Rect2(0, fposmod(t*760.0, size.y + 200.0) - 100.0, size.x, 60.0), Color(0.4, 0.7, 1.0, 0.06*lines))

# The big one: out of black, light gathers and the emblem spins in from far
# away. The background is the launcher's own; the home screen waits off-stage.
func landing():
	var black := smoothstep(0.0, 0.2, t)*(1.0 - smoothstep(0.3, land*0.95, t))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, black))
	var c := size/2.0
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
	var s := pow(grow, 3.0)
	var bump := 1.0 + 0.10*exp(-after*7.0)*float(after > 0.0)
	if not emblem:
		# Only the logo in the corner turns, so a preview shows it flat.
		var r := spot()
		draw_texture_rect(LOGO, Rect2(r.get_center() - r.size*s*bump/2.0, r.size*s*bump), false, Color(1, 1, 1, minf(1.0, grow*1.6)))
	else:
		var w := 560.0*s*bump
		draw_texture_rect(emblem.get_texture(), Rect2(c - Vector2(w, w*0.7)/2, Vector2(w, w*0.7)), false, Color(1, 1, 1, minf(1.0, grow*1.6)))
	var px := 20
	draw_string(display, c + Vector2(212, -92), "TM", HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, 0.85*clampf((after - 0.3)/0.5, 0.0, 1.0)))
