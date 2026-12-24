shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_front, depth_draw_never;
// A dome of cloth: a painted sky, hills cut from paper, stars on threads.
uniform vec3 high : source_color; uniform vec3 low : source_color; uniform vec3 hill_a : source_color; uniform vec3 hill_b : source_color; uniform float stars = 0.0; uniform float hills = 1.0; uniform vec3 disc : source_color; uniform vec3 where = vec3(0.3, 0.35, -0.9); uniform float disc_size = 0.05; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 o;
void vertex() { o = VERTEX; }
float ridge(float a, float f, float p) { return sin(a * f + p) * 0.5 + sin(a * f * 2.0 + p * 2.3) * 0.28 + sin(a * f * 5.0 + p) * 0.1; }
void fragment() {
	vec3 v = normalize(o); float a = atan(v.x, v.z); vec2 uv = vec2(a / 6.2832, v.y); float cloth = texture(noise, uv * vec2(14.0, 9.0)).r; vec3 c = mix(low, high, smoothstep(0.0, 0.62, v.y)); 
	if (stars > 0.0) { vec2 g = vec2(a * 9.0, v.y * 12.0); vec2 id = floor(g); float h = fract(sin(dot(id, vec2(12.9, 78.2))) * 4375.5); float h2 = fract(h * 91.7); vec2 f = fract(g) - vec2(0.3 + 0.4 * h, 0.3 + 0.4 * h2); float q = atan(f.y, f.x); float r = length(f) * (1.0 + 0.35 * cos(q * 5.0 + h * 9.0)); c = mix(c, vec3(1.0, 0.93, 0.70), smoothstep(0.085, 0.05, r / (0.35 + h2)) * step(0.62, h) * stars * (0.7 + 0.3 * sin(TIME * 1.5 + h * 40.0)) * step(0.02, v.y)); }
	float dd = distance(v, normalize(where)); c = mix(c, disc, smoothstep(disc_size, disc_size * 0.94, dd)); c += disc * 0.22 * exp(-dd * 5.0);
	c *= 0.93 + 0.12 * cloth;
	if (hills > 0.0) { float r1 = 0.095 + 0.045 * ridge(a, 3.0, 1.0), r2 = 0.045 + 0.030 * ridge(a, 5.0, 4.0); float e = fwidth(v.y) * 1.2; float m1 = smoothstep(r1 + e, r1 - e, v.y); c = mix(c, mix(hill_a, low, 0.35) * (0.86 + 0.24 * cloth), m1 * hills); c = mix(c, vec3(1.0), smoothstep(0.0016, 0.0006, abs(v.y - r1 + 0.010)) * step(fract(a * 40.0), 0.55) * 0.35 * hills); float m2 = smoothstep(r2 + e, r2 - e, v.y); c = mix(c, mix(hill_b, low, 0.15) * (0.86 + 0.24 * cloth), m2 * hills); c = mix(c, vec3(1.0), smoothstep(0.0016, 0.0006, abs(v.y - r2 + 0.009)) * step(fract(a * 48.0), 0.55) * 0.35 * hills); }
	ALBEDO = c;
}
