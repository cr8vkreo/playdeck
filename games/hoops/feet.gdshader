shader_type spatial;
// The ring under whoever a person plays: a band in the crew's colour with a light edge, and a small arrow for where they look.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tone : source_color = vec3(1.0);
uniform float second = 0.0;   // the second person's ring is broken into pieces
uniform float ball = 0.0;     // wider with the ball in hand
uniform float alpha = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = fwidth(r) * 1.2 + 0.004;
	float wide = 0.060 + 0.030 * ball;
	float band = smoothstep(wide + w, wide, abs(r - 0.58));
	float edge = smoothstep(0.014 + w, 0.014, abs(r - 0.58 - wide));
	float glow = 0.30 * smoothstep(0.66, 0.25, r) * step(r, 0.66) * r;
	float a = atan(p.x, -p.y);
	band *= mix(1.0, smoothstep(0.10, 0.16, abs(fract(a / 6.2831853 * 6.0 + 0.5) - 0.5)), second);
	// the arrow, ahead of him
	float d = max(abs(p.x) * 0.80 + (-p.y - 0.96), 0.755 + p.y);
	float arrow = smoothstep(w, -w, d) * step(p.y, 0.0);
	float on = max(max(band, edge * 0.9), arrow);
	ALBEDO = mix(pow(tone, vec3(1.7)), vec3(1.0), max(edge, arrow * 0.55) * 0.85) ;
	ALPHA = clamp(max(on * 0.95, glow), 0.0, 1.0) * alpha;
}
