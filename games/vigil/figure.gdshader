shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Everything worn or carried in Vigil. CUSTOM0 is the place on the figure at
// rest, and in w what it is made of (whole part) and how rough (rest).
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float fill = 0.8;
uniform float flash = 0.0;          // struck
uniform float fade = 0.0;           // going up in light
uniform float heat = 0.0;           // the king's blade
uniform vec3 fire : source_color = vec3(1.0, 0.45, 0.15);
uniform float glow = 1.0;
uniform float wet = 0.0;
uniform float rim = 0.45;           // the edge against the dark
uniform float lift = 0.0;           // black cloth and iron, but never so black that you lose them at night
uniform bool plain = false;         // a slow computer: one look at the grain instead of three
varying vec3 at;
varying flat float what;
varying vec3 nn;
void vertex() { at = CUSTOM0.xyz; what = CUSTOM0.w; nn = abs(NORMAL); }
vec3 tri(vec3 p) {
	if (plain) return texture(grain, nn.x > nn.z ? p.zy : p.xy).rgb;
	vec3 w = nn * nn; w /= max(w.x + w.y + w.z, 0.001);
	return texture(grain, p.zy).rgb * w.x + texture(grain, p.xz).rgb * w.y + texture(grain, p.xy).rgb * w.z;
}
void fragment() {
	int k = int(floor(what + 0.001));
	float r = clamp((what - float(k)) / 0.9, 0.0, 1.0);
	vec3 big = tri(at * 1.7);
	vec3 fine = tri(at * 7.0);
	vec3 col = COLOR.rgb * COLOR.rgb;
	float wear = COLOR.a;
	float bump = 0.0;
	if (!FRONT_FACING) col *= 0.45;
	if (k == 2) {
		float dirt = smoothstep(0.52, 0.30, wear + (big.r - 0.5) * 0.35);
		float edge = smoothstep(0.60, 0.80, wear + (fine.r - 0.5) * 0.30);
		float spots = smoothstep(0.60, 0.78, big.g * 0.6 + fine.g * 0.4);
		col = mix(col, col * vec3(0.30, 0.26, 0.22), dirt * 0.8);
		col = mix(col, vec3(0.16, 0.085, 0.04), spots * 0.45 * smoothstep(0.25, 0.6, r));
		col = mix(col, min(col * 2.1 + 0.05, vec3(0.9)), edge * 0.75);
		METALLIC = clamp(0.92 - spots * 0.5 - dirt * 0.35, 0.0, 1.0);
		ROUGHNESS = clamp(r + (fine.b - 0.5) * 0.35 + dirt * 0.25 - edge * 0.10 - wet * 0.15, 0.12, 0.95);
		bump = (fine.r - 0.5) * 0.10 + (big.b - 0.5) * 0.10;
	} else if (k == 3) {
		vec2 u = vec2(atan(at.x, -at.z) * 34.0, at.y * 190.0);
		if (abs(at.x) > 0.24 && at.y > 1.2) u = vec2(atan(at.y - 1.44, at.z - 0.06) * 14.0, at.x * 190.0);
		u.x += 0.5 * step(1.0, mod(floor(u.y), 2.0));
		float ring = length((fract(u) - 0.5) * vec2(1.0, 0.8));
		float on = smoothstep(0.10, 0.22, ring) * smoothstep(0.50, 0.36, ring);
		col *= mix(0.22, 1.25, on);
		METALLIC = 0.8; ROUGHNESS = 0.45; bump = 0.0;
	} else if (k == 5) {
		EMISSION = col * (2.6 + 0.8 * sin(TIME * 9.0 + at.y * 40.0)) * glow; col = vec3(0.0); ROUGHNESS = 1.0;
	} else if (k == 0) {
		float weave = sin(at.y * 900.0) * sin((at.x + at.z) * 900.0);
		col *= 0.72 + 0.55 * big.r; col *= 1.0 + weave * 0.05; col *= mix(0.55, 1.1, smoothstep(0.35, 0.60, wear));
		col = mix(col, col * vec3(0.42, 0.40, 0.38), smoothstep(0.75, 0.15, at.y) * 0.6);
		ROUGHNESS = mix(0.95, 0.55, wet); bump = (fine.g - 0.5) * 0.16;
		RIM = 0.25; RIM_TINT = 0.6;
	} else {
		col *= 0.62 + 0.75 * big.g; col = mix(col * 0.5, col * 1.25, smoothstep(0.35, 0.68, wear));
		ROUGHNESS = clamp(r + (fine.r - 0.5) * 0.3, 0.2, 1.0); bump = (fine.g - 0.5) * 0.14;
	}
	col += vec3(0.060, 0.072, 0.085) * lift * (0.6 + 0.8 * big.r) * smoothstep(0.14, 0.02, max(col.r, max(col.g, col.b)));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((fine - 0.5) * bump * 3.0, 0.0)).xyz);
	ALBEDO = col;
	if (heat > 0.0 && k == 2) {
		float run = tri(at * 2.3 - vec3(0.0, TIME * 0.35, 0.0)).r * 0.6 + tri(at * 5.0 - vec3(0.0, TIME * 0.7, 0.0)).g * 0.4;
		EMISSION += fire * smoothstep(0.75 - heat * 0.42, 0.85, run) * 3.5 * heat;
	}
	EMISSION += col * vec3(0.62, 0.74, 0.95) * (0.10 + 0.55 * pow(max(NORMAL.z, 0.0), 1.5)) * fill * (k == 2 || k == 3 ? 1.25 : 1.0);     // always a little light from where you look
	EMISSION += (col * 0.8 + 0.035) * vec3(0.55, 0.78, 1.0) * rim * pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), 2.5) * smoothstep(-0.3, 0.6, NORMAL.y) * 1.6;
	EMISSION += vec3(1.0, 0.88, 0.70) * flash * (0.05 + 0.55 * pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), 2.0));
	if (fade > 0.0) {
		float n = big.r * 0.6 + fine.g * 0.4; float gone = fade * 1.3 - 0.15;
		if (n < gone) discard;
		EMISSION += vec3(1.0, 0.72, 0.36) * smoothstep(gone + 0.10, gone, n) * 3.0;
	}
}
