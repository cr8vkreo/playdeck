shader_type spatial;
render_mode unshaded;
uniform float lamps = 1.0;
void fragment() { vec3 c = COLOR.rgb * COLOR.rgb * 4.0; float k = 0.92 + 0.08 * sin(TIME * 7.0 + UV.x * 9.0) * sin(TIME * 3.1 + UV.y * 5.0); float pane = 0.72 + 0.28 * sin(UV.x * 5.0 + sin(UV.y * 3.0)) * sin(UV.y * 4.1); ALBEDO = c * (0.65 + 1.0 * dot(c, vec3(0.33))) * k * pane * lamps; }
