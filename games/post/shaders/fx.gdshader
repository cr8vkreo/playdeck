shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;
// One flat piece for everything that flies about. shape: 0 puff, 1 drop or spark, 2 ring, 3 flash, 4 flame
varying vec4 col; varying vec4 more;
void vertex() { col = COLOR; more = INSTANCE_CUSTOM; }
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = 0.0; int k = int(more.x * 8.0 + 0.5);
	if (k == 0) a = smoothstep(1.0, 0.1, r + 0.55 * (soft(p * 2.3 + more.z * 40.0) - 0.35));
	else if (k == 1) a = smoothstep(1.0, 0.0, abs(p.x)) * smoothstep(1.0, 0.2, abs(p.y));
	else if (k == 2) a = smoothstep(0.16, 0.0, abs(r - 0.82)) * (0.7 + 0.5 * soft(vec2(atan(p.y, p.x) * 3.0, more.z * 30.0)));
	else if (k == 3) { float t = atan(p.y, p.x) + more.z * 6.3; float s = pow(abs(cos(t * 2.5)), 14.0) * 0.7 + pow(abs(cos(t * 4.0 + 1.0)), 24.0) * 0.4; a = smoothstep(0.35 + 0.65 * s, 0.0, r) * 1.4; }
	else { float y = 0.5 - 0.5 * p.y; float w = (0.75 - 0.65 * y) * (0.7 + 0.6 * soft(vec2(p.x * 2.0 + more.z * 9.0, y * 2.5 + more.w * 6.0))); a = smoothstep(w, w * 0.2, abs(p.x)) * smoothstep(1.0, 0.55, y) * smoothstep(0.0, 0.12, y); }
	a = clamp(a * col.a, 0.0, 1.4); ALBEDO = col.rgb * a; ALPHA = clamp(a * (1.0 - more.y), 0.0, 1.0);
}
