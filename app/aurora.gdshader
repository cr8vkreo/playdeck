shader_type canvas_item;
// The launcher's moving background in the chosen colours. Glows drift on
// their own and slide with the home screen's scroll position, so the whole
// room moves with you. `pattern` picks what floats in front of them.
uniform float time = 0.0;
uniform float scroll = 0.0;
uniform float energy = 0.0;
uniform float aspect = 1.6;
uniform int pattern = 0;
uniform vec3 top : source_color = vec3(0.0, 0.20, 0.60);
uniform vec3 low : source_color = vec3(0.0, 0.11, 0.42);
uniform vec3 glow_col : source_color = vec3(0.06, 0.42, 0.52);
uniform vec3 sheet_col : source_color = vec3(0.10, 0.36, 0.55);

float glow(vec2 p, vec2 c, float r) {
	vec2 d = p - c;
	return exp(-dot(d, d) / (r * r));
}
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float s = scroll * 0.09;
	float a = aspect;
	vec3 col = mix(top, low, UV.y);
	float g1 = glow(p, vec2(a * (0.88 + 0.10 * sin(time * 0.23 - s)), 0.12 + 0.12 * sin(time * 0.31)), 0.62);
	float g2 = glow(p, vec2(a * (0.08 + 0.12 * sin(time * 0.19 + s)), 0.85 + 0.10 * cos(time * 0.27)), 0.66);
	float g3 = glow(p, vec2(a * (0.50 + 0.30 * sin(time * 0.13 - s * 1.6)), 0.45 + 0.2 * sin(time * 0.17)), 0.45);
	col += glow_col * (g1 + g2 * 0.8) + top * g3 * 0.45;
	if (pattern == 0) {
		// Three silky sheets, each with one crisp edge and one soft one.
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float x = p.x * (1.5 + k * 0.45) + s * (2.0 + k * 1.4);
			float y = 0.62 + k * 0.10 + 0.085 * sin(x + time * (0.35 + k * 0.09)) + 0.04 * sin(x * 2.3 - time * 0.42 + k * 2.0);
			float d = p.y - y;
			float sheet = smoothstep(0.0, 0.004, d) * exp(-d * (9.0 - k));
			col += sheet_col * sheet * (0.30 + 0.25 * energy);
		}
	} else if (pattern == 1) {
		// One wide ribbon of light, folding over itself across the middle.
		float x = p.x * 1.25 + s * 1.6;
		for (int i = 0; i < 7; i++) {
			float k = float(i) / 6.0 - 0.5;
			float y = 0.56 + 0.10 * sin(x + time * 0.30) + k * 0.15 * sin(x * 0.9 - time * 0.23 + 1.0) + 0.035 * sin(x * 2.1 + time * 0.45 + k * 5.0);
			float d = abs(p.y - y);
			col += sheet_col * (0.0016 / (d + 0.0022) * 0.42 + exp(-d * 24.0) * 0.10) * (0.9 + 0.7 * energy);
		}
	} else if (pattern == 2) {
		// Big soft rings turning out from one corner.
		vec2 c = vec2(a * (0.80 + 0.03 * sin(time * 0.2)) - s * 0.35, 0.40 + 0.03 * cos(time * 0.17));
		float r = length(p - c);
		float ang = atan(p.y - c.y, p.x - c.x);
		for (int i = 0; i < 5; i++) {
			float k = float(i);
			float rr = 0.20 + k * 0.17 + 0.012 * sin(time * 0.5 + k);
			float arc = 0.5 + 0.5 * sin(ang * (1.0 + k) + time * (0.22 + 0.05 * k) * (mod(k, 2.0) < 1.0 ? 1.0 : -1.0));
			float d = r - rr;
			col += sheet_col * (smoothstep(0.0, 0.004, d) * exp(-d * 13.0) * (0.12 + 0.34 * arc)) * (1.0 + energy);
		}
	} else if (pattern == 3) {
		// Out of focus lights at three depths.
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float size = 3.2 + k * 1.7;
			vec2 q = p * size + vec2(s * (3.0 + k * 2.0) + time * 0.03 * (k + 1.0), time * (0.05 + 0.02 * k) + k * 7.0);
			vec2 cell = floor(q);
			vec2 f = fract(q) - 0.5;
			float h = hash(cell + k * 31.0);
			vec2 off = (vec2(hash(cell + 3.1), hash(cell + 9.7)) - 0.5) * 0.44;
			float rad = 0.10 + 0.16 * h;
			float d = length(f - off);
			float disc = smoothstep(rad, rad - 0.03, d) * (0.65 + 0.7 * smoothstep(rad - 0.06, rad, d));
			col += mix(sheet_col, glow_col * 1.4, h) * disc * step(0.45, h) * (0.32 + 0.16 * sin(time * 0.7 + h * 40.0));
		}
	} else {
		// A lit floor running to the horizon.
		float hz = 0.56;
		float d = UV.y - hz;
		col += sheet_col * exp(-abs(d) * 16.0) * 0.8;
		if (d > 0.0) {
			float z = 0.16 / d;
			vec2 g = vec2((UV.x - 0.5) * aspect * z * 2.4 + s * 5.0, z * 2.0 + time * 0.35);
			vec2 w = fwidth(g) * 1.4;
			vec2 l = smoothstep(w, vec2(0.0), abs(fract(g + 0.5) - 0.5));
			col += sheet_col * max(l.x, l.y) * smoothstep(0.0, 0.16, d) * (0.75 + 0.6 * energy);
		}
	}
	// A little noise hides colour banding.
	col += (hash(FRAGCOORD.xy) - 0.5) / 160.0;
	COLOR = vec4(col, 1.0);
}
