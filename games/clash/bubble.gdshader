shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform vec3 colour = vec3(0.3, 0.7, 1.0);
uniform float force = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(colour, vec3(1.0), rim * 0.4 + force);
	ALPHA = 0.22 + rim * 0.6 + force * 0.5;
}
