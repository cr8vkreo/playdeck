shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, depth_prepass_alpha;
uniform sampler2D strands : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.03);
uniform float flash = 0.0;
uniform vec3 cube[6];
uniform float fade = 0.0;          // somebody right in front of the camera lets you see through them
vec3 around(vec3 n) { vec3 q = n * n; return q.x * cube[n.x > 0.0 ? 0 : 1] + q.y * cube[n.y > 0.0 ? 2 : 3] + q.z * cube[n.z > 0.0 ? 4 : 5]; }
void fragment() {
	if (fade > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;
	vec2 s = texture(strands, UV).rg;
	ALBEDO = tint * (0.35 + 1.5 * s.r) + vec3(0.03) * max(s.r - 0.6, 0.0);
	ALPHA = s.g; ALPHA_SCISSOR_THRESHOLD = 0.42;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	AO = mix(0.4, 1.0, COLOR.r);
	ROUGHNESS = 0.55; SPECULAR = 0.4; 
	vec3 amb = around(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * mix(0.4, 1.0, COLOR.r);
	EMISSION = ALBEDO * amb + around(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz)) * 0.05 * s.r + vec3(flash);
}
