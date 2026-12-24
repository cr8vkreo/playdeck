shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float on = 1.0;
void fragment() { vec2 u = UV; float a = texture(grain, u * vec2(0.55, 0.35) + vec2(TIME * 0.05, TIME * 0.11)).r; float b = texture(grain, u * vec2(0.9, 0.5) - vec2(TIME * 0.04, -TIME * 0.07)).g; float n = a * 0.55 + b * 0.45; float e = smoothstep(0.0, 0.14, u.x) * smoothstep(1.0, 0.86, u.x) * smoothstep(0.0, 0.25, u.y); ALBEDO = mix(vec3(0.06, 0.10, 0.14), vec3(0.34, 0.44, 0.52), smoothstep(0.30, 0.72, n)); ALPHA = clamp(smoothstep(0.20, 0.62, n + 0.12) * e * on, 0.0, 0.94); }
