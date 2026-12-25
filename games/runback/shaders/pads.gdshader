shader_type spatial;
render_mode unshaded;
// The face of the sampler: sixteen pads, one for every bar, and a small screen.
uniform vec3 tone : source_color = vec3(1.0, 0.45, 0.1);
uniform float bar = 0.0;        // how many bars have gone, 0 to 16
uniform float beat = 0.0;       // 0 on the beat, 1 just before the next
uniform float on = 1.0;
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = UV; vec3 c = vec3(0.045, 0.045, 0.052);
	if (p.y < 0.24) {
		float d = box(p - vec2(0.36, 0.125), vec2(0.28, 0.075), 0.02);
		if (d < 0.0) { float w = (p.x - 0.09) / 0.54; float h = 0.02 + 0.045 * abs(sin(w * 21.0) * sin(w * 47.0 + 2.0)); vec3 k = tone * 0.12; if (abs(p.y - 0.125) < h) k = w * 16.0 < bar ? tone : tone * 0.35; c = mix(vec3(0.02), k * 1.3, on); }
		for (int i = 0; i < 2; i++) { float e = length(p - vec2(0.75 + 0.13 * float(i), 0.125)) - 0.045; if (e < 0.0) c = vec3(0.16) + 0.10 * smoothstep(-0.02, 0.0, e); }
	} else {
		vec2 g = (p - vec2(0.06, 0.28)) / vec2(0.88, 0.67) * 4.0; vec2 i = floor(g); vec2 f = fract(g) - 0.5; float d = box(f, vec2(0.41), 0.09);
		if (d < 0.0 && g.x > 0.0 && g.x < 4.0 && g.y > 0.0 && g.y < 4.0) {
			float n = i.y * 4.0 + i.x; float lit = n < floor(bar) ? 0.55 : (n == floor(bar) ? 0.7 + 1.0 * pow(1.0 - beat, 3.0) : 0.0);
			c = mix(vec3(0.115, 0.112, 0.12), tone * (0.6 + 0.5 * smoothstep(0.0, -0.35, d)), clamp(lit * on, 0.0, 1.0)) * (1.0 + max(lit - 1.0, 0.0) * 1.2);
		}
	}
	ALBEDO = c;
}
