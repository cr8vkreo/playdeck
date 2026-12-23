shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Far out: two veils of gas that drift, stars, a ringed world and its sun.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float dots(vec2 g, float few) {
	vec2 i = floor(g); float h = hash(i);
	vec2 o = vec2(hash(i + 7.0), hash(i + 3.0)) * 0.6 + 0.2;
	return step(few, h) * smoothstep(0.16, 0.0, length(fract(g) - o)) * (0.6 + 0.4 * sin(TIME * (1.0 + h * 3.0) + h * 60.0));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 1.0) * 1.0;
	p.y = -p.y;
	float t = TIME * 0.0045;
	float a = texture(grain, p * 0.85 + vec2(t, t * 0.4)).r;
	float b = texture(grain, p * 1.9 + vec2(-t * 1.6, t) + a * 0.35).r;
	float c = texture(grain, p * 0.5 - vec2(t * 0.5, 0.2) + b * 0.18).r;
	float turn = 0.5 + 0.5 * sin(TIME * 0.05);
	vec3 low = vec3(0.012, 0.010, 0.055), blue = vec3(0.03, 0.16, 0.50), rose = mix(vec3(0.42, 0.05, 0.42), vec3(0.10, 0.20, 0.55), turn);
	vec3 col = mix(low, blue, smoothstep(0.42, 0.85, a) * 0.8);
	float veil = smoothstep(0.40, 0.80, b * 0.6 + c * 0.5 - abs(p.y - 0.10 - p.x * 0.22) * 0.75);
	col += rose * veil * 0.9;
	col += vec3(0.30, 0.55, 0.95) * pow(veil, 3.0) * 0.55;
	col *= 0.85 + 0.3 * smoothstep(0.3, 0.7, c);
	float s = dots(p * 70.0, 0.965) + dots(p * 33.0 + 9.0, 0.985) * 1.5 + dots(p * 140.0 + 4.0, 0.96) * 0.5;
	col += s * mix(vec3(1.0, 0.9, 0.8), vec3(0.7, 0.85, 1.0), a) * (1.0 - veil * 0.5);
	// The world.
	vec2 q = (p - vec2(0.335, 0.115)) / 0.125;
	float r = length(q);
	vec2 e = vec2(q.x * 0.94 + q.y * 0.34, -q.x * 0.34 + q.y * 0.94);
	float ring = length(vec2(e.x, e.y * 4.6));
	float w = fwidth(r);
	float band = smoothstep(1.35, 1.40, ring) * smoothstep(2.15, 2.10, ring) * (0.45 + 0.55 * texture(grain, vec2(ring * 0.9, 0.3)).r) * (1.0 - 0.8 * smoothstep(0.03, 0.0, abs(ring - 1.78)));
	float front = step(e.y, 0.0);
	vec3 rc = vec3(0.75, 0.62, 0.95) * band;
	if (front < 0.5) col = mix(col, rc, band * 0.75);
	float in_ = 1.0 - smoothstep(1.0 - w, 1.0 + w, r);
	vec3 n = vec3(q, sqrt(max(0.0, 1.0 - r * r)));
	float day = smoothstep(-0.10, 0.55, dot(n, normalize(vec3(-0.62, 0.42, 0.62))));
	float belts = texture(grain, vec2(e.x * 0.10 + TIME * 0.002, e.y * 0.55) + texture(grain, e * 0.22).r * 0.05).r;
	vec3 land = mix(vec3(0.10, 0.36, 0.62), vec3(0.62, 0.40, 0.78), smoothstep(0.35, 0.65, belts));
	vec3 ball = land * (0.05 + day) + vec3(0.35, 0.7, 1.0) * pow(1.0 - n.z, 3.0) * day * 0.9;
	col = mix(col, ball, in_);
	col += vec3(0.20, 0.45, 0.95) * exp(-max(0.0, r - 1.0) * 7.0) * (1.0 - in_) * 0.30;
	if (front > 0.5) col = mix(col, rc * 1.15, band * 0.85);
	// Its sun, low behind the floor.
	float d = length((p - vec2(-0.30, 0.16)) * vec2(1.0, 1.0));
	col += vec3(1.0, 0.80, 0.62) * (exp(-d * 34.0) * 1.6 + exp(-d * 9.0) * 0.22 + exp(-abs(p.y - 0.16) * 260.0) * exp(-d * 7.0) * 0.5);
	ALBEDO = col;
}
