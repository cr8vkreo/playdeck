shader_type spatial;
// One flat drawing of an effect: hard comic shapes in three colours with an ink edge. Moves only when "frame" moves.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix;
uniform int shape = 0;
uniform float t = 0.0;            // 0..1 of its life
uniform float frame = 0.0;
uniform float seed = 0.0;
uniform float count = 11.0;       // spikes, tongues, branches
uniform float thick = 1.0;
uniform float solid = 1.0;
uniform vec3 core : source_color = vec3(1.0);
uniform vec3 mid : source_color = vec3(1.0, 0.8, 0.3);
uniform vec3 edge : source_color = vec3(0.9, 0.3, 0.05);

float h1(float x) { return fract(sin(x * 91.17 + seed * 13.7) * 43758.5453); }
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45) + seed * 0.137); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n1(float x) { float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(floor(x)), h1(floor(x) + 1.0), f); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float zig(float x) { float i = floor(x); return mix(h1(i), h1(i + 1.0), fract(x)) * 2.0 - 1.0; }
vec4 paint(float v, float a, float b, float c) {   // v: how deep inside the drawing, 0 = its edge
	float aa = fwidth(v) + 0.0001;
	vec3 col = mix(vec3(0.03, 0.02, 0.05), edge, smoothstep(a - aa, a + aa, v)); col = mix(col, mid, smoothstep(b - aa, b + aa, v)); col = mix(col, core, smoothstep(c - aa, c + aa, v));
	return vec4(col, smoothstep(-aa, aa, v));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0; p.y = -p.y;
	float r = length(p); float a = atan(p.y, p.x) / TAU + 0.5; float beat = floor(frame / 2.0);
	vec4 o = vec4(0.0);
	if (shape == 0) {                                   // star of a hit
		float k = a * count; float i = mod(floor(k), count); float tri = 1.0 - abs(fract(k) * 2.0 - 1.0);
		float len = (0.42 + 0.58 * h1(i + 3.0)) * smoothstep(-0.12, 0.2, t); float R = mix(0.26 * len, len, tri * tri); float hole = smoothstep(0.35, 1.0, t);
		o = paint(min(R - r, r - hole * R * 1.05 + (hole > 0.0 ? 0.0 : 1.0)), 0.02, 0.06, 0.13);
	} else if (shape == 1) {                            // shock ring
		float R = mix(0.15, 0.90, 1.0 - pow(1.0 - t, 2.5)); float w = 0.15 * thick * (1.0 - t) * (0.55 + 0.9 * h1(floor(a * count * 2.0)));
		o = paint(w - abs(r - R), 0.012, 0.03, 0.07);
	} else if (shape == 2) {                            // crescent of a slash
		float s = clamp(a * 1.9 - 0.45, 0.0, 1.0); float head = smoothstep(0.0, 0.35, t) * 1.15; float tail = smoothstep(0.25, 1.0, t) * 1.05;
		float w = 0.24 * thick * sin(clamp((s - tail) / max(head - tail, 0.01), 0.0, 1.0) * PI) * (0.55 + 0.75 * n(vec2(s * count, r * 7.0 - frame * 0.2)));
		o = paint(min(w - abs(r - 0.74), min(head - s, s - tail) * 1.2), 0.018, 0.05, 0.105);
	} else if (shape == 3) {                            // ball
		vec2 q = p * count * 0.35; float w = n(q + vec2(frame * 0.09, -frame * 0.14)); o = paint(0.62 + 0.40 * (w - 0.4) - r - 0.8 * smoothstep(0.7, 1.0, t), 0.03, 0.12, 0.30);
	} else if (shape == 4) {                            // lightning from top to bottom
		float y = UV.y; float x0 = 0.36 * zig(y * count + beat * 7.0) * smoothstep(1.0, 0.7, y); float w = 0.15 * thick * (1.0 - smoothstep(0.35, 1.0, t)) * (0.7 + 0.5 * h1(beat));
		float v = w - abs(p.x - x0 - 0.10 * zig(y * count * 3.1 + beat * 3.0) * smoothstep(1.0, 0.85, y));
		for (int q = 0; q < 3; q++) { float i = float(q); float y0 = 0.12 + 0.24 * i + 0.1 * h1(beat + i); float d = y - y0; float sg = h1(beat * 3.0 + i) > 0.5 ? 1.0 : -1.0; float x2 = 0.36 * zig(y0 * count + beat * 7.0) + sg * d * 2.6 + 0.12 * zig(y * 21.0 + beat); if (d > 0.0 && d < 0.22) v = max(v, w * 0.55 * (1.0 - d * 4.5) - abs(p.x - x2)); }
		o = paint(min(v, (smoothstep(0.0, 0.12, t) * 1.1 - y) * 2.0), 0.02, 0.045, 0.085);
	} else if (shape == 5) {                            // fire, root at the bottom
		float y = 1.0 - UV.y; float w = n(vec2(p.x * 2.2 + 5.0, y * count * 0.5 - frame * 0.22)) * 0.6 + n(vec2(p.x * 5.0, y * count - frame * 0.36)) * 0.4;
		float v = (0.62 * thick - abs(p.x + 0.22 * (n1(y * 3.0 - frame * 0.10 + 50.0) - 0.5) * y)) * smoothstep(0.0, 0.08, y) - y * 0.42 / max(smoothstep(0.0, 0.25, t), 0.05) + w * 0.42 - 0.13 - 0.9 * smoothstep(0.7, 1.0, t);
		o = paint(min(v, (1.0 - abs(p.x)) * 0.5), 0.035, 0.11, 0.25);
	} else if (shape == 6) {                            // cracked floor
		float grow = smoothstep(0.0, 0.18, t); float v = 0.16 * grow - r;
		for (int q = 0; q < 9; q++) { float i = float(q); float an = (i + 0.7 * h1(i)) / 9.0; float d = abs(fract(a - an + 0.04 * zig(r * 7.0 + i * 5.0) + 0.5) - 0.5) * TAU * r; v = max(v, 0.075 * thick * (1.0 - r / max((0.55 + 0.45 * h1(i + 9.0)) * grow, 0.01)) - d); }
		o = paint(v, 0.012, 0.028, 0.05); o.rgb = mix(o.rgb, vec3(0.05, 0.04, 0.07), smoothstep(0.1, 0.7, t)); o.a *= 1.0 - smoothstep(0.75, 1.0, t);
	} else if (shape == 7) {                            // a cut: one long thin line
		o = paint(min(0.9 * thick * (1.0 - p.x * p.x) * (1.0 - smoothstep(0.3, 1.0, t)) - abs(p.y), (smoothstep(0.0, 0.25, t) * 2.1 - 1.0 - p.x) * 4.0), 0.14, 0.30, 0.45);
	} else if (shape == 8) {                            // lines rushing to the middle
		float k = floor(a * count); float from = 0.22 + 0.2 * h1(k + beat * 5.0); float v = 0.40 * h1(k + beat) - abs(fract(a * count) - 0.5);
		o = vec4(mix(edge, core, step(0.6, h1(k + 40.0))), step(0.0, v) * step(0.35, h1(k * 3.0 + beat)) * smoothstep(from, from + 0.12, r) * step(r, 0.74 + 0.24 * h1(k + 20.0)) * (1.0 - smoothstep(0.6, 1.0, t)));      // ends before the edge of its plate
	} else if (shape == 9) {                            // dark sheet behind the fighters
		o = vec4(edge, smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.86, 1.0, t)));
	} else if (shape == 10) {                           // ring of lightning
		o = paint(0.075 * thick * (1.0 - smoothstep(0.5, 1.0, t)) - abs(r - mix(0.55, 0.80, t) - 0.10 * zig(a * count + beat * 7.0) * step(0.03, a) * step(a, 0.97)), 0.012, 0.028, 0.05);
	} else {                                            // soft light made of dots
		o = vec4(mid, step(length(fract(UV * 40.0) - 0.5), (1.0 - r) * (1.0 - t) * 0.62) * 0.75);
	}
	if (o.a < 0.01) discard;
	ALBEDO = o.rgb; ALPHA = o.a * solid;
}
