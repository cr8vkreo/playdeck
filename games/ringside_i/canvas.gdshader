shader_type spatial;
render_mode unshaded;
// The canvas: woven cloth with the print worn into it, four pools of light
// from the rig above and a sheen where it is seen from low down.
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2D ink : hint_default_black, filter_linear_mipmap_anisotropic;
uniform vec4 base : source_color = vec4(0.51,0.53,0.53,1.0);
uniform vec4 mark : source_color = vec4(0.81,0.73,0.6,1.0);
uniform vec4 second : source_color = vec4(0.68,0.21,0.14,1.0);
uniform vec4 lamp : source_color = vec4(1.0,0.9,0.75,1.0);
uniform vec4 back : source_color = vec4(0.5,0.8,1.0,1.0);
varying vec2 pos;
void vertex() { pos = VERTEX.xz * 7.0; }
void fragment() {
	vec2 p = pos;
	float r = length(p);
	float scuff = texture(wear, p * 0.31).r;
	float grain = texture(wear, p * vec2(2.7, 1.6)).r;
	float scratch = texture(wear, p * vec2(0.84, 6.6)).r;
	float near = 1.0 - smoothstep(2.5, 9.0, length(VERTEX));
	float weave = 1.0 + near * 0.10 * (sin(p.x * 210.0) * sin(p.y * 210.0));
	vec2 seam = abs(fract(p / 2.333 + 0.5) - 0.5) * 2.333;
	float stitched = 1.0 - 0.30 * (1.0 - smoothstep(0.006, 0.018, min(seam.x, seam.y)));
	vec3 print = texture(ink, p / 7.0 + 0.5).rgb;
	float worn = mix(0.55, 1.0, smoothstep(0.16, 0.60, scuff + grain * 0.34 - 0.10));
	vec3 cloth = mix(base.rgb, mark.rgb, print.r * worn * 0.86);
	cloth = mix(cloth, second.rgb, print.g * worn * 0.90);
	cloth *= (0.74 + scuff * 0.28 + grain * 0.20 + scratch * 0.07) * weave * stitched;
	vec2 q = abs(p) - vec2(1.45);
	float pool = exp(-dot(q, q) * 0.42) + 0.55 * exp(-r * r * 0.30);
	vec3 light = lamp.rgb * (0.30 + 0.88 * pool) + back.rgb * 0.10 * smoothstep(1.0, -3.4, p.y);
	float low = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = cloth * light + back.rgb * low * (0.10 + 0.12 * grain) * (0.4 + pool);
}
