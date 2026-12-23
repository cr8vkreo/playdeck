shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Late afternoon above a sea of clouds.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 1.0);
	p.y = -p.y;
	float t = TIME * 0.0035;
	vec3 high = vec3(0.06, 0.17, 0.52), mid = vec3(0.36, 0.42, 0.78), low = vec3(1.0, 0.56, 0.30), gold = vec3(1.0, 0.80, 0.45);
	vec3 col = mix(low, mid, smoothstep(-0.06, 0.16, p.y));
	col = mix(col, high, smoothstep(0.12, 0.40, p.y));
	vec2 sun = vec2(-0.26, 0.055);
	float d = length(p - sun);
	col += gold * (exp(-d * 5.0) * 0.55 + exp(-d * 16.0) * 0.8);
	col = mix(col, vec3(1.0, 0.95, 0.80), 1.0 - smoothstep(0.050, 0.053, d));
	// Rays.
	float a = atan(p.y - sun.y, p.x - sun.x);
	col += gold * 0.13 * smoothstep(0.45, 0.75, texture(grain, vec2(a * 0.7 + t, 0.4)).r) * exp(-d * 2.6);
	// Streaks high up, heaps lower down, each lit from the side of the sun.
	float s = texture(grain, vec2(p.x * 0.35 + t, p.y * 2.4)).r * 0.6 + texture(grain, vec2(p.x * 0.9 + t * 1.5, p.y * 5.0)).r * 0.4;
	col = mix(col, mix(vec3(1.0, 0.62, 0.50), vec3(0.95, 0.72, 0.85), smoothstep(0.1, 0.35, p.y)), smoothstep(0.52, 0.74, s) * 0.55 * smoothstep(0.02, 0.14, p.y));
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float x = p.x * (0.9 + k * 0.35) + t * (2.0 + k * 2.6) + k * 1.37;
		float line = -0.015 - k * 0.075;
		// Heaps: round on top, sharp where two of them meet.
		float big = abs(sin(x * 7.0 + sin(x * 3.1) * 1.3)), small = abs(sin(x * 19.0 + k * 2.0 + sin(x * 8.0))), tiny = abs(sin(x * 47.0 + sin(x * 21.0)));
		float h = (0.35 + 0.65 * texture(grain, vec2(x * 0.16, 0.13 + k * 0.31)).r) * (big * 0.085 + small * 0.030 + tiny * 0.010) - 0.03 + texture(grain, vec2(x * 0.5, p.y * 0.9 + k * 0.3)).r * 0.03;
		float lit = texture(grain, vec2(x * 1.6 + 0.02, p.y * 1.8 + k * 0.4)).r;
		float top = line + h - p.y;
		vec3 c = mix(mix(vec3(0.72, 0.42, 0.58), vec3(1.0, 0.72, 0.52), smoothstep(0.35, 0.65, lit)), vec3(1.0, 0.90, 0.74), exp(-max(top, 0.0) * 42.0));
		c = mix(c, vec3(0.52, 0.34, 0.62), smoothstep(0.01, 0.17, top) * 0.75);
		c = mix(c, vec3(1.0, 0.70, 0.45), (1.0 - k * 0.33) * 0.40);
		col = mix(col, c, smoothstep(0.0, 0.006, top));
	}
	ALBEDO = col;
}
