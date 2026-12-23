shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
// Lamps, windows, screens and the light around them. Whatever has an alpha
// below one swings, like the foot of a beam under a moving lamp.
void vertex() {
	VERTEX.x += (1.0 - COLOR.a) * 1.9 * sin(TIME * 0.55 + float(VERTEX_ID / 12) * 2.1);
}
void fragment() { ALBEDO = COLOR.rgb; }
