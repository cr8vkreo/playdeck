shader_type spatial;
// Fighter surfaces. Vertex colour is the base colour; its alpha says what
// the surface is: 1 skin, 0.75 satin cloth, 0.5 leather, 0.25 hair, 0 plain.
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

// RETRO graphics: snap vertices to a coarse screen grid like the PS1 did.
// Based on godot-psx-style-demo (MIT), see tex/LICENSE-PSX.txt.
uniform float snap = 0.0;
void vertex() {
	here = VERTEX;
	facing = NORMAL;
	if (snap > 0.0) {
		vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		vec2 grid = vec2(213.0, 133.0);
		p.xy = floor(p.xy / p.w * grid + 0.5) / grid * p.w;
		POSITION = p;
	}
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
	bool cloth = kind > 0.62 && !skin;
	bool leather = kind > 0.38 && kind <= 0.62;
	bool hair = kind > 0.12 && kind <= 0.38;
	ROUGHNESS = skin ? 0.5 : cloth ? 0.3 : leather ? 0.24 : hair ? 0.62 : 0.4;
	SPECULAR = skin ? 0.36 : cloth ? 0.55 : leather ? 0.6 : 0.4;
	ALBEDO = base;
	if (detail > 0.5) {
		float scale = skin ? 3.2 : cloth ? 7.0 : leather ? 4.5 : 9.0;
		vec3 g = triplanar(here, normalize(facing), scale);
		float height = 0.0;
		if (skin) {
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
}
