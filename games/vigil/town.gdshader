shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The town: stone and wood in the wet, with the lamplight already in it.
uniform sampler2D skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;               // 0 brick 1 stone 2 cobble 3 tile 4 wood 5 iron 7 cloth 8 earth 9 dark glass
uniform float wet = 0.75;
uniform float depth = 1.1;
uniform float lamps = 1.0;
uniform float clear = 0.0;          // how far you stand from the eye: posts and railings in between are cut away
uniform bool plain = false;         // a slow computer
varying vec3 at;
varying vec3 nw;
varying vec4 lit;
void vertex() {
	at = VERTEX; nw = NORMAL;
	lit = CUSTOM0;
	vec3 t = abs(NORMAL.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	TANGENT = t; BINORMAL = cross(NORMAL, t);
	if (kind == 7) VERTEX += NORMAL * 0.0 + vec3(sin(TIME * 1.3 + at.y * 1.1 + at.x), 0.0, cos(TIME * 1.1 + at.y * 1.3)) * 0.05 * smoothstep(0.0, 1.0, UV.y);
}
void fragment() {
	if (clear > 0.0 && -VERTEX.z < clear) {
		float off = length(VERTEX.xy - vec2(-0.32, -0.1) * (-VERTEX.z / clear)) / (0.55 + 0.25 * step(-VERTEX.z, 1.2));
		if (off < 0.55 + 0.45 * fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584))))) discard;
	}
	vec3 tint = COLOR.rgb * COLOR.rgb * 4.0;
	vec3 light = lit.rgb * lit.rgb * 4.0 * lamps;
	float shown = smoothstep(-0.05, 0.30, dot(normalize(nw), normalize(vec3(0.22, 0.567, -0.88))));   // turned to the moon at all
	float bumps = 1.0;
	float dep = depth * mix(0.12, 1.0, shown) * smoothstep(70.0, 15.0, -VERTEX.z);
	vec3 big = texture(grain, at.xz * 0.045 + at.yy * 0.05).rgb;
	vec3 mid = plain ? big.gbr : texture(grain, (at.xz + at.yy * vec2(0.7, 0.4)) * 0.23).rgb;
	vec3 c = vec3(0.5);
	float r = 0.8;
	if (kind == 5 || kind == 7 || kind == 9) {
		c = kind == 5 ? vec3(0.075, 0.078, 0.085) : kind == 7 ? vec3(0.5) * (0.7 + 0.5 * mid.g) : vec3(0.05);
		if (kind == 5) { r = 0.42 + (mid.r - 0.5) * 0.5; METALLIC = 0.6; c = mix(c, vec3(0.12, 0.06, 0.03), smoothstep(0.55, 0.75, mid.g) * 0.7); }
		if (kind == 9) { r = 0.12; }
	} else {
		c = texture(skin, UV).rgb;
		if (!plain) { vec3 n = texture(relief, UV).rgb; NORMAL_MAP = n; NORMAL_MAP_DEPTH = dep; bumps = 0.62 + 0.75 * n.g; }
		r = 0.92 - c.r * 0.25;
	}
	c *= tint;
	if (kind <= 4 || kind == 8) {
		c *= 0.60 + 0.80 * big.r;                                            // large stains
		float up = smoothstep(0.35, 0.9, nw.y);
		float moss = smoothstep(0.52, 0.70, big.g * 0.55 + mid.b * 0.45) * (0.25 + 0.75 * up) * (kind == 4 ? 0.3 : 1.0);
		c = mix(c, vec3(0.060, 0.085, 0.040) * (0.6 + mid.r), moss * 0.55);
		float run = (1.0 - up) * smoothstep(0.50, 0.75, texture(grain, vec2((at.x + at.z) * 0.35, at.y * 0.03)).g);
		c *= 1.0 - run * 0.45;
		float w = wet * (0.55 + 0.45 * up);
		float pool = up * smoothstep(0.50, 0.62, big.b * 0.75 + mid.g * 0.25) * wet;
		c *= mix(1.0, 0.62, w);
		r = mix(r, 0.36, w * 0.8);
		if (kind != 3 && kind != 4) { r = mix(r, 0.04, pool); NORMAL_MAP_DEPTH = dep * (1.0 - pool * 0.96); c *= 1.0 - pool * 0.45; }
	}
	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.03, 1.0);
	SPECULAR = 0.45;
	AO = lit.a; AO_LIGHT_AFFECT = 0.55;
	EMISSION = c * light * bumps * 1.5;
}
