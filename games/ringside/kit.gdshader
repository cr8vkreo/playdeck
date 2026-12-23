shader_type spatial;
// Everything a fighter wears, and the machine. Colours are per vertex; the
// sheet says where trim and accent go: red trim, green accent, blue openness.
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
uniform sampler2D sheet : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform float drawn = 1.0;   // 0 for hair and hats, which have no sheet
varying vec3 first;
varying vec3 trim;
varying vec3 accent;
varying float open;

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
	first = COLOR.a > 0.95 ? tan_(COLOR.rgb) : lin(COLOR.rgb);
	kind = COLOR.a;
	trim = lin(CUSTOM0.rgb);
	open = CUSTOM0.a;
	accent = lin(CUSTOM1.rgb);
	here = CUSTOM2.xyz;
	lie = CUSTOM3;
}

// What wet skin and leather reflect: the lamp rig overhead, the glow of the
// hall and the canvas. Painted, since nothing here is mirrored for real.
vec3 rig_light(vec3 r, float blur) {
	vec2 p = r.xz / max(r.y, 0.08);
	vec2 q = abs(fract(p * vec2(0.55, 0.85) + vec2(0.5, 0.25)) - 0.5);
	float lamps = smoothstep(0.24 + blur, 0.20 - blur, q.x) * smoothstep(0.17 + blur, 0.13 - blur, q.y) * smoothstep(0.22, 0.60, r.y) * smoothstep(4.0, 1.5, length(p));
	return vec3(1.0, 0.95, 0.86) * lamps * mix(1.5, 0.75, clamp(blur * 4.0, 0.0, 1.0)) + vec3(0.20, 0.15, 0.13) * smoothstep(-0.10, 0.10, r.y) * smoothstep(0.55, 0.15, r.y) + vec3(0.035, 0.045, 0.065) * smoothstep(0.0, -0.4, r.y);
}

void fragment() {
	vec3 along = turned(lie.xyz, dFdx(here), dFdy(here), dFdx(VERTEX), dFdy(VERTEX));
	along -= NORMAL * dot(along, NORMAL);
	if (dot(along, along) > 0.01) {
		TANGENT = normalize(along);
		BINORMAL = cross(NORMAL, TANGENT) * sign(lie.w);
	}
	bool skin = kind > 0.95;
	bool metal = kind > 0.81 && !skin;
	bool ice = kind > 0.89 && !skin;   // cut stones
	bool glow = kind > 0.14 && kind <= 0.18;   // neon: only the colour itself, not the trim
	bool satin = kind > 0.71 && kind <= 0.81;
	bool cotton = kind > 0.62 && kind <= 0.71;
	bool leather = kind > 0.38 && kind <= 0.62;
	bool hair = kind > 0.18 && kind <= 0.38;
	bool lamp = kind > 0.06 && kind <= 0.18;
	vec3 m = drawn > 0.5 ? texture(sheet, UV).rgb : vec3(0.0, 0.0, texture(relief, UV2).b);
	vec3 c = mix(mix(first, trim, smoothstep(0.3, 0.7, m.r)), accent, smoothstep(0.3, 0.7, m.g));
	float ao = m.b * open;
	flesh = skin ? 1.0 : 0.0;
	rim = skin ? 0.3 : cotton || hair ? 0.12 : 0.35;
	NORMAL_MAP = vec3(texture(relief, UV2).rg, 1.0);
	NORMAL_MAP_DEPTH = hair ? 0.8 : 1.0;
	ROUGHNESS = skin ? 0.54 : metal ? 0.30 : satin ? 0.40 : cotton ? 0.88 : leather ? 0.24 : hair ? 0.62 : 0.5;
	SPECULAR = skin ? 0.32 : metal ? 0.8 : satin ? 0.5 : cotton ? 0.12 : leather ? 0.75 : hair ? 0.45 : 0.4;
	if (detail > 0.5 && !lamp) {
		vec3 g = around(here, leather ? 4.5 : skin ? 3.2 : 7.0);
		c *= cotton ? 0.82 + 0.30 * g.g : hair ? 0.72 + 0.5 * g.b : metal ? 0.80 + 0.32 * g.b : 0.90 + 0.18 * g.g;
		if (metal) ROUGHNESS = 0.24 + 0.25 * g.g;
		if (piece_of > 0.5) {
			float s = abs(here.z);
			float burn = marks.x * smoothstep(0.075, 0.02, length(here - vec3(0.10, 0.0, -0.06))) + marks.y * smoothstep(0.075, 0.02, length(here - vec3(0.10, 0.0, 0.06)));
			c = mix(c, vec3(0.012), clamp(burn * (0.5 + g.r), 0.0, 0.94));
		}
	}
	c *= mix(0.42, 1.0, ao);
	AO = ao;
	if (metal) {
		// Nothing to reflect in the ring, so the lights and the floor are painted on.
		vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		c *= 0.46 + 0.62 * smoothstep(-0.5, 0.9, up.y) + smoothstep(0.12, 0.0, abs(up.y - 0.42)) * 0.35;
		METALLIC = 0.25;
	}
	if (ice) {
		// Small flat faces, each of which catches the light at its own moment.
		vec3 cell = floor(here * 130.0);
		vec3 lean_to = fract(sin(vec3(dot(cell, vec3(12.99, 78.23, 37.72)), dot(cell, vec3(39.35, 11.14, 83.16)), dot(cell, vec3(73.16, 52.24, 9.15)))) * 43758.5) - 0.5;
		vec3 facet = normalize(NORMAL + lean_to * 0.9);
		vec3 off = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, facet), 0.0)).xyz;
		METALLIC = 0.0;
		c = first * (0.62 + 0.34 * facet.y) * mix(0.55, 1.0, ao);
		EMISSION += first * 0.10 * ao + vec3(0.85, 0.95, 1.0) * (0.25 * rig_light(off, 0.05) + smoothstep(0.93, 1.0, abs(sin(dot(off, vec3(9.0, 7.0, 11.0)) + lean_to.x * 20.0))) * 0.8) * ao;
		ROUGHNESS = 0.16;
	}
	if (glow) {
		float worn = 1.0 - max(smoothstep(0.3, 0.7, m.r), smoothstep(0.3, 0.7, m.g));
		EMISSION = first * worn * (0.95 + 1.1 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0)) * mix(0.6, 1.0, ao);
		c *= mix(1.0, 0.3, worn);
		ROUGHNESS = 0.45;
	} else if (lamp) {
		EMISSION = first * 1.3;
		c = vec3(0.0);
		SPECULAR = 0.0;
	}
	if ((leather || satin) && drawn > 0.5) {
		vec3 lean = NORMAL_MAP;
		if (leather && detail > 0.5) {
			vec3 fine_ = texture(pores, UV2 * 20.0).rgb;
			lean.rg += (fine_.rg - 0.5) * 0.20;
			ROUGHNESS += (0.5 - fine_.b) * 0.16;
			NORMAL_MAP = lean;
		}
		vec3 leaning = normalize(NORMAL + TANGENT * (lean.x * 2.0 - 1.0) + BINORMAL * (lean.y * 2.0 - 1.0));
		vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, leaning), 0.0)).xyz;
		float graze = pow(1.0 - clamp(dot(leaning, VIEW), 0.0, 1.0), 5.0);
		EMISSION = rig_light(seen, leather ? 0.05 : 0.14) * (leather ? 0.085 + 0.45 * graze : 0.03 + 0.18 * graze) * ao * ao;
	}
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
