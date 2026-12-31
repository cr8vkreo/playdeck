shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// x = how fresh (1 = where the blade is now), y = 0 on the blade, 1 at its point
uniform vec3 pale : source_color = vec3(0.80, 0.86, 0.92);
uniform float much = 0.34;
void fragment() {
	float fresh = clamp(UV.x, 0.0, 1.0);
	float across = smoothstep(0.0, 0.75, UV.y) * (1.0 - 0.75 * smoothstep(0.93, 1.0, UV.y));
	ALBEDO = pale;
	ALPHA = much * across * fresh * fresh * smoothstep(1.0, 0.9, fresh + 0.02);
}
