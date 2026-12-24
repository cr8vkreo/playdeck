shader_type spatial;
// The track, sewn, tiled or cut from card. UV: across and along in metres. UV2: half the road's width, and how far the felt goes beyond.
uniform int kind = 0;                    // 0 felt, 1 kitchen, 2 cardboard, 3 lantern ribbon
uniform vec3 base : source_color; uniform vec3 beside : source_color; uniform vec3 kerb_a : source_color; uniform vec3 kerb_b : source_color; uniform vec3 seam : source_color;
uniform float long = 800.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(float v, float at, float wide, float soft) { return smoothstep(wide + soft, wide, abs(v - at)); }
void fragment() {
	float d = UV.x, s = UV.y, half_ = UV2.x, a = abs(d); float soft = clamp(fwidth(d) * 1.2, 0.01, 0.4); float softs = clamp(fwidth(s) * 1.2, 0.01, 0.8);
	float fine = texture(noise, w.xz * 0.55).r, big = texture(noise, w.xz * 0.045).r; vec3 c; float rough = 0.95; float glow = 0.0; vec3 bump = vec3(0.0);
	float on = smoothstep(half_ + soft, half_ - soft, a); float calm = 1.0 - smoothstep(0.1, 0.5, fwidth(s));
	if (kind == 0) {
		c = base * (0.82 + 0.34 * fine) * (0.93 + 0.14 * big); vec2 cell = vec2(floor((d + half_) / (half_ * 0.667)), floor(s / 9.0)); float h = fract(sin(dot(cell, vec2(12.9, 78.2))) * 4375.5); c *= 0.93 + 0.14 * h;
		float u = fract(s / 9.0) * 9.0; float dl = min(abs(d - half_ * 0.333), abs(d + half_ * 0.333)); float st = max(line(dl, 0.0, 0.045, soft) * step(fract(s * 0.9), 0.62), line(min(u, 9.0 - u), 0.0, 0.05, softs) * step(fract(d * 0.9), 0.62)); c = mix(c, seam, st * 0.75 * on * calm);
		vec3 g = beside * (0.72 + 0.5 * fine) * (0.86 + 0.28 * big); c = mix(g, c, on); bump = (vec3(fine, texture(noise, w.xz * 0.55 + 0.4).r, 0.5) - 0.5) * 0.35;
	} else if (kind == 1) {
		vec2 t = vec2(d, s) / 1.75; vec2 id = floor(t); vec2 f = abs(fract(t) - 0.5); float ch = mod(id.x + id.y, 2.0); c = mix(base, base * vec3(0.62, 0.68, 0.80), ch); float g = smoothstep(0.47 - soft * 0.4, 0.485, max(f.x, f.y)); c = mix(c, base * 0.42, g * calm); c *= 0.95 + 0.1 * big; rough = mix(0.28, 0.9, g);
		float grain = texture(noise, vec2(d * 0.30, s * 0.022)).r; vec3 wood = beside * (0.62 + 0.62 * grain); wood *= 1.0 - 0.35 * line(fract(d * 0.5), 0.5, 0.012, soft * 0.5); c = mix(wood, c, on); if (on < 0.5) rough = 0.5;
	} else if (kind == 2) {
		c = base * (0.90 + 0.18 * big) * (0.94 + 0.12 * fine); c *= 0.97 + 0.03 * sin(s * 11.0) * calm; float u = fract(s / 14.0) * 14.0; float tape = step(abs(u - 7.0), 0.55) * step(a, half_ - 1.0 + 0.10 * sin(s * 30.0)); c = mix(c, mix(c, vec3(0.95, 0.88, 0.68), 0.55), tape * on);
		c = mix(c, base * 0.62, line(u, 0.4, 0.05, softs) * on * calm); float dash = step(fract(s / 5.0), 0.5); c = mix(c, vec3(0.98, 0.95, 0.88), line(d, 0.0, 0.10, soft) * dash * 0.8 * (1.0 - tape));
		vec3 g = beside * (0.82 + 0.3 * big) * (0.9 + 0.2 * fine); c = mix(g, c, on);
	} else {
		vec2 cell = floor(vec2(d / 2.4, s / 2.4)); vec2 f = fract(vec2(d / 2.4, s / 2.4)) - 0.5; float h = fract(sin(dot(cell, vec2(41.3, 17.7))) * 4375.5); c = mix(base, base * 1.35, h); float r = length(f); float q = atan(f.y, f.x); float star = smoothstep(0.30, 0.26, r * (1.0 + 0.32 * cos(q * 5.0 + h * 6.0))); 
		vec3 hue = 0.5 + 0.5 * cos(6.2832 * (s / long * 6.0 + vec3(0.0, 0.33, 0.67))); c = mix(c, mix(seam, hue, 0.55), star * step(0.55, h) * calm); glow = star * step(0.55, h) * calm * 0.9; c *= 0.86 + 0.28 * fine; c = mix(c, seam, line(max(abs(f.x), abs(f.y)), 0.5, 0.012, soft * 0.4) * 0.4 * calm);
		float edge = line(a, half_ - 0.55, 0.12, soft); c = mix(c, hue, edge); glow = max(glow, edge * 1.6);
	}
	if (kind != 3) { float kr = step(half_ - 0.75, a) * step(a, half_ + 0.02); float alt = smoothstep(-0.08, 0.08, sin(s * 1.5708)); vec3 kc = mix(kerb_a, kerb_b, mix(0.5, alt, calm)); c = mix(c, kc * (0.86 + 0.24 * fine), kr); bump += vec3(0.0); if (kr > 0.5) { rough = 0.7; } }
	// The line where it starts.
	float ss = s > long * 0.5 ? s - long : s; if (a < half_ - 0.75 && abs(ss) < 1.3) { float ch = mod(floor(d / 0.65) + floor((ss + 1.3) / 0.65), 2.0); c = mix(vec3(0.08, 0.08, 0.11), vec3(0.96), ch); }
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz); ALBEDO = c; ROUGHNESS = rough; SPECULAR = rough < 0.5 ? 0.5 : 0.12; EMISSION = c * glow;
}
