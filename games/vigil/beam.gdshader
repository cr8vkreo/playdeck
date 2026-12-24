shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float on = 0.0;
void fragment() { float f = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6); ALBEDO = vec3(1.0, 0.82, 0.52); ALPHA = f * 0.34 * on * smoothstep(0.0, 0.9, UV.y); }
