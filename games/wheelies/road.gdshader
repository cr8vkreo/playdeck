shader_type spatial;
// The track. UV: across and along in metres. UV2: half the road's width, and how far the felt goes beyond.
uniform int kind = 3;                    // 3 lantern ribbon, 4 street, 5 diner counter, 6 burnt rock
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
	if (kind == 4) {
		c = base * (0.80 + 0.36 * fine) * (0.82 + 0.36 * big); rough = 0.82; float crack = texture(noise, w.xz * 0.11).r; c *= 1.0 - 0.45 * smoothstep(0.012, 0.0, abs(crack - 0.5)) * calm;
		vec2 cell = vec2(floor(d / 5.0), floor(s / 13.0)); float h = fract(sin(dot(cell, vec2(12.9, 78.2))) * 4375.5), h2 = fract(h * 77.7); vec2 f = vec2(fract(d / 5.0) - 0.3 - 0.4 * h2, (fract(s / 13.0) - 0.5) * 2.6) * 5.0; float an = atan(f.y, f.x); float r = length(f) - 0.55 * h2 - 0.35 * sin(an * 5.0 + h * 9.0) - 0.22 * sin(an * 11.0 + h * 20.0) - 0.5 * fine; vec3 ink = h2 < 0.33 ? kerb_a : h2 < 0.66 ? vec3(0.02, 0.50, 0.43) : vec3(0.25, 0.05, 0.85); c = mix(c, ink * (0.7 + 0.5 * fine), smoothstep(0.9 + soft, 0.9, r) * step(0.70, h) * 0.85);
		float worn = smoothstep(0.30, 0.52, fine); c = mix(c, seam, (line(d, -0.16, 0.07, soft) + line(d, 0.16, 0.07, soft)) * worn * 0.9); c = mix(c, vec3(0.86, 0.84, 0.80), line(a, half_ * 0.55, 0.07, soft) * step(fract(s / 6.0), 0.45) * worn * 0.8); c = mix(c, vec3(0.9), line(a, half_ - 1.05, 0.08, soft) * worn);
		vec3 g = beside * (0.72 + 0.44 * fine) * (0.80 + 0.40 * big); g *= 1.0 - 0.5 * line(fract(s / 4.0), 0.5, 0.008, softs * 0.25) * calm; c = mix(g, c, on); bump = (vec3(fine, texture(noise, w.xz * 0.55 + 0.4).r, 0.5) - 0.5) * 0.22;
	} else if (kind == 5) {
		vec2 t = vec2(d, s) / 1.75; vec2 id = floor(t); vec2 f = abs(fract(t) - 0.5); float ch = mod(id.x + id.y, 2.0); c = mix(base, vec3(0.13, 0.035, 0.09), ch) * (0.9 + 0.2 * big); float g = smoothstep(0.47 - soft * 0.4, 0.485, max(f.x, f.y)); c = mix(c, vec3(0.16, 0.13, 0.20), g * calm * 0.8); rough = mix(0.16, 0.7, g);
		vec3 lamp = d < 0.0 ? seam : kerb_a; float tube = line(a, half_ - 1.05, 0.07, soft); float halo = exp(-max(0.0, half_ - 1.05 - a) * 1.1) * on; c += lamp * halo * 0.22; c = mix(c, mix(lamp, vec3(1.0), 0.35), tube); glow = tube * 1.6 + halo * 0.25;
		float ribs = 0.55 + 0.45 * sin((a - half_) * 16.0) * calm; vec3 ch2 = beside * (0.45 + 0.75 * ribs); c = mix(ch2, c, on); if (on < 0.5) rough = 0.22;
	} else if (kind == 6) {
		c = base * (0.70 + 0.50 * fine) * (0.72 + 0.56 * big); rough = 0.9; float k1 = texture(noise, w.xz * 0.06).r; float vein = smoothstep(0.016, 0.0, abs(k1 - 0.5)) * smoothstep(0.35, 0.75, a / half_) * calm; float ember = 0.7 + 0.3 * sin(TIME * 1.6 + w.x * 0.4 + w.z * 0.3); c = mix(c, base * 0.35, smoothstep(0.045, 0.0, abs(k1 - 0.5)) * calm);
		c = mix(c, vec3(0.95, 0.83, 0.62), line(d, 0.0, 0.10, soft) * step(fract(s / 5.0), 0.5) * smoothstep(0.28, 0.5, fine) * 0.85); vec3 g = beside * (0.66 + 0.50 * fine) * (0.72 + 0.56 * big); c = mix(g, c, on); c = mix(c, vec3(1.0, 0.24, 0.02), vein); glow = vein * 1.7 * ember; bump = (vec3(fine, texture(noise, w.xz * 0.55 + 0.4).r, 0.5) - 0.5) * 0.4;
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
