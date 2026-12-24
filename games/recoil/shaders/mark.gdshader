shader_type spatial;
// Bullet marks. What was hit is in the instance's own colour: r 0 stone, 0.34 wood, 0.67 steel, 1 paper.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying flat vec4 how;
void vertex() { how = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = atan(p.y, p.x); float r = length(p); float j = texture(grain, vec2(a * 0.045 + how.g, how.g * 3.0)).r; float hole = smoothstep(0.24 + 0.05 * j, 0.16, r); float rag = smoothstep(0.40 + 0.55 * j, 0.22 + 0.30 * j, r); vec3 c = vec3(0.02); float al = hole;
	if (how.r < 0.2) { c = mix(vec3(0.72, 0.69, 0.63), vec3(0.05), hole); al = max(rag * 0.85, hole); }
	else if (how.r < 0.5) { c = mix(vec3(0.80, 0.62, 0.40), vec3(0.03), hole); al = max(rag * 0.9, hole); }
	else if (how.r < 0.8) { c = mix(vec3(0.66, 0.66, 0.68), vec3(0.16, 0.16, 0.17), smoothstep(0.35, 0.1, r)); al = smoothstep(0.62 + 0.25 * j, 0.34, r) * 0.95; ROUGHNESS = 0.3; METALLIC = 0.8; }
	else { c = mix(vec3(0.55), vec3(0.01), smoothstep(0.30, 0.22, r)); al = smoothstep(0.34, 0.28, r); }
	ALBEDO = c; ALPHA = al * how.a;
}
