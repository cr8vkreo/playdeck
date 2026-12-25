shader_type spatial;
// Every still thing in the yard: a picture and its relief, tinted by the corner, darker where little light gets in.
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float rough = 0.86;
uniform float metal = 0.0;
uniform float deep = 1.0;
uniform float roof = 0.0;            // how much of the open sky a roof keeps out
uniform float far = 0.0;             // ground: break up the repeats with distance
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(pic, UV).rgb; float big = texture(grain, at.xz * 0.0019 + at.y * 0.003).r * 0.6 + texture(grain, at.xz * 0.0063 + at.yy * 0.011 + 0.3).r * 0.4;
	if (far > 0.0) { vec3 c2 = texture(pic, UV * 0.137 + 0.21).rgb; float away = smoothstep(6.0, 40.0, -VERTEX.z); c = mix(c, c2, 0.35 + 0.45 * away); c = mix(c, c * vec3(0.80, 0.90, 0.62), smoothstep(0.52, 0.72, big) * far); }
	ALBEDO = c * COLOR.rgb * (0.82 + 0.34 * big); ROUGHNESS = rough + 0.1 * (big - 0.5); METALLIC = metal; SPECULAR = 0.35;
	NORMAL_MAP = texture(dents, UV).rgb; NORMAL_MAP_DEPTH = deep; AO = COLOR.a * (1.0 - roof); AO_LIGHT_AFFECT = 0.55;
}
