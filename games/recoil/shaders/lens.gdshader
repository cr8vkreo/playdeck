shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A real sight: the dot stands far away, so it stays on target when the gun moves about the eye.
uniform float lens = 0.0;          // > 0: drawn with a lens of its own, and never inside a wall
uniform float close_up = 0.03;
void seat(mat4 proj, vec4 eye, out vec4 pos) {
	mat4 p = proj; float f = 1.0 / tan(radians(lens) * 0.5); p[0][0] = f * proj[0][0] / abs(proj[1][1]); p[1][1] = f * sign(proj[1][1]); pos = p * eye;
	vec4 front = proj * vec4(0.0, 0.0, -close_up, 1.0); pos.z = mix(front.z / front.w, pos.z / pos.w, 0.22) * pos.w;
}
uniform vec3 dot_tint : source_color = vec3(1.0, 0.09, 0.05);
uniform float size = 0.0026;
uniform float circle = 0.0;
uniform float lit = 1.0;
uniform vec4 coat : source_color = vec4(0.10, 0.22, 0.34, 0.10);
varying vec3 at;
varying vec3 eye;
void vertex() { at = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; vec4 eye_at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); if (lens > 0.0) seat(PROJECTION_MATRIX, eye_at, POSITION); else POSITION = PROJECTION_MATRIX * eye_at; }
void fragment() {
	vec3 d = normalize(at - eye); vec2 q = d.xy / max(-d.z, 0.0001); float r = length(q), e = fwidth(r) + 0.00002;
	float a = 1.0 - smoothstep(size - e, size + e, r); a = max(a, circle * (1.0 - smoothstep(0.0009 - e * 0.2, 0.0009 + e, abs(r - 0.0125))));
	float glow = exp(-r * r / (size * size * 7.0)) * 0.45; float on = lit * step(d.z, 0.0);
	float sheen = coat.a * (0.5 + 1.6 * pow(1.0 - abs(d.z), 2.0));
	float s = clamp(max(a, glow) * on, 0.0, 1.0); ALBEDO = mix(coat.rgb, dot_tint * 3.0, clamp(s * 2.0, 0.0, 1.0)); ALPHA = clamp(sheen + s, 0.0, 1.0);
}
