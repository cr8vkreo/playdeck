shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// A painted street court: asphalt with stones in it, colour rolled over it that fills the holes and shines a little, lines painted last.
uniform vec3 ground : source_color = vec3(0.17, 0.18, 0.20);
uniform vec3 field : source_color = vec3(0.10, 0.27, 0.36);
uniform vec3 lane : source_color = vec3(0.72, 0.25, 0.12);
uniform vec3 mark : source_color = vec3(0.86, 0.85, 0.80);
uniform vec3 neon : source_color = vec3(0.2, 1.0, 0.75);
uniform float dark = 0.0;
uniform float wet = 0.0;
uniform float pool = 0.0;         // night: four lamps, each with its own pool of light
uniform vec3 lamp_a : source_color = vec3(1.0, 0.80, 0.52);
uniform vec3 lamp_b : source_color = vec3(0.80, 0.88, 1.0);
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D stones : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float line(float d, float w) { float a = fwidth(d) + 0.0008; return clamp((w * 0.5 - abs(d)) / a + 0.5, 0.0, 1.0); }
float inside_(float d) { return clamp(0.5 - d / (fwidth(d) + 0.0008), 0.0, 1.0); }
float box(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }
void fragment() {
	vec2 p = at.xz; float g1 = texture(grain, p * 0.83).r; float g2 = texture(grain, p * 0.11).r; float g3 = texture(grain, p * 0.031 + 0.4).r;
	vec3 st = texture(stones, p * 0.85).rgb; vec2 lean = st.rg * 2.0 - 1.0; float up = clamp(1.0 - dot(lean, lean) * 0.9, 0.0, 1.0);
	float court = box(p - vec2(0.0, 5.41), vec2(7.5, 6.985)); float inside = inside_(court);
	// where feet have been most, the paint is thin and stones look through
	float feet = exp(-dot(p - vec2(0.0, 1.4), p - vec2(0.0, 1.4)) * 0.09); float worn = smoothstep(0.62, 0.92, g1 * 0.55 + g2 * 0.35 + feet * 0.22);
	vec3 bare = ground * (0.80 + 0.36 * g1) * (0.86 + 0.28 * g2) * (0.72 + 0.34 * up); float painted = inside * (1.0 - 0.16 * worn);
	vec3 paint = field; float key = box(p - vec2(0.0, 2.1125), vec2(2.45, 3.6875)); paint = mix(paint, lane, inside_(key));
	float mid = length(p - vec2(0.0, 5.80)); paint = mix(paint, lane * 0.78, inside_(mid - 1.80) * step(5.80, p.y));
	float hoop = length(p); float arc = p.y < 2.75 ? abs(p.x) - 6.70 : hoop - 7.24; paint = mix(paint, mix(vec3(dot(field, vec3(0.3, 0.5, 0.2))), field, 0.60) * 1.9, inside * (1.0 - inside_(arc)));
	vec3 c = mix(bare, paint * (0.90 + 0.14 * g1) * (0.92 + 0.14 * g3) * (0.84 + 0.18 * up), painted);
	float l = 0.0; l = max(l, line(court, 0.06)); l = max(l, line(key, 0.055)); l = max(l, line(mid - 1.80, 0.055) * step(5.80, p.y)); l = max(l, line(arc, 0.06) * step(-1.575, p.y) * inside);
	l = max(l, line(hoop - 1.25, 0.05) * step(-0.0, p.y)); float dash = step(0.5, fract(atan(p.x, p.y - 5.80) * 4.2)); l = max(l, line(mid - 1.80, 0.05) * step(p.y, 5.80) * dash);
	for (int i = 0; i < 4; i++) { float z = 0.55 + float(i) * 0.95; l = max(l, line(p.y - z, 0.05) * step(2.45, abs(p.x)) * step(abs(p.x), 2.62)); }
	float whole = l * mix(1.0, 0.62, worn); c = mix(c, mark * (0.90 + 0.12 * g1) * (0.88 + 0.12 * up), whole);
	float edge = smoothstep(0.0, 2.2, min(min(9.6 - abs(p.x), p.y + 3.3), 14.7 - p.y)); c *= mix(0.50, 1.0, edge);
	vec3 light = vec3(1.0);
	float puddle = wet * smoothstep(0.52, 0.60, g3 * 0.75 + g2 * 0.3) * (1.0 - 0.75 * inside);
	float skin = max(painted, whole); lean *= mix(0.70, 0.17, skin) * (1.0 - puddle); vec3 n = normalize(vec3(lean.x, 1.0, lean.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float rough = clamp(mix(0.95, 0.66, skin) + (g1 - 0.5) * 0.10 + 0.10 * worn - 0.20 * wet - 0.40 * puddle, 0.07, 1.0); vec3 shine = vec3(0.0);
	if (pool > 0.0) {
		vec3 eye = normalize(at - CAMERA_POSITION_WORLD); vec3 r = reflect(eye, normalize(vec3(lean.x * 0.45, 1.0, lean.y * 0.45))); light = vec3(0.34, 0.35, 0.42); float fr = 0.04 + 0.96 * pow(1.0 - clamp(-eye.y, 0.0, 1.0), 4.0);
		for (int i = 0; i < 4; i++) {
			vec2 s = vec2(i < 2 ? -1.0 : 1.0, (i & 1) == 0 ? 0.0 : 1.0); vec3 tone = s.x < 0.0 ? lamp_a : lamp_b; vec2 q = p - vec2(s.x * 3.9, mix(1.7, 8.6, s.y)); light += tone * 1.15 * exp(-dot(q, q) * 0.075);
			// the lamp itself lies on the wet ground as a long streak
			vec3 to = normalize(vec3(s.x * 10.75, 8.4, mix(-1.0, 11.5, s.y)) - at); float a = dot(normalize(r.xz + 1e-4), normalize(to.xz)); float up_ = r.y - to.y; shine += tone * exp((a - 1.0) * 160.0 - up_ * up_ * 14.0) * fr;
		}
		light = mix(vec3(1.0), light, pool); shine *= wet * mix(0.5, 1.0, puddle + 0.5 * skin) * 2.2 * (0.6 + 0.4 * g1);
	}
	ALBEDO = c * light * mix(1.0, 0.16, dark) * (1.0 - 0.35 * puddle);
	ROUGHNESS = rough; SPECULAR = mix(0.12, 0.17 + 0.35 * wet, skin);
	float halo = exp(-abs(arc) * 7.0) * inside + exp(-abs(key) * 9.0) + exp(-abs(court) * 7.0) * 0.8;
	EMISSION = neon * dark * (l * 1.5 + halo * 0.22) + shine * (1.0 - 0.85 * dark);
}
