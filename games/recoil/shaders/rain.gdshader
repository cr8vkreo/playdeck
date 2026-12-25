shader_type spatial;
// Rain in a box that goes along with the eye. COLOR.r 1: a drop on its way, 0: one that has just landed.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
uniform vec3 blow = vec3(1.6, -15.0, 1.0);
uniform vec3 glow : source_color = vec3(0.50, 0.58, 0.72);
uniform vec4 dry[4];                 // x0 z0 x1 z1, up to four roofs
uniform float high[4];               // and how high they are
uniform float ride = 0.0;            // how fast the air comes from ahead
varying float a;
const vec3 SIZE = vec3(17.0, 11.0, 17.0);
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD; vec3 v = blow + vec3(0.0, 0.0, ride); vec3 p; a = 0.0; float down = COLOR.r;
	if (down > 0.5) {
		p = mod(VERTEX * SIZE + v * TIME * (0.85 + 0.3 * COLOR.g) - eye, SIZE) + eye - SIZE * 0.5; vec3 d = normalize(v); vec3 side = normalize(cross(d, p - eye)); float n = length(p - eye);
		p += side * (UV.x - 0.5) * (0.006 + 0.0009 * n) + d * (UV.y - 0.5) * 0.62; a = smoothstep(9.0, 3.0, n) * smoothstep(0.5, 1.6, n) * 0.55;
	} else {
		float t = TIME * 2.6 + COLOR.g * 9.0; float k = floor(t); vec2 r = fract(sin(vec2(COLOR.b * 91.7 + k * 0.37, COLOR.g * 47.3 + k * 0.71) * 12.9898) * 43758.5453); p = vec3(eye.x + (r.x - 0.5) * 15.0, 0.03, eye.z + (r.y - 0.5) * 15.0); float s = fract(t); p += vec3(UV.x - 0.5, 0.0, UV.y - 0.5) * (0.05 + 0.16 * s) + vec3(0.0, UV.y * 0.05, 0.0); a = (1.0 - s) * 0.45;
	}
	for (int i = 0; i < 4; i++) if (p.x > dry[i].x && p.z > dry[i].y && p.x < dry[i].z && p.z < dry[i].w && p.y < high[i]) a = 0.0;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() { if (a < 0.004) discard; vec2 q = UV * 2.0 - 1.0; ALBEDO = glow; ALPHA = a * (1.0 - q.x * q.x) * (1.0 - q.y * q.y); }
