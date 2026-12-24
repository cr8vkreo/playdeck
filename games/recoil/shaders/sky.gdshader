shader_type sky;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec3 top : source_color = vec3(0.16, 0.34, 0.66);
uniform vec3 low : source_color = vec3(0.80, 0.80, 0.76);
uniform vec3 ground : source_color = vec3(0.42, 0.35, 0.27);
uniform vec3 sun_at = vec3(-0.5, 0.6, 0.5);
float n(vec2 p) { return texture(grain, p / 64.0).r; }
void sky() {
	vec3 d = normalize(EYEDIR); float h = max(d.y, 0.0); vec3 c = mix(low, top, pow(h, 0.55)); vec3 s = normalize(sun_at); float a = max(dot(d, s), 0.0); c += vec3(1.0, 0.86, 0.62) * (pow(a, 900.0) * 6.0 + pow(a, 12.0) * 0.20);
	vec2 q = d.xz / (h + 0.10) * 1.1; float w = n(q * 0.5 + 3.0); float f = n(q + w * 1.2) * 0.5 + n(q * 2.1 + w) * 0.27 + n(q * 4.3) * 0.15 + n(q * 9.0) * 0.08; float m = smoothstep(0.50, 0.82, f) * smoothstep(0.015, 0.16, h);
	c = mix(c, vec3(0.99, 0.965, 0.93) * (0.80 + 0.35 * smoothstep(0.5, 0.9, f)), m * 0.75);
	COLOR = d.y < 0.0 ? mix(low * 0.92, ground, smoothstep(0.0, -0.18, d.y)) : c;
}
