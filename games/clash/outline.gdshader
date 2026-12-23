shader_type spatial;
render_mode unshaded, cull_front;
// A line round everything, about as wide on the screen near by as far away.
uniform vec3 colour : source_color = vec3(0.07, 0.05, 0.12);
uniform float width = 0.0011;
uniform float most = 0.30;
void vertex() {
	float far = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	VERTEX += normalize(NORMAL) * min(most, far * width) * COLOR.b / length(MODEL_MATRIX[1].xyz);
}
void fragment() { ALBEDO = colour; }
