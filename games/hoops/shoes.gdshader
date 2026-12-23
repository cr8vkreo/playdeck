shader_type spatial;
uniform vec3 aura = vec3(0.0);
uniform sampler2D marks : filter_linear_mipmap_anisotropic;
uniform vec3 base : source_color = vec3(0.92);
uniform vec3 accent : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 sole : source_color = vec3(0.95);
void fragment() {
	vec3 m = texture(marks, UV).rgb;
	vec3 c = mix(base, accent, smoothstep(0.35, 0.65, m.g));
	c = mix(c, sole, smoothstep(0.35, 0.65, m.b));
	ALBEDO = c * m.r * 1.08; ROUGHNESS = 0.42; SPECULAR = 0.45;
	EMISSION += aura * (0.10 + 1.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2));
}
