shader_type spatial;
// Everything far from the road: slabs and grass, a diner's floor, red rock, lava.
uniform int kind = 0; uniform vec3 a : source_color; uniform vec3 b : source_color; uniform vec3 seam : source_color; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }
void fragment() {
	float fine = texture(noise, w.xz * 0.35).r, big = texture(noise, w.xz * 0.02).r; vec3 c; float rough = 1.0; float fw = fwidth(w.x) + fwidth(w.z);
	if (kind == 0) {
		vec2 q = w.xz / 6.0; vec2 f = abs(fract(q) - 0.5); vec2 id = floor(q); float h = fract(sin(dot(id, vec2(12.9, 78.2))) * 4375.5); vec3 slab = a * (0.86 + 0.20 * h) * (0.72 + 0.50 * fine); slab *= 1.0 - 0.55 * smoothstep(0.485, 0.495, max(f.x, f.y)) * (1.0 - smoothstep(0.2, 1.2, fw));
		vec2 cell = floor(w.xz / 17.0); float k = fract(sin(dot(cell, vec2(41.3, 17.7))) * 4375.5); vec2 p = (fract(w.xz / 17.0) - 0.5) * 17.0; float an = atan(p.y, p.x); float r = length(p) + 0.9 * sin(an * 5.0 + k * 9.0) + 0.6 * sin(an * 12.0 + k * 30.0); vec3 ink = k < 0.78 ? vec3(0.95, 0.20, 0.02) : k < 0.87 ? vec3(0.03, 0.45, 0.40) : k < 0.94 ? vec3(0.26, 0.06, 0.80) : vec3(0.95, 0.48, 0.03); slab = mix(slab, ink * (0.6 + 0.5 * fine), smoothstep(4.4, 4.2, r) * step(0.70, k) * 0.9);
		float blade = texture(noise, w.xz * 1.3).r; vec3 grass = b * (0.45 + 0.80 * blade) * (0.70 + 0.60 * big); float green = smoothstep(0.50, 0.54, big + 0.05 * fine + 0.5 * smoothstep(0.985, 0.95, n.y)); c = mix(slab, grass, green);
	} else if (kind == 1) { vec2 t = w.xz / 16.0; float ch = mod(floor(t.x) + floor(t.y), 2.0); vec2 f = abs(fract(t) - 0.5); c = mix(a, b, ch) * (0.92 + 0.16 * big); c *= 1.0 - 0.45 * smoothstep(0.485, 0.495, max(f.x, f.y)); rough = 0.22; }
	else if (kind == 2) { float h = w.y * 0.5; float side = smoothstep(0.80, 0.50, n.y); float lay = 0.72 + 0.28 * smoothstep(0.1, 0.3, abs(fract(h + 0.25 * big + 0.05 * sin(w.x * 0.7)) - 0.5) * 2.0); c = mix(a * (0.62 + 0.50 * fine) * (0.62 + 0.75 * big), b * lay * (0.70 + 0.5 * fine), side); float hot = smoothstep(2.4, 0.0, w.y + 3.4); c = mix(c, vec3(0.10, 0.03, 0.03), hot * 0.6); EMISSION = vec3(1.0, 0.20, 0.02) * hot * hot * 0.45; }
	else { vec2 q = w.xz * 0.035; float t = TIME * 0.012; float r1 = texture(noise, q + vec2(t, -t * 0.6)).r, r2 = texture(noise, q * 2.3 - vec2(t * 0.8, t)).r; float skin = smoothstep(0.42, 0.56, r1 * 0.6 + r2 * 0.4); c = mix(vec3(1.0, 0.42, 0.04), vec3(0.16, 0.025, 0.02), skin); EMISSION = mix(vec3(1.0, 0.30, 0.02) * (1.0 + 0.9 * (1.0 - skin)), vec3(0.10, 0.01, 0.0), skin); }
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = rough < 0.5 ? 0.4 : 0.05;
}
