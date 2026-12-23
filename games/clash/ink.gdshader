shader_type spatial;
render_mode unshaded, cull_front;
uniform vec3 colour = vec3(0.012, 0.01, 0.03);
uniform float width = 0.17;
void vertex() { VERTEX += normalize(NORMAL) * width; }
void fragment() { ALBEDO = colour; }
