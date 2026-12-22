extends Control
# Home screen background: pearl white with a soft turquoise glow, slow
# floating light towers (a nod to the PS2 boot screen) and drifting motes.
# Lives outside the library's rebuilt UI so its animation never restarts.
const TEAL := Color("13bfb2")
var t := 0.0
var still := false
var motes := []

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:
		motes.append(Vector4(rng.randf()*1280, rng.randf()*800, rng.randf_range(2, 5.5), rng.randf_range(6, 20)))

func _process(delta: float):
	if still or not is_visible_in_tree(): return
	t += delta
	queue_redraw()

func _draw():
	# Pearl gradient: white at the top, faint turquoise mist at the bottom.
	var top := Color("f7fafb")
	var low := Color("dcefee")
	draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1280,0),Vector2(1280,800),Vector2(0,800)]),
		PackedColorArray([top,top,low,low]))
	# Soft glow behind the content.
	for i in 6:
		var r := 520.0 - i*70.0
		draw_circle(Vector2(980, 150), r, Color(TEAL.r, TEAL.g, TEAL.b, 0.018))
	# Light towers rising from the floor, swaying slowly.
	for i in 18:
		var x := 40.0 + i*72.0
		var phase := i*1.7
		var h := 120.0 + 90.0*(0.5+0.5*sin(t*0.35+phase)) + 60.0*sin(i*2.3)
		var w := 30.0 + 10.0*sin(i*1.1)
		var a := 0.05 + 0.04*(0.5+0.5*sin(t*0.5+phase*0.6))
		var c := Color(TEAL.r, TEAL.g, TEAL.b, a)
		var clear := Color(TEAL.r, TEAL.g, TEAL.b, 0.0)
		draw_polygon(PackedVector2Array([Vector2(x,800-h),Vector2(x+w,800-h),Vector2(x+w,800),Vector2(x,800)]),
			PackedColorArray([clear,clear,c,c]))
		draw_rect(Rect2(x, 800-h-2, w, 2), Color(1,1,1,0.5))
	# Motes drifting upward.
	for m: Vector4 in motes:
		var y := fposmod(m.y - t*m.w, 860.0) - 30.0
		var x := m.x + sin(t*0.4 + m.y)*14.0
		var fade := clampf(y/800.0, 0.0, 1.0)
		draw_circle(Vector2(x, y), m.z, Color(TEAL.r, TEAL.g, TEAL.b, 0.10*fade))
		draw_circle(Vector2(x, y), m.z*0.45, Color(1,1,1,0.6*fade))
