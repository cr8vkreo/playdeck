shader_type spatial;
render_mode unshaded, cull_disabled;
// The crowd. COLOR is the light that falls on somebody, its alpha their own
// number: when they jump, what they do with their arms, when they take a photo.
uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform sampler2D cut : hint_default_white, filter_linear_mipmap;
uniform float excite = 0.0;
uniform float flash = 0.0;
varying float pop;
varying vec2 spot;
float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }
void vertex() {
	float h = COLOR.a * 255.0;
	float own = hash(h + float(VERTEX_ID / 6));
	float beat = TIME * (0.45 + 0.5 * own) + own * 40.0;
	float mood = hash(floor(beat) + own * 91.0);
	float up = step(mood, 0.05 + 0.80 * excite);
	UV.y += up * (own < 0.62 ? 1.0 : 2.0) / 3.0;
	VERTEX.y += (0.010 + excite * (0.03 + 0.10 * own)) * abs(sin(TIME * (3.2 + 2.6 * own) + own * 6.283)) * (0.35 + 0.65 * up);
	VERTEX.x += 0.018 * sin(TIME * (0.7 + own) + own * 17.0);
	pop = step(0.9965 - 0.03 * flash, hash(own * 53.0 + floor(TIME * 9.0)));
	spot = UV * vec2(8.0, 6.0);
}
void fragment() {
	// A long lens on the ring: the seats are out of focus and stay in the dark.
	if (texture(cut, UV, 0.7).r < 0.5) discard;
	vec3 c = texture(sheet, UV, 1.7).rgb * COLOR.rgb;
	c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 0.66) * vec3(0.60, 0.59, 0.66);
	vec2 q = fract(spot) - vec2(0.5, 0.42);
	c += pop * vec3(1.0, 0.98, 0.92) * (smoothstep(0.10, 0.03, length(q)) * 2.0 + 0.10);
	ALBEDO = c;
}
