shader_type spatial;
uniform vec3 aura = vec3(0.0);
// Photographed skin with light that goes a little way in.
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;
uniform float tone = 1.0;
uniform float beard = 0.0;
uniform float sweat = 0.35;
uniform float sleeve = 0.0;       // 1 left, 2 right, 3 both
uniform vec3 sleeve_tint : source_color = vec3(0.05);
uniform vec3 sock : source_color = vec3(0.93);
uniform vec3 hair_tint : source_color = vec3(0.03);
varying vec3 rest;
varying float wet;
void vertex() { rest = VERTEX; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec3 c = texture(photo, UV).rgb * tone;
	float grain = hash(floor(UV * 1500.0));
	float b = COLOR.g * beard * (0.55 + 0.6 * grain);
	c = mix(c, hair_tint * 0.7, clamp(b, 0.0, 0.88));
	float s = smoothstep(0.45, 0.55, COLOR.a) * (UV.x > 0.35 ? mod(sleeve, 2.0) : step(1.5, sleeve));
	float so = smoothstep(0.45, 0.55, COLOR.b);
	wet = 1.0 - max(s, so);
	c = mix(c, sleeve_tint, s);
	c = mix(c, sock * (0.88 + 0.12 * sin(UV.x * 900.0)), so);
	ALBEDO = c;
	AO = mix(0.35, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(0.80, mix(0.60, 0.36, sweat), wet) + (grain - 0.5) * 0.10 * wet;
	SPECULAR = mix(0.2, 0.42, wet);
	RIM = 0.0;
	EMISSION += aura * (0.10 + 1.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2));
}
void light() {
	float d = dot(NORMAL, LIGHT);
	// the red reaches past the edge of the shadow
	vec3 wrap = mix(vec3(0.0), vec3(0.32, 0.13, 0.08), wet);
	vec3 l = clamp((d + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0); float a = ROUGHNESS * ROUGHNESS; float a2 = a * a; float q = nh * nh * (a2 - 1.0) + 1.0;
	float f = 0.028 + 0.972 * pow(1.0 - max(dot(h, VIEW), 0.0), 5.0);
	SPECULAR_LIGHT += a2 / (PI * q * q) * f * max(d, 0.0) * ATTENUATION * LIGHT_COLOR * 0.35 * SPECULAR_AMOUNT * (0.5 + wet);
}
