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
uniform sampler2D pores : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D inks : hint_default_black, filter_linear_mipmap_anisotropic;
varying vec3 first;
varying vec3 top;
varying float top_kind;
varying vec3 ink;
varying float front;

// Which way the relief lies. The compatibility renderer loses the tangents of
// everything that bends on bones, so they come along as they were at rest and
// are turned here just like this spot of the surface was.
varying vec4 lie;
vec3 turned(vec3 way, vec3 rest_x, vec3 rest_y, vec3 now_x, vec3 now_y) {
	vec3 a = normalize(rest_x), c = normalize(cross(rest_x, rest_y)), b = cross(c, a);
	vec3 p = normalize(now_x), r = normalize(cross(now_x, now_y)), q = cross(r, p);
	return p * dot(a, way) + q * dot(b, way) + r * dot(c, way);
}

void vertex() {
	first = COLOR.a > 0.9 ? tan_(COLOR.rgb) : lin(COLOR.rgb);
	kind = COLOR.a;
	top = lin(CUSTOM0.rgb);
	top_kind = CUSTOM0.a;
	ink = CUSTOM1.rgb;
	front = CUSTOM1.a;
	here = CUSTOM2.xyz;
	lie = CUSTOM3;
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

// What wet skin and leather reflect: the lamp rig overhead, the glow of the
// hall and the canvas. Painted, since nothing here is mirrored for real.
vec3 rig_light(vec3 r, float blur) {
	vec2 p = r.xz / max(r.y, 0.08);
	vec2 q = abs(fract(p * vec2(0.55, 0.85) + vec2(0.5, 0.25)) - 0.5);
	float lamps = smoothstep(0.24 + blur, 0.20 - blur, q.x) * smoothstep(0.17 + blur, 0.13 - blur, q.y) * smoothstep(0.22, 0.60, r.y) * smoothstep(4.0, 1.5, length(p));
	return vec3(1.0, 0.95, 0.86) * lamps * mix(1.5, 0.75, clamp(blur * 4.0, 0.0, 1.0)) + vec3(0.20, 0.15, 0.13) * smoothstep(-0.10, 0.10, r.y) * smoothstep(0.55, 0.15, r.y) + vec3(0.035, 0.045, 0.065) * smoothstep(0.0, -0.4, r.y);
}
// Living skin is uneven: blood shows in patches, and no tone is one flat colour.
vec3 alive(vec3 c, float patches, float fine_) {
	float grey = dot(c, vec3(0.30, 0.59, 0.11));
	c = mix(vec3(grey), c, 0.93);
	c *= mix(vec3(1.05, 0.955, 0.93), vec3(0.955, 1.01, 1.0), smoothstep(0.35, 0.65, patches));
	return c * (0.88 + 0.24 * fine_);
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
	vec3 along = turned(lie.xyz, dFdx(here), dFdy(here), dFdx(VERTEX), dFdy(VERTEX));
	along -= NORMAL * dot(along, NORMAL);
	if (dot(along, along) > 0.01) {
		TANGENT = normalize(along);
		BINORMAL = cross(NORMAL, TANGENT) * sign(lie.w);
	}
	vec3 r = texture(relief, UV).rgb;
	float ao = r.b;
	vec3 pore = detail > 0.5 ? texture(pores, UV * vec2(88.0, 66.0)).rgb : vec3(0.5);
	vec2 bare_lean = r.rg;
	NORMAL_MAP_DEPTH = 1.25;
	float cover = garment(top_kind, here);
	float soft = max(fwidth(cover) * 0.75, 0.0006);
	float dressed = smoothstep(-soft, soft, cover);
	float tattoo = dot(texture(inks, UV2).rgb, ink);
	vec3 g = detail > 0.5 ? around(here, 3.2) : vec3(0.5);
	bool cotton = kind < 0.9;
	vec3 c = cotton ? first * (0.92 + 0.16 * g.g) : alive(first, detail > 0.5 ? texture(grain, here.xy * 0.9 + here.z * 0.6).b : 0.5, pore.b);
	// The creases hold warmer, deeper colour: painted muscle.
	c *= mix(vec3(0.46, 0.33, 0.31), vec3(1.0), smoothstep(0.25, 0.92, ao));
	c = mix(c, c * vec3(0.17, 0.20, 0.25), clamp(tattoo, 0.0, 1.0) * 0.86);
	float wet = clamp(sweat_on, 0.0, 1.0);
	float sweat = smoothstep(0.62 - 0.34 * wet, 0.80 - 0.18 * wet, g.r) * (0.45 + 0.55 * wet);
	ROUGHNESS = mix(0.56, 0.30, sweat) + (0.5 - pore.b) * 0.22;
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
		pore.rg = mix(pore.rg, vec2(0.5), w);
		rim = mix(rim, 0.16, w);
	}
	NORMAL_MAP = vec3(bare_lean + (pore.rg - 0.5) * 0.34, 1.0);
	vec3 leaning = normalize(NORMAL * 1.0 + TANGENT * (NORMAL_MAP.x * 2.0 - 1.0) * 1.2 + BINORMAL * (NORMAL_MAP.y * 2.0 - 1.0) * 1.2);
	vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, leaning), 0.0)).xyz;
	float graze = pow(1.0 - clamp(dot(leaning, VIEW), 0.0, 1.0), 5.0);
	EMISSION = rig_light(seen, 0.12) * (0.045 + 0.34 * graze) * flesh * (0.40 + 1.9 * sweat) * ao * ao;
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
	// Skin shines twice: a tight glint off the sweat and a broad sheen under it.
	float a2 = min(a * 2.6, 0.9);
	float d2 = nh * nh * (a2 * a2 - 1.0) + 1.0;
	float f0 = 0.08 * SPECULAR_AMOUNT;
	float fresnel = f0 + (1.0 - f0) * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
	SPECULAR_LIGHT += (mix(a * a / (PI * d * d), 0.55 * a * a / (PI * d * d) + 0.45 * a2 * a2 / (PI * d2 * d2), flesh) * fresnel * lit * 0.34 + edge * 0.08) * ATTENUATION * LIGHT_COLOR;
}
