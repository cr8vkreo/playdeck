shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled, diffuse_lambert;
uniform vec3 wire : source_color = vec3(0.45, 0.47, 0.5);
uniform float dark = 0.0;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = UV * 1.0; vec2 q = vec2(u.x + u.y, u.x - u.y) * 7.0; vec2 f = abs(fract(q) - 0.5); vec2 w = fwidth(q); vec2 a = smoothstep(0.5 - 0.06 - w * 1.2, vec2(0.5) - 0.03, f); float solid = max(a.x, a.y); float far = clamp(max(w.x, w.y) * 1.3, 0.0, 1.0); solid = mix(solid, 0.24, far);
	float near = smoothstep(0.8, 3.0, -VERTEX.z); ALBEDO = wire * mix(1.0, 0.25, dark); ALPHA = solid * 0.9 * near; ROUGHNESS = 0.5; METALLIC = 0.3;
}
