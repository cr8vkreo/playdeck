shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 body : source_color = vec3(0.12, 0.12, 0.18);
uniform vec3 haze : source_color = vec3(0.5, 0.4, 0.4);
uniform float lit = 0.3;
uniform float dark = 0.0;
varying vec3 at; varying vec3 n;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }
void fragment() {
	vec2 u = abs(n.x) > 0.5 ? at.zy : at.xy; vec2 q = u * vec2(0.42, 0.32); vec2 id = floor(q); vec2 f = fract(q); float r = fract(sin(dot(id, vec2(41.3, 289.1)) + floor(at.x * 0.03 + at.z * 0.05) * 7.0) * 43758.5); float win = step(0.22, f.x) * step(f.x, 0.78) * step(0.28, f.y) * step(f.y, 0.80) * step(abs(n.y), 0.5);
	vec3 c = body * (0.85 + 0.25 * n.x + 0.1 * n.z); c = mix(c, c * 0.6, win); vec3 glow = mix(vec3(1.0, 0.72, 0.36), vec3(0.7, 0.85, 1.0), step(0.8, fract(r * 13.0))); c += glow * win * step(1.0 - lit, r) * (0.45 + 0.55 * fract(r * 57.0));
	float d = clamp(length(at.xz) / 210.0, 0.0, 1.0); c = mix(c, haze, d * 0.62 + 0.30 * (1.0 - smoothstep(0.0, 34.0, at.y))); ALBEDO = c * mix(1.0, 0.45, dark);
}
