shader_type spatial;
// The ground, sewn and glued. UV: where in the level. UV2: how far from the edge, how far below the top. COLOR.r: which way the seam runs.
uniform int kind = 0;                     // 0 felt, 1 cardboard, 2 wood, 3 biscuit
uniform vec3 main : source_color = vec3(0.45, 0.32, 0.22);
uniform vec3 top : source_color = vec3(0.35, 0.65, 0.30);
uniform vec3 seam : source_color = vec3(0.95, 0.90, 0.78);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }
float dash(float s, float d, float at, float wide) { float a = abs(fract(s * 1.5) - 0.5) * 2.0; return smoothstep(wide, wide * 0.45, abs(d - at)) * smoothstep(0.72, 0.60, a); }
void fragment() {
	vec3 a = abs(n); vec2 q = a.z > max(a.x, a.y) ? w.xy : a.y > a.x ? w.xz : w.zy;
	float fine = texture(noise, q * 0.55).r; float big = texture(noise, q * 0.07 + 0.3).r; float d = UV2.x; vec3 c = main; float rough = 1.0; float front = step(0.45, n.z);
	if (kind == 0) {
		float wave = 0.30 + 0.09 * sin(w.x * 5.2) + 0.05 * sin(w.x * 11.3 + 1.0) + 0.10 * (big - 0.5);
		float t = max(smoothstep(0.55, 0.75, n.y), step(UV2.y, wave));
		float under = smoothstep(wave + 0.16, wave, UV2.y) * (1.0 - t);          // the fringe throws a shadow
		c = mix(main * (0.80 + 0.42 * big), top * (0.86 + 0.3 * big), t) * (1.0 - 0.38 * under);
		c *= 0.80 + 0.42 * fine;
		// Patches in the depth of the cloth.
		vec2 g = floor(w.xy / 3.0); float h = fract(sin(dot(g, vec2(12.98, 78.23))) * 43758.5);
		vec2 l = abs(fract(w.xy / 3.0) - 0.5); if (h > 0.72 && d > 0.45 && front > 0.5) { float e = max(l.x, l.y); float in_ = smoothstep(0.302, 0.298, e); c = mix(c, c * (h > 0.86 ? vec3(1.22, 1.10, 0.95) : vec3(0.80, 0.84, 0.95)), in_); float s = l.x > l.y ? w.y : w.x; c = mix(c, seam * 0.9, smoothstep(0.014, 0.006, abs(e - 0.272)) * step(fract(s * 2.6), 0.6)); }
		float s = COLOR.r > 0.5 ? w.x - w.y : w.x + w.y;
		float st = dash(s, d, 0.1667, 0.034) * front; c = mix(c * (1.0 - 0.45 * smoothstep(0.075, 0.03, abs(d - 0.1667)) * front), seam * (0.85 + 0.2 * fine), st);
		NORMAL = normalize(NORMAL + (vec3(fine, texture(noise, q * 0.55 + 0.37).r, 0.5) - 0.5) * 0.55);
	} else if (kind == 1) {
		c = main * (0.90 + 0.16 * big) * (0.93 + 0.14 * fine);
		if (front > 0.5) { c *= 0.965 + 0.035 * sin(w.y * 42.0); c = mix(c, c * 0.80, smoothstep(0.045, 0.02, abs(d - 0.02))); vec2 g = floor(w.xy / 4.0); float h = fract(sin(dot(g, vec2(39.3, 11.1))) * 4758.5); vec2 l = fract(w.xy / 4.0) - 0.5; if (h > 0.6) { float tape = step(abs(l.y + 0.1), 0.055) * step(abs(l.x), 0.34 + 0.01 * sin(w.y * 40.0)); c = mix(c, mix(c, vec3(0.93, 0.86, 0.66), 0.62), tape * step(0.3, d)); } }
		else { float v = n.y > 0.5 ? w.z : w.z; float along = n.y > 0.5 || n.y < -0.5 ? w.x : w.y; float ply = fract(v * 2.2); float f = abs(ply - 0.5 - 0.30 * sin(along * 15.0)); c = mix(c * 0.52, c * 1.05, max(smoothstep(0.16, 0.10, f), step(0.42, abs(ply - 0.5)))); }
		if (n.y > 0.55) c *= 1.12;
	} else if (kind == 2) {
		float plank = floor(w.y); float grain = texture(noise, vec2(q.x * 0.10 + plank * 0.37, q.y * 1.3)).r; c = main * (0.70 + 0.55 * grain) * (0.94 + 0.12 * fract(sin(plank * 91.7) * 47.3));
		if (front > 0.5) { float gap = abs(fract(w.y) - 0.5); c *= 1.0 - 0.45 * smoothstep(0.455, 0.49, gap); vec2 nail = vec2(fract(w.x / 4.0) * 4.0 - 0.35, fract(w.y) - 0.5); c = mix(c, vec3(0.35, 0.36, 0.40), smoothstep(0.075, 0.055, length(nail))); }
		rough = 0.72; NORMAL = normalize(NORMAL + vec3(0.0, grain - 0.5, 0.0) * 0.3); if (n.y > 0.55) c *= 1.15;
	} else {
		c = main * (0.78 + 0.45 * fine) * (0.9 + 0.2 * big); vec2 l = fract(w.xy * 2.0) - 0.5; c *= 1.0 - 0.4 * smoothstep(0.13, 0.08, length(l)) * front;
	}
	c *= mix(0.60, 1.0, smoothstep(-0.9, 0.2, w.z)) ; c *= 1.0 - 0.28 * smoothstep(1.0, 5.0, UV2.y);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = kind == 2 ? 0.35 : 0.08; EMISSION = c * rim * (kind == 0 ? 0.30 : 0.08);
}
