shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment() { float n = texture(grain, vec2(UV.x * 1.4, UV.y * 0.3 + TIME * 1.6)).r; float e = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x); float a = e * pow(1.0 - UV.y, 1.3); ALBEDO = mix(vec3(0.15, 0.55, 0.85), vec3(0.85, 1.0, 1.0), pow(1.0 - UV.y, 5.0)) * (0.7 + n); ALPHA = a * (0.35 + 0.65 * smoothstep(0.3, 0.6, n)); }
