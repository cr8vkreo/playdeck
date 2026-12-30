shader_type spatial;
// Many small pieces in one mesh and one draw call: sparks, smoke, shards, drops, embers. Moves only when "time" moves.
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix;
uniform int shape = 0;             // 0 spark, 1 smoke, 2 shard, 3 drop, 4 ember
uniform float time = 0.0;          // seconds since the start
uniform float life = 0.3;
uniform float aim = 0.0;           // radians, 0 = to the right, PI/2 = up
uniform float spread = 6.283;
uniform float speed = 6.0;
uniform float drag = 4.0;
uniform float gravity = 0.0;
uniform float size = 0.05;
uniform vec2 area = vec2(0.0);
uniform float loops = 0.0;
uniform vec3 core : source_color = vec3(1.0);
uniform vec3 mid : source_color = vec3(1.0, 0.8, 0.3);
uniform vec3 edge : source_color = vec3(0.9, 0.3, 0.05);
varying float left;

vec2 way(vec3 c, float s) {
	float a = aim + (c.r - 0.5) * spread;
	return (vec2(c.b, fract(c.r * 7.7 + c.g)) * 2.0 - 1.0) * area + vec2(cos(a), sin(a)) * speed * (0.35 + 0.65 * c.g) * (1.0 - exp(-drag * s)) / drag + vec2(0.0, -gravity * 0.5 * s * s);
}
void vertex() {
	vec3 c = COLOR.rgb; float mine = life * (0.55 + 0.45 * c.b); float s = loops > 0.5 ? mod(time + c.g * 0.77, mine) : time;
	left = clamp(1.0 - s / mine, 0.0, 1.0);
	vec2 at = way(c, s); vec2 go = at - way(c, s - 0.012); float fast = length(go) / 0.012;
	vec2 x = fast > 0.01 ? normalize(go) : vec2(1, 0); float z = size * (0.5 + c.b); float len = z;
	if (shape == 1) { x = vec2(1, 0); z *= 0.5 + sqrt(1.0 - left); len = z; }
	else if (shape == 2) { float q = s * 14.0 * (c.r - 0.5) + c.b * 6.0; x = vec2(cos(q), sin(q)); }
	else { z *= left; len = shape == 4 ? z : z + min(fast * 0.045, 0.6) * left; }
	VERTEX = vec3(at + x * UV.x * len + vec2(-x.y, x.x) * UV.y * z, (c.b - 0.5) * 0.3);
}
void fragment() {
	vec2 p = UV;
	if (left <= 0.0) discard;
	if (shape == 1) {
		float r = length(p); if (r > 0.95 || length(p - vec2(0.5, 0.55)) < (1.0 - left) * 1.5) discard;
		ALBEDO = r > 0.84 ? vec3(0.05, 0.04, 0.08) : (length(p - vec2(-0.22, 0.28)) < 0.55 ? core : (length(p - vec2(-0.1, 0.12)) < 0.72 ? mid : edge));
	} else {
		float v = shape == 2 ? 0.8 - max(abs(p.y), abs(p.x) * 0.9 + p.y * 0.5) : (shape == 3 ? 0.9 - length(p) : 1.0 - abs(p.x) - abs(p.y));
		if (v < 0.0) discard;
		ALBEDO = v < 0.32 ? edge : (v < 0.55 ? mid : core);
	}
}
