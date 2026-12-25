shader_type sky;
// Clouds at night, a moon somewhere behind them, a glow low down where the street is, and lightning inside all of it.
uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec3 moon_at = vec3(-0.5, 0.6, 0.5);
uniform vec3 bolt_at = vec3(0.3, 0.3, -1.0);
uniform float bolt = 0.0;
uniform float seed = 0.0;
float n(vec2 p) { return texture(grain, p / 64.0).r; }
void sky() {
	vec3 d = normalize(EYEDIR); float h = max(d.y, 0.0); vec2 q = d.xz / (h + 0.16) * 1.3; q += TIME * vec2(0.010, 0.016);
	float w = n(q * 0.6 + 3.0); float f = n(q + w * 1.6) * 0.5 + n(q * 2.1 + w) * 0.28 + n(q * 4.7) * 0.15 + n(q * 9.0) * 0.07;
	vec3 c = mix(vec3(0.115, 0.150, 0.215), vec3(0.040, 0.056, 0.094), pow(h, 0.5)); c += vec3(0.105, 0.130, 0.175) * smoothstep(0.38, 0.74, f);
	float m = max(dot(d, normalize(moon_at)), 0.0); c += vec3(0.55, 0.66, 0.85) * (pow(m, 26.0) * 0.24 + pow(m, 500.0) * 0.9) * smoothstep(0.72, 0.36, f);
	float street = pow(max(dot(normalize(d * vec3(1.0, 3.0, 1.0)), vec3(0.10, 0.0, -0.995)), 0.0), 22.0); c += vec3(1.0, 0.46, 0.16) * street * 0.11 * (0.6 + f);
	float b = max(dot(d, normalize(bolt_at)), 0.0); c += vec3(0.62, 0.72, 1.0) * bolt * (pow(b, 5.0) * 0.55 + 0.05) * (0.25 + 1.5 * smoothstep(0.30, 0.75, f));
	if (bolt > 0.12 && d.y > 0.0) {      // the bolt itself, for one look
		vec3 a = normalize(bolt_at); vec2 p = vec2(dot(d, normalize(cross(a, vec3(0.0, 1.0, 0.0)))), d.y); float jag = (n(vec2(p.y * 40.0 + seed, seed)) - 0.5) * 0.22 + (n(vec2(p.y * 160.0 + seed, 4.0)) - 0.5) * 0.06;
		float e = abs(p.x - jag * smoothstep(0.62, 0.0, p.y) - jag * 0.3); if (dot(d, a) > 0.0 && p.y < 0.52) c += vec3(0.8, 0.88, 1.0) * bolt * (0.0012 / (e + 0.0006) * 0.42 + smoothstep(0.05, 0.0, e) * 0.28); }
	COLOR = d.y < 0.0 ? mix(vec3(0.115, 0.150, 0.215), vec3(0.03, 0.035, 0.045), smoothstep(0.0, -0.15, d.y)) : c;
}
