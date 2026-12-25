shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
uniform vec3 tone : source_color = vec3(1.0, 0.05, 0.1);
uniform float on = 1.0;
uniform float clock = 0.0;
void fragment() {
	float d = abs(UV.y - 0.5) * 2.0;
	float core = smoothstep(0.22, 0.0, d); float glow = pow(1.0 - d, 3.0);
	float dust = 0.75 + 0.25 * sin(UV.x * 90.0 + clock * 3.0) * sin(UV.x * 37.0 - clock * 2.1);
	ALBEDO = (tone * glow * 0.75 * dust + mix(tone, vec3(1.0), 0.7) * core) * on * (0.92 + 0.08 * sin(clock * 50.0));
}
