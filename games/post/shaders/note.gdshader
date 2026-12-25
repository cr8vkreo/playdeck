shader_type spatial;
render_mode unshaded, cull_back;
// The notes: gold that gives its own light, brighter where it looks at you.
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	ALBEDO = c * mix(0.75, 1.45, up) + vec3(1.0, 0.75, 0.35) * pow(1.0 - f, 2.5) * 0.7;
}
