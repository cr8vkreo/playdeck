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
// Folds: long ones that hang, and the same picture turned for cloth that is pulled or pushed together. person.gd says how he stands.
uniform sampler2D folds : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform vec3 pose = vec3(0.0);    // bent forward, turned at the waist, leaning
uniform vec4 limbs = vec4(0.0);   // arm up left, right; thigh up left, right
uniform float crisp = 1.0;
void vertex() {
	float low = COLOR.a > 0.5 ? clamp(1.0 - UV.y / 0.30, 0.0, 1.0) : clamp(1.0 - UV.y / 0.36, 0.0, 1.0) * 0.8;
	VERTEX += sway * low * low * (0.7 + 0.5 * sin(UV.x * 21.0 + UV.y * 9.0));
	// the hem stands off what is under it, in soft waves
	VERTEX += NORMAL * low * (COLOR.a > 0.5 ? 0.006 * sin(UV.x * 38.0 + UV.y * 7.0) : 0.009 + 0.005 * sin(UV.x * 33.0 + UV.y * 5.0));
	// Cloth lies over what is under it: only its depth is drawn a little nearer,
	// so a bent knee or a raised arm never cuts through.
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); vec4 q = PROJECTION_MATRIX * v; POSITION = q;
	if (PROJECTION_MATRIX[3][3] < 0.5) { float face = smoothstep(-0.05, 0.45, dot(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), normalize(-v.xyz))); float lift = COLOR.a > 0.5 ? 0.022 * face : 0.060 * max(face, 0.55 * low); vec4 n = PROJECTION_MATRIX * vec4(v.xyz * (1.0 - lift / max(length(v.xyz), 0.2)), 1.0); POSITION.z = n.z / n.w * q.w; }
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
	// the edge is a wide band and a thin line, measured over the whole dot of the screen, so they never break up into specks far away
	float e = clamp(COLOR.g, 0.0, 1.0) * 0.10; float w0 = max(fwidth(e) * 1.5, 0.0012); float band = clamp((0.0142 - e) / w0 + 0.5, 0.0, 1.0); float line = clamp((min(e + w0 * 0.5, 0.0250) - max(e - w0 * 0.5, 0.0200)) / w0, 0.0, 1.0);
	if (!(low && UV.y > 0.25)) c = mix(c, trim, min(band + line, 1.0));
	vec2 dx = dFdx(p); vec2 dy = dFdy(p);
	if (!low) {
		float n = front ? digits(p - vec2(0.0, 0.385), 0.190, dx, dy) : digits(p - vec2(0.0, 0.390), 0.300, dx, dy);
		vec2 at = front ? vec2(p.x * 3.1 + 0.5, (p.y - 0.500) * 11.0 + 0.5) : vec2(p.x * 4.2 + 0.5, (p.y - 0.545) * 16.0 + 0.5); vec2 k = front ? vec2(3.1, -11.0) : vec2(4.2, -16.0); float w = sign_at(at, 10 + crew, dx * k, dy * k);
		float g = max(n, w); float soft = clamp(fwidth(UV.y) * 26.0, 0.05, 0.30); c = mix(c, trim * 0.35, smoothstep(0.27 - soft * 0.5, 0.27 + soft, g) * (1.0 - soft * 2.0)); c = mix(c, ink, smoothstep(0.56 - soft, 0.56 + soft, g));
	}
	// open-weave mesh
	vec2 m = UV * vec2(330.0, 330.0); m.x += 0.5 * floor(mod(m.y, 2.0)); vec2 q = fract(m) - 0.5; float px = max(length(dFdx(UV)), length(dFdy(UV))) * 330.0; float hole = (1.0 - smoothstep(0.12, 0.30, dot(q, q) * 4.0)) * clamp(1.0 - px * 1.4, 0.0, 1.0);
	c *= 1.0 - hole * 0.42;
	// folds, as a lean of the cloth across and up
	float at_ = front ? 0.0 : 0.37; float half_ = UV.x > 0.0 ? 1.0 : -1.0; float arm = half_ > 0.0 ? limbs.x : limbs.y; float leg = half_ > 0.0 ? limbs.z : limbs.w; float mid = smoothstep(0.0, 0.05, abs(UV.x));
	float hang = low ? 0.45 + 0.40 * smoothstep(0.30, 0.0, UV.y) : 0.15 + 0.80 * smoothstep(0.50, 0.05, UV.y);
	float pull = mid * (low ? 0.15 + 0.75 * leg : smoothstep(0.02, 0.25, UV.y) * (0.10 + 0.65 * arm + 0.5 * abs(pose.y + pose.z)));
	float push = low ? leg * smoothstep(0.24, 0.40, UV.y) * (front ? 1.0 : 0.2) : clamp((front ? pose.x : pose.x * 0.35) + 0.12, 0.0, 1.0) * smoothstep(0.02, 0.16, UV.y) * smoothstep(0.46, 0.24, UV.y);
	vec3 f1 = texture(folds, vec2(UV.x * 1.9 + at_, UV.y * 0.42 + at_)).rgb; float cs = 0.60; float sn = (low ? -0.80 : 0.80) * half_; vec2 r1 = vec2(cs * UV.x + sn * UV.y, cs * UV.y - sn * UV.x); vec3 f2 = texture(folds, r1 * vec2(1.7, 0.45) + 0.31 + at_).rgb; vec3 f3 = texture(folds, vec2(UV.y * 2.3 + 0.6, UV.x * 0.6 + at_)).rgb;
	vec2 g1 = f1.rg * 2.0 - 1.0; vec2 g2 = f2.rg * 2.0 - 1.0; vec2 g3 = f3.rg * 2.0 - 1.0;
	g2.y *= 0.3; g3.y *= 0.3;
	vec2 lean = g1 * vec2(1.0, 0.3) * hang + vec2(cs * g2.x - sn * g2.y, sn * g2.x + cs * g2.y) * pull + g3.yx * push; lean *= 0.74 * crisp; if (band > 0.0) lean *= 1.0 - 0.5 * band;
	float deep = 0.10 - 0.55 * dot(lean, lean);
	ALBEDO = c * (FRONT_FACING ? 0.80 : 0.36) * clamp(1.0 + deep * 0.55, 0.72, 1.10);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL); vec3 vx = dFdx(VERTEX); vec3 vy = dFdy(VERTEX); vec3 a1 = cross(vy, n); vec3 a2 = cross(n, vx); float turn = sign(dot(vx, a1)); vec2 ux = dFdx(UV); vec2 uy = dFdy(UV); vec3 t = a1 * ux.x + a2 * uy.x; vec3 b = a1 * ux.y + a2 * uy.y;
	NORMAL = normalize(n - turn * (t * lean.x + b * lean.y) / sqrt(max(max(dot(t, t), dot(b, b)), 1e-20)));
	AO = mix(0.25, 1.0, COLOR.b) * clamp(1.0 + deep * 1.1, 0.45, 1.0); AO_LIGHT_AFFECT = 0.45;
	// the shirt is dull mesh, the shorts have a little silk in them
	ROUGHNESS = low ? 0.56 : 0.72; SPECULAR = low ? 0.34 : 0.22;
	EMISSION += aura * (0.10 + 1.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2));
}
