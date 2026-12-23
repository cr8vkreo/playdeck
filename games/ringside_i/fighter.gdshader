shader_type spatial;
// Fighter surfaces. Vertex colour is the base colour; its alpha says what
// the surface is: 1 skin, 0.94 a line
// drawn on it, 0.75 satin cloth, 0.68 cotton, 0.5 leather, 0.25 hair, 0 plain.
// tex/grain.jpg is sampled triplanar in the piece's own space, so the detail
// stays put on the body, and its height is turned into lighting bumps with
// screen-space derivatives (no extra texture reads, no UVs needed).
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float detail = 1.0;
// Bump depth in metres for a full-height detail.
uniform float bump = 0.0012;
// For one fighter: how wet with sweat, how bloodied, and which piece this is
// (1 the head, 0.5 the chest, 0 anything else). Set by model.gd.
instance uniform float sweat_on = 0.12;
instance uniform float gore = 0.0;
instance uniform float piece_of = 0.0;
varying float flesh;
varying float edge_light;
varying vec3 here;
varying vec3 facing;

void vertex() {
	here = VERTEX;
	facing = NORMAL;
}

vec3 triplanar(vec3 p, vec3 n, float scale) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(grain, p.zy * scale).rgb * w.x + texture(grain, p.xz * scale).rgb * w.y + texture(grain, p.xy * scale).rgb * w.z;
}

void fragment() {
	float kind = COLOR.a;
	vec3 base = COLOR.rgb;
	bool skin = kind > 0.88;
	bool metal = kind > 0.81 && !skin;
	bool lamp = kind > 0.06 && kind <= 0.18;
	bool cloth = kind > 0.62 && !skin && !metal;
	bool leather = kind > 0.38 && kind <= 0.62;
	bool hair = kind > 0.18 && kind <= 0.38;
	bool cotton = kind > 0.62 && kind < 0.71;
	flesh = kind > 0.97 ? 1.0 : 0.0;
	ROUGHNESS = skin ? 0.5 : cloth ? 0.3 : leather ? 0.24 : hair ? 0.62 : 0.4;
	SPECULAR = skin ? 0.36 : cloth ? 0.55 : leather ? 0.6 : 0.4;
	ALBEDO = base;
	if (metal) {
		// There is nothing to reflect in the ring, so paint the overhead
		// lights and the dark floor onto the plates by their direction.
		vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float sky = smoothstep(-0.5, 0.9, up.y);
		float strip = smoothstep(0.12, 0.0, abs(up.y - 0.42)) * 0.35;
		ALBEDO = base * (0.42 + 0.62 * sky + strip);
		METALLIC = 0.3;
		ROUGHNESS = 0.27;
		SPECULAR = 0.75;
	} else if (lamp) {
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = base;
	}
	if (detail > 0.5 && !lamp) {
		float scale = metal ? 5.0 : skin ? 3.2 : cloth ? 7.0 : leather ? 4.5 : 9.0;
		vec3 g = triplanar(here, normalize(facing), scale);
		float height = 0.0;
		if (metal) {
			// Scuffed, not new.
			ALBEDO *= 0.84 + 0.24 * g.b;
			ROUGHNESS = 0.22 + 0.25 * g.g;
			height = g.b * 0.12;
		} else if (skin) {
			ALBEDO = base * (0.9 + 0.18 * g.g) * (0.95 + 0.07 * g.r);
			// Break the key light into beads of sweat along the silhouette.
			float wet = clamp(sweat_on, 0.0, 1.0);
			float sweat = smoothstep(0.62 - 0.34 * wet, 0.80 - 0.18 * wet, g.r);
			ROUGHNESS = mix(0.50, 0.24, sweat * (0.45 + 0.55 * wet));
			SPECULAR = 0.40 + 0.34 * sweat;
			// Pores and creases hold a little more colour.
			ALBEDO *= mix(vec3(1.0), vec3(0.93, 0.86, 0.83), smoothstep(0.42, 0.2, g.r));
			height = g.r * (0.34 + 0.16 * sweat);
			if (gore > 0.01 && piece_of > 0.2 && kind > 0.97) {
				// Runs down from the nose, the brow and the lip, in streaks.
				vec3 f = triplanar(vec3(here.x, here.y * 0.22, here.z), normalize(facing), 7.0);
				float run = 0.0;
				if (piece_of > 0.7) {
					float front = smoothstep(0.045, 0.10, here.x);
					float under = smoothstep(0.034, -0.012, abs(here.z) - 0.012 * gore) * smoothstep(-0.028, -0.045, here.y);
					float brow = smoothstep(0.030, 0.0, abs(here.z - 0.062)) * smoothstep(0.052, 0.03, here.y);
					run = front * max(under, brow * step(0.45, gore) * 0.9);
				} else {
					run = smoothstep(0.02, 0.12, here.x) * smoothstep(0.55, 1.05, here.y) * 0.62 * smoothstep(0.35, 1.0, gore);
				}
				float mark = smoothstep(1.0 - 0.92 * gore, 1.12 - 0.72 * gore, run * (0.55 + 0.75 * f.r));
				ALBEDO = mix(ALBEDO, vec3(0.30, 0.012, 0.018) * (0.7 + 0.5 * g.g), mark * 0.93);
				ROUGHNESS = mix(ROUGHNESS, 0.16, mark);
				SPECULAR = mix(SPECULAR, 0.6, mark);
				flesh = mix(flesh, 0.3, mark);
			}
		} else if (cotton) {
			ALBEDO = base * (0.82 + 0.3 * g.g) * (0.94 + 0.12 * g.b);
			ROUGHNESS = 0.86;
			SPECULAR = 0.12;
			height = g.b * 0.7;
		} else if (cloth) {
			ALBEDO = base * (0.86 + 0.22 * g.g);
			ROUGHNESS = 0.22 + 0.22 * g.b;
			height = g.b * 0.35;
		} else if (leather) {
			ALBEDO = base * (0.92 + 0.12 * g.g);
			ROUGHNESS = 0.18 + 0.16 * g.g;
			height = g.r * 0.25;
		} else if (hair) {
			ALBEDO = base * (0.72 + 0.5 * g.b);
			height = g.b * 0.8;
		}
		// Bump from the height's screen-space slope (Mikkelsen 2010).
		height *= bump;
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 slope = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - slope);
	}
	edge_light = skin ? 0.24 : cotton ? 0.12 : cloth ? 0.40 : 0.15;
	if (skin && kind < 0.97) {
		// Lines drawn on the body: ink, without any shine.
		ALBEDO = base;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		edge_light = 0.0;
		flesh = 0.0;
	}
}

// Skin is not a wall: light goes in, and comes out warmer just past the
// edge of the shadow. Everything else is lit the plain way.
void light() {
	float n = dot(NORMAL, LIGHT);
	float lit = max(n, 0.0);
	vec3 tone = vec3(lit);
	// Skin keeps its own colour under cold lamps.
	vec3 lamp = mix(LIGHT_COLOR, vec3(dot(LIGHT_COLOR, vec3(0.33))), 0.42 * flesh);
	if (flesh > 0.0) {
		float wrap = clamp((n + 0.32) / 1.32, 0.0, 1.0);
		wrap *= wrap;
		tone = mix(tone, vec3(wrap, mix(lit, wrap, 0.30), mix(lit, wrap, 0.14)), 0.8 * flesh);
	}
	// A bright edge where a lamp stands behind the body.
	float edge = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.2) * lit * edge_light;
	DIFFUSE_LIGHT += (tone * lamp + edge * 1.2 * LIGHT_COLOR) * ATTENUATION / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.03);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float f0 = 0.08 * SPECULAR_AMOUNT;
	float fresnel = f0 + (1.0 - f0) * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
	SPECULAR_LIGHT += (a * a / (PI * d * d)) * fresnel * lit * 0.32 * ATTENUATION * LIGHT_COLOR;
	SPECULAR_LIGHT += edge * 0.10 * ATTENUATION * LIGHT_COLOR;
}
