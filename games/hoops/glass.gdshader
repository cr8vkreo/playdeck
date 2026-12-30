shader_type spatial;
// The board: thick clear glass with the box and the edge painted on it. It takes the colour of the sky, more the flatter you look along it.
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx, shadows_disabled;
uniform vec3 sky : source_color = vec3(0.70, 0.76, 0.88);
uniform vec2 size = vec2(0.9, 0.53);
uniform float dark = 0.0;
varying vec3 q;
void vertex() { q = VERTEX; }
float bar(vec2 p, vec2 b, float w) { vec2 d = abs(p) - b; float s = max(d.x, d.y); float a = fwidth(s) + 0.0005; return clamp(-s / a + 0.5, 0.0, 1.0) * clamp((s + w) / a + 0.5, 0.0, 1.0); }
void fragment() {
	float paint = max(bar(q.xy, size - 0.012, 0.045), bar(q.xy + vec2(0.0, 0.225), vec2(0.305, 0.25), 0.05));
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float band = smoothstep(0.10, 0.16, fract(q.x * 0.55 - q.y * 0.42 + r.x * 0.5 + 0.1)) * (1.0 - smoothstep(0.34, 0.40, fract(q.x * 0.55 - q.y * 0.42 + r.x * 0.5 + 0.1)));
	float mirror = 0.10 + 0.13 * band + 0.55 * f + 0.10 * smoothstep(-0.5, 0.5, q.y);
	ALBEDO = mix(sky * 0.12, vec3(0.88), paint); EMISSION = sky * (mirror * 0.62 * (1.0 - paint) + 0.10 * paint) * mix(1.0, 0.15, dark); ALPHA = mix(0.30 + mirror * 0.55, 1.0, paint); ROUGHNESS = 0.10; SPECULAR = 0.55;
}
