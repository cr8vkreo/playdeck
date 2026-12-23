shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// A painted sky on a big sheet behind everything.
uniform vec3 low = vec3(0.98, 0.52, 0.36);
uniform vec3 mid = vec3(0.45, 0.22, 0.50);
uniform vec3 high = vec3(0.06, 0.07, 0.22);
uniform float stars = 1.0;
uniform vec2 sun = vec2(0.62, 0.36);
uniform vec3 sun_colour = vec3(1.0, 0.85, 0.6);
uniform float sun_size = 0.045;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float y = 1.0 - UV.y;
	vec3 c = mix(low, mid, smoothstep(0.28, 0.55, y));
	c = mix(c, high, smoothstep(0.50, 0.92, y));
	vec2 a = vec2(2.0, 1.0);
	float d = length((UV - sun) * a);
	c += sun_colour * exp(-d * 7.0) * 0.45;
	c = mix(c, sun_colour, 1.0 - smoothstep(sun_size, sun_size * 1.06, d));
	float cloud = noise(vec2(UV.x * 9.0 + TIME * 0.006, UV.y * 34.0)) * 0.6 + noise(vec2(UV.x * 22.0 + TIME * 0.01, UV.y * 80.0)) * 0.4;
	c = mix(c, mix(low, vec3(1.0), 0.25), smoothstep(0.62, 0.85, cloud) * 0.45 * smoothstep(0.95, 0.4, y));
	vec2 g = UV * vec2(260.0, 130.0);
	float s = step(0.988, hash(floor(g))) * smoothstep(0.35, 0.05, length(fract(g) - 0.5));
	c += s * stars * smoothstep(0.55, 0.8, y) * (0.6 + 0.4 * sin(TIME * 2.0 + hash(floor(g)) * 40.0));
	ALBEDO = c;
}
