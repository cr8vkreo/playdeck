shader_type spatial;
// Comic light for the fighters: two clear bands, a coloured shadow, an edge light and hard highlights on metal.
render_mode cull_back, diffuse_burley, specular_disabled;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D mask_map : filter_linear_mipmap;            // r always glows, g glows with power, b shine
uniform vec3 shadow_tint : source_color = vec3(0.42, 0.40, 0.62);
uniform vec3 rim_color : source_color = vec3(0.65, 0.80, 1.0);
uniform vec3 glow_color : source_color = vec3(1.0, 0.45, 0.1);
uniform float rim = 0.5;
uniform float idle_glow = 0.0;                                 // how much of that is always on
uniform float power = 0.0;                                     // 0..1 veins and scars light up
uniform float flash = 0.0;                                     // 0..1 the whole figure in flash_color (hit, armour)
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float dark = 0.0;                                      // 0..1 burnt or in a super flash
uniform float clock = 0.0;                                     // set by the game, so glow freezes with it
varying float shine;

void fragment() {
	vec3 c = texture(color_map, UV).rgb;
	vec3 m = texture(mask_map, UV).rgb;
	shine = m.b;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	// the edge light comes from behind and above on both sides
	float edge = smoothstep(0.56, 0.70, f) * smoothstep(-0.35, 0.35, dot(NORMAL, up) + abs(NORMAL.x) * 0.75);
	float flick = 0.82 + 0.18 * sin(clock * 23.0 + UV.y * 60.0) * sin(clock * 9.1 + UV.x * 40.0);
	vec3 e = c * m.r * 1.7 * flick + glow_color * (m.g * (idle_glow + power * 2.0) + m.g * m.g * power * 1.5) * flick;
	c = mix(c, c * vec3(0.10, 0.08, 0.10), dark);
	ALBEDO = mix(c, flash_color, flash);
	EMISSION = mix(e * (1.0 - dark * 0.8) + rim_color * edge * rim * (0.35 + 0.65 * c), flash_color, flash);
	ROUGHNESS = 0.8;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float a = ATTENUATION;
	float lit = smoothstep(-0.03, 0.05, n) * a;
	float high = smoothstep(0.62, 0.68, n) * a;
	vec3 tone = mix(shadow_tint * 0.55, vec3(0.80), lit) + 0.12 * high;
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
	else DIFFUSE_LIGHT += lit * LIGHT_COLOR / PI;
	float s = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float band = smoothstep(0.90, 0.92, s) + 0.45 * smoothstep(0.70, 0.74, s) * (1.0 - smoothstep(0.80, 0.84, s));
	DIFFUSE_LIGHT += band * step(0.3, shine) * shine * lit * LIGHT_COLOR * 0.30;
}
