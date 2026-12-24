shader_type spatial;
// Fire at the muzzle, drawn with the weapon's own lens.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;
uniform float lens = 47.0;
uniform float age = 1.0;
uniform float seed = 0.0;
uniform float side = 0.0;
uniform sampler2D grain : filter_linear, repeat_enable;
void vertex() { mat4 p = PROJECTION_MATRIX; float f = 1.0 / tan(radians(lens) * 0.5); p[0][0] = f * PROJECTION_MATRIX[0][0] / abs(PROJECTION_MATRIX[1][1]); p[1][1] = f * sign(PROJECTION_MATRIX[1][1]); vec4 q = p * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); vec4 n = PROJECTION_MATRIX * vec4(0.0, 0.0, -0.03, 1.0); q.z = mix(n.z / n.w, q.z / q.w, 0.22) * q.w; POSITION = q; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float v;
	if (side < 0.5) { float a = atan(p.y, p.x); float r = length(p); float j = texture(grain, vec2(a * 0.10 + seed, seed * 7.0)).r; float star = 0.18 + 0.75 * pow(j, 2.6); v = smoothstep(star, 0.0, r) * 1.6 + pow(max(1.0 - r, 0.0), 5.0) * 1.2; }
	else { float x = UV.x; float j = texture(grain, vec2(x * 0.22 + seed, p.y * 0.06 + seed)).r; float w = sin(pow(x, 0.55) * 3.14159) * (0.30 + 0.75 * j); v = smoothstep(w, 0.0, abs(p.y)) * (1.0 - x) * 1.8; }
	vec3 c = mix(vec3(1.0, 0.36, 0.08), vec3(1.0, 0.90, 0.66), clamp(v * 0.9, 0.0, 1.0)); ALBEDO = c * v * 2.4; ALPHA = clamp(v, 0.0, 1.0) * (1.0 - age);
}
