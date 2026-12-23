shader_type spatial;
render_mode unshaded, shadows_disabled;
// Houses far away: windows by the block, air in between.
uniform vec3 air = vec3(0.55, 0.28, 0.48);
uniform vec3 wall = vec3(0.10, 0.09, 0.20);
uniform vec3 lamp = vec3(1.0, 0.78, 0.42);
uniform float lit = 0.35;
varying vec3 p; varying vec3 n; varying float id; varying float far;
float hash(vec2 q) { return fract(sin(dot(q, vec2(12.9, 78.2))) * 43758.5); }
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; id = INSTANCE_CUSTOM.x; far = INSTANCE_CUSTOM.y;
}
void fragment() {
	vec2 q = vec2(abs(n.x) > 0.5 ? p.z : p.x, p.y) / vec2(4.6, 6.2);
	vec2 cell = floor(q); vec2 f = fract(q);
	float w = step(0.24, f.x) * step(f.x, 0.78) * step(0.25, f.y) * step(f.y, 0.75);
	float on = step(1.0 - lit, hash(cell + id * 91.0));
	vec3 c = wall * (0.7 + 0.5 * id) * (abs(n.x) > 0.5 ? 0.7 : 1.0);
	c = mix(c, mix(c * 1.35, mix(lamp, vec3(0.6, 0.85, 1.0), step(0.85, hash(cell.yx + id))), on), w * step(abs(n.y), 0.5));
	ALBEDO = mix(c, air, clamp(far + smoothstep(40.0, -160.0, p.y) * 0.5, 0.0, 0.95));
}
