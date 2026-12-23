shader_type spatial;
render_mode unshaded, cull_disabled;
// Venue walls and people. The colour is in the vertices; the shared noise
// breaks it up so nothing looks like clean plastic.
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float grime = texture(wear, at.xy * vec2(0.23, 0.31) + at.z * 0.17).r;
	ALBEDO = COLOR.rgb * (0.78 + 0.4 * grime);
}
