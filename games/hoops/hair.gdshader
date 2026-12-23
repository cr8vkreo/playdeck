shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D strands : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.03);
void fragment() {
	vec2 s = texture(strands, UV).rg;
	ALBEDO = tint * (0.35 + 1.5 * s.r) + vec3(0.03) * max(s.r - 0.6, 0.0);
	ALPHA = s.g; ALPHA_SCISSOR_THRESHOLD = 0.45;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 0.62; SPECULAR = 0.35;
}
