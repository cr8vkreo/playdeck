shader_type spatial;
render_mode unshaded, cull_disabled;
// Venue walls and furniture. The colour is in the vertices; shared noise
// breaks it up, and the light over the ring reaches them: strongest near it,
// falling off into the dark, with a little shade where wall meets floor.
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform vec4 lamp : source_color = vec4(1.0, 0.9, 0.75, 1.0);
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float grime = texture(wear, at.xy * vec2(0.23, 0.31) + at.z * 0.17).r;
	float fine = texture(wear, at.xy * vec2(1.7, 2.1) + at.z * 1.3).r;
	float far = max(0.0, -at.z - 3.4);
	float spill = exp(-far * far * 0.045) * exp(-at.x * at.x * 0.018);
	float corner = 0.72 + 0.28 * smoothstep(0.0, 1.1, at.y);
	vec3 light = vec3(0.80) + lamp.rgb * 0.75 * spill;
	ALBEDO = COLOR.rgb * (0.66 + 0.36 * grime + 0.24 * fine) * light * corner;
}
