shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Camera-facing impact burst: a hot core with a few short rays.
uniform float strength = 0.0;
uniform vec3 tint = vec3(1.0, 0.85, 0.6);
uniform float spin = 0.0;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment(){
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;
	float a = atan(p.y, p.x) + spin;
	float rays = pow(abs(cos(a * 4.0)), 18.0) * (1.0 - smoothstep(0.1, 1.0, r));
	float core = pow(max(0.0, 1.0 - r * 1.6), 2.5);
	float ring = smoothstep(0.62, 0.7, r) * (1.0 - smoothstep(0.7, 0.8, r)) * 0.35;
	ALBEDO = tint * (core * 1.4 + rays * 0.9 + ring) * strength;
}
