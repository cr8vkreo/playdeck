shader_type spatial;
render_mode unshaded, cull_disabled;
// Grass and earth behind the house: one picture, 19 metres across, with the
// ring in the middle. Lit like the walls, see venue.gdshader.
uniform sampler2D ground : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = max(0.0, max(abs(at.x), abs(at.z)) - 3.4);
	vec3 light = vec3(0.92) + vec3(0.62, 0.48, 0.30) * exp(-far * far * 0.09);
	float under = 0.55 + 0.45 * smoothstep(0.0, 0.8, far);
	ALBEDO = texture(ground, at.xz / 19.0 + 0.5).rgb * light * under;
}
