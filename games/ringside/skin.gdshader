shader_type spatial;
// The body: skin, ink, painted-on tops, sweat and blood. Anatomy is sculpted in
// tools/sculpt and baked into relief; UV finds this build's cell of it.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float detail = 1.0;
// For one fighter, set by model.gd: wet with sweat, bloodied, which piece this
// is (1 a machine's head), and swelling left, right, a cut, a nosebleed.
instance uniform float sweat_on = 0.12;
instance uniform float gore = 0.0;
instance uniform float piece_of = 0.0;
instance uniform vec4 marks = vec4(0.0);
varying vec3 here;
varying flat float kind;
varying float flesh;
varying float rim;
vec3 lin(vec3 c) { return pow(c, vec3(1.85)); }
vec3 tan_(vec3 c) { return pow(c, vec3(1.55)); }   // skin, a touch lighter
vec3 around(vec3 p, float scale) {
	return (texture(grain, p.zy * scale).rgb + texture(grain, p.xz * scale).rgb + texture(grain, p.xy * scale).rgb) / 3.0;
}
uniform sampler2D relief : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D inks : hint_default_black, filter_linear_mipmap_anisotropic;
varying vec3 first;
varying vec3 top;
varying float top_kind;
varying vec3 ink;
varying float front;

void vertex() {
	first = COLOR.a > 0.9 ? tan_(COLOR.rgb) : lin(COLOR.rgb);
	kind = COLOR.a;
	top = lin(CUSTOM0.rgb);
	top_kind = CUSTOM0.a;
	ink = CUSTOM1.rgb;
	front = CUSTOM1.a;
	here = CUSTOM2.xyz;
}

// How far inside a painted top a spot of skin lies, in metres: `what` 0.3 a tank
// top, 0.6 a sports top, 1 a long tight shirt. The same in both skin shaders, so
// a strap runs on over the seam between the body and the neck.
float garment(float what, vec3 p) {
	if (what < 0.1) return -1.0;
	float side = abs(p.z);
	if (what > 0.8) return min(p.y - 0.80, length(vec3(p.x - 0.022, (p.y - 1.482) * 0.95, p.z)) - 0.112);
	bool sport = what > 0.4;
	float inner = sport ? 0.084 : 0.088;
	float deep = p.x < 0.0 ? (sport ? 0.045 : 0.060) : (sport ? 0.105 : 0.095);
	float up = p.y - 1.405;
	float neck = up > 0.0 ? side - inner : (length(vec2(side / inner, up / deep)) - 1.0) * inner;
	float hole = mix(sport ? 0.124 : 0.132, 0.215, smoothstep(1.335, 1.175, p.y));
	return min(min(neck, hole - side), p.y - (sport ? 1.128 : 0.80));
}

// One drop per square, some of them with a short run below.
float drops(vec2 p, float share) {
	vec2 cell = floor(p);
	vec3 h = fract(sin(vec3(dot(cell, vec2(12.99, 78.23)), dot(cell, vec2(39.35, 11.14)), dot(cell, vec2(73.16, 52.24)))) * 43758.5);
	vec2 d = fract(p) - 0.35 - 0.3 * h.xy;
	float r = 0.10 + 0.17 * h.y;
	float run = smoothstep(r * 0.45, r * 0.25, abs(d.x)) * step(d.y, 0.0) * smoothstep(-0.45, -0.35, d.y) * step(0.7, h.x);
	return step(h.z, share) * max(smoothstep(r, r * 0.75, length(d)), run);
}

void fragment() {
	vec3 r = texture(relief, UV).rgb;
	float ao = r.b;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.25;
	float cover = garment(top_kind, here);
	float soft = max(fwidth(cover) * 0.75, 0.0006);
	float dressed = smoothstep(-soft, soft, cover);
	float tattoo = dot(texture(inks, UV2).rgb, ink);
	vec3 g = detail > 0.5 ? around(here, 3.2) : vec3(0.5);
	bool cotton = kind < 0.9;
	vec3 c = first * (0.92 + 0.16 * g.g);
	// The creases hold warmer, deeper colour: painted muscle.
	c *= mix(vec3(0.46, 0.33, 0.31), vec3(1.0), smoothstep(0.25, 0.92, ao));
	c = mix(c, c * vec3(0.17, 0.20, 0.25), clamp(tattoo, 0.0, 1.0) * 0.86);
	float wet = clamp(sweat_on, 0.0, 1.0);
	float sweat = smoothstep(0.62 - 0.34 * wet, 0.80 - 0.18 * wet, g.r) * (0.45 + 0.55 * wet);
	ROUGHNESS = mix(0.54, 0.32, sweat);
	SPECULAR = 0.32 + 0.26 * sweat;
	flesh = 1.0;
	rim = 0.32;
	// Ribs that keep getting hit turn red.
	float sore = here.z > 0.0 ? marks.y : marks.x;
	if (sore > 0.2) {
		float spot = smoothstep(0.115, 0.03, length((vec3(here.x, here.y, abs(here.z)) - vec3(0.085, 1.165, 0.115)) * vec3(0.8, 0.85, 1.0)));
		c = mix(c, c * vec3(0.80, 0.30, 0.30), spot * smoothstep(0.2, 1.2, sore) * (0.55 + 0.6 * g.g));
	}
	if (gore > 0.35 && detail > 0.5 && front > 0.01) {
		// Spots and a few runs, never a sheet.
		float amount = smoothstep(0.35, 1.0, gore);
		float mark = max(drops(here.zy * 26.0, amount * 0.62), drops(here.zy * 58.0 + 7.0, amount * 0.5)) * smoothstep(0.15, 0.6, front);
		c = mix(c, vec3(0.26, 0.006, 0.008), mark * 0.92);
		ROUGHNESS = mix(ROUGHNESS, 0.16, mark);
	}
	if (cotton) dressed = 0.0;
	if (dressed > 0.0 || cotton) {
		float w = cotton ? 1.0 : dressed;
		vec3 cloth = (cotton ? first : top) * (0.84 + 0.30 * g.g) * mix(0.5, 1.0, smoothstep(0.2, 0.9, ao));
		c = mix(c, cloth, w);
		// A stitched edge.
		c *= 1.0 - 0.38 * (cotton ? 0.0 : smoothstep(0.0016 + soft, 0.0, abs(cover - 0.0045)));
		ROUGHNESS = mix(ROUGHNESS, 0.74, w);
		SPECULAR = mix(SPECULAR, 0.22, w);
		flesh = 1.0 - w;
		rim = mix(rim, 0.16, w);
	}
	AO = ao;
	ALBEDO = c;
}

// Bold shapes with soft shoulders: light wraps a little, skin comes out warmer
// just past the edge of the shadow, and lamps behind draw a bright rim.
void light() {
	float n = dot(NORMAL, LIGHT);
	float lit = max(n, 0.0);
	float wrap = clamp((n + 0.30) / 1.30, 0.0, 1.0);
	wrap *= wrap;
	vec3 tone = mix(vec3(mix(lit, wrap, 0.35)), vec3(wrap, mix(lit, wrap, 0.45), mix(lit, wrap, 0.25)), flesh);
	vec3 lamp = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.33))), 0.42 * flesh);
	float edge = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0) * lit * rim;
	DIFFUSE_LIGHT += (tone * lamp + edge * LIGHT_COLOR) * ATTENUATION / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.03);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float f0 = 0.08 * SPECULAR_AMOUNT;
	float fresnel = f0 + (1.0 - f0) * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
	SPECULAR_LIGHT += ((a * a / (PI * d * d)) * fresnel * lit * 0.32 + edge * 0.08) * ATTENUATION * LIGHT_COLOR;
}
