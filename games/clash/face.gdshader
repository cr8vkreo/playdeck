shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
// Eyes, brows and mouth, drawn on a sheet over the front of the head.
uniform vec3 iris : source_color = vec3(0.2, 0.5, 0.9);
uniform vec3 hair : source_color = vec3(0.1, 0.06, 0.08);
uniform vec3 lip : source_color = vec3(0.5, 0.16, 0.18);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 eye = vec4(0.225, 0.40, 0.095, 0.120);   // how far out, how low, half width, half height
uniform vec4 brow = vec4(0.225, 0.235, 0.115, 0.026); // the same, and how thick
uniform vec3 mouth = vec3(0.735, 0.095, 0.016);       // how low, half width, how thick
uniform float lash = 0.5;
uniform float tilt = 0.0;      // of the eyes
uniform float sharp = 0.0;     // 1: the lid cuts the eye low and at a slant
uniform float blink = 0.0;     // 1: shut
uniform float squint = 0.0;
uniform float mad = 0.0;       // brows: 1 angry, -1 worried
uniform float lift = 0.0;      // brows up
uniform float open = 0.0;      // the mouth
uniform float smile = 0.2;
uniform vec2 look = vec2(0.0);
uniform float blush = 0.0;
uniform float shade = 0.0;
float egg(vec2 p, vec2 r) { float k = length(p / r); return (k - 1.0) * min(r.x, r.y); }
void put(inout vec4 to, vec3 c, float a) { a = clamp(a, 0.0, 1.0); to.rgb = mix(to.rgb, c, a / max(0.0001, a + to.a * (1.0 - a))); to.a = a + to.a * (1.0 - a); }
void fragment() {
	vec2 uv = vec2(UV.x - 0.5, UV.y);
	float w = max(0.004, fwidth(UV.y) * 0.8);
	vec4 o = vec4(0.0);
	float s = uv.x < 0.0 ? -1.0 : 1.0;
	vec3 dark = vec3(0.045, 0.02, 0.05);
	// Cheeks.
	put(o, vec3(0.90, 0.25, 0.25), blush * 0.5 * smoothstep(0.10, 0.0, length((vec2(uv.x * s, uv.y) - vec2(0.27, 0.60)) * vec2(0.8, 1.3))));
	// Eyes: white, iris, a light in it, and the lid.
	vec2 e = vec2(uv.x * s - eye.x, uv.y - eye.y);
	e.y += e.x * tilt;
	float shut = clamp(blink + squint * 0.45, 0.0, 1.0);
	float tall = eye.w * (1.0 - shut * 0.93);
	vec2 q = vec2(e.x, e.y - eye.w * 0.25 * shut);
	float ball = egg(q, vec2(eye.z, max(tall, 0.012)));
	float top = -tall * (1.0 - 0.80 * sharp) - e.x * 0.42 * sharp;
	ball = max(ball, (top - q.y) * 0.92);
	float in_ = 1.0 - smoothstep(-w, w, ball);
	put(o, dark, 1.0 - smoothstep(-w, w, ball - 0.010));
	if (shut < 0.9) {
		put(o, mix(vec3(0.93, 0.95, 1.0), vec3(0.55, 0.55, 0.75), smoothstep(-tall * 0.2, -tall, q.y)), in_);
		vec2 g = vec2(e.x + 0.012 - look.x * s * 0.045, e.y - look.y * 0.04);
		float ir = egg(g, vec2(eye.z * mix(0.66, 0.54, sharp), eye.w * 0.80));
		put(o, mix(iris * 0.45, iris * 1.25, smoothstep(-0.05, 0.08, g.y)), in_ * (1.0 - smoothstep(-w, w, ir)));
		put(o, dark, in_ * (1.0 - smoothstep(-w, w, egg(g, vec2(eye.z * mix(0.33, 0.24, sharp), eye.w * 0.44)))));
		put(o, vec3(1.0), in_ * (1.0 - smoothstep(-w, w, length(vec2(g.x * s + 0.020, g.y + eye.w * 0.36) * vec2(1.0, 0.8)) - eye.z * 0.20)));
		put(o, vec3(0.9, 0.95, 1.0), 0.7 * in_ * (1.0 - smoothstep(-w, w, length(vec2(g.x * s - 0.022, g.y - eye.w * 0.40)) - eye.z * 0.10)));
	}
	// The upper lid, thicker on the outside.
	float arc = abs(ball) - (0.007 + 0.011 * sharp + 0.020 * lash * smoothstep(-eye.z, eye.z * 1.1, e.x));
	put(o, dark, (1.0 - smoothstep(-w, w, arc)) * smoothstep(0.02, -0.02, q.y - tall * 0.1));
	// A flick at the outer corner.
	vec2 fl = vec2(e.x - eye.z * 0.92, q.y - top + 0.012 + (e.x - eye.z * 0.92) * 0.55);
	put(o, dark, sharp * (1.0 - smoothstep(-w, w, egg(fl, vec2(eye.z * 0.34, 0.012 + 0.010 * lash)))));
	// Brows.
	vec2 b = vec2(uv.x * s - brow.x, uv.y - brow.y + lift * 0.045);
	b.y += b.x * (mad * 0.55 + tilt) - abs(mad) * 0.012 * sign(mad) + b.x * b.x * 2.6;
	float br = egg(b, vec2(brow.z, brow.w * mix(1.25, 0.65, smoothstep(-brow.z, brow.z, b.x))));
	put(o, hair * 0.75, 1.0 - smoothstep(-w, w, br));
	// Mouth: a line that opens.
	vec2 m = vec2(uv.x, uv.y - mouth.x);
	m.y += smile * (m.x * m.x) * 7.0 - smile * 0.018;
	float half_ = mouth.y * (1.0 - open * 0.18);
	float gap = egg(m - vec2(0.0, open * 0.045), vec2(half_, mouth.z + open * 0.105));
	put(o, dark, 1.0 - smoothstep(-w, w, gap - 0.006));
	if (open > 0.08) {
		put(o, lip * 0.8, 1.0 - smoothstep(-w, w, gap + 0.004));
		put(o, vec3(0.80, 0.30, 0.32), (1.0 - smoothstep(-w, w, gap + 0.006)) * (1.0 - smoothstep(-w, w, egg(m - vec2(0.0, 0.045 + open * 0.11), vec2(half_ * 0.7, 0.05)))));
		put(o, vec3(0.97), (1.0 - smoothstep(-w, w, gap + 0.006)) * smoothstep(w, -w, m.y + open * 0.030 - 0.004));
	}
	ALBEDO = mix(o.rgb * mix(1.0, 0.72, shade), flash.rgb, flash.a);
	ALPHA = o.a;
}
