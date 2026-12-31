shader_type spatial;
// Plain stone with a line every metre, so that ways and jumps can be judged. The yard of the first step, until world/ has its own.
uniform vec3 color : source_color = vec3(0.4);
varying vec3 at; varying vec3 up;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float cloud(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 p = up.y > 0.7 ? at.xz : up.x > 0.7 ? at.zy : at.xy; vec2 w = fwidth(p) + 0.0001; vec2 d = abs(fract(p + 0.5) - 0.5);
	vec2 l = 1.0 - smoothstep(vec2(0.012), vec2(0.012) + w * 1.5, d); float line = max(l.x, l.y) * clamp(0.06 / max(w.x, w.y), 0.0, 1.0);
	float n = cloud(p * 0.7) * 0.5 + cloud(p * 5.0) * 0.3 + cloud(p * 23.0) * 0.2;
	ALBEDO = color * (0.72 + 0.5 * n) * (1.0 - 0.35 * line); ROUGHNESS = 0.92;
}
