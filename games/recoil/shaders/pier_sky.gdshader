shader_type sky;
// Over the water: a low moon far too big, thin cloud drawn out along the horizon, stars, and the lights of a town asleep.
uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec3 moon_at = vec3(0.3, 0.4, -0.86);
uniform float tide = 0.0;
uniform float flash = 0.0;
float n(vec2 p) { return texture(grain, p / 64.0).r; }
void sky() {
	vec3 d = normalize(EYEDIR); float h = max(d.y, 0.0); vec2 q = d.xz / (h + 0.10); q += TIME * vec2(0.012, 0.006);
	vec3 low = mix(vec3(0.070, 0.115, 0.150), vec3(0.045, 0.120, 0.085), tide); vec3 high = mix(vec3(0.012, 0.018, 0.045), vec3(0.008, 0.026, 0.024), tide);
	vec3 c = mix(low, high, pow(h, 0.42)); float w = n(q * 0.7 + 3.0); float f = n(q * vec2(0.9, 2.2) + w * 1.4) * 0.55 + n(q * vec2(2.4, 5.0) + w) * 0.30 + n(q * 7.0) * 0.15;
	float cloud = smoothstep(0.46, 0.80, f + 0.10 * (1.0 - h)); float m = max(dot(d, normalize(moon_at)), 0.0); vec3 pale = mix(vec3(0.92, 0.95, 0.88), vec3(0.55, 0.98, 0.72), tide);
	vec2 s = d.xz / (d.y + 0.4) * 90.0; vec2 si = floor(s); float r = fract(sin(dot(si, vec2(12.9898, 78.233))) * 43758.5453); float star = step(0.985, r) * smoothstep(0.42, 0.0, length(fract(s) - 0.5)) * (0.5 + 0.5 * sin(TIME * (1.0 + r * 3.0) + r * 60.0));
	c += vec3(0.8, 0.88, 1.0) * star * 0.55 * smoothstep(0.05, 0.35, h) * (1.0 - cloud);
	c += pale * (pow(m, 9.0) * 0.055 + pow(m, 90.0) * 0.16); c += mix(low * 0.55, pale * 0.55, pow(m, 7.0)) * cloud * 0.55 * smoothstep(0.0, 0.12, h);
	float disc = smoothstep(0.99885, 0.99900, m); vec3 a = normalize(moon_at); vec3 x = normalize(cross(a, vec3(0.0, 1.0, 0.0))); vec2 p = vec2(dot(d, x), dot(d, cross(x, a))) * 22.0; float sea_ = smoothstep(0.42, 0.62, n(p * 6.0 + 9.0) * 0.7 + n(p * 17.0) * 0.3);
	c = mix(c, pale * (1.05 - 0.30 * sea_ - 0.25 * dot(p, p)), disc * (1.0 - cloud * 0.55));
	float shore = smoothstep(0.35, 0.8, d.z); float hill = 0.030 + 0.022 * n(vec2(atan(d.x, d.z) * 90.0, 3.0)); if (d.y < hill && d.z > 0.0) { c = mix(c, vec3(0.012, 0.018, 0.026), shore); vec2 t = vec2(atan(d.x, d.z) * 260.0, d.y * 420.0); vec2 ti = floor(t); float k = fract(sin(dot(ti, vec2(41.3, 289.1))) * 43758.5); c += vec3(1.0, 0.72, 0.36) * step(0.93, k) * smoothstep(0.45, 0.1, length(fract(t) - 0.5)) * shore * step(0.0, d.y) * 0.9; }
	c += vec3(0.55, 0.75, 1.0) * flash * (0.25 + 0.9 * f) * 0.6; COLOR = d.y < 0.0 ? low * 0.7 : c;
}
