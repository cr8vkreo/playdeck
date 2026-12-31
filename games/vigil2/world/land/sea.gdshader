shader_type spatial;
// The cold sea: long swell and small waves that fade with distance, foam lines at the rocks come from the height of the ground below (none here).
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color = vec3(0.035, 0.065, 0.075);
varying vec3 at;
float h(vec2 p) {
	float t = TIME;
	return texture(noise, p / 170.0 + vec2(t * 0.0040, t * 0.0016)).r * 3.2 + texture(noise, p / 47.0 + vec2(-t * 0.007, t * 0.010)).g * 1.1 + texture(noise, p / 13.0 + vec2(t * 0.02, t * 0.013)).g * 0.32;
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = length(at - CAMERA_POSITION_WORLD);
	float e = 0.5 + far * 0.012;
	float a = h(at.xz), b = h(at.xz + vec2(e, 0.0)), c = h(at.xz + vec2(0.0, e));
	vec3 n = normalize(vec3(a - b, e * 1.15, a - c));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float crest = smoothstep(3.05, 3.5, a) * (1.0 - smoothstep(200.0, 700.0, far));
	ALBEDO = mix(deep, vec3(0.55, 0.58, 0.58), crest * 0.35);
	ROUGHNESS = mix(0.16, 0.42, smoothstep(50.0, 900.0, far));
	SPECULAR = 0.5;
}
