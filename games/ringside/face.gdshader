shader_type spatial;
// Faces. Every head shares one grid, so beards, scalps, freckles and paint are
// pictures all of them can wear. Each choice is (column, row, channel).
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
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
uniform sampler2D sheet : hint_default_black, filter_linear_mipmap_anisotropic;
uniform vec3 skin_color;
uniform vec3 hair_color;
uniform vec3 beard_color;
uniform vec3 eye_color;
uniform vec3 mark_color;
uniform vec3 lip_color;
uniform vec3 beard = vec3(-1.0);
uniform vec3 scalp = vec3(-1.0);
uniform vec3 paint = vec3(-1.0);
uniform vec3 freckles = vec3(-1.0);
uniform float slit = 0.0;
uniform float woman = 0.0;
uniform float glam = 0.0;
uniform vec3 eye_at;
uniform vec3 top_color;
uniform float top_kind = 0.0;
varying vec2 spot;

void vertex() {
	kind = floor(COLOR.a * 8.0 + 0.5);
	here = CUSTOM2.xyz;
	spot = UV;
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
	return c * (0.92 + 0.16 * fine_);
}
float mask(vec3 which, vec2 uv) {
	if (which.x < -0.5) return 0.0;
	vec3 t = texture(sheet, (which.xy + clamp(uv, vec2(0.002, 0.004), vec2(0.998, 0.996))) * vec2(0.5, 0.25)).rgb;
	return which.z < 0.5 ? t.r : which.z < 1.5 ? t.g : t.b;
}

void fragment() {
	vec3 g = detail > 0.5 ? around(here, 3.2) : vec3(0.5);
	flesh = 1.0;
	rim = 0.3;
	ROUGHNESS = 0.50;
	SPECULAR = 0.34;
	vec3 pore = detail > 0.5 && kind < 0.5 ? texture(pores, spot * vec2(10.0, 6.0)).rgb : vec3(0.5);
	float raised = 0.0;
	vec3 c = alive(tan_(skin_color), detail > 0.5 ? texture(grain, (here.xy + vec2(0.07, 1.605)) * 0.9 + here.z * 0.6).b : 0.5, pore.b);
	if (kind < 2.5) {
		vec2 uv = kind < 0.5 ? spot : vec2(0.5, 0.0);
		vec3 basic = kind < 0.5 ? texture(sheet, clamp(uv, vec2(0.002), vec2(0.998)) * vec2(0.5, 0.25)).rgb : vec3(kind < 1.5 ? 0.8 : 0.85, 0.0, 0.0);
		float s = abs(here.z);
		// Blood sits close to the skin on cheeks, nose and ears.
		float blush = smoothstep(0.045, 0.0, length(vec2(s - 0.055, here.y + 0.035))) + smoothstep(0.03, 0.0, length(vec2(here.z, here.y + 0.045))) + (kind > 0.5 && kind < 1.5 ? 0.6 : 0.0);
		c = mix(c, c * vec3(1.10, 0.80, 0.76), clamp(blush, 0.0, 1.0) * 0.38);
		c *= mix(vec3(0.44, 0.31, 0.29), vec3(1.0), max(smoothstep(0.15, 0.92, basic.r), smoothstep(-0.135, -0.152, here.y)));
		if (kind > 1.5) {
			// Lids: a dark edge for lashes, a little shadow above.
			float edge = smoothstep(0.30 + 0.12 * glam, 0.12 + 0.10 * glam, spot.y);
			bool upper = here.y > eye_at.y;
			c = mix(c, lin(lip_color) * 0.55 + c * 0.25, upper ? glam * 0.55 : 0.0);
			c = mix(c * (upper ? 0.80 : 0.94), vec3(0.012, 0.008, 0.008), edge * (upper ? 1.0 : 0.35 + 0.35 * woman));
		}
		c = mix(c, lin(lip_color) * (0.86 + 0.3 * g.g) * (here.y > -0.0862 ? 0.80 : 1.08), smoothstep(0.2, 0.8, basic.g) * 0.86);
		ROUGHNESS = mix(ROUGHNESS, 0.32, basic.g);
		if (kind < 0.5) {
			raised = pore.b * (1.0 - basic.g * 0.7);
			ROUGHNESS += (0.5 - pore.b) * 0.22;
			c = mix(c, c * vec3(0.50, 0.36, 0.30), (freckles.x < -0.5 ? 0.0 : max(basic.b, freckles.z > 1.5 ? 0.0 : mask(freckles, uv))) * 0.85);
			float wear = mask(paint, uv);
			c = mix(c, lin(mark_color) * (0.8 + 0.3 * g.g), smoothstep(0.3, 0.7, wear) * 0.92);
			float h = mask(scalp, uv);
			float b = mask(beard, uv);
			c = mix(c, lin(hair_color) * (0.70 + 0.55 * g.b), clamp(h * 1.05, 0.0, 1.0) * 0.96);
			// Hairs, not paint: the skin shows between them, most of all at the edge.
			b = clamp(b * 1.05, 0.0, 1.0);
			b *= mix(0.72 + 0.56 * pore.b, 1.0, smoothstep(0.6, 1.0, b) * 0.55);
			c = mix(c, min(lin(beard_color) * (0.45 + 0.75 * pore.b), c * 1.1 + lin(beard_color) * 0.35), clamp(b, 0.0, 1.0) * 0.95);
			float hairy = max(h, b);
			ROUGHNESS = mix(ROUGHNESS, 0.8, hairy);
			SPECULAR = mix(SPECULAR, 0.09, hairy);
			rim *= 1.0 - 0.75 * hairy;
			flesh = 1.0 - 0.8 * hairy;
			ROUGHNESS = mix(ROUGHNESS, 0.54, smoothstep(-0.12, -0.15, here.y));
			if (top_kind > 0.1 && here.y + 1.25 * max(here.x + 0.01, 0.0) < -0.092) {
				float cover = garment(top_kind, here + vec3(0.07, 1.605, 0.0));
				float soft = max(fwidth(cover) * 0.75, 0.0006);
				float w = smoothstep(-soft, soft, cover);
				c = mix(c, lin(top_color) * (0.84 + 0.30 * g.g), w) * (1.0 - 0.38 * smoothstep(0.0016 + soft, 0.0, abs(cover - 0.0045)));
				ROUGHNESS = mix(ROUGHNESS, 0.74, w);
				SPECULAR = mix(SPECULAR, 0.22, w);
				flesh *= 1.0 - w;
			}
		}
		float wet = clamp(sweat_on, 0.0, 1.0);
		float sweat = smoothstep(0.62 - 0.34 * wet, 0.80 - 0.18 * wet, g.r) * (0.45 + 0.55 * wet);
		ROUGHNESS = mix(ROUGHNESS, 0.30, sweat * flesh);
		// Swelling under the eyes, a cut over one, and what runs down from it.
		vec3 q = vec3(here.x, here.y, s);
		float side = here.z > 0.0 ? marks.y : marks.x;
		float swell = side * smoothstep(0.050, 0.008, length((q - vec3(0.095, -0.028, 0.052)) * vec3(0.7, 1.25, 1.0)));
		c = mix(c, c * vec3(0.52, 0.22, 0.34), clamp(swell * 1.3, 0.0, 0.9));
		float open_cut = smoothstep(0.65, 0.75, side) * smoothstep(0.0052, 0.0028, abs(q.y - 0.046 + 0.35 * (q.z - 0.05))) * smoothstep(0.022, 0.016, abs(q.z - 0.052)) * step(0.05, q.x);
		c = mix(c, vec3(0.16, 0.004, 0.006), open_cut);
		float red = max(gore, marks.w * 0.35);
		if (red > 0.01 && detail > 0.5) {
			vec3 f = around(vec3(here.x, here.y * 0.22, here.z), 7.0);
			float on = smoothstep(0.045, 0.10, here.x);
			float under = smoothstep(0.020, -0.006, s - 0.008 * red) * smoothstep(-0.028, -0.045, here.y);
			float brow = smoothstep(0.017, 0.0, abs(here.z - 0.062)) * smoothstep(0.052, 0.03, here.y);
			float run = on * max(under, brow * step(0.45, red) * 0.9);
			float mark = smoothstep(1.0 - 0.92 * red, 1.12 - 0.72 * red, run * (0.55 + 0.75 * f.r));
			c = mix(c, vec3(0.25, 0.006, 0.008) * (0.7 + 0.5 * g.g), mark * 0.92);
			ROUGHNESS = mix(ROUGHNESS, 0.16, mark);
			SPECULAR = mix(SPECULAR, 0.6, mark);
		}
	} else if (kind < 3.5) {
		// The eye is drawn, not modelled: white, iris, pupil and two sparks.
		vec2 e = (spot - vec2(0.0, 0.035)) * 1.06;
		float r = length(e);
		c = vec3(0.80, 0.77, 0.73) * (1.0 - 0.35 * smoothstep(0.35, 0.95, abs(e.x))) * mix(0.42, 1.0, smoothstep(0.40, 0.10, e.y));
		c = mix(c, vec3(0.55, 0.12, 0.10), clamp(gore, 0.0, 1.0) * 0.45 * smoothstep(0.3, 0.8, r));
		vec3 iris = lin(eye_color) * (0.7 + 1.5 * smoothstep(0.10, -0.24, e.y)) * (0.85 + 0.3 * sin(atan(e.y, e.x) * 17.0) * smoothstep(0.1, 0.25, r));
		c = mix(c, iris, smoothstep(0.330, 0.305, r));
		c = mix(c, vec3(0.006), smoothstep(0.335, 0.300, r) * smoothstep(0.255, 0.300, r) * 0.8);
		c = mix(c, vec3(0.004), smoothstep(0.165, 0.140, r));
		flesh = 0.0;
		rim = 0.0;
		ROUGHNESS = 0.12;
		SPECULAR = 0.7;
		EMISSION = vec3(0.55) * smoothstep(0.075, 0.05, length(e - vec2(0.12, 0.13))) + vec3(0.18) * smoothstep(0.05, 0.03, length(e + vec2(0.11, 0.12)));
	} else if (kind < 4.5) {
		// Hairs on a strip of skin: ragged along the edges, thin at the tail.
		float along = spot.x;
		float across = abs(spot.y - 0.5) * 2.0;
		float strand = 0.5 + 0.5 * sin((along * 9.0 + (spot.y - 0.5) * mix(1.1, -1.6, smoothstep(0.05, 0.4, along))) * 23.0 + 2.0 * sin(along * 31.0));
		float hairs = smoothstep(1.0, 0.52, across + 0.34 * strand * smoothstep(0.2, 0.9, across + 0.3));
		hairs *= smoothstep(-0.02, 0.10 + 0.08 * strand, along) * smoothstep(1.02, 0.86, along + 0.08 * strand);
		vec3 bare = c * vec3(0.88, 0.80, 0.77);
		c = mix(bare, lin(hair_color) * (0.45 + 0.5 * g.b + 0.35 * strand), hairs * 0.94);
		if (slit > 0.5 && here.z > 0.0) c = mix(c, tan_(skin_color) * 0.9, smoothstep(0.030, 0.018, abs(spot.x - 0.66 - 0.05 * spot.y)));
		flesh = 1.0 - hairs;
		ROUGHNESS = mix(0.5, 0.8, hairs);
		SPECULAR = mix(0.3, 0.15, hairs);
	} else if (kind < 5.5) {
		c = vec3(0.030, 0.006, 0.006);
		flesh = 0.0;
		rim = 0.0;
		SPECULAR = 0.0;
	} else if (kind < 6.5) {
		c = vec3(0.74, 0.70, 0.60) * (0.72 + 0.28 * smoothstep(0.0, 0.3, abs(sin(here.z * 420.0))));
		flesh = 0.0;
		ROUGHNESS = 0.25;
	} else {
		c = vec3(0.42, 0.09, 0.08);
		ROUGHNESS = 0.3;
	}
	if (!FRONT_FACING && here.y > -0.125 && here.x > 0.055) {
		// Looking into an open mouth: the far side of the face, from inside.
		c = vec3(0.030, 0.006, 0.006);
		flesh = 0.0;
		rim = 0.0;
		SPECULAR = 0.0;
		EMISSION = vec3(0.0);
	}
	if (!FRONT_FACING && kind < 0.5) {
		// Skin folded under the jaw, seen from behind: a crease, not a glint.
		c *= 0.22;
		rim = 0.0;
		SPECULAR = 0.0;
	}
	if (raised > 0.0) {
		// The face has no tangents, so the pores lean on the screen instead.
		vec3 along = dFdx(VERTEX), down = dFdy(VERTEX);
		vec3 r1 = cross(down, NORMAL), r2 = cross(NORMAL, along);
		float area = dot(along, r1);
		vec3 lean = sign(area) * (dFdx(raised) * r1 + dFdy(raised) * r2) * 0.00032;
		NORMAL = normalize(max(abs(area), 1e-12) * NORMAL - lean);
	}
	if (kind < 1.5) {
		vec3 seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
		EMISSION += rig_light(seen, 0.12) * (0.040 + 0.24 * graze) * flesh * (0.40 + 1.5 * clamp(sweat_on, 0.0, 1.0) * smoothstep(0.45, 0.7, g.r)) * clamp(1.0 - 3.0 * (0.8 - c.r / max(tan_(skin_color).r, 0.02)), 0.15, 1.0);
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
	// Skin shines twice: a tight glint off the sweat and a broad sheen under it.
	float a2 = min(a * 2.6, 0.9);
	float d2 = nh * nh * (a2 * a2 - 1.0) + 1.0;
	float f0 = 0.08 * SPECULAR_AMOUNT;
	float fresnel = f0 + (1.0 - f0) * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
	SPECULAR_LIGHT += (mix(a * a / (PI * d * d), 0.55 * a * a / (PI * d * d) + 0.45 * a2 * a2 / (PI * d2 * d2), flesh) * fresnel * lit * 0.34 + edge * 0.08) * ATTENUATION * LIGHT_COLOR;
}
