shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// What somebody sees, on the floor.
uniform vec3 tone : source_color = vec3(1.0, 0.8, 0.3);
uniform float clock = 0.0;
uniform float much = 0.35;
void fragment() {
	float r = UV.x; float edge = smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.94, UV.y);
	float wave = 0.75 + 0.25 * smoothstep(0.85, 1.0, fract(r * 2.5 - clock * 0.6));
	ALBEDO = tone * much * (1.0 - r * 0.75) * wave * (0.55 + 0.45 * edge) + tone * much * (1.0 - edge) * 0.6;
}
