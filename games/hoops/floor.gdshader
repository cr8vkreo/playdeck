shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A painted street court: worn asphalt, colour under the paint, lines that have been walked on.
uniform vec3 ground : source_color = vec3(0.17, 0.18, 0.20);
uniform vec3 field : source_color = vec3(0.10, 0.27, 0.36);
uniform vec3 lane : source_color = vec3(0.72, 0.25, 0.12);
uniform vec3 mark : source_color = vec3(0.93, 0.92, 0.88);
uniform vec3 neon : source_color = vec3(0.2, 1.0, 0.75);
uniform float dark = 0.0;
uniform float wet = 0.0;
uniform float pool = 0.0;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(float d, float w) { float a = fwidth(d) + 0.002; return 1.0 - smoothstep(w * 0.5 - a * 0.5, w * 0.5 + a, abs(d)); }
float box(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }
void fragment() {
	vec2 p = at.xz; float g1 = texture(grain, p * 0.83).r; float g2 = texture(grain, p * 0.11).r; float g3 = texture(grain, p * 0.031 + 0.4).r; float fine = texture(grain, p * 3.7).r;
	float court = box(p - vec2(0.0, 5.41), vec2(7.5, 6.985)); float wear = smoothstep(0.30, 0.62, g2 * 0.6 + g3 * 0.55);
	vec3 c = ground * (0.72 + 0.55 * g1) * (0.80 + 0.4 * g2);
	float inside = 1.0 - smoothstep(-0.01, 0.01, court); float painted = inside * mix(0.72, 1.0, wear) * smoothstep(0.16, 0.34, g1 + 0.12);
	vec3 paint = field; float key = box(p - vec2(0.0, 2.1125), vec2(2.45, 3.6875)); paint = mix(paint, lane, 1.0 - smoothstep(-0.01, 0.01, key));
	float mid = length(p - vec2(0.0, 5.80)); paint = mix(paint, lane * 0.75, (1.0 - smoothstep(1.79, 1.81, mid)) * step(5.80, p.y));
	float hoop = length(p); float arc = p.y < 2.75 ? abs(p.x) - 6.70 : hoop - 7.24; paint = mix(paint, field * 2.2, smoothstep(-0.01, 0.01, arc));
	c = mix(c, paint * (0.80 + 0.28 * g1) * (0.86 + 0.2 * g3), painted * 0.90);
	// where the shoes have been, the black has gone grey
	float feet = exp(-dot(p - vec2(0.0, 1.6), p - vec2(0.0, 1.6)) * 0.10) + 0.6 * exp(-pow(abs(arc) - 0.2, 2.0) * 3.0); c = mix(c, ground * (0.42 + 0.4 * g1), inside * clamp(feet, 0.0, 1.0) * smoothstep(0.45, 0.75, g1 * 0.6 + fine * 0.45) * 0.42);
	float l = 0.0; l = max(l, line(court, 0.06)); l = max(l, line(key, 0.06)); l = max(l, line(mid - 1.80, 0.06) * step(5.80, p.y)); l = max(l, line(arc, 0.06) * step(-1.575, p.y) * inside);
	l = max(l, line(hoop - 1.25, 0.05) * step(-0.0, p.y)); float dash = step(0.5, fract(atan(p.x, p.y - 5.80) * 4.2)); l = max(l, line(mid - 1.80, 0.05) * step(p.y, 5.80) * dash);
	for (int i = 0; i < 4; i++) { float z = 0.55 + float(i) * 0.95; l = max(l, line(p.y - z, 0.05) * step(2.45, abs(p.x)) * step(abs(p.x), 2.62)); }
	float whole = l * mix(0.55, 1.0, smoothstep(0.28, 0.5, g2 * 0.7 + g1 * 0.35)); c = mix(c, mark * (0.82 + 0.25 * g1), whole);
	// hairline cracks, filled with tar
	float cr = abs(texture(grain, p * 0.043 + 0.17).r - texture(grain, p * 0.051 + 0.71).r); float crack = 1.0 - smoothstep(0.0, 0.006 + fwidth(cr), cr); c *= 1.0 - 0.40 * crack * smoothstep(0.55, 0.66, g3);
	float edge = smoothstep(0.0, 2.4, min(min(9.3 - abs(p.x), p.y + 3.1), 14.4 - p.y)); c *= mix(0.55, 1.0, edge);
	float light = mix(1.0, 0.45 + 0.9 * exp(-dot(p - vec2(0.0, 4.2), p - vec2(0.0, 4.2)) * 0.012), pool);
	float puddle = wet * smoothstep(0.52, 0.60, g3 * 0.75 + g2 * 0.3) * (1.0 - 0.6 * inside);
	ALBEDO = c * light * mix(1.0, 0.16, dark) * (1.0 - 0.35 * puddle);
	float mixn = (fine - 0.5) * 0.10 + (g1 - 0.5) * 0.12; ROUGHNESS = clamp(mix(0.90, 0.66, painted) + mixn - 0.30 * wet - 0.5 * puddle, 0.06, 1.0); SPECULAR = mix(0.36, 0.13 + 0.45 * wet, painted);
	float halo = exp(-abs(arc) * 7.0) * inside + exp(-abs(key) * 9.0) + exp(-abs(court) * 7.0) * 0.8;
	EMISSION = neon * dark * (l * 1.5 + halo * 0.22);
}
