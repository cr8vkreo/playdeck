shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Effects: flat colours that ignore the light.
void fragment() { ALBEDO = COLOR.rgb; ALPHA = COLOR.a; }
