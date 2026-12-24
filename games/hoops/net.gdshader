shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// A chain net: heavy, so it swings slowly, jumps when the ball goes through and rattles until it hangs still.
uniform vec4 ball = vec4(0.0, -10.0, 0.0, 0.0);   // where it is, and how hard it pushes
uniform float kick = 0.0;
uniform float time_ = 0.0;
uniform vec3 tint : source_color = vec3(0.74, 0.76, 0.79);
uniform float dark = 0.0;
uniform vec3 flash : source_color = vec3(0.0);
void vertex() {
	float down = UV.y; vec3 v = VERTEX; float r = length(v.xz); vec2 o = v.xz / max(r, 0.001); float turn = atan(o.y, o.x);
	float near = exp(-pow((v.y - ball.y) * 6.0, 2.0)) * ball.w; r = max(r, mix(r, 0.146, near));
	float jump = kick * down * down; v.y += jump * (0.15 * max(0.0, sin(time_ * 11.0)) + 0.030 * sin(time_ * 31.0 + turn * 5.0));
	r += jump * (0.045 * sin(time_ * 14.0 + turn * 2.0) + 0.018 * sin(time_ * 37.0 + turn * 7.0));
	v.xz = o * r + vec2(sin(time_ * 1.1), cos(time_ * 0.9)) * 0.003 * down + ball.xz * near * 0.45; VERTEX = v;
}
void fragment() { ALBEDO = tint * (0.86 + 0.14 * sin(UV.x)); METALLIC = 0.55; ROUGHNESS = 0.34; SPECULAR = 0.6; EMISSION = flash + tint * (0.05 + dark * 0.35); }
