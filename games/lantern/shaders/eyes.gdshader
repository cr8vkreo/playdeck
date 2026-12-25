shader_type spatial;
render_mode ambient_light_disabled;
uniform sampler2D photo : source_color, filter_linear_mipmap;
uniform vec3 cube[6];
uniform float fade = 0.0;          // somebody right in front of the camera lets you see through them
vec3 around(vec3 n) { vec3 q = n * n; return q.x * cube[n.x > 0.0 ? 0 : 1] + q.y * cube[n.y > 0.0 ? 2 : 3] + q.z * cube[n.z > 0.0 ? 4 : 5]; }
void fragment() {
	if (fade > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;
	 ALBEDO = texture(photo, UV).rgb * 0.9; ROUGHNESS = 0.08; SPECULAR = 0.6; 
	vec3 amb = around(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
	EMISSION = ALBEDO * amb;
}
