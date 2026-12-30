shader_type spatial;
// The ink line: the same mesh a little bigger, seen from inside. Its width stays about the same on the screen.
// The red vertex colour says how thick the line is: nothing in the mouth, thin on the face.
render_mode cull_front, unshaded, shadows_disabled;
uniform float width = 0.0030;                                   // part of the picture height
uniform vec3 ink : source_color = vec3(0.025, 0.02, 0.045);
varying float thick;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	thick = COLOR.r;
	float w = thick * width * 2.0 * clamp(-v.z, 0.6, 9.0) / abs(PROJECTION_MATRIX[1][1]);
	v.xyz += n * min(w, 0.02);
	v.xyz += normalize(v.xyz) * 0.002;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	if (thick < 0.12) discard;
	ALBEDO = ink;
}
