shader_type spatial;
// Everything far from the road: sewn fields, a kitchen floor, card mesas.
uniform int kind = 0; uniform vec3 a : source_color; uniform vec3 b : source_color; uniform vec3 seam : source_color; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }
void fragment() {
	float fine = texture(noise, w.xz * 0.35).r, big = texture(noise, w.xz * 0.02).r; vec3 c; float rough = 1.0; float fw = fwidth(w.x) + fwidth(w.z);
	if (kind == 0) { vec2 q = w.xz / 22.0 + vec2(big, fine * 0.1) * 0.25; vec2 id = floor(q); float h = fract(sin(dot(id, vec2(12.9, 78.2))) * 4375.5); vec2 f = abs(fract(q) - 0.5); c = mix(a, b, h) * (0.78 + 0.44 * fine); float e = max(f.x, f.y); float along = f.x > f.y ? w.z : w.x; c = mix(c, c * 0.72, smoothstep(0.47, 0.5, e)); c = mix(c, seam, smoothstep(0.006, 0.002, abs(e - 0.455)) * step(fract(along * 0.6), 0.6) * (1.0 - smoothstep(0.2, 0.9, fw))); }
	else if (kind == 1) { vec2 t = w.xz / 16.0; float ch = mod(floor(t.x) + floor(t.y), 2.0); vec2 f = abs(fract(t) - 0.5); c = mix(a, b, ch) * (0.92 + 0.16 * big); c *= 1.0 - 0.45 * smoothstep(0.485, 0.495, max(f.x, f.y)); rough = 0.35; }
	else { float h = w.y * 0.5; float band = fract(h); float ply = sin(w.x * 1.6 + w.z * 1.6) * 0.3; float side = smoothstep(0.75, 0.45, n.y); c = mix(a * (0.86 + 0.28 * big), mix(b * 0.62, b * 1.08, smoothstep(0.08, 0.16, abs(band - 0.5 - ply))), side) * (0.92 + 0.16 * fine); }
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = rough < 0.5 ? 0.4 : 0.05;
}
