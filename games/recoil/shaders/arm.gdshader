shader_type spatial;
// The bare part of the forearm: a photograph, with light that goes a little way in.
uniform float lens = 0.0;          // > 0: drawn with a lens of its own, and never inside a wall
uniform float close_up = 0.03;
void seat(mat4 proj, vec4 eye, out vec4 pos) {
	mat4 p = proj; float f = 1.0 / tan(radians(lens) * 0.5); p[0][0] = f * proj[0][0] / abs(proj[1][1]); p[1][1] = f * sign(proj[1][1]); pos = p * eye;
	vec4 front = proj * vec4(0.0, 0.0, -close_up, 1.0); pos.z = mix(front.z / front.w, pos.z / pos.w, 0.22) * pos.w;
}
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;
uniform float tone = 0.58;
varying vec3 rest;
void vertex() { rest = VERTEX; vec4 eye_at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); if (lens > 0.0) seat(PROJECTION_MATRIX, eye_at, POSITION); else POSITION = PROJECTION_MATRIX * eye_at; }
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
float noise(vec3 p) { return texture(grain, vec2(p.z + p.x * 0.61, p.y + p.x * 0.37) / 64.0).r; }
void bumped(vec3 v, float h, float much, inout vec3 n) { vec3 dx = dFdx(v), dy = dFdy(v); vec3 r1 = cross(dy, n), r2 = cross(n, dx); float det = dot(dx, r1); n = normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * much); }
void fragment() {
	vec3 p = rest * 1000.0; float f = noise(p * 1.6), g = noise(p * 0.12); vec3 c = texture(photo, UV).rgb * tone; c *= 0.94 + 0.10 * f + 0.08 * (g - 0.5);
	ALBEDO = c * mix(vec3(0.45, 0.30, 0.26), vec3(1.0), COLOR.r); ROUGHNESS = 0.52 + 0.12 * f; SPECULAR = 0.4; AO = mix(0.2, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.3; bumped(VERTEX, f, 0.00010, NORMAL);
	if (lens > 0.0) { float z = clamp(NORMAL.z, 0.0, 1.0); EMISSION += (ALBEDO * (0.10 + 0.22 * z) + vec3(0.050, 0.060, 0.075) * pow(1.0 - z, 3.0) * 0.3) * mix(0.3, 1.0, COLOR.r); }      // what the ground throws back at something this close
}
void light() {
	float d = dot(NORMAL, LIGHT);
	// the red reaches past the edge of the shadow
	vec3 wrap = mix(vec3(0.0), vec3(0.20, 0.11, 0.08), 1.0);
	vec3 l = clamp((d + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0); float a = ROUGHNESS * ROUGHNESS; float a2 = a * a; float q = nh * nh * (a2 - 1.0) + 1.0;
	float f = 0.028 + 0.972 * pow(1.0 - max(dot(h, VIEW), 0.0), 5.0);
	SPECULAR_LIGHT += a2 / (PI * q * q) * f * max(d, 0.0) * ATTENUATION * LIGHT_COLOR * 0.35 * SPECULAR_AMOUNT * (0.5 + 1.0);
}
