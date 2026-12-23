shader_type spatial;
render_mode unshaded;
// Stages. Colour in the corners, light of its own in their alpha.
uniform vec3 sun = vec3(-0.5, 0.7, 0.5);
uniform vec3 edge : source_color = vec3(0.6, 0.8, 1.0);
uniform vec3 shade : source_color = vec3(0.6, 0.55, 0.8);
uniform vec3 air : source_color = vec3(0.1, 0.05, 0.2);
uniform int kind = 0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p; varying vec3 n;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 w = normalize(n);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float far = clamp((-60.0 - p.z) / 620.0, 0.0, 1.0);
	float g = texture(grain, p.xz * 0.011 + p.y * 0.006).r - 0.5;
	bool floor_ = w.y > 0.9 && p.z > -30.0 && p.y > -1.0;
	if (kind == 0 && floor_) {
		// Six-sided plates, and light that runs from the middle outwards.
		vec2 q = p.xz / 7.0;
		vec2 r = vec2(1.0, 1.7320508);
		vec2 a = mod(q, r) - r * 0.5, b = mod(q - r * 0.5, r) - r * 0.5;
		vec2 h = dot(a, a) < dot(b, b) ? a : b;
		float side = 0.5 - max(abs(h.x), dot(abs(h), vec2(0.5, 0.8660254)));
		float wide = fwidth(q.x) * 1.0 + 0.012;
		float gap = 1.0 - smoothstep(wide * 0.6, wide * 1.6, side);
		float id = fract(sin(dot(floor((q - h) * 4.0 + 0.5), vec2(12.9, 78.2))) * 43758.5);
		c *= 0.80 + 0.35 * id;
		float wave = smoothstep(0.80, 1.0, sin(length(p.xz) * 0.085 - TIME * 1.5));
		c = mix(c, vec3(0.06, 0.50, 0.85) * (0.35 + 0.9 * wave), gap);
		float mid = abs(length(p.xz * vec2(1.0, 1.9)) - 15.0);
		c = mix(c, vec3(0.25, 0.80, 1.0), 1.0 - smoothstep(0.25, 0.25 + fwidth(mid) * 1.5, mid));
	} else if (kind == 1 && floor_) {
		// Paving, worn unevenly.
		vec2 q = p.xz / vec2(9.0, 6.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = abs(fract(q) - 0.5);
		float id = fract(sin(dot(floor(q), vec2(12.9, 78.2))) * 43758.5);
		c *= 0.86 + 0.20 * id + g * 0.5;
		vec2 wide = fwidth(q) + 0.012;
		float gap = max(smoothstep(0.5 - wide.x * 2.0, 0.5 - wide.x, f.x), smoothstep(0.5 - wide.y * 2.0, 0.5 - wide.y, f.y));
		c = mix(c, c * vec3(0.66, 0.58, 0.58), gap);
	} else c *= 1.0 + g * (kind == 1 ? 0.55 : 0.25);
	float d = dot(w, normalize(sun));
	vec3 dark = c * shade * mix(0.60, 0.95, smoothstep(-0.6, 0.0, d));
	vec3 col = mix(dark, c, smoothstep(-0.02, 0.14, d + g * 0.25));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col += edge * rim * 0.14 * (floor_ ? 0.3 : 1.0);
	// Lamps.
	float glow = COLOR.a;
	float beat = 0.80 + 0.20 * sin(TIME * 2.4 - abs(p.x) * 0.07);
	col = mix(col, c * (0.9 + 0.7 * beat) + vec3(0.10) * beat, glow);
	// Air between here and there.
	col = mix(col, air, far * (kind == 1 ? 0.80 : 0.72) + (1.0 - far) * smoothstep(-22.0, -90.0, p.y) * (1.0 - glow) * 0.45);
	ALBEDO = col;
}
