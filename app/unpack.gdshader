shader_type canvas_item;
render_mode unshaded;
// Shows a decoded picture: the three planes sit in one grey texture.
uniform sampler2D planes : filter_nearest, repeat_disable;
uniform vec2 size;

float raw(int i, int w) { return texelFetch(planes, ivec2(i % w, i / w), 0).r; }

void fragment() {
	int w = int(size.x);
	int h = int(size.y);
	ivec2 p = min(ivec2(UV * size), ivec2(w - 1, h - 1));
	int half_at = (p.y / 2) * (w / 2) + p.x / 2;
	float y = 1.1644 * (raw(p.y * w + p.x, w) - 0.0627);
	float u = raw(w * h + half_at, w) - 0.5020;
	float v = raw(w * h + w / 2 * (h / 2) + half_at, w) - 0.5020;
	COLOR = vec4(y + 1.7927 * v, y - 0.2132 * u - 0.5329 * v, y + 2.1124 * u, 1.0);
}
