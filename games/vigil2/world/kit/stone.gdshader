shader_type spatial;
// All stone of the castle. The joints between pieces do not show, because age, damp and moss come from the place in the world and not from the piece.
// Colour of a corner: r = shade of this one stone, g = dirt from the foot, b = masonry of slates, a = water running down.
uniform sampler2D color_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_a : filter_linear_mipmap, repeat_enable;          // hollows, roughness, height
uniform bool two = false;          // a second masonry, where the wall was mended
uniform sampler2D color_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_b : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 tint_b : source_color = vec3(1.0);
uniform float grey : hint_range(0, 1) = 0.45;
uniform float repeat_b = 2.0;
uniform float relief = 1.0;
uniform vec3 earth : source_color = vec3(0.165, 0.158, 0.138);
uniform vec3 moss : source_color = vec3(0.20, 0.23, 0.10);
uniform float mossy = 0.7;
uniform float shades = 0.28;          // how much single stones differ
uniform float worn = 0.5;          // lighter edges
uniform float laid = 0.0;          // 1 = a floor: earth lies over parts of it
varying vec3 at;
varying vec3 up;
varying vec3 raw;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	raw = NORMAL;
}

vec3 calm(vec3 c, float g) { return mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), g); }

void fragment() {
	vec2 flat_at = abs(up.y) > 0.7 ? at.xz : (abs(up.x) > abs(up.z) ? at.zy : at.xy);
	vec4 broad = texture(noise, flat_at / 19.0);
	vec4 fine = texture(noise, flat_at / 5.3);
	vec3 col = calm(texture(color_a, UV).rgb, grey) * tint;
	vec3 nor = texture(normal_a, UV).rgb;
	vec3 sur = texture(surface_a, UV).rgb;
	if (two) {
		vec2 dx = dFdx(UV) * 4.0 / repeat_b, dy = dFdy(UV) * 4.0 / repeat_b;
		float want = max(COLOR.b * 2.0, smoothstep(0.56, 0.66, broad.r + (fine.g - 0.5) * 0.22));
		if (want > 0.01) {
			vec2 q = UV * 4.0 / repeat_b;
			vec3 sb = textureGrad(surface_b, q, dx, dy).rgb;
			float m = clamp((want * 1.6 - 0.8 + sb.b * 0.5 - sur.b * 0.5) * 4.0 + 0.5 * want, 0.0, 1.0);
			col = mix(col, calm(textureGrad(color_b, q, dx, dy).rgb, grey) * tint_b, m);
			nor = mix(nor, textureGrad(normal_b, q, dx, dy).rgb, m);
			sur = mix(sur, sb, m);
		}
	}
	float level = clamp(up.y, 0.0, 1.0);
	// broad light and dark patches, the shade of a single stone, light worn edges
	col *= 0.72 + 0.56 * broad.g;
	col *= 1.0 + (COLOR.r - 0.5) * shades;
	float edge = clamp((1.0 - dot(raw, raw)) * 2.4, 0.0, 1.0);
	col *= laid > 0.0 ? 1.0 - edge * 0.85 : 1.0 + edge * worn * (0.2 + 0.9 * fine.a);          // a floor has earth in its joints instead
	// water from the top: long dark drips
	float drip = texture(noise, vec2(flat_at.x / 3.1, flat_at.y / 7.0)).b;
	float wet = COLOR.a * smoothstep(0.47, 0.72, drip + (broad.r - 0.5) * 0.3) * (1.0 - level);
	col = mix(col, col * vec3(0.36, 0.35, 0.33), wet * 0.85);
	// dirt climbs from the foot, and lies in the hollows
	float dirt = COLOR.g * (0.55 + fine.g) * (1.25 - sur.b * 0.7);
	dirt = smoothstep(0.25, 1.05, dirt) * (1.0 - laid);
	col = mix(col, earth * (0.55 + sur.b * 0.7), dirt * 0.72);
	// moss where it stays damp
	float green = mossy * smoothstep(0.46, 0.64, broad.g * 0.55 + fine.r * 0.45 + 0.13 * COLOR.g + 0.05 * level - sur.b * 0.10) * (0.35 + 0.65 * max(COLOR.g, max(level, COLOR.a * 0.6)));
	green *= 1.0 - laid * 0.55;
	col = mix(col, moss * (0.45 + 0.9 * sur.b * fine.a * 1.4), clamp(green, 0.0, 0.85));
	float rough = clamp(sur.g + 0.06 - wet * 0.25 - dirt * 0.03, 0.35, 1.0);
	// a floor: trodden earth in broad patches
	if (laid > 0.0) {
		float over = smoothstep(0.53, 0.63, broad.r * 0.75 + fine.g * 0.35 - sur.b * 0.10 - edge * 0.02) * laid;
		col = mix(col, earth * (0.6 + 0.8 * fine.a * sur.b), over * 0.88); nor = mix(nor, vec3(0.5, 0.5, 1.0), over * 0.5); rough = mix(rough, 0.96, over);
		rough = clamp(rough + 0.12 - 0.22 * smoothstep(0.55, 0.7, broad.g) * (1.0 - over), 0.0, 1.0);
	}
	ALBEDO = col;
	NORMAL_MAP = nor;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = rough;
	AO = mix(1.0, sur.r, 0.85);
	AO_LIGHT_AFFECT = 0.35;
	SPECULAR = laid > 0.0 ? 0.35 * (1.0 - edge) : 0.35;          // joints do not mirror the bright sky
}
