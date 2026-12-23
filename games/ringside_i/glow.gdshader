shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
// Lamps, windows, screens and the light around them.
void fragment() { ALBEDO = COLOR.rgb; }
