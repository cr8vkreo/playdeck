shader_type spatial;
// Field shirt, pushed up to the elbow. r shade, g fold, b the turned cuff.
uniform float lens = 0.0;          // > 0: drawn with a lens of its own, and never inside a wall
uniform float close_up = 0.03;
void seat(mat4 proj, vec4 eye, out vec4 pos) {
	mat4 p = proj; float f = 1.0 / tan(radians(lens) * 0.5); p[0][0] = f * proj[0][0] / abs(proj[1][1]); p[1][1] = f * sign(proj[1][1]); pos = p * eye;
	vec4 front = proj * vec4(0.0, 0.0, -close_up, 1.0); pos.z = mix(front.z / front.w, pos.z / pos.w, 0.22) * pos.w;
}
uniform vec3 cloth : source_color = vec3(0.19, 0.195, 0.145);
uniform float camo = 1.0;
varying vec3 rest;
void vertex() { rest = VERTEX; vec4 eye_at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); if (lens > 0.0) seat(PROJECTION_MATRIX, eye_at, POSITION); else POSITION = PROJECTION_MATRIX * eye_at; }
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
float noise(vec3 p) { return texture(grain, vec2(p.z + p.x * 0.61, p.y + p.x * 0.37) / 64.0).r; }
void bumped(vec3 v, float h, float much, inout vec3 n) { vec3 dx = dFdx(v), dy = dFdy(v); vec3 r1 = cross(dy, n), r2 = cross(n, dx); float det = dot(dx, r1); n = normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * much); }
void fragment() {
	vec3 p = rest * 1000.0; float a = noise(p * vec3(0.020, 0.030, 0.026) + 3.0) * 0.65 + noise(p * 0.07) * 0.35, b = noise(p * vec3(0.024, 0.034, 0.028) + 19.0) * 0.65 + noise(p * 0.08 + 7.0) * 0.35;
	vec2 q = UV * 1000.0; float px = length(fwidth(q)); float twill = sin((q.x + q.y) * 3.4) * (1.0 - smoothstep(0.25, 1.1, px)); float fine = noise(p * 1.8);
	vec3 c = cloth; c = mix(c, vec3(0.32, 0.285, 0.20), camo * smoothstep(0.50, 0.53, a)); c = mix(c, vec3(0.115, 0.108, 0.078), camo * smoothstep(0.58, 0.60, b)); c = mix(c, vec3(0.070, 0.073, 0.060), camo * smoothstep(0.665, 0.68, a) * 0.8);
	c *= 0.86 + 0.16 * fine + 0.10 * twill; c *= mix(0.80, 1.12, COLOR.g); float hem = smoothstep(0.12, 0.0, abs(COLOR.b - 0.5)); c *= 1.0 - 0.45 * hem;
	ALBEDO = c * mix(0.35, 1.0, COLOR.r); ROUGHNESS = 0.94; SPECULAR = 0.25; AO = mix(0.12, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.35; RIM = 0.2; RIM_TINT = 0.7;
	bumped(VERTEX, twill * 0.25 + fine * 0.35, 0.00025, NORMAL);
	if (lens > 0.0) { float z = clamp(NORMAL.z, 0.0, 1.0); EMISSION += (ALBEDO * (0.18 + 0.4 * z) + vec3(0.050, 0.060, 0.075) * pow(1.0 - z, 3.0) * 0.3) * mix(0.3, 1.0, COLOR.r); }      // what the ground throws back at something this close
}
