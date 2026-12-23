extends SubViewport
# The CR8V mark as a solid metal emblem that never stops turning. It is drawn
# once per frame into a texture that every page, the start-up and the way
# back from a game share. It sways face on for a moment, then swings all the
# way round, so it is hardly ever seen from behind.
const Look = preload("look.gd")
const TURN := 5.2             # seconds from one round to the next
var body := MeshInstance3D.new()
var skin := ShaderMaterial.new()
var angle := 0.0
var clock := 0.0
var push := 0.0               # extra turns left over from a flick
var held := -1.0              # the start-up holds it: turns still to go

func _init():
	size = Vector2i(640, 448)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	body.mesh = preload("emblem.res")
	skin.shader = preload("emblem.gdshader")
	body.material_override = skin
	add_child(body)
	var eye := Camera3D.new()
	eye.fov = 24
	eye.position = Vector3(0, 0, 4.05)
	add_child(eye)
	paint()

func paint():
	var metal = [[Color(0.86, 0.94, 1.0), Look.low], [Color(1.0, 0.80, 0.36), Color(0.34, 0.15, 0.02)], [Color.WHITE, Color.BLACK]][Look.metal]
	skin.set_shader_parameter("tint", metal[0])
	skin.set_shader_parameter("shade", metal[1])
	skin.set_shader_parameter("own", 1.0 if Look.metal == 2 else 0.0)

# A quick extra round, when something opens.
func flick(rounds := 1.0):
	push += rounds*TAU

func _process(delta: float):
	delta = minf(delta, 0.05)
	clock = fposmod(clock + delta/TURN, 1.0)
	push = lerpf(push, 0.0, 1.0 - exp(-delta*3.2))
	if held >= 0.0:
		clock = 0.0
		push = 0.0
		angle = -held*TAU
	else: angle = 0.34*sin(TAU*clock*2.0)*(1.0 - smoothstep(0.42, 0.6, clock)) + TAU*smoothstep(0.5, 1.0, clock) - push
	body.rotation = Vector3(0.09*sin(TAU*clock), angle, 0.0)
