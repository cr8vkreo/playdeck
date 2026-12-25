shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;
// Woven cloth in up to four parts. COLOR: how open it lies, how far from the hem, which part.
uniform vec3 coat : source_color = vec3(0.06);
uniform vec3 legs : source_color = vec3(0.04);
uniform vec3 trim : source_color = vec3(0.6, 0.5, 0.3);
uniform vec3 sash : source_color = vec3(0.4, 0.05, 0.05);
uniform float wet = 0.0;
uniform float flash = 0.0;
uniform vec3 cube[6];
vec3 around(vec3 n) { vec3 q = n * n; return q.x * cube[n.x > 0.0 ? 0 : 1] + q.y * cube[n.y > 0.0 ? 2 : 3] + q.z * cube[n.z > 0.0 ? 4 : 5]; }
void fragment() {
	float part = COLOR.b;
	vec3 c = part > 0.9 ? legs : part > 0.62 ? sash : part > 0.3 ? trim : coat;
	bool coat_ = part < 0.2;
	float hem = coat_ ? 1.0 - smoothstep(0.24, 0.32, COLOR.g) : 0.0;
	c = mix(c, trim, hem * 0.85);
	if (coat_) c = mix(c, c * 0.35, (1.0 - smoothstep(0.0015, 0.004, abs(UV.x))) * step(0.0, UV.y));
	vec2 w = UV * 900.0; float far = clamp(1.0 - fwidth(w.x) * 0.5, 0.0, 1.0);
	c *= 1.0 + 0.16 * far * sin(w.x + w.y) * sin(w.x - w.y);
	ALBEDO = c * mix(1.0, 0.62, wet);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	AO = mix(0.25, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = mix(part > 0.3 && part < 0.9 ? 0.55 : 0.78, 0.42, wet); SPECULAR = 0.35;
	float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	ALBEDO += (c + 0.012) * e * 0.7;
	vec3 amb = around(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * mix(0.35, 1.0, COLOR.r);
	EMISSION = ALBEDO * amb + around(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz)) * 0.05 * e + vec3(flash);
}
