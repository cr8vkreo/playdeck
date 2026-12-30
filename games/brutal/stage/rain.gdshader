shader_type spatial;
// Rain: many thin strips in one mesh, moved only here. The vertex colour is the place of a drop.
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
uniform float clock = 0.0;
uniform float dim = 1.0;
void vertex() {
	vec3 b = COLOR.rgb; float fall = fract(b.y - clock * (1.5 + b.x * 0.4));
	VERTEX = vec3((fract(b.x * 7.13 + b.z) - 0.5) * 28.0 - fall * 0.9 + UV.x * 0.007 - UV.y * 0.045, fall * 10.0 - 0.2 + UV.y * 0.55, mix(-8.5, 1.0, b.z));
}
void fragment() { ALBEDO = vec3(0.62, 0.72, 1.0) * dim; ALPHA = 0.22 * (1.0 - UV.y); }
