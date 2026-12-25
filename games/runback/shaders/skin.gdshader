shader_type spatial;
render_mode ambient_light_disabled;
// Photographed skin with light that goes a little way in, sweat, bruises.
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;
uniform float tone = 1.0;
uniform float beard = 0.0;
uniform float stubble = 0.0;
uniform float scalp = 0.0;
uniform float sweat = 0.3;
uniform float hurt = 0.0;
uniform float flash = 0.0;
uniform float under = 0.0;
uniform vec3 vest : source_color = vec3(0.3);
uniform vec3 hair_tint : source_color = vec3(0.03);
uniform vec3 cube[6];
uniform vec4 echo = vec4(0.0);
uniform float fade = 0.0;          // somebody right in front of the camera lets you see through them
vec3 around(vec3 n) { vec3 q = n * n; return q.x * cube[n.x > 0.0 ? 0 : 1] + q.y * cube[n.y > 0.0 ? 2 : 3] + q.z * cube[n.z > 0.0 ? 4 : 5]; }
varying vec3 at;
void vertex() { at = VERTEX; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float soft(vec3 p) { return 0.5 + 0.25 * sin(p.x * 61.0 + p.y * 23.0) + 0.25 * sin(p.y * 47.0 - p.x * 31.0 + 2.0); }
void fragment() {
	if (fade > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;
	vec3 c = texture(photo, UV).rgb * tone;
	float grain = hash(floor(UV * 1500.0));
	c = mix(c, hair_tint * 0.7, clamp(COLOR.g * (beard * (0.55 + 0.6 * grain) + stubble * (0.12 + 0.30 * grain)), 0.0, 0.88));
	c = mix(c, hair_tint, clamp(COLOR.b * scalp * (0.55 + 0.6 * grain), 0.0, 0.92));
	float b = hurt * smoothstep(0.55, 0.9, soft(at)) * step(1.35, at.y);
	c = mix(c, vec3(0.30, 0.03, 0.03), b * 0.65);
	float cotton = under * step(0.5, COLOR.a);
	c = mix(c, vest * (0.85 + 0.15 * grain), cotton);
	ALBEDO = c;
	AO = mix(0.35, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(0.60, 0.34, sweat) + (grain - 0.5) * 0.10 - b * 0.15 + cotton * 0.3;
	SPECULAR = 0.42 * (1.0 - cotton);
	vec3 amb = around(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * mix(0.4, 1.0, COLOR.r);
	vec3 rim = around(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz));
	EMISSION = ALBEDO * amb + rim * (1.0 - cotton) * (0.02 + 0.22 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0)) + vec3(flash);
	if (echo.w > 0.0) {      // a take that plays back: the edge glows, and fine lines run up it as on a screen
		float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2); float line = 0.5 + 0.5 * sin(FRAGCOORD.y * 1.1 + TIME * 9.0);
		ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.33))) * (0.6 + echo.rgb), echo.w * 0.55); EMISSION = mix(EMISSION, EMISSION * (0.7 + echo.rgb * 0.8), echo.w * 0.6) + echo.rgb * echo.w * (edge * 1.5 + 0.10 * line);
	}
}

void light() {
	float d = dot(NORMAL, LIGHT);
	vec3 wrap = vec3(0.32, 0.13, 0.08);
	vec3 l = clamp((d + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0); float a = ROUGHNESS * ROUGHNESS; float a2 = a * a; float q = nh * nh * (a2 - 1.0) + 1.0;
	float f = 0.028 + 0.972 * pow(1.0 - max(dot(h, VIEW), 0.0), 5.0);
	SPECULAR_LIGHT += a2 / (PI * q * q) * f * max(d, 0.0) * ATTENUATION * LIGHT_COLOR * 0.5 * SPECULAR_AMOUNT;
}
