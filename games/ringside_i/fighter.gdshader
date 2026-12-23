shader_type spatial;
// Fighter surfaces. Vertex colour is the base colour; its alpha says what
// the surface is: 1 skin, 0.94 a line
// drawn on it, 0.75 satin cloth, 0.5 leather, 0.25 hair, 0 plain.
// tex/grain.jpg is sampled triplanar in the piece's own space, so the detail
// stays put on the body, and its height is turned into lighting bumps with
// screen-space derivatives (no extra texture reads, no UVs needed).
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float detail = 1.0;
// Bump depth in metres for a full-height detail.
uniform float bump = 0.0012;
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
			float sweat=smoothstep(0.49,0.78,g.r);
			ROUGHNESS = 0.47 - 0.19*sweat;
			SPECULAR = 0.42 + 0.24*sweat;
			height = g.r * 0.55;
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
	RIM = skin ? 0.34 : cloth ? 0.45 : 0.15;
	RIM_TINT = skin ? 0.55 : 0.9;
	if (skin && kind < 0.97) {
		// Lines drawn on the body: ink, without any shine.
		ALBEDO = base;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		RIM = 0.0;
	}
}
