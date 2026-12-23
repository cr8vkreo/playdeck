shader_type canvas_item;
render_mode unshaded;
// Optional looks for the fight picture, under the HUD. After the ordered dither
// and tape shaders of PSX & Horror 3D Shaders Essentials, (c) 2026 SK Circuit
// Lab, MIT licence. mode 1: big pixels, few colours. mode 2: an old tape.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform int mode = 1;
const float STEPS = 22.0;

float bayer2(vec2 p) { return fract(p.x * 0.5 + p.y * p.y * 0.75); }

vec3 old_console(vec2 uv, vec2 px) {
	vec2 cell = px * 2.6;
	vec2 at = floor(uv / cell);
	vec3 c = texture(screen_texture, (at + 0.5) * cell).rgb;
	float b = bayer2(floor(at * 0.5)) * 0.25 + bayer2(at) - 0.47;
	return floor(clamp(c + b / STEPS, 0.0, 1.0) * STEPS + 0.5) / STEPS;
}

vec3 tape(vec2 uv) {
	float band = smoothstep(0.90, 0.99, fract(uv.y - TIME * 0.09));
	uv.x = clamp(uv.x + sin(uv.y * 85.0 + TIME * 18.0) * 0.0035 * band, 0.0, 1.0);
	vec2 off = vec2(0.0016 + band * 0.002, 0.0);
	vec3 c = vec3(texture(screen_texture, uv + off).r, texture(screen_texture, uv).g, texture(screen_texture, uv - off).b);
	float grain = fract(sin(dot(uv * 320.0 + fract(TIME) * 7.0, vec2(12.9898, 78.233))) * 43758.5);
	c += (grain - 0.5) * 0.055;
	c *= 1.0 - 0.13 * step(0.5, fract(uv.y * 240.0));
	return mix(c, vec3(dot(c, vec3(0.33))), 0.18) + vec3(0.03, 0.022, 0.035) + band * 0.035;
}

void fragment() {
	COLOR = vec4(mode == 1 ? old_console(SCREEN_UV, SCREEN_PIXEL_SIZE) : tape(SCREEN_UV), 1.0);
}
