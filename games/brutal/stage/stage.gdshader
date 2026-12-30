shader_type spatial;
// Everything that stands on the stage: painted vertex colours, two light bands, haze with distance. Alpha of the colour = own light.
render_mode specular_disabled, cull_back;
uniform vec3 haze : source_color = vec3(0.36, 0.33, 0.52);
uniform float dim = 1.0;                                        // darker during a super
uniform float strike = 0.0;                                     // lightning in the sky, 0..1
varying vec3 place;
varying vec3 side;
float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float soft(vec2 p) { vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(grain(p), grain(p + vec2(1, 0)), f.x), mix(grain(p + vec2(0, 1)), grain(p + vec2(1, 1)), f.x), f.y); }
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float glow = COLOR.a;
	vec2 p = side.y > 0.6 ? place.xz : (side.x > 0.6 ? place.zy : place.xy);
	c *= 0.86 + 0.26 * smoothstep(0.42, 0.50, soft(p * vec2(2.2, 7.0)) * 0.6 + soft(p * 11.0) * 0.4);      // brush strokes
	c *= 1.0 - 0.30 * smoothstep(0.60, 0.66, soft(p * 1.1 + 7.0));                                          // stains
	float far = clamp((-VERTEX.z - 9.0) / 55.0, 0.0, 1.0);
	ALBEDO = c * (1.0 - glow) * dim * (1.0 - far);
	EMISSION = (c * glow * 1.8 * (1.0 - far * 0.5) + haze * far * (0.45 + 0.9 * strike)) * dim;
}
void light() {
	DIFFUSE_LIGHT += mix(vec3(0.34, 0.34, 0.52), vec3(1.05), smoothstep(-0.02, 0.06, dot(NORMAL, LIGHT)) * ATTENUATION) * LIGHT_COLOR / PI;
}
