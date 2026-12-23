shader_type spatial;
render_mode cull_disabled;
uniform vec3 aura = vec3(0.0);
// Jersey and shorts. UV: metres across and up from the hem. COLOR: front, way
// from the edge, occlusion, shorts.
uniform sampler2D signs : filter_linear_mipmap_anisotropic;
uniform vec3 main : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 trim : source_color = vec3(1.0);
uniform vec3 shorts : source_color = vec3(0.1);
uniform vec3 ink : source_color = vec3(1.0);
uniform int number = 7;
uniform int crew = 0;
uniform vec3 sway = vec3(0.0);
varying float cloth;
void vertex() {
	float low = COLOR.a > 0.5 ? clamp(1.0 - UV.y / 0.30, 0.0, 1.0) : clamp(1.0 - UV.y / 0.36, 0.0, 1.0) * 0.8;
	VERTEX += sway * low * low * (0.7 + 0.5 * sin(UV.x * 21.0 + UV.y * 9.0));
	cloth = low;
	// Cloth lies over what is under it: only its depth is drawn a little nearer,
	// so a bent knee or a raised arm never cuts through.
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); vec4 q = PROJECTION_MATRIX * v; POSITION = q;
	if (PROJECTION_MATRIX[3][3] < 0.5) { float face = smoothstep(-0.05, 0.45, dot(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), normalize(-v.xyz))); float lift = (COLOR.a > 0.5 ? 0.022 : 0.060) * face; vec4 n = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - lift / max(length(v.xyz), 0.2)), 1.0); POSITION.z = n.z / n.w * q.w; }
}
float sign_at(vec2 p, int cell, vec2 gx, vec2 gy) { // cells 0-9 digits, 10-13 crew words (wide)
	if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) return 0.0;
	vec2 at = cell < 10 ? vec2((float(cell % 5) + p.x) / 5.0, (float(cell / 5) + 1.0 - p.y) / 4.0) : vec2((float((cell - 10) % 2) + p.x) / 2.0, (float(2 + (cell - 10) / 2) + 1.0 - p.y) / 4.0);
	vec2 k = cell < 10 ? vec2(0.2, 0.25) : vec2(0.5, 0.25); return textureGrad(signs, at, gx * k, gy * k).r;
}
float digits(vec2 p, float size, vec2 dx, vec2 dy) {
	int a = number / 10; int b = number % 10; float w = size * 0.62; vec2 s = vec2(1.0 / w, -1.0 / size); vec2 gx = dx * s; vec2 gy = dy * s;
	if (number < 10) return sign_at(vec2(p.x / w + 0.5, p.y / size + 0.5), b, gx, gy);
	return max(sign_at(vec2(p.x / w + 1.0, p.y / size + 0.5), a, gx, gy), sign_at(vec2(p.x / w, p.y / size + 0.5), b, gx, gy));
}
void fragment() {
	bool low = COLOR.a > 0.5;
	bool front = COLOR.r > 0.5;
	vec2 p = UV; if (!front) p.x = -p.x;
	vec3 c = low ? shorts : main;
	float side = low ? smoothstep(0.150, 0.158, abs(UV.x)) * step(UV.y, 9.0) : smoothstep(0.158, 0.164, abs(UV.x)) * step(UV.y, 0.42);
	c = mix(c, trim, low ? smoothstep(0.186, 0.190, abs(UV.x)) * (1.0 - smoothstep(0.206, 0.210, abs(UV.x))) : side * 0.0);
	float e = COLOR.g * 0.10;
	float band = 1.0 - smoothstep(0.013, 0.0155, e);
	float line = smoothstep(0.019, 0.021, e) * (1.0 - smoothstep(0.024, 0.026, e));
	if (!(low && UV.y > 0.25)) c = mix(c, trim, max(band, line));
	vec2 dx = dFdx(p); vec2 dy = dFdy(p);
	if (!low) {
		float n = front ? digits(p - vec2(0.0, 0.385), 0.190, dx, dy) : digits(p - vec2(0.0, 0.390), 0.300, dx, dy);
		vec2 at = front ? vec2(p.x * 3.1 + 0.5, (p.y - 0.500) * 11.0 + 0.5) : vec2(p.x * 4.2 + 0.5, (p.y - 0.545) * 16.0 + 0.5); vec2 k = front ? vec2(3.1, -11.0) : vec2(4.2, -16.0); float w = sign_at(at, 10 + crew, dx * k, dy * k);
		float g = max(n, w); c = mix(c, trim * 0.35, smoothstep(0.22, 0.32, g)); c = mix(c, ink, smoothstep(0.50, 0.62, g));
	}
	// open-weave mesh
	vec2 m = UV * vec2(330.0, 330.0); m.x += 0.5 * floor(mod(m.y, 2.0)); vec2 q = fract(m) - 0.5; float px = fwidth(UV.x) * 330.0; float hole = (1.0 - smoothstep(0.12, 0.30, dot(q, q) * 4.0)) * clamp(1.0 - px * 1.4, 0.0, 1.0);
	c *= 1.0 - hole * 0.42;
	ALBEDO = c * (FRONT_FACING ? 1.0 : 0.45);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(NORMAL);
	AO = mix(0.25, 1.0, COLOR.b); AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = low ? 0.52 : 0.62; SPECULAR = 0.30;
	EMISSION += aura * (0.10 + 1.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2));
}
