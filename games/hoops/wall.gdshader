shader_type spatial;
render_mode diffuse_lambert;
uniform vec3 brick : source_color = vec3(0.42, 0.20, 0.15);
uniform vec3 mortar : source_color = vec3(0.22, 0.20, 0.20);
uniform float plain = 0.0;
uniform float dark = 0.0;
uniform float tall = 4.6;
uniform vec3 wash : source_color = vec3(0.0);   // lamps on top of it that shine down the bricks
uniform float windows = 0.0;      // how many of them are lit, 0: a wall without any
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec2 u = UV; vec2 b = u * vec2(4.2, 12.5); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 id = floor(b); vec2 f = fract(b); vec2 w = fwidth(b); vec2 e = smoothstep(vec2(0.0), vec2(0.035, 0.10) + w, f) * smoothstep(vec2(0.0), vec2(0.035, 0.10) + w, 1.0 - f); float far = clamp(max(w.x, w.y) * 1.7 - 0.15, 0.0, 1.0); float in_ = mix(e.x * e.y, 0.86, far);
	float r = fract(sin(dot(id, vec2(12.98, 78.23))) * 43758.5); float g = texture(grain, u * 0.9).r; float big = texture(grain, u * 0.07).r;
	// bricks differ a little, rain has run down from the top, the foot is damp
	float run = texture(grain, vec2(u.x * 0.17, u.y * 0.02)).r;
	vec3 c = mix(mortar, brick * mix(1.0, 0.84 + 0.32 * r, 1.0 - far), in_); c = mix(c, brick, plain) * (0.86 + 0.26 * g) * (0.82 + 0.34 * big); c *= 1.0 - 0.30 * smoothstep(0.35, 0.9, run) * smoothstep(tall * 0.25, tall, u.y); c *= 0.55 + 0.45 * smoothstep(0.0, 1.1, u.y); c *= 1.0 - 0.30 * smoothstep(tall - 0.5, tall, u.y);
	float rough = 0.92; vec3 glow = vec3(0.0);
	if (windows > 0.0) {
		vec2 q = vec2(u.x / 2.7, (u.y - 1.6) / 3.1); vec2 k = floor(q); vec2 m = (fract(q) - 0.5) * vec2(2.7, 3.1); vec2 ww = fwidth(u) + 0.004; float on = step(0.0, k.y) * step(q.y, floor((tall - 1.8) / 3.1));
		vec2 h = vec2(0.55, 0.92) - abs(m); vec2 o = clamp(h / ww + 0.5, 0.0, 1.0); float glass = o.x * o.y * on; vec2 h2 = vec2(0.70, 1.10) - abs(m); vec2 o2 = clamp(h2 / ww + 0.5, 0.0, 1.0); float stone = o2.x * o2.y * on * step(0.92, abs(m.y)); float bars = max(clamp((0.035 - abs(m.x)) / ww.x + 0.5, 0.0, 1.0), clamp((0.035 - abs(m.y)) / ww.y + 0.5, 0.0, 1.0));
		float lit = step(1.0 - windows, fract(sin(dot(k, vec2(27.1, 91.7)) + tall) * 4137.7)); vec3 lamp = mix(vec3(1.0, 0.62, 0.28), vec3(0.75, 0.85, 1.0), step(0.75, fract(sin(dot(k, vec2(7.7, 3.1))) * 913.7)));
		c = mix(c, vec3(0.24, 0.22, 0.21), stone); c = mix(c, mix(vec3(0.020, 0.024, 0.032), vec3(0.10, 0.095, 0.09), bars), glass); rough = mix(rough, 0.12, glass * (1.0 - bars)); glow = lamp * glass * lit * (1.0 - bars * 0.85) * (0.30 + 0.35 * smoothstep(-0.9, 0.6, m.y)) * (0.75 + 0.5 * g);
	}
	ALBEDO = c * mix(1.0, 0.18, dark); ROUGHNESS = rough; SPECULAR = 0.2 + 0.4 * step(rough, 0.5); EMISSION = (glow + c * wash * exp(-pow((fract(u.x / 6.6667) - 0.5) * 6.6667 / (0.9 + 0.55 * (tall - u.y)), 2.0)) * exp(-(tall - u.y) * 0.42) * 2.6) * mix(1.0, 0.35, dark);
	if (plain < 0.5) { vec2 n = (step(f, vec2(0.05, 0.13)) - step(1.0 - f, vec2(0.05, 0.13))) * (1.0 - clamp(max(w.x, w.y) * 1.5, 0.0, 1.0)); NORMAL = normalize(NORMAL + (TANGENT * -n.x + BINORMAL * n.y) * 0.35); }
}
