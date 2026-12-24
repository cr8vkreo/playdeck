shader_type spatial;
// Smoke, dust, sparks and chips, all in one crowd. Custom: x age 0..1, y kind (0 soft, 1 spark, 2 chip, 3 glow), z seed, w turn.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying flat vec4 is;
varying vec4 tint;
void vertex() { is = INSTANCE_CUSTOM; tint = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); vec3 c = tint.rgb; float a;
	if (is.y < 0.5) { float s = sin(is.w), k = cos(is.w); vec2 q = mat2(vec2(k, s), vec2(-s, k)) * p; float f = texture(grain, q * 0.05 + is.z).r * 0.6 + texture(grain, q * 0.13 + is.z * 2.0).r * 0.4; a = smoothstep(1.0, 0.15, r + (f - 0.5) * 1.1 * (0.5 + is.x)) * smoothstep(0.0, 0.08, is.x) * pow(1.0 - is.x, 1.6); c *= 0.8 + 0.4 * f; }
	else if (is.y < 1.5) { a = smoothstep(1.0, 0.2, abs(p.x)) * smoothstep(1.0, 0.6, abs(p.y)); c *= 1.0 + 2.5 * (1.0 - is.x); a *= 1.0 - is.x * is.x; }
	else if (is.y < 2.5) { a = step(abs(p.x) + abs(p.y) * 0.7, 0.8) * step(is.x, 0.96); }
	else { a = pow(max(1.0 - r, 0.0), 2.0) * (1.0 - is.x); c *= 2.0; }
	ALBEDO = c; ALPHA = a * tint.a;
}
