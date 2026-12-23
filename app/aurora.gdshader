shader_type canvas_item;
// The launcher's moving blue background. Glows drift on their own and slide
// with the home screen's scroll position, so the whole room moves with you.
uniform float time = 0.0;
uniform float scroll = 0.0;
uniform float energy = 0.0;
uniform float aspect = 1.6;

float glow(vec2 p, vec2 c, float r) {
	vec2 d = p - c;
	return exp(-dot(d, d) / (r * r));
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float s = scroll * 0.09;
	vec3 col = mix(vec3(0.0, 0.20, 0.60), vec3(0.0, 0.11, 0.42), UV.y);
	float a = aspect;
	float g1 = glow(p, vec2(a * (0.88 + 0.10 * sin(time * 0.23 - s)), 0.12 + 0.12 * sin(time * 0.31)), 0.62);
	float g2 = glow(p, vec2(a * (0.08 + 0.12 * sin(time * 0.19 + s)), 0.85 + 0.10 * cos(time * 0.27)), 0.66);
	float g3 = glow(p, vec2(a * (0.50 + 0.30 * sin(time * 0.13 - s * 1.6)), 0.45 + 0.2 * sin(time * 0.17)), 0.45);
	col += vec3(0.06, 0.42, 0.52) * g1;
	col += vec3(0.05, 0.33, 0.50) * g2;
	col += vec3(0.0, 0.10, 0.28) * g3;
	// Three silky sheets, each with one crisp edge and one soft one.
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float x = p.x * (1.5 + k * 0.45) + s * (2.0 + k * 1.4);
		float y = 0.62 + k * 0.10 + 0.085 * sin(x + time * (0.35 + k * 0.09)) + 0.04 * sin(x * 2.3 - time * 0.42 + k * 2.0);
		float d = p.y - y;
		float sheet = smoothstep(0.0, 0.004, d) * exp(-d * (9.0 - k));
		col += vec3(0.10, 0.36, 0.55) * sheet * (0.30 + 0.25 * energy);
	}
	// A little noise hides colour banding.
	float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	col += (n - 0.5) / 160.0;
	COLOR = vec4(col, 1.0);
}
