shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D strands : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.03);
void fragment() { ALBEDO = tint; ALPHA = texture(strands, UV).r * 0.9; ROUGHNESS = 0.8; SPECULAR = 0.1; }
