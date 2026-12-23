shader_type spatial;
render_mode diffuse_lambert;
uniform vec3 brick : source_color = vec3(0.42, 0.20, 0.15);
uniform vec3 mortar : source_color = vec3(0.32, 0.29, 0.27);
uniform float plain = 0.0;
uniform float dark = 0.0;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec2 u = UV; vec2 b = u * vec2(4.2, 12.5); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 id = floor(b); vec2 f = fract(b); vec2 w = fwidth(b); vec2 e = smoothstep(vec2(0.0), vec2(0.035, 0.10) + w, f) * smoothstep(vec2(0.0), vec2(0.035, 0.10) + w, 1.0 - f); float in_ = mix(e.x * e.y, 0.86, clamp(max(w.x, w.y) * 0.9, 0.0, 1.0));
	float r = fract(sin(dot(id, vec2(12.98, 78.23))) * 43758.5); float g = texture(grain, u * 0.9).r; float big = texture(grain, u * 0.07).r;
	vec3 c = mix(mortar, brick * mix(1.0, 0.72 + 0.55 * r, 1.0 - clamp(w.x, 0.0, 1.0)), in_); c = mix(c, brick, plain) * (0.74 + 0.5 * g) * (0.7 + 0.6 * big); c *= 0.72 + 0.28 * smoothstep(0.0, 1.6, u.y);
	ALBEDO = c * mix(1.0, 0.18, dark); ROUGHNESS = 0.92; SPECULAR = 0.2;
	if (plain < 0.5) { vec2 n = (step(f, vec2(0.05, 0.13)) - step(1.0 - f, vec2(0.05, 0.13))) * (1.0 - clamp(max(w.x, w.y) * 1.5, 0.0, 1.0)); NORMAL = normalize(NORMAL + (TANGENT * -n.x + BINORMAL * n.y) * 0.35); }
}
