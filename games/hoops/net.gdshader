shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert_wrap;
uniform vec4 ball = vec4(0.0, -10.0, 0.0, 0.0);   // where it is, and how hard it pushes
uniform float kick = 0.0;
uniform float time_ = 0.0;
uniform vec3 tint : source_color = vec3(0.95, 0.95, 0.93);
uniform float dark = 0.0;
uniform vec3 flash : source_color = vec3(0.0);
void vertex() {
	float down = UV.y; vec3 v = VERTEX; float r = length(v.xz); vec2 o = v.xz / max(r, 0.001);
	float near = exp(-pow((v.y - ball.y) * 5.5, 2.0)) * ball.w; r = max(r, mix(r, 0.150, near));
	v.y += kick * down * 0.16 * sin(time_ * 17.0) + kick * down * 0.05; r += kick * down * 0.05 * sin(time_ * 23.0 + o.x * 3.0); v.xz = o * r + vec2(sin(time_ * 1.3), cos(time_ * 1.1)) * 0.004 * down + ball.xz * near * 0.5;
	VERTEX = v;
}
void fragment() {
	vec2 q = vec2(UV.x * 12.0 + UV.y * 3.0, UV.x * 12.0 - UV.y * 3.0); vec2 f = abs(fract(q) - 0.5); vec2 w = fwidth(q); vec2 a = smoothstep(0.5 - 0.085 - w, vec2(0.5) - 0.055, f); float s = max(a.x, a.y); s = max(s, step(UV.y, 0.03));
	ALBEDO = tint; EMISSION = flash + tint * dark * 0.35; ALPHA = s; ALPHA_SCISSOR_THRESHOLD = 0.35; ROUGHNESS = 0.9;
}
