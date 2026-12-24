shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// What the people in the town wear. CUSTOM0 is the place on the figure at rest; its w says what a thing is made of
// (whole part) and how rough it is (rest).
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 team : source_color = vec3(0.10, 0.35, 0.75);
uniform vec3 field : source_color = vec3(0.60, 0.53, 0.38);        // the lightest of the camouflage
uniform float fade = 0.0;
uniform float hurt = 0.0;
varying vec3 at;
varying flat float what;
varying vec3 nn;
void vertex() { at = CUSTOM0.xyz; what = CUSTOM0.w; nn = abs(NORMAL); }
float tri(vec3 p) { vec3 w = nn * nn; w /= max(w.x + w.y + w.z, 0.001); return texture(grain, p.zy).r * w.x + texture(grain, p.xz).r * w.y + texture(grain, p.xy).r * w.z; }
void fragment() {
	int k = int(floor(what + 0.001)); float r = clamp((what - float(k)) / 0.9, 0.0, 1.0); float big = tri(at * 0.55), mid = tri(at * 2.1), fine = tri(at * 9.0); vec3 col = COLOR.rgb * COLOR.rgb; float wear = COLOR.a; float seam = smoothstep(0.30, 0.56, wear); METALLIC = 0.0; SPECULAR = 0.35;
	float dust = smoothstep(0.9, 0.0, at.y) * 0.5 + 0.12;
	if (k == 3) {
		float a = tri(at * vec3(0.9, 1.3, 0.9) + 0.37), b = tri(at * vec3(1.5, 2.2, 1.5) + 0.71), c = tri(at * vec3(2.6, 3.4, 2.6) + 0.13); col = field; col = mix(col, field * vec3(0.55, 0.62, 0.46), smoothstep(0.50, 0.53, a * 0.7 + mid * 0.3)); col = mix(col, field * vec3(0.50, 0.36, 0.26), smoothstep(0.55, 0.58, b * 0.75 + fine * 0.25)); col = mix(col, field * vec3(0.16, 0.16, 0.13), smoothstep(0.64, 0.67, c * 0.8 + fine * 0.2));
		col *= (0.82 + 0.36 * mid) * mix(0.45, 1.08, seam); ROUGHNESS = 0.94;
	} else if (k == 0) { float weave = sin(at.y * 1300.0) * sin((at.x + at.z) * 1300.0); col *= (0.74 + 0.5 * mid) * (1.0 + weave * 0.06) * mix(0.42, 1.12, seam); ROUGHNESS = 0.95; }
	else if (k == 6) { col = team * (0.70 + 0.5 * mid) * mix(0.55, 1.1, seam); ROUGHNESS = 0.9; EMISSION = team * 0.10; dust *= 0.4; }
	else if (k == 7) { col = mix(col, team * 0.8, 0.22) * (0.8 + 0.4 * mid); col = mix(col, col * 1.7 + 0.03, smoothstep(0.62, 0.78, wear + (fine - 0.5) * 0.4)); ROUGHNESS = 0.62; }
	else if (k == 8) { col = vec3(0.012, 0.016, 0.020); ROUGHNESS = 0.10; SPECULAR = 0.9; dust = 0.0; }
	else if (k == 4 || k == 9) { col *= 0.8 + 0.4 * mid; col = mix(col, col * 1.8 + 0.02, smoothstep(0.62, 0.80, wear + (fine - 0.5) * 0.3) * 0.6); ROUGHNESS = clamp(r + (fine - 0.5) * 0.2, 0.2, 1.0); }
	else if (k == 5) { EMISSION = col * 2.0; }
	else { col *= (0.66 + 0.7 * mid) * mix(0.5, 1.2, seam); ROUGHNESS = clamp(r + (fine - 0.5) * 0.3, 0.2, 1.0); }
	if (k == 2) METALLIC = 0.9;
	if (!FRONT_FACING) col *= 0.4;
	col = mix(col, vec3(0.34, 0.28, 0.20), dust * smoothstep(0.35, 0.7, big) * 0.55); col = mix(col, vec3(0.10, 0.012, 0.008), hurt * smoothstep(0.62, 0.74, mid * 0.6 + big * 0.4) * step(0.9, at.y) * 0.8);
	ALBEDO = col; EMISSION += col * vec3(0.7, 0.8, 1.0) * (0.10 + 0.34 * pow(max(NORMAL.z, 0.0), 1.5));      // a little light from where you look, so nobody is a black shape
	if (fade > 0.0 && texture(grain, FRAGCOORD.xy / 97.0).r * 0.6 + 0.2 < fade) discard;
}
