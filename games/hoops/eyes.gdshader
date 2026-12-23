shader_type spatial;
uniform sampler2D photo : source_color, filter_linear_mipmap;
uniform float side = 0.0;
void fragment() {
	vec3 c = texture(photo, vec2(UV.x * 0.5 + side, UV.y)).rgb;
	ALBEDO = c * 0.80; ROUGHNESS = 0.08; SPECULAR = 0.6;
}
