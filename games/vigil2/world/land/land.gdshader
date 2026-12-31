shader_type spatial;
// Ground outside the walls: turf where it is level, rock where it falls away, a trodden path (green of the corner colour).
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float sea = -24.0;
varying vec3 at;
varying vec3 up;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec3 n = normalize(up);
	vec4 broad = texture(noise, at.xz / 61.0);
	vec4 fine = texture(noise, at.xz / 9.0);
	vec2 side = abs(n.x) > abs(n.z) ? at.zy : at.xy;
	vec3 rock = mix(texture(cliff, side / 9.0).rgb, texture(cliff, side / 31.0).rgb, 0.5);
	rock = mix(rock, vec3(dot(rock, vec3(0.33))), 0.65) * vec3(0.62, 0.64, 0.68) * (0.6 + 0.8 * texture(noise, vec2(side.x / 40.0, side.y / 13.0)).g);
	vec3 grass = texture(turf, at.xz / 3.7).rgb * mix(vec3(0.42, 0.44, 0.27), vec3(0.58, 0.52, 0.33), smoothstep(0.35, 0.65, broad.g)) * (0.6 + 0.8 * fine.g);
	vec3 way = vec3(0.17, 0.145, 0.115) * (0.6 + 0.9 * fine.a);
	grass = mix(grass, way, smoothstep(0.3, 0.7, COLOR.g + (fine.g - 0.5) * 0.7));
	float steep = 1.0 - smoothstep(0.74, 0.88, n.y + (fine.g - 0.5) * 0.25);
	vec3 col = mix(grass, rock, steep);
	float tide = 1.0 - smoothstep(1.0, 5.0, at.y - sea + (broad.r - 0.5) * 3.0);
	ALBEDO = mix(col, col * vec3(0.30, 0.31, 0.30), tide);
	NORMAL_MAP = mix(texture(turf_normal, at.xz / 3.7).rgb, texture(cliff_normal, side / 9.0).rgb, steep);
	NORMAL_MAP_DEPTH = 1.3;
	ROUGHNESS = mix(0.95, 0.5, tide);
	SPECULAR = 0.3;
}
