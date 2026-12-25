shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.86;
uniform float wet = 0.0;
uniform float flash = 0.0;
uniform vec3 cube[6];
uniform float fade = 0.0;          // somebody right in front of the camera lets you see through them
vec3 around(vec3 n) { vec3 q = n * n; return q.x * cube[n.x > 0.0 ? 0 : 1] + q.y * cube[n.y > 0.0 ? 2 : 3] + q.z * cube[n.z > 0.0 ? 4 : 5]; }
void fragment() {
	if (fade > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;
	vec3 c = texture(photo, UV).rgb * tint;
	ALBEDO = c * mix(1.0, 0.62, wet);
	AO = mix(0.3, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = mix(rough, 0.45, wet); SPECULAR = 0.3;
	float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO += c * e * 0.35;
	vec3 amb = around(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * mix(0.35, 1.0, COLOR.r);
	EMISSION = ALBEDO * amb + around(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz)) * 0.05 * e + vec3(flash);
	vec3 flat_ = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); flat_ *= sign(dot(flat_, VIEW)); float in_ = smoothstep(0.6, 0.35, dot(NORMAL, flat_)); ALBEDO *= 1.0 - 0.8 * in_; EMISSION *= 1.0 - 0.8 * in_; SPECULAR *= 1.0 - in_; NORMAL = normalize(mix(NORMAL, flat_, in_));   // a pleat pulled tight between the legs lies in its own shade
	if (!FRONT_FACING) { ALBEDO = c * 0.2; NORMAL = VIEW; SPECULAR = 0.0; EMISSION = ALBEDO * amb * 0.4; }     // the inside of a sleeve or a trouser leg
}
