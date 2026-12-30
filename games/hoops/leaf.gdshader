shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Leaves on a card: a dozen to each, cut out without a picture. The sun comes through them.
uniform vec3 leaf : source_color = vec3(0.16, 0.20, 0.06);
uniform vec3 glow : source_color = vec3(0.6, 0.45, 0.10);
uniform float dark = 0.0;
varying float tone;
void vertex() { tone = COLOR.r; VERTEX += vec3(sin(TIME * 1.3 + VERTEX.y * 2.0), 0.0, cos(TIME * 1.1 + VERTEX.x * 1.7)) * 0.03 * COLOR.g; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec2 u = UV * 4.0; float on = 0.0; float shade = 0.0;
	for (int k = 0; k < 2; k++) { vec2 v = u + float(k) * vec2(0.5, 0.37); vec2 i = floor(v); vec2 f = fract(v) - 0.5; float h = hash(i + UV2 + float(k) * 7.0); float a = h * 6.283; f = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f; float d = 1.0 - (abs(f.x) * 1.15 + f.y * f.y * 5.5 / max(0.2, 1.0 - abs(f.x) * 1.5)) * 2.1; if (d > 0.0 && h > 0.10) { on = 1.0; shade = h; } }
	vec2 r = UV - 0.5; if (on < 0.5 || dot(r, r) > 0.25) discard;
	ALBEDO = leaf * (0.55 + 0.7 * shade) * tone * mix(1.0, 0.15, dark); BACKLIGHT = glow * tone * (1.0 - dark); ROUGHNESS = 0.75; SPECULAR = 0.2; if (!FRONT_FACING) NORMAL = -NORMAL;
}
