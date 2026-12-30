shader_type spatial;
// The sky behind both worlds: storm bands like cut paper, and the tear between them.
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float clock = 0.0;
uniform float strike = 0.0;
uniform float dim = 1.0;
uniform vec3 low : source_color = vec3(0.42, 0.24, 0.42);
uniform vec3 high : source_color = vec3(0.12, 0.13, 0.27);
uniform vec3 tear_edge : source_color = vec3(0.45, 0.42, 1.0);
uniform vec3 tear_core : source_color = vec3(0.90, 0.97, 1.0);
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float cloud(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 3.0) * 0.28 + n(p * 4.3 + 9.0) * 0.17; }
float zig(float x) { return abs(fract(x) - 0.5) * 2.0 - 0.5; }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 6.0, 1.0 - UV.y); float y = p.y;
	vec3 c = mix(low, high, smoothstep(0.18, 0.72, y));
	c = mix(c, vec3(0.62, 0.24, 0.16), 0.55 * smoothstep(0.46, 0.20, y) * smoothstep(-2.6, 1.8, p.x));
	float k = cloud(vec2(p.x * 1.5 - clock * 0.03, y * 4.5 + 0.4 * sin(p.x * 1.3)));
	float k2 = cloud(vec2(p.x * 2.4 - clock * 0.055 + 5.0, y * 7.0));
	c = mix(c, high * 1.9, 0.75 * smoothstep(0.50, 0.515, k) * smoothstep(0.15, 0.5, y));
	c = mix(c, high * 0.75, 0.85 * smoothstep(0.58, 0.595, k) * smoothstep(0.2, 0.55, y));
	c = mix(c, low * 1.35, 0.6 * smoothstep(0.60, 0.61, k2) * (1.0 - smoothstep(0.30, 0.60, y)));
	c += vec3(0.30, 0.33, 0.60) * strike * (0.35 + 0.65 * smoothstep(0.45, 0.6, k));
	float d = abs(p.x - 0.02 - (y - 0.4) * 0.35 - 0.10 * zig(y * 4.0 + 0.2) - 0.05 * zig(y * 9.0) - 0.03 * (n(vec2(y * 30.0, floor(clock * 7.0))) - 0.5));
	float w = 0.012 + 0.045 * smoothstep(0.15, 0.95, y) + 0.004 * sin(clock * 2.0 + y * 20.0);
	c = mix(c, tear_edge * 0.6, 0.5 * smoothstep(w * 7.0, w, d));
	c = mix(c, tear_edge * 1.2, smoothstep(w * 1.5, w * 1.35, d));
	c = mix(c, tear_core, smoothstep(w * 0.75, w * 0.62, d));
	for (int q = 0; q < 5; q++) {
		float i = float(q); float fy = 0.30 + 0.13 * i; float t = (p.x - 0.02 - (fy - 0.4) * 0.35) * (mod(i, 2.0) * 2.0 - 1.0);
		c = mix(c, tear_edge * 1.3, step(0.0, t) * step(t, 0.55 + 0.2 * sin(i * 2.1)) * smoothstep(0.010 - t * 0.010, 0.005 - t * 0.005, abs(y - fy - t * 0.16 - 0.035 * zig(t * 6.0 + i * 0.37))) * step(0.35, h(vec2(i + 0.5, floor(clock * 5.0) * 0.37))));
	}
	ALBEDO = c * dim;
}
