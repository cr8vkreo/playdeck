shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_opaque, cull_disabled;
// Water: the sea outside, and what it left inside.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float swell = 0.0;
uniform vec3 deep : source_color = vec3(0.015, 0.035, 0.045);
uniform float clear = 0.72;
uniform vec4 ring[6];               // x, z, how far, how strong
varying vec3 at;
float wave(vec2 p) { return sin(p.x * 0.23 + TIME * 0.7) * 0.5 + sin(p.y * 0.31 - TIME * 0.55 + p.x * 0.11) * 0.4 + sin((p.x + p.y) * 0.53 + TIME * 1.1) * 0.18; }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (swell > 0.0) VERTEX.y += wave(at.xz) * swell; }
void fragment() {
	vec2 a = at.xz * 0.11 + vec2(TIME * 0.016, TIME * 0.011); vec2 b = at.xz * 0.19 - vec2(TIME * 0.013, -TIME * 0.018);
	float e = 0.03;
	float h = texture(grain, a).b + texture(grain, b).b;
	vec2 d = vec2(texture(grain, a + vec2(e, 0.0)).b + texture(grain, b + vec2(e, 0.0)).b - h, texture(grain, a + vec2(0.0, e)).b + texture(grain, b + vec2(0.0, e)).b - h) * (0.35 + swell * 1.6);
	float foam = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 q = at.xz - ring[i].xy; float l = length(q); float g = exp(-pow((l - ring[i].z) * 2.2, 2.0)) * ring[i].w;
		d += normalize(q + 0.001) * g * sin((l - ring[i].z) * 9.0) * 0.6; foam += g * 0.5;
	}
	vec3 n = normalize(vec3(-d.x, 1.0, -d.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep, vec3(0.45, 0.55, 0.60), clamp(foam, 0.0, 0.8));
	ROUGHNESS = 0.05 + swell * 0.12; SPECULAR = 0.6; METALLIC = 0.0;
	ALPHA = clamp(clear + f * 0.5 + foam, 0.0, 1.0);
}
