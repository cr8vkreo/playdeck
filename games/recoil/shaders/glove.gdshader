shader_type spatial;
// Shooting glove: woven back, leather palm, hard knuckles, a strap. r shade, g hard, b leather, a strap.
uniform float lens = 0.0;          // > 0: drawn with a lens of its own, and never inside a wall
uniform float close_up = 0.03;
void seat(mat4 proj, vec4 eye, out vec4 pos) {
	mat4 p = proj; float f = 1.0 / tan(radians(lens) * 0.5); p[0][0] = f * proj[0][0] / abs(proj[1][1]); p[1][1] = f * sign(proj[1][1]); pos = p * eye;
	vec4 front = proj * vec4(0.0, 0.0, -close_up, 1.0); pos.z = mix(front.z / front.w, pos.z / pos.w, 0.22) * pos.w;
}
uniform vec3 cloth : source_color = vec3(0.235, 0.205, 0.160);
uniform vec3 leather : source_color = vec3(0.095, 0.085, 0.074);
uniform vec3 shell : source_color = vec3(0.062, 0.063, 0.068);
varying vec3 rest;
void vertex() { rest = VERTEX; vec4 eye_at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); if (lens > 0.0) seat(PROJECTION_MATRIX, eye_at, POSITION); else POSITION = PROJECTION_MATRIX * eye_at; }
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
float noise(vec3 p) { return texture(grain, vec2(p.z + p.x * 0.61, p.y + p.x * 0.37) / 64.0).r; }
void bumped(vec3 v, float h, float much, inout vec3 n) { vec3 dx = dFdx(v), dy = dFdy(v); vec3 r1 = cross(dy, n), r2 = cross(n, dx); float det = dot(dx, r1); n = normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * much); }
void fragment() {
	vec3 p = rest * 1000.0; float mid = noise(p * 0.35), fine = noise(p * 2.2), px = length(fwidth(p));
	vec3 w = sin(p * 5.2); float weave = (w.x * w.y + w.y * w.z + w.z * w.x) * 0.33 * (1.0 - smoothstep(0.12, 0.6, px)); float hide = noise(p * 1.3) * 0.7 + fine * 0.3;
	float hard = smoothstep(0.40, 0.55, COLOR.g), skinny = smoothstep(0.35, 0.6, COLOR.b) * (1.0 - hard), strap = smoothstep(0.45, 0.6, COLOR.a);
	vec3 c = cloth * (0.86 + 0.22 * mid + 0.22 * weave); c = mix(c, leather * (0.8 + 0.5 * hide), skinny); c = mix(c, shell * (0.9 + 0.2 * fine), hard); c = mix(c, vec3(0.105, 0.098, 0.085) * (0.8 + 0.3 * weave + 0.3 * mid), strap);
	float seam = smoothstep(0.10, 0.0, abs(COLOR.g - 0.30)) * step(0.05, COLOR.g) + smoothstep(0.09, 0.0, abs(COLOR.b - 0.30)) * step(0.05, COLOR.b) * (1.0 - hard); c *= 1.0 - 0.40 * clamp(seam, 0.0, 1.0);
	float lit = mix(COLOR.r, max(COLOR.r, 0.8), strap);
	ALBEDO = c * mix(0.40, 1.0, lit); ROUGHNESS = mix(mix(0.90, 0.58 + 0.15 * hide, skinny), 0.42 + 0.1 * fine, hard); SPECULAR = 0.4; AO = mix(0.25, 1.0, lit); AO_LIGHT_AFFECT = 0.35;
	bumped(VERTEX, mix(mix(weave * 0.25, hide * 0.8, skinny), fine * 0.2, hard) - seam * 0.6, 0.00022, NORMAL);
	RIM = 0.15 * (1.0 - hard); RIM_TINT = 0.6;
	if (lens > 0.0) { float z = clamp(NORMAL.z, 0.0, 1.0); EMISSION += (ALBEDO * (0.55 + 0.9 * z) + vec3(0.050, 0.060, 0.075) * pow(1.0 - z, 3.0) * 0.6) * mix(0.3, 1.0, lit); }      // what the ground throws back at something this close
}
