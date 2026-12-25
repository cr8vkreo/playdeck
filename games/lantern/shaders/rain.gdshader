shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 eye;
uniform float clock;
uniform vec4 dry;
uniform vec3 hue : source_color = vec3(0.5, 0.6, 0.8);
varying float a;
void vertex() {
	vec4 r = INSTANCE_CUSTOM; float fall = 9.0 + 3.0 * r.w; vec3 p = vec3(r.x * 14.0, r.y * 7.0 - clock * fall, r.z * 18.0); p.x += clock * 0.7;
	vec3 b = eye - vec3(7.0, 2.5, 9.0); p = b + mod(p - b, vec3(14.0, 7.0, 18.0)); vec3 to = normalize(eye - p); vec3 up = normalize(vec3(-0.07, 1.0, 0.0)); vec3 side = normalize(cross(up, to));
	bool open = (p.z < dry.x && p.z > dry.y) || (p.z < dry.z && p.z > dry.w); a = open && p.y > 0.0 ? smoothstep(0.5, 2.0, distance(eye, p)) : 0.0;
	VERTEX = p + side * VERTEX.x * 0.006 + up * VERTEX.y * (0.25 + 0.2 * r.w);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() { ALBEDO = hue; ALPHA = a * 0.30 * (1.0 - abs(UV.y * 2.0 - 1.0)); }
