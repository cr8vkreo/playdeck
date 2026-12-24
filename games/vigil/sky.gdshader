shader_type sky;
// A moon over the sea, and clouds that let it through here and there.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 moon = vec3(0.22, 0.42, -0.88);
uniform float dawn = 0.0;
void sky() {
	vec3 d = EYEDIR; float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.044, 0.088, 0.128), vec3(0.008, 0.016, 0.036), pow(smoothstep(0.0, 0.75, up), 0.6));
	col = mix(col, mix(vec3(0.75, 0.36, 0.16), vec3(0.10, 0.14, 0.26), pow(up, 0.35)), dawn);
	vec3 m = normalize(moon); float a = acos(clamp(dot(d, m), -1.0, 1.0));
	float disc = smoothstep(0.060, 0.056, a);
	vec2 q = d.xz / (max(d.y, 0.0) + 0.16);
	float c = texture(grain, q * 0.10 + vec2(TIME * 0.0016, 0.0)).r * 0.6 + texture(grain, q * 0.27 - vec2(TIME * 0.0022, 0.0)).g * 0.4;
	float cloud = smoothstep(0.42, 0.72, c) * smoothstep(-0.02, 0.10, d.y);
	float halo = exp(-a * 5.0) * 0.55 + exp(-a * 1.7) * 0.18;
	vec3 mc = vec3(0.80, 0.90, 1.0) * (0.82 + 0.25 * texture(grain, d.xy * 3.0).r);
	col += mc * disc * 1.15 * (1.0 - cloud * 0.75) * (1.0 - dawn);
	col += vec3(0.42, 0.58, 0.74) * halo * (0.55 + cloud * 0.8) * (1.0 - dawn * 0.8);
	col = mix(col, col * 0.45 + vec3(0.030, 0.042, 0.055), cloud * 0.55);
	vec2 g = vec2(atan(d.x, d.z) * 90.0, d.y * 110.0); vec2 s = floor(g); float st = fract(sin(dot(s, vec2(12.98, 78.23))) * 43758.5); float dot_ = smoothstep(0.16, 0.02, length(fract(g) - 0.5));
	col += vec3(0.7, 0.8, 1.0) * step(0.985, st) * dot_ * smoothstep(0.1, 0.5, d.y) * (1.0 - cloud) * 0.7 * (1.0 - disc);
	if (d.y < 0.0) col = mix(vec3(0.075, 0.115, 0.150) + vec3(0.42, 0.58, 0.74) * halo * 0.3, vec3(0.01, 0.018, 0.024), clamp(-d.y * 4.0, 0.0, 1.0));
	COLOR = col;
}
