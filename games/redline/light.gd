extends RefCounted
# The lighter picture, for a computer that gets hot: about as many lines as a console of the PS2 days drew, whatever the size of the screen, so a sharp
# MacBook screen costs no more than an old one. The writing stays sharp, only the world behind it is drawn small. The same file in every game.
const LINES := 540.0
static func scale(v: Viewport, before: float, lines := LINES) -> float: return minf(before, clampf(lines / maxf(float(v.get_window().size.y), 1.0), 0.25, 1.0))
static func picture(v: Viewport, on: bool, before: float, lod := 0.0) -> void:
	v.msaa_3d = Viewport.MSAA_DISABLED if on else Viewport.MSAA_4X; v.scaling_3d_scale = scale(v, before) if on else before
	if lod > 0.0: v.mesh_lod_threshold = 4.0 if on else lod
