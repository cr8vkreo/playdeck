shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() { at = CUSTOM0.xyz; }
void fragment() { vec3 b = texture(grain, at.xy * 1.3 + at.zz).rgb; vec3 f = texture(grain, at.zy * 5.0 + at.xx).rgb; vec3 c = vec3(0.20, 0.21, 0.22) * (0.5 + 0.7 * b.r + 0.4 * (f.g - 0.5)); c = mix(c, vec3(0.05, 0.08, 0.04), smoothstep(0.55, 0.7, b.g) * 0.6); ALBEDO = c * (0.6 + 0.5 * COLOR.a); ROUGHNESS = 0.8; }
