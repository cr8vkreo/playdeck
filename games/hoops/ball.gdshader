shader_type spatial;
render_mode diffuse_burley;
uniform vec3 leather : source_color = vec3(0.74, 0.29, 0.10);
uniform vec3 seam : source_color = vec3(0.05, 0.035, 0.03);
uniform vec3 glow : source_color = vec3(0.0);
varying vec3 q;
void vertex() { q = normalize(VERTEX); }
void fragment() {
	vec3 p = normalize(q); float d = min(abs(p.x), abs(p.y)); float side = abs(length(vec2(p.y, abs(p.x) - 1.12)) - 0.86); d = min(d, side * 0.8); float w = fwidth(d); float s = 1.0 - smoothstep(0.016, 0.026 + w, d);
	vec3 g = p * 46.0; vec3 c = fract(g) - 0.5; float bump = smoothstep(0.42, 0.18, length(c)); float far = clamp(length(fwidth(g)) * 0.7, 0.0, 1.0); bump = mix(bump, 0.4, far);
	ALBEDO = mix(leather * (0.78 + 0.34 * bump), seam, s); ROUGHNESS = mix(0.60, 0.8, s); SPECULAR = 0.42; EMISSION = glow * (0.35 + 0.65 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6));
}
