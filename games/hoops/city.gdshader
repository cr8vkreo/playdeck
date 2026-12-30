shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 body : source_color = vec3(0.12, 0.12, 0.18);
uniform vec3 haze : source_color = vec3(0.5, 0.4, 0.4);
uniform vec3 sun : source_color = vec3(0.0);
uniform vec3 sun_at = vec3(0.8, 0.4, -0.4);
uniform float lit = 0.3;
uniform float dark = 0.0;
varying vec3 at; varying vec3 n; varying float own;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; own = COLOR.r; }
void fragment() {
	vec2 u = abs(n.x) > 0.5 ? at.zy : at.xy; float side = step(abs(n.y), 0.5); float kind = step(0.5, own);
	// windows: single ones in the old houses, bands of glass in the towers
	vec2 q = u * mix(vec2(0.42, 0.32), vec2(0.62, 0.30), kind); vec2 id = floor(q); vec2 f = fract(q); vec2 w = fwidth(q) + 0.01; vec2 a = mix(vec2(0.24, 0.24), vec2(0.07, 0.30), kind); vec2 o = clamp((f - a) / w, 0.0, 1.0) * clamp((1.0 - a - f) / w, 0.0, 1.0); float win = o.x * o.y * side; float sill = clamp((f.y - a.y + 0.10) / w.y, 0.0, 1.0) * (1.0 - clamp((f.y - a.y) / w.y, 0.0, 1.0)) * side;
	float r = fract(sin(dot(id, vec2(41.3, 289.1)) + floor(own * 977.0)) * 43758.5);
	vec3 c = body * (0.72 + 0.56 * fract(own * 13.7)) * mix(0.75, 1.0, side); c += sun * max(dot(n, normalize(sun_at)), 0.0) * (0.55 + 0.45 * smoothstep(4.0, 30.0, at.y)); c *= 1.0 + 0.25 * sill;
	vec3 glass = body * 0.40 + sun * 0.75 * smoothstep(0.35, 0.95, fract(r * 7.0 + 0.2)) * max(dot(n, normalize(sun_at)) + 0.15, 0.0); c = mix(c, glass, win); vec3 glow = mix(vec3(1.0, 0.66, 0.32), vec3(0.62, 0.80, 1.0), step(0.80, fract(r * 13.0))); c += glow * win * step(1.0 - lit, r) * (0.25 + 0.75 * fract(r * 57.0)) * 0.85;
	float d = clamp(length(at.xz) / 210.0, 0.0, 1.0); c = mix(c, haze, clamp(d * 0.95 + 0.34 * (1.0 - smoothstep(0.0, 34.0, at.y)), 0.0, 0.85)); ALBEDO = c * mix(1.0, 0.45, dark);
}
