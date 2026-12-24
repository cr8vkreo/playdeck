shader_type spatial;
// The face of a target: a print on board. It flashes for a moment when it is hit.
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic;
uniform float hot = 0.0;
void fragment() { ALBEDO = texture(pic, UV).rgb; ROUGHNESS = 0.8; SPECULAR = 0.25; EMISSION = vec3(1.0, 0.62, 0.38) * hot; }
