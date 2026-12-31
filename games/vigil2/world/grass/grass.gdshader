shader_type spatial;
render_mode cull_disabled;
// Thin tufts, dry at the tips, moved a little by the sea wind. Corner colour: r = height on the blade, g = its own shade.
uniform vec3 low : source_color = vec3(0.12, 0.13, 0.055);
uniform vec3 high : source_color = vec3(0.42, 0.38, 0.20);
varying vec2 own;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float f = COLOR.r * COLOR.r;
	float gust = sin(TIME * 1.7 + w.x * 0.8 + w.z * 0.5) + 0.5 * sin(TIME * 4.1 + w.x * 2.3 - w.z * 1.9);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(1.0, 0.0, -0.3, 0.0)).xyz * f * (0.012 + 0.014 * gust);
	own = INSTANCE_CUSTOM.xy;
}
void fragment() {
	vec3 c = mix(low, high, clamp(COLOR.r * 0.9 + (own.x - 0.5) * 0.5 + (COLOR.g - 0.5) * 0.4, 0.0, 1.0));
	ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.15; BACKLIGHT = c * 0.6; AO = mix(0.45, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.5;
}
