shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Lays a picture out as the encoder wants it (I420: brightness, then two
// colour planes at half size), four bytes in every pixel. Three times less to
// fetch from the graphics card, and nothing for the processor to convert.
uniform sampler2D shot : filter_linear, repeat_disable;
uniform vec2 size;

vec3 at(vec2 p) { return textureLod(shot, p / size, 0.0).rgb; }

float value(ivec2 b) {
	int w = int(size.x);
	int h = int(size.y);
	if (b.y < h) return dot(at(vec2(b) + 0.5), vec3(0.1826, 0.6142, 0.0620)) + 0.0627;
	int n = (b.y - h) * w + b.x;
	int plane = w / 2 * (h / 2);
	bool blue = n < plane;
	if (!blue) n -= plane;
	vec3 c = at(vec2(float(n % (w / 2)), float(n / (w / 2))) * 2.0 + 1.0);
	return dot(c, blue ? vec3(-0.1006, -0.3386, 0.4392) : vec3(0.4392, -0.3989, -0.0403)) + 0.5020;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy);
	int x = p.x * 4;
	COLOR = vec4(value(ivec2(x, p.y)), value(ivec2(x + 1, p.y)), value(ivec2(x + 2, p.y)), value(ivec2(x + 3, p.y)));
}
