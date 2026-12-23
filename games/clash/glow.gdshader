shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Effects. UV2.x says what is painted: 0 plain colour, 1 burst, 2 smoke,
// 3 shock wave, 4 light, 5 lightning. UV2.y is its age, whole seeds in front.
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float wave(float a, float n, float seed) {
	float x = a * n;
	float i = floor(x);
	float f = fract(x);
	return mix(hash(mod(i, n) + seed), hash(mod(i + 1.0, n) + seed), f * f * (3.0 - 2.0 * f));
}
float lump(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i.x + i.y * 57.0), b = hash(i.x + 1.0 + i.y * 57.0), c = hash(i.x + i.y * 57.0 + 57.0), d = hash(i.x + 58.0 + i.y * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float alpha = COLOR.a;
	int kind = int(UV2.x + 0.5);
	if (kind > 0) {
		vec2 p = UV;
		float seed = floor(UV2.y), age = fract(UV2.y);
		float r = length(p), a = atan(p.y, p.x) / 6.2831853 + 0.5;
		float soft = fwidth(r) * 1.2 + 0.004;
		if (kind == 1) {
			// Points of all lengths; the middle burns away first.
			float spike = abs(fract(a * 11.0 + seed * 0.13) - 0.5) * 2.0;
			float len = 0.45 + 0.55 * hash(floor(a * 11.0 + seed * 0.13) + seed);
			float edge_ = mix(0.34, len, pow(spike, 1.7)) * (0.55 + 0.45 * smoothstep(0.0, 0.25, age));
			float hole = smoothstep(0.30, 1.0, age) * 0.95 * (0.75 + 0.35 * wave(a, 9.0, seed));
			float body = smoothstep(edge_ + soft, edge_ - soft, r) * smoothstep(hole - soft, hole + soft, r + 0.0001);
			float deep = r / max(edge_, 0.01);
			vec3 hot = mix(vec3(1.0), vec3(1.0, 0.86, 0.38), smoothstep(0.42, 0.50, deep));
			c = mix(hot, c, smoothstep(0.70, 0.76, deep + age * 0.25));
			alpha *= body;
		} else if (kind == 2) {
			// Round heaps, lit from above, eaten away as they get old.
			float edge_ = 0.62 + 0.30 * wave(a, 7.0, seed) ;
			float n = lump(p * 2.6 + seed) * 0.65 + lump(p * 5.5 - seed) * 0.35;
			float body = smoothstep(edge_ + soft, edge_ - soft, r) * smoothstep(age * 1.15 - 0.18, age * 1.15 - 0.10, n + 0.10);
			c *= mix(0.62, 1.0, smoothstep(-0.28, -0.20, p.y + n * 0.5 - 0.2));
			alpha *= body;
		} else if (kind == 3) {
			float wide = 0.20 * (1.0 - age) + 0.01;
			float d = 1.0 - r;
			alpha *= smoothstep(0.0, soft * 2.0, d) * smoothstep(wide, wide * 0.3, d) * (0.65 + 0.35 * wave(a, 12.0, seed));
			c = mix(c, vec3(1.0), smoothstep(wide * 0.55, wide * 0.2, d));
		} else if (kind == 4) {
			float g = max(0.0, 1.0 - r);
			alpha *= g * g * (1.0 - age);
			c = mix(c, vec3(1.0), g * g * 0.6);
		} else {
			float bolt = 0.0;
			for (int i = 0; i < 4; i++) {
				float k = float(i);
				float way = hash(k + seed) + k * 0.25;
				float off = (lump(vec2(r * 7.0, k * 9.0 + seed + floor(age * 6.0) * 3.0)) - 0.5) * 0.10 * smoothstep(0.0, 0.3, r);
				float d = abs(fract(a - way + off + 0.5) - 0.5) * 6.28 * r;
				bolt = max(bolt, smoothstep(0.050, 0.018, d) * smoothstep(1.0, 0.7, r));
			}
			alpha *= bolt * step(age, 0.85);
			c = mix(c, vec3(1.0), 0.5);
		}
	}
	ALBEDO = c;
	ALPHA = alpha;
}
