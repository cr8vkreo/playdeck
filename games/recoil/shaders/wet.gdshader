shader_type spatial;
// The same surfaces on a night when it rains: darker, shining, with water standing wherever it is level.
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float rough = 0.86;
uniform float metal = 0.0;
uniform float deep = 1.0;
uniform float far = 0.0;
uniform float calm = 0.0;             // the rain is over: wet, still, and less of it
uniform vec4 dry = vec4(0.0);          // x0 z0 x1 z1: under a roof
varying vec3 at;
varying vec3 up;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
float ring(vec2 p, float t) { vec2 c = floor(p); vec2 r = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453); float k = fract(t + r.x * 7.0); float d = length(fract(p) - 0.25 - r * 0.5); return sin((d - k * 0.32) * 60.0) * smoothstep(0.07, 0.0, abs(d - k * 0.32)) * (1.0 - k); }
void fragment() {
	vec3 c = texture(pic, UV).rgb; float big = texture(grain, at.xz * 0.0091 + at.yy * 0.003).r * 0.6 + texture(grain, at.xz * 0.031 + at.yy * 0.011 + 0.3).r * 0.4;
	if (far > 0.0) { vec3 c2 = texture(pic, UV * 0.137 + 0.21).rgb; c = mix(c, c2, 0.35 + 0.45 * smoothstep(6.0, 40.0, -VERTEX.z)); }
	bool in_ = at.x > dry.x && at.z > dry.y && at.x < dry.z && at.z < dry.w; float open_ = in_ ? 0.0 : 1.0;
	float flat_ = smoothstep(0.75, 0.97, normalize(up).y) * open_; float pool = smoothstep(0.50, 0.68, big - calm * 0.10) * flat_;
	ALBEDO = c * COLOR.rgb * (0.74 + 0.34 * big) * mix(1.0, 0.62 + 0.2 * calm, open_) * mix(1.0, 0.45 + 0.22 * calm, pool);
	ROUGHNESS = mix(mix(rough, rough * 0.66, open_), 0.08, pool); METALLIC = metal; SPECULAR = mix(0.35, 0.42, open_);
	vec3 n = texture(dents, UV).rgb; if (calm < 0.5 && pool > 0.01 && -VERTEX.z < 16.0) { float q = ring(at.xz * 2.2, TIME * 1.3) + ring(at.xz * 2.2 + 0.5, TIME * 1.1 + 0.4); n = mix(n, vec3(0.5 + q * 0.10, 0.5 - q * 0.10, 1.0), pool); } else n = mix(n, vec3(0.5, 0.5, 1.0), pool);
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = mix(deep, 1.0, pool); AO = COLOR.a; AO_LIGHT_AFFECT = 0.55;
}
