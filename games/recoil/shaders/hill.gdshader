shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 haze : source_color = vec3(0.78, 0.76, 0.72);
void fragment() { float g = texture(grain, UV * vec2(3.0, 1.4)).r * 0.55 + texture(grain, UV * vec2(9.0, 4.0)).r * 0.45; vec3 c = COLOR.rgb * (0.72 + 0.56 * g); ALBEDO = mix(c, haze, COLOR.a); }
