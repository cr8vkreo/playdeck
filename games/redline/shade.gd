extends RefCounted
# All the light in the game is worked out here: one sky picture, one sun, one haze, and shaders that share them.
const COMMON := """shader_type spatial;
render_mode unshaded, shadows_disabled%s;
uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_enable, hint_default_black; uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3); uniform vec3 sun = vec3(1.0); uniform vec3 amb = vec3(0.3); uniform vec3 hazecol = vec3(0.5); uniform float haze = 0.001; uniform float night = 0.0; uniform vec4 mist = vec4(0.0);          // it lies in the valley: where, how high, how thick, and whether at all
vec3 env(vec3 d, float lod) { return textureLod(sky, vec2(atan(d.x, d.z) * 0.15915494 + 0.5, acos(clamp(d.y, -1.0, 1.0)) * 0.31830989), lod).rgb; }
vec3 far(vec3 c, vec3 wp, vec3 cam) { vec3 d = wp - cam; float l = length(d); d /= max(l, 0.001); float thick = pow(l * haze, 1.35); if (mist.w > 0.0) { float k = clamp(d.y * l / mist.y, -20.0, 20.0); float e = abs(k) < 0.001 ? 1.0 : (1.0 - exp(-k)) / k; thick += l * mist.z * exp(-(cam.y - mist.x) / mist.y) * e; return mix(c, env(vec3(d.x, -0.035, d.z), 4.0) * mist.w, 1.0 - exp(-thick)); } float f = 1.0 - exp(-thick); vec3 h = hazecol * (1.0 + 0.9 * pow(max(dot(d, sun_dir), 0.0), 6.0) * (1.0 - night)); return mix(c, h, f * clamp(1.0 - d.y * 1.6, 0.0, 1.0)); }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
varying vec3 wp; varying vec3 wn;
uniform float moon = 0.0; uniform sampler2D chart : filter_linear, repeat_disable, hint_default_black; uniform vec4 plot = vec4(0.0, 0.0, 1.0, 1.0); uniform vec4 lampcar = vec4(0.0); uniform vec3 lampdir = vec3(0.0, 0.0, 1.0); uniform vec4 lampcar2 = vec4(0.0); uniform vec3 lampdir2 = vec3(0.0, 0.0, 1.0);
vec3 cone(vec3 p, vec3 N, vec4 at, vec3 way) { if (at.w <= 0.0) return vec3(0.0); vec3 q = p - at.xyz; float f = dot(q, way); float s = length(q - way * f); return vec3(1.0, 0.94, 0.82) * at.w * smoothstep(1.0, 9.0, f) * exp(-f * 0.032) * exp(-pow(s / (1.8 + f * 0.27), 2.0)) * (0.35 + 0.65 * max(dot(N, -normalize(q)), 0.0)); }
// A mountain by night: the picture from above says where the moon gets through the trees and where lamps stand; cars bring their own light.
varying vec3 dome; varying vec4 fog;
vec3 above(vec3 n) { return moon > 0.5 ? env(normalize(n + vec3(0.0, 0.35, 0.0)), 6.0) : vec3(0.0); }
vec4 foggy(vec3 p, vec3 cam) { if (mist.w <= 0.0) return vec4(0.0); vec3 d = p - cam; float l = length(d); d /= max(l, 0.001); float k = clamp(d.y * l / mist.y, -20.0, 20.0); float e = abs(k) < 0.001 ? 1.0 : (1.0 - exp(-k)) / k; return vec4(env(vec3(d.x, -0.035, d.z), 4.0), 1.0 - exp(-pow(l * haze, 1.35) - l * mist.z * exp(-(cam.y - mist.x) / mist.y) * e)); }
vec3 veil(vec3 c, vec3 p, vec3 cam) { return mist.w > 0.0 ? mix(c, fog.rgb, fog.a) : far(c, p, cam); }
vec3 moonlit(vec3 p, vec3 N, float soft, float low) { vec3 m = textureLod(chart, (p.xz - plot.xy) / plot.zw, 0.0).rgb; m.gb *= m.gb; float nl = dot(N, sun_dir); return dome * 2.3 + amb * (2.3 + 0.9 * N.y) + sun * 3.4 * mix(max(nl, 0.0), clamp(nl * 0.5 + 0.5, 0.0, 1.0), soft) * m.r + (vec3(1.0, 0.55, 0.22) * m.g * (2.2 + 0.8 * N.y) + vec3(0.45, 0.75, 1.0) * m.b * 0.8) * low + cone(p, N, lampcar, lampdir) + cone(p, N, lampcar2, lampdir2); }
"""
const ROAD := """
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D light : source_color, filter_linear, repeat_disable; uniform sampler2D glow : source_color, filter_linear_mipmap, repeat_enable;
uniform float len = 1000.0; uniform float half_ = 8.0; uniform float lw = 10.0; uniform float wet = 0.0; uniform vec3 tone = vec3(0.05); uniform vec3 kerb = vec3(0.6, 0.03, 0.02); uniform float clock = 0.0; uniform float snow = 0.0; uniform vec4 cops[4];
varying vec3 tr; varying vec3 tf;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; dome = above(normalize(wn)); tr = TANGENT.xyz; tf = BINORMAL; }
vec3 mirror(vec3 r, float lod, vec2 at) {     // where the look, thrown back by the wet road, meets the houses
	vec3 q = vec3(dot(r, tf), max(dot(r, wn), 0.02), dot(r, tr)); float side = q.z > 0.0 ? 1.0 : -1.0; float t = (side * (half_ + 5.0) - at.y) / (abs(q.z) < 0.004 ? 0.004 * side : q.z); float s = (at.x + q.x * t) / len; float h = q.y * t / 40.0; vec3 c = vec3(0.0);
	if (h < 1.0 && t < 260.0) { float row = clamp(h, 0.012, 0.985) * 0.5 + (side > 0.0 ? 0.5 : 0.0); c = textureLod(glow, vec2(s, row), lod).rgb * (1.0 - smoothstep(120.0, 260.0, t)); }
	return c; }
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD; vec3 V = normalize(cam - wp); float dist = length(cam - wp); vec3 g = texture(grain, UV * 0.21).rgb; vec3 big = texture(grain, UV * vec2(0.013, 0.031)).rgb; float d = UV.y; float a = abs(d); float crisp = exp(-dist * 0.02);
	vec3 base = tone * (0.66 + 0.5 * mix(0.5, g.r, crisp) + 0.42 * (big.g - 0.5)); float worn = exp(-pow((abs(UV2.x) - 0.85) / 0.42, 2.0)) * UV2.y; base *= 1.0 - 0.42 * worn * (0.7 + 0.6 * big.g); base = mix(base, base * 0.55, step(0.965, fract(UV.x / 37.0 + 0.3 * floor(d / 4.0))) * 0.5);
	float aa = max(fwidth(d), 0.01); float line = smoothstep(0.09 + aa, 0.09, abs(a - half_ + 0.45)); float lw_ = (half_ - 0.45) / 3.0; float near_ = abs(a - floor(a / lw_ + 0.5) * lw_) + 9.0 * step(2.5, a / lw_); line = max(line, smoothstep(0.07 + aa, 0.07, near_) * step(fract(UV.x / 12.0), 0.42) * (1.0 - COLOR.r)); base = mix(base, vec3(0.55, 0.54, 0.50) * (0.75 + 0.4 * g.r), line * (0.72 + 0.3 * big.b)); float smooth_ = line * 0.3;
	if (a > half_ - 0.05) { float k = step(0.5, fract(UV.x / 3.0)); vec3 kc = mix(vec3(0.62), kerb, k) * (0.8 + 0.3 * g.r); base = mix(base * 0.9, kc, COLOR.r * smoothstep(half_ - 0.05, half_, a) * step(a, half_ + 0.95)); }
	if (snow > 0.0) { float q = smoothstep(half_ - 1.7, half_ + 0.15, a + 2.2 * (big.r - 0.5) + 1.2 * (g.r - 0.5)); q = max(q, smoothstep(0.52, 0.74, big.b + 0.30 * (g.g - 0.5)) * 0.42 * (1.0 - 0.85 * worn)); q = max(q, 0.10 * (1.0 - worn)); q *= 1.0 - COLOR.g; base = mix(base, vec3(0.60, 0.65, 0.74) * (0.9 + 0.2 * g.g), q * snow); }
	vec3 N = normalize(wn); vec3 n2 = (texture(relief, UV * 0.33).rgb + texture(relief, UV.yx * 0.91).rgb) - 1.0; float puddle = wet * smoothstep(0.44, 0.60, big.b + 0.10 * (texture(grain, UV * 0.05).b - 0.5) - 0.16 * worn); vec3 Nb = normalize(N + (tf * n2.x + tr * n2.y) * mix(0.17, 0.10, max(puddle, wet * 0.62)) * crisp);
	vec3 lm = textureLod(light, vec2(UV.x / len, clamp((d + lw) / (2.0 * lw), 0.02, 0.98)), 0.0).rgb; float nl = max(dot(Nb, sun_dir), 0.0); vec3 R = reflect(-V, Nb); R.y = abs(R.y); float nv = max(dot(Nb, V), 0.0); vec3 c;
	float dry = 1.0 - wet * 0.35 - puddle * 0.25; float F = 0.03 + 0.97 * pow(1.0 - nv, 5.0);
	if (moon > 0.5) { base *= 1.0 - 0.45 * smooth_ / 0.3 * step(0.01, smooth_); float damp = mix(0.35, 1.0, smoothstep(0.40, 0.62, big.b + 0.12 * (texture(grain, UV * 0.05).b - 0.5))) * wet; vec3 Nw = normalize(mix(N, Nb, 0.35)); float up_ = pow(1.0 - max(dot(Nw, V), 0.0), 3.4); vec3 Rw = reflect(-V, Nw); vec2 on = vec2(dot(Rw, tf), dot(Rw, tr)) / max(Rw.y, 0.10); vec3 far_lm = textureLod(light, vec2((UV.x + on.x * 4.0) / len, clamp((d + on.y * 4.0 + lw) / (2.0 * lw), 0.02, 0.98)), 0.0).rgb; base *= 1.0 - 0.45 * damp; c = base * (dome * 1.1 + amb + lm * vec3(2.4, 2.3, 2.1)) + (env(Rw, mix(4.0, 1.2, damp)) * 0.36 + far_lm * far_lm * 1.0) * damp * (0.03 + 0.62 * up_) + base * cone(wp, vec3(0.0, 1.0, 0.0), lampcar, lampdir) * 2.2; vec3 H = normalize(V + sun_dir); c += (env(R, 3.5) * 1.6 + lm * vec3(1.0, 0.9, 0.8) * 0.35) * (0.02 + 0.9 * pow(1.0 - nv, 4.0)) * 0.55 + sun * pow(max(dot(Nb, H), 0.0), 40.0) * 0.6 * lm.b + base * cone(wp, N, lampcar2, lampdir2) * 1.4; }
	else if (night > 0.5) { c = base * dry * (amb + lm * 3.4); float m = mix(0.30, 1.0, puddle) * wet; vec3 Rs = reflect(-V, normalize(mix(N, Nb, 0.55))); vec3 z = mirror(Rs, mix(3.2, 1.2, puddle), UV); c += (min(z, vec3(0.75)) * 0.95 + env(Rs, 3.0)) * m * (0.09 + 0.80 * pow(1.0 - nv, 2.8)); }
	else { c = base * (amb * (0.95 + 0.05 * lm.r) + sun * nl * lm.r); c += env(R, 4.0) * F * (0.38 + smooth_) * (0.35 + 0.65 * lm.r); vec3 H = normalize(V + sun_dir); c += sun * pow(max(dot(Nb, H), 0.0), 60.0) * (0.10 + 1.4 * F) * lm.r; }
	if (COLOR.g > 0.01) { float q = fract(UV.x / 14.0); float p = exp(-pow((q - 0.5) * 3.4, 2.0)); vec3 t = base * vec3(1.0, 0.82, 0.55) * (0.5 + 2.2 * p) + vec3(1.0, 0.80, 0.5) * F * 1.0 * smoothstep(0.7, 1.0, p) * exp(-pow((d - 2.0 * sign(d) * 1.6) * 0.5, 2.0)); c = mix(c, t, COLOR.g); }
	for (int i = 0; i < 4; i++) { if (cops[i].w != 0.0) { vec3 q = wp - cops[i].xyz; float f = 1.0 / (1.0 + dot(q, q) * 0.055); c += (cops[i].w > 0.0 ? vec3(0.9, 0.04, 0.05) : vec3(0.05, 0.16, 1.0)) * abs(cops[i].w) * f * (base * 3.6 + 0.012 + wet * 0.10); } }
	if (lampcar.w > 0.0) { vec3 q = wp - lampcar.xyz; float f = dot(q, lampdir); float s = length(q - lampdir * f); c += base * vec3(1.0, 0.95, 0.85) * lampcar.w * smoothstep(0.0, 9.0, f) * exp(-f * 0.045) * exp(-pow(s / (1.6 + f * 0.22), 2.0)); }
	if (moon < 0.5 && lampcar2.w > 0.0) { vec3 q = wp - lampcar2.xyz; float f = dot(q, lampdir2); float s = length(q - lampdir2 * f); c += base * vec3(1.0, 0.95, 0.85) * lampcar2.w * smoothstep(0.0, 9.0, f) * exp(-f * 0.045) * exp(-pow(s / (1.6 + f * 0.22), 2.0)); }
	ALBEDO = far(c, wp, cam); }
"""
const LAND := """
uniform sampler2D ground : filter_linear_mipmap, repeat_enable; uniform sampler2D rock : filter_linear_mipmap, repeat_enable; uniform int kind = 0; uniform float lake = -99.0;
varying float slope;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; dome = above(normalize(wn)); }
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); float vis = COLOR.r; float ao = COLOR.g; float bio = COLOR.b; float dist = length(cam - wp); vec3 g = texture(ground, wp.xz * 0.11).rgb; vec3 g2 = texture(ground, wp.zx * 0.017).rgb; vec2 w = abs(N.x) > abs(N.z) ? wp.zy : wp.xy; vec3 r = texture(rock, w * 0.045).rgb; vec3 r2 = texture(rock, w * 0.010).rgb; float steep = smoothstep(0.80, 0.62, N.y + (g2.r - 0.5) * 0.25); vec3 c; float ice = 0.0;
	if (kind == 0) { vec3 grass = mix(vec3(0.155, 0.125, 0.050), vec3(0.072, 0.092, 0.030), clamp(bio * 1.1 + g2.g - 0.5, 0.0, 1.0)) * (0.55 + 0.9 * g.g); vec3 sand = vec3(0.42, 0.31, 0.20) * (0.8 + 0.4 * g.r); c = mix(sand, grass, smoothstep(2.2, 5.0, wp.y + g2.r * 2.0)); vec3 st = mix(vec3(0.23, 0.17, 0.125), vec3(0.33, 0.27, 0.21), r2.b) * (0.35 + 1.1 * r.r); c = mix(c, st, steep); c = mix(c, c * vec3(0.35, 0.40, 0.45), smoothstep(0.9, -0.4, wp.y)); }
	else if (kind == 1) { float y = wp.y + (r2.b - 0.5) * 5.0; float s = fract(y / 7.3); float s2 = fract(y / 2.1 + 0.3); vec3 st = mix(vec3(0.36, 0.115, 0.050), vec3(0.50, 0.235, 0.115), smoothstep(0.2, 0.5, s) - smoothstep(0.75, 0.95, s)); st = mix(st, vec3(0.62, 0.40, 0.25), step(0.86, s2) * 0.45); st *= 0.38 + 1.05 * r.r; vec3 sand = mix(vec3(0.42, 0.185, 0.085), vec3(0.52, 0.29, 0.15), g2.r) * (0.72 + 0.5 * g.r); sand = mix(sand, vec3(0.16, 0.15, 0.06), smoothstep(0.55, 0.75, bio * g.g * 1.6) * 0.5); c = mix(sand, st, steep); }
	else if (kind == 4) {     // snow; bare rock where it is too steep to lie; dark woods far off; and a lake under clear ice with snow blown over it
		c = mix(vec3(0.60, 0.65, 0.75), vec3(0.74, 0.76, 0.82), g2.g) * (0.90 + 0.18 * g.r); vec3 st = mix(vec3(0.125, 0.130, 0.155), vec3(0.24, 0.24, 0.27), r2.b) * (0.35 + 1.1 * r.r); c = mix(c, st, smoothstep(0.74, 0.56, N.y + (r.g - 0.5) * 0.30) * 0.92);
		float wood = smoothstep(0.42, 0.72, bio + 0.55 * (g2.r - 0.5)) * smoothstep(120.0, 420.0, dist) * smoothstep(0.52, 0.66, N.y); vec3 tree = mix(vec3(0.050, 0.080, 0.085), vec3(0.42, 0.47, 0.56), smoothstep(0.50, 0.72, texture(ground, wp.xz * 0.043).g)); c = mix(c, tree, wood * 0.85);
		ice = smoothstep(lake + 0.45, lake + 0.05, wp.y) * smoothstep(0.62, 0.40, g2.b + 0.35 * (texture(ground, wp.xz * vec2(0.012, 0.004)).r - 0.5)); vec3 clear_ = mix(vec3(0.060, 0.135, 0.185), vec3(0.16, 0.27, 0.34), g2.r) + 0.20 * smoothstep(0.80, 0.92, r.g) * exp(-dist * 0.01); c = mix(c, clear_, ice); }
	else if (kind == 5) { c = mix(vec3(0.052, 0.045, 0.042), vec3(0.105, 0.058, 0.036), smoothstep(0.35, 0.7, g2.r)) * (0.45 + 0.95 * g.r); c = mix(c, vec3(0.020, 0.020, 0.022), smoothstep(0.55, 0.72, g2.b) * 0.8); }     // cinders and rust
	else if (kind == 3) { vec3 moss = mix(vec3(0.052, 0.050, 0.026), vec3(0.038, 0.062, 0.026), g2.g) * (0.5 + 1.1 * g.g); moss = mix(moss, vec3(0.13, 0.075, 0.045) * (0.4 + g.r), smoothstep(0.52, 0.70, g2.r + 0.2 * (g.b - 0.5)) * 0.7); vec3 st = mix(vec3(0.085, 0.084, 0.080), vec3(0.155, 0.150, 0.140), r2.b) * (0.3 + 1.15 * r.r); st = mix(st, vec3(0.040, 0.060, 0.028), smoothstep(0.5, 0.75, g2.g + 0.3 * (r.g - 0.5)) * 0.6); c = mix(moss, st, steep); }
	else { c = vec3(0.020, 0.021, 0.025) * (0.7 + 0.6 * g.r); vec2 q = abs(fract(wp.xz / 1.2) - 0.5); c *= 1.0 - 0.35 * step(0.47, max(q.x, q.y)) * exp(-dist * 0.03); }
	float nl = max(dot(N, sun_dir), 0.0); vec3 o = c * (amb * mix(ao, 1.0, 0.25) * (kind == 0 ? 1.45 : 1.12) * (0.72 + 0.35 * N.y) + sun * nl * vis); if (moon > 0.5) o = c * moonlit(wp, N, 0.2, 1.0) * mix(ao, 1.0, 0.45) * 2.6; else if (night > 0.5) o = c * (amb * 2.0 + vec3(0.5, 0.32, 0.22) * 0.25) + env(reflect(normalize(wp - cam), N), 4.0) * 0.10; if (ice > 0.0) { vec3 V = normalize(cam - wp); o += env(reflect(-V, N), 2.5) * ice * (0.06 + 0.80 * pow(1.0 - max(dot(N, V), 0.0), 4.0)); } ALBEDO = far(o, wp, cam); }
"""
# Open country. The height comes from one picture; another says how far it is to the edge of the asphalt (r), where edges are painted (g), where it is concrete
# (b) and how far to a dirt track (a); a third holds sun, depth and how green it is.
const FIELD := """
uniform sampler2D tall : filter_nearest, repeat_disable; uniform sampler2D map : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D light : filter_linear, repeat_disable; uniform sampler2D ground : filter_linear_mipmap, repeat_enable; uniform sampler2D rock : filter_linear_mipmap, repeat_enable; uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable; uniform vec2 dims = vec2(481.0, 1281.0); uniform float fine = 2.0; uniform float wide = 480.0; uniform vec3 tone = vec3(0.12);
float at(vec2 q) { return texelFetch(tall, ivec2(clamp(q, vec2(0.0), dims - 1.0)), 0).r; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 q = floor(vec2((wide - wp.x) / fine, wp.z / fine) + 0.5); wp.y = at(q) + VERTEX.y; wn = normalize(vec3(at(q + vec2(1.0, 0.0)) - at(q - vec2(1.0, 0.0)), 2.0 * fine, at(q - vec2(0.0, 1.0)) - at(q + vec2(0.0, 1.0)))); VERTEX.y = wp.y; NORMAL = wn; }
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); vec3 V = normalize(cam - wp); float dist = length(cam - wp); vec2 uv = vec2((wide - wp.x) / (2.0 * wide), wp.z / (fine * (dims.y - 1.0))); vec4 m = texture(map, uv); vec3 l = texture(light, uv).rgb; float vis = l.r * 0.876; float ao = l.g; float bio = l.b;
	float e = (0.50196 - m.r) * 15.94; float aa = max(fwidth(e), 0.02); float hard = smoothstep(aa, -aa, e); float dirt = smoothstep(0.55, 0.42, 1.0 - m.a + 0.0) * (1.0 - hard); vec3 g = texture(ground, wp.xz * 0.11).rgb; vec3 g2 = texture(ground, wp.zx * 0.017).rgb; vec2 w = abs(N.x) > abs(N.z) ? wp.zy : wp.xy; vec3 r = texture(rock, w * 0.045).rgb; vec3 r2 = texture(rock, w * 0.010).rgb; float steep = smoothstep(0.80, 0.62, N.y + (g2.r - 0.5) * 0.25);
	vec3 grass = mix(vec3(0.165, 0.135, 0.050), vec3(0.070, 0.098, 0.030), clamp(bio * 1.1 + (g2.g - 0.5) * 1.3, 0.0, 1.0)) * (0.50 + 1.0 * g.g); vec3 sand = vec3(0.44, 0.33, 0.21) * (0.8 + 0.4 * g.r); vec3 c = mix(sand, grass, smoothstep(2.0, 4.6, wp.y + g2.r * 2.2)); vec3 st = mix(vec3(0.23, 0.17, 0.125), vec3(0.33, 0.27, 0.21), r2.b) * (0.35 + 1.1 * r.r); c = mix(c, st, steep);
	c = mix(c, vec3(0.30, 0.205, 0.120) * (0.55 + 0.8 * g.r) * (0.8 + 0.4 * g2.g), dirt * (0.80 + 0.2 * g.g)); c = mix(c, sand * 0.55, smoothstep(2.4, 0.2, e + (g.g - 0.5) * 2.5) * (1.0 - hard) * 0.55); c = mix(c, c * vec3(0.30, 0.42, 0.45), smoothstep(0.5, -0.6, wp.y) * (1.0 - hard));
	float gloss = 0.0; if (hard > 0.0) { vec3 q = texture(grain, wp.xz * 0.21).rgb; vec3 big = texture(grain, wp.xz * 0.017).rgb; vec3 big2 = texture(grain, wp.zx * 0.0047).rgb; float crisp = exp(-dist * 0.02); vec3 a = tone * (0.60 + 0.5 * mix(0.5, q.r, crisp) + 0.55 * (big.g - 0.5) + 0.35 * (big2.r - 0.5)); vec3 k = vec3(0.300, 0.288, 0.262) * (0.70 + 0.35 * mix(0.5, q.r, crisp) + 0.5 * (big.b - 0.5) + 0.3 * (big2.g - 0.5)); vec2 j = abs(fract(wp.xz / 7.5) - 0.5) * 7.5; float jw = max(fwidth(wp.x) + fwidth(wp.z), 0.03); k *= 1.0 - 0.45 * smoothstep(3.71 - jw, 3.75, max(j.x, j.y)) * min(1.0, 0.09 / jw);
		float bw = clamp(aa * 0.25, 0.012, 0.3); a = mix(a, k, smoothstep(0.5 - bw, 0.5 + bw, m.b)); a = mix(a, vec3(0.42, 0.40, 0.36), smoothstep(0.045 + bw, 0.02, abs(m.b - 0.53)) * 0.75); float line = m.g * smoothstep(0.10 + aa, 0.10, abs(e + 0.42)); a = mix(a, vec3(0.56, 0.55, 0.51) * (0.7 + 0.45 * q.r), line * 0.85); a *= mix(1.0, 0.72, smoothstep(-0.35, 0.0, e)); c = mix(c, a, hard); gloss = hard; }
	vec3 o = c * (amb * mix(ao, 1.0, 0.22) * mix(1.45, 1.0, hard) * (0.72 + 0.33 * N.y) + sun * vis); if (gloss > 0.0) { float F = 0.03 + 0.97 * pow(1.0 - max(dot(N, V), 0.0), 5.0); float s = min(vis * 2.7, 1.0); o += (env(reflect(-V, N), 4.0) * F * 0.38 * (0.35 + 0.65 * s) + sun * pow(max(dot(N, normalize(V + sun_dir)), 0.0), 60.0) * (0.10 + 1.4 * F) * s) * gloss; }
	ALBEDO = far(o, wp, cam); }
"""
const STRIPE := """
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable; varying vec4 col; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; col = COLOR; float l = length(CAMERA_POSITION_WORLD - wp); wp.y += 0.0007 * l; VERTEX.y = wp.y; }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 q = texture(grain, wp.xz * 0.21).rgb; vec3 b = texture(grain, wp.xz * 0.03).rgb; vec3 c = col.rgb * col.rgb * 0.62 * (0.7 + 0.45 * q.r); ALBEDO = far(c * (amb + sun * 0.365 * col.a), wp, cam); ALPHA = clamp(0.95 - smoothstep(0.52, 0.72, b.g + 0.35 * (q.g - 0.5)) * 0.6, 0.0, 1.0) * exp(-length(cam - wp) * 0.0022); }
"""
const PROP := """
varying vec4 col; varying float tall; uniform vec4 tint = vec4(1.0);
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tall = max(wp.y - MODEL_MATRIX[3].y, 0.0); wn = MODEL_NORMAL_MATRIX * NORMAL; dome = above(normalize(wn)); fog = foggy(wp, CAMERA_POSITION_WORLD); col = COLOR * tint; }
uniform vec3 lampcol = vec3(1.0, 0.62, 0.38); uniform float lift = 0.25; uniform float bright = 2.2; uniform float fire = 0.0; uniform sampler2D ground : filter_linear_mipmap, repeat_enable;
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); if (!FRONT_FACING) N = -N; vec3 c = col.rgb * col.rgb; vec2 w = abs(N.y) > 0.7 ? wp.xz : (abs(N.x) > abs(N.z) ? wp.zy : wp.xy); vec3 g = texture(ground, w * 0.31).rgb; vec3 g2 = texture(ground, w * 0.047).rgb; c *= mix(1.0, (0.70 + 0.6 * g.g) * (0.78 + 0.44 * g2.r), col.a * (fire > 0.0 ? 0.38 : 1.0)); float nl = dot(N, sun_dir); vec3 o = c * (amb * (0.75 + 0.3 * N.y) + sun * mix(max(nl, 0.0), clamp(nl * 0.5 + 0.5, 0.0, 1.0), lift)); if (moon > 0.5) o = c * moonlit(wp, N, lift, exp(-tall * 0.13)); else if (night > 0.5) o = c * (amb * 1.6 + lampcol * (0.10 + 0.22 * max(N.y, 0.0)) + fire * vec3(1.0, 0.44, 0.19) * (0.30 + 0.70 * max(dot(N, vec3(0.74, -0.12, 0.66)), 0.0) + 0.35 * max(dot(N, vec3(-0.80, -0.20, -0.56)), 0.0)) * (0.35 + 0.95 * exp(-tall * 0.055))); o += c * (1.0 - col.a) * bright; ALBEDO = veil(o, wp, cam); }
"""
# somebody's van or lorry: like any thing, but it can be dented and its lamps are on
const VAN := """
varying vec4 col; uniform vec4 tint = vec4(1.0); varying float worn; varying vec3 obj; uniform vec4 dents[6]; uniform vec4 shoves[6]; uniform int hurt = 0; uniform float lamps = 1.0; uniform vec3 lampcol = vec3(1.0, 0.62, 0.38); uniform float lift = 0.25; uniform float bright = 2.2;
void vertex() { obj = VERTEX; worn = 0.0; vec3 v = VERTEX; vec3 nn = NORMAL; for (int i = 0; i < 6; i++) { if (i >= hurt) break; vec3 q = VERTEX - dents[i].xyz; float r2 = max(dents[i].w * dents[i].w, 0.01); float f = exp(-dot(q, q) / r2) * shoves[i].w; v += shoves[i].xyz * f * (0.7 + 0.6 * abs(fract(dot(VERTEX, vec3(1.9, 2.7, 2.3))) - 0.5) * 2.0); nn += q * (2.0 * f * dot(shoves[i].xyz, NORMAL) / r2); worn += f; } VERTEX = v; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * nn; dome = above(normalize(wn)); col = COLOR * tint; }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); if (!FRONT_FACING) N = -N; vec3 V = normalize(cam - wp); float bad = smoothstep(0.02, 0.2, worn); vec3 k = floor(obj * 6.0); N = normalize(N + (vec3(h21(k.xy + k.z), h21(k.yz + k.x + 3.0), h21(k.zx + k.y + 7.0)) - 0.5) * bad * 1.2); vec3 c = col.rgb * col.rgb; c = mix(c, vec3(0.16), bad * step(0.6, h21(floor(obj.xy * 21.0) + floor(obj.z * 21.0)))); float nl = dot(N, sun_dir); vec3 o = c * (amb * (0.75 + 0.3 * N.y) + sun * mix(max(nl, 0.0), clamp(nl * 0.5 + 0.5, 0.0, 1.0), lift)); if (moon > 0.5) o = c * moonlit(wp, N, lift, 1.0); else if (night > 0.5) o = c * (amb * 1.6 + lampcol * (0.10 + 0.22 * max(N.y, 0.0))); o += env(reflect(-V, N), 2.0) * (0.03 + 0.5 * pow(1.0 - max(dot(N, V), 0.0), 4.0)) * step(0.5, col.a); o += c * (1.0 - col.a) * bright * lamps; ALBEDO = far(o, wp, cam); }
"""
const WALL := """
uniform float clock = 0.0; uniform sampler2D light : source_color, filter_linear, repeat_disable; uniform float len = 1000.0; uniform float along = 0.0;
varying vec4 col; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; dome = above(normalize(wn)); col = COLOR; }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); vec3 V = normalize(cam - wp); if (!FRONT_FACING) N = -N; vec3 lm = textureLod(light, vec2(UV.x / len, UV.y), 0.0).rgb; vec3 c = col.rgb * col.rgb; c *= 1.0 - 0.45 * step(0.975, fract(UV.x / 4.0)); vec3 o; float F = 0.04 + 0.6 * pow(1.0 - max(dot(N, V), 0.0), 4.0);
	if (UV2.x > 0.5) { float p = exp(-pow((fract(UV.x / 14.0) - 0.5) * 3.0, 2.0)); o = c * vec3(1.0, 0.80, 0.52) * (0.35 + 1.5 * p) + vec3(1.0, 0.78, 0.45) * F * 0.5 * p; o = mix(o, vec3(1.0, 0.86, 0.62) * 2.4, step(col.a, 0.5) * step(abs(fract(UV.x / 14.0) - 0.5), 0.2)); }
	else { if (moon > 0.5) { o = c * moonlit(wp, N, 0.3, 1.0) + env(reflect(-V, N), 3.0) * F; vec3 q = wp - lampcar.xyz; if (col.a < 0.99) { float b = step(abs(fract(UV.x / 4.0) - 0.5), 0.022); o += c * b * (0.25 + 9.0 * length(cone(wp, normalize(-q), lampcar, lampdir))); o *= mix(0.6, 1.0, b); } }
	else if (night > 0.5) o = c * (amb * 1.6 + lm * 2.4) + env(reflect(-V, N), 3.0) * F; else o = c * (amb * (0.8 + 0.2 * N.y) + sun * max(dot(N, sun_dir), 0.0) * smoothstep(0.1, 0.6, lm.r)) + env(reflect(-V, N), 4.0) * F * 0.5; o += c * (1.0 - col.a) * 2.6 * (1.0 - moon); }
	ALBEDO = far(o, wp, cam); }
"""
const HOUSE := """
varying vec3 loc; varying flat vec3 ln; varying flat vec4 cu; void vertex() { loc = VERTEX; ln = NORMAL; cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD; vec3 V = normalize(cam - wp); vec3 N = normalize(wn); float seed = cu.x; float H = cu.y; bool top = ln.y > 0.5; bool xs = abs(ln.x) > 0.5; vec2 p = vec2(xs ? loc.z * cu.w : loc.x * cu.z, loc.y * H); float wide = xs ? cu.w : cu.z; vec3 wall = mix(vec3(0.030, 0.030, 0.036), vec3(0.055, 0.045, 0.042), fract(seed * 7.0)); vec3 c = wall * (amb * 2.0 + vec3(0.9, 0.45, 0.4) * 0.16 * exp(-max(p.y, 0.0) / 14.0)); vec3 R = reflect(-V, N); float F = 0.04 + 0.96 * pow(1.0 - max(dot(N, V), 0.0), 5.0); vec3 sheen = env(R, 2.5) * (F + 0.10);
	if (!top) {
		int style = int(floor(seed * 4.0)); float fh = 3.7; float bw = style == 1 ? 5.2 : (style == 3 ? 1.7 : 2.7); float n = max(floor(wide / bw), 1.0); float bx = (p.x / wide + 0.5) * n; vec2 id = vec2(floor(bx), floor((p.y - 5.0) / fh)); vec2 f = vec2(fract(bx), fract((p.y - 5.0) / fh)); vec2 lo = style == 1 ? vec2(0.03, 0.22) : (style == 2 ? vec2(0.24, 0.24) : vec2(0.10, 0.12)); vec2 hi = style == 1 ? vec2(0.97, 0.80) : (style == 2 ? vec2(0.76, 0.84) : vec2(0.90, 0.92)); vec2 fw = fwidth(vec2(bx, p.y / fh)) + 0.0001; vec2 m = smoothstep(lo - fw, lo + fw, f) * smoothstep(hi + fw, hi - fw, f); float win = m.x * m.y; float soft = clamp(max(fw.x, fw.y) * 1.6 - 0.35, 0.0, 1.0);
		float q = h21(id + seed * 91.0 + ln.xz * 3.0); float fl = h21(vec2(id.y, seed * 17.0)); float on = step(1.0 - (0.16 + 0.34 * fract(seed * 13.0)) * (0.4 + 1.2 * fl), q); vec3 tone = mix(vec3(1.0, 0.66, 0.34), vec3(0.62, 0.80, 1.0), step(0.72, h21(id.yy + seed)) * 0.8); tone = mix(tone, vec3(1.0, 0.35, 0.55), step(0.965, h21(id * 1.7 + seed))); float room = 0.35 + 0.75 * f.y * (0.7 + 0.5 * h21(id + 3.0)); vec3 lit = tone * on * room * (0.5 + 0.9 * h21(id + 9.0)); float area = (hi.x - lo.x) * (hi.y - lo.y); vec3 avg = vec3(1.0, 0.72, 0.45) * area * (0.10 + 0.15 * fract(seed * 13.0));
		if (p.y > 5.0) { c = mix(c, vec3(0.008) + sheen, win * (1.0 - soft * 0.6)); c += mix(lit * win * 0.95, avg, soft); if (style == 3 && fract(seed * 29.0) > 0.5) c += vec3(0.1, 0.75, 1.0) * smoothstep(0.35, 0.1, abs(abs(p.x) - wide * 0.5 + 0.35)) * 0.9; }
		else if (p.y > 1.0) { vec3 sh = int(floor(fract(seed * 10.0) * 4.0)) == 0 ? vec3(1.0, 0.72, 0.38) : (int(floor(fract(seed * 10.0) * 4.0)) == 1 ? vec3(1.0, 0.42, 0.62) : (int(floor(fract(seed * 10.0) * 4.0)) == 2 ? vec3(0.42, 0.85, 1.0) : vec3(1.0, 0.88, 0.62))); float bay = (p.x / wide + 0.5) * max(floor(wide / 4.4), 1.0); vec2 s = vec2(fract(bay), (p.y - 1.0) / 4.0); float gl = step(0.06, s.x) * step(s.x, 0.94) * step(0.12, s.y) * step(s.y, 0.72); float item = 0.45 + 0.55 * h21(floor(vec2(p.x * 1.6, p.y * 1.2)) + seed); c += sh * gl * (0.55 + 0.6 * s.y) * item * 1.2 * step(0.2, h21(vec2(floor(bay), seed))); c += sh * step(0.76, s.y) * step(s.y, 0.93) * 0.55; }
		c += vec3(1.0, 0.25, 0.2) * smoothstep(1.2, 0.2, H - p.y) * step(0.8, fract(seed * 31.0)) * 0.9; }
	ALBEDO = far(c + sheen * 0.10, wp, cam); }
"""
const SIGN := """
uniform sampler2D words : filter_linear_mipmap; uniform vec2 cells = vec2(4.0, 3.0); uniform float clock = 0.0; uniform float neon = 1.0; varying flat vec4 col; varying flat vec4 cu;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); col = COLOR; cu = INSTANCE_CUSTOM; }
void fragment() { vec2 uv = FRONT_FACING || neon < 0.5 ? UV : vec2(1.0 - UV.x, UV.y); float i = floor(cu.x + 0.5); vec3 t = texture(words, (vec2(mod(i, cells.x), floor(i / cells.x)) + clamp(uv, 0.01, 0.99)) / cells).rgb; vec3 c;
	if (neon > 0.5) { float f = cu.y > 0.9 ? step(0.25, fract(sin(floor(clock * 11.0) + cu.y * 9.0) * 43758.5)) * 0.7 + 0.3 : 1.0; vec3 k = col.rgb * col.rgb; c = vec3(0.006) + (k * t.g * 0.75 + mix(k, vec3(1.0), 0.45) * t.r * 1.9) * f; } else { vec3 k = t * t; c = k * (amb * 1.4 + sun * max(dot(normalize(wn), sun_dir), 0.0) + 0.25); }
	ALBEDO = far(c, wp, CAMERA_POSITION_WORLD); }
"""
const SEA := """
uniform sampler2D waves : filter_linear_mipmap, repeat_enable; uniform float clock = 0.0; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = vec3(0.0, 1.0, 0.0); }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 V = normalize(cam - wp); float dist = length(cam - wp); vec2 a = texture(waves, wp.xz * 0.021 + clock * vec2(0.012, 0.007)).rg + texture(waves, wp.zx * 0.0067 - clock * vec2(0.004, 0.006)).rg - 1.0; float k = 1.0 / (1.0 + dist * 0.006); vec3 N = normalize(vec3(a.x * 0.55 * k, 1.0, a.y * 0.55 * k)); vec3 R = reflect(-V, N); R.y = abs(R.y); float F = 0.03 + 0.97 * pow(1.0 - max(dot(N, V), 0.0), 5.0); vec3 deep = night > 0.5 ? vec3(0.002, 0.004, 0.009) : vec3(0.010, 0.055, 0.075); vec3 c = deep + env(R, 2.0) * F * 0.95; vec3 H = normalize(V + sun_dir); vec3 Ns = normalize(vec3(a.x * 0.9, 1.0, a.y * 0.9)); c += sun * pow(max(dot(Ns, H), 0.0), 260.0) * 2.4 * (1.0 - night); ALBEDO = far(c, wp, cam); }
"""
const LINE := """
uniform float speed = 0.0; uniform float me = 0.0; uniform float len = 1000.0; uniform float reach = 170.0; uniform float only = 0.0;
varying float v; void vertex() { v = COLOR.r * 100.0; }
void fragment() { float a = mod(UV.x - me + len, len); float over = speed - v; vec3 go = vec3(0.10, 0.95, 0.35); vec3 slow = vec3(1.0, 0.78, 0.05); vec3 stop = vec3(1.0, 0.08, 0.04); vec3 c = over < 0.0 ? mix(go, slow, smoothstep(-7.0, 0.0, over)) : mix(slow, stop, smoothstep(0.0, 9.0, over)); float y = abs(UV.y); float ch = fract((UV.x + y * 1.4) / 3.2); float m = smoothstep(0.0, 0.06, ch) * smoothstep(0.60, 0.54, ch) * smoothstep(1.0, 0.9, y); float need = mix(1.0, smoothstep(-9.0, -3.0, over), only); ALBEDO = c * 1.25; ALPHA = m * 0.80 * smoothstep(3.0, 14.0, a) * smoothstep(reach, reach * 0.45, a) * need; }
"""
# leaves: flat pieces of one picture, black where there is nothing. Their place in it comes in the colour of the corners.
const LEAF := """
uniform sampler2D leaves : filter_linear_mipmap_anisotropic, repeat_disable; uniform float clock = 0.0; varying vec2 at; varying float dim; varying flat vec3 tint;
void vertex() { at = COLOR.rg; dim = COLOR.b; tint = INSTANCE_CUSTOM.rgb; vec3 o = MODEL_MATRIX[3].xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float sway = clamp(VERTEX.y * 0.05, 0.0, 0.5) * 0.16 + 0.012 * dim; wp.xz += vec2(sin(clock * 1.7 + o.x * 0.21 + VERTEX.y * 0.5), cos(clock * 1.3 + o.z * 0.19 + VERTEX.x * 0.8)) * sway; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; dome = above(normalize(wn)); fog = foggy(wp, CAMERA_POSITION_WORLD); }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; float dist = length(cam - wp); vec3 t = texture(leaves, at).rgb; float k = max(t.r, max(t.g, t.b)); if (k < mix(0.17, 0.075, smoothstep(10.0, 120.0, dist))) discard; t = mix(t, t / max(k, 0.12) * 0.42, smoothstep(0.42, 0.10, k) * 0.7); vec3 c = t * t; c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.80) * tint; vec3 N = normalize(wn); float nl = dot(N, sun_dir); vec3 V = normalize(cam - wp); float through = pow(max(dot(-V, sun_dir), 0.0), 4.0);
	vec3 o = c * (amb * (0.55 + 0.45 * N.y) * (0.35 + 0.75 * dim) + sun * (clamp(nl * 0.65 + 0.35, 0.0, 1.0) * (0.30 + 0.75 * dim) * 0.85 + through * 0.6 * vec3(1.0, 1.05, 0.5))); if (moon > 0.5) o = c * (1.0 + 2.6 * smoothstep(0.16, 0.03, max(c.r, c.g))) * (moonlit(wp, N, 0.55, 1.0) * (0.40 + 0.70 * dim) + sun * through * 0.8); else if (night > 0.5) o = c * (amb * 1.6 + vec3(1.0, 0.62, 0.38) * (0.16 + 0.20 * (1.0 - dim))); ALBEDO = veil(o, wp, cam); }
"""
const GARDEN := """
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D leaves : filter_linear_mipmap_anisotropic, repeat_disable; uniform float clock = 0.0; varying vec2 at; varying float tall; varying float dim; varying flat vec3 tint;
void vertex() { at = COLOR.rg; dim = COLOR.b; tint = INSTANCE_CUSTOM.rgb; vec3 o = MODEL_MATRIX[3].xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float sway = clamp(VERTEX.y * 0.05, 0.0, 0.5) * 0.16 + 0.012 * dim; wp.xz += vec2(sin(clock * 1.7 + o.x * 0.21 + VERTEX.y * 0.5), cos(clock * 1.3 + o.z * 0.19 + VERTEX.x * 0.8)) * sway; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; tall = max(wp.y - MODEL_MATRIX[3].y, 0.0); wn = MODEL_NORMAL_MATRIX * NORMAL; dome = above(normalize(wn)); fog = foggy(wp, CAMERA_POSITION_WORLD); }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; float dist = length(cam - wp); vec3 t = texture(leaves, at).rgb; if (texture(mask, at).r < mix(0.46, 0.22, smoothstep(10.0, 140.0, dist))) discard; vec3 c = t * t; c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.80) * tint; vec3 N = normalize(wn); float nl = dot(N, sun_dir); vec3 V = normalize(cam - wp); float through = pow(max(dot(-V, sun_dir), 0.0), 4.0);
	vec3 o = c * (amb * (0.55 + 0.45 * N.y) * (0.35 + 0.75 * dim) + sun * (clamp(nl * 0.65 + 0.35, 0.0, 1.0) * (0.30 + 0.75 * dim) * 0.85 + through * 0.6 * vec3(1.0, 1.05, 0.5))); if (moon > 0.5) o = c * (moonlit(wp, N, 0.55, exp(-tall * 0.06)) * (0.40 + 0.70 * dim) + sun * through * 0.8); else if (night > 0.5) o = c * (amb * 1.6 + vec3(1.0, 0.62, 0.38) * (0.16 + 0.20 * (1.0 - dim))); ALBEDO = veil(o, wp, cam); }
"""
# light that hangs in damp air: round a lamp, below it, in windows far away, and the breath of falling water
const HALO := """
varying vec2 at; varying flat vec4 k; varying flat vec3 tint; varying flat float thin; void vertex() { at = UV * 2.0 - 1.0; k = INSTANCE_CUSTOM; tint = COLOR.rgb * COLOR.rgb; vec3 o = MODEL_MATRIX[3].xyz; vec3 cam = CAMERA_POSITION_WORLD; vec3 q = cam - o; float l = length(q); vec3 v = q / max(l, 0.01); vec3 r = normalize(vec3(v.z, 0.0, -v.x)); vec3 u = vec3(0.0, 1.0, 0.0); float w = k.y; if (k.x < 0.5 || k.x > 1.5) u = cross(v, r); if (k.x > 1.5 && k.x < 2.5) w = max(w, l * 0.0034); float h = k.x > 1.5 && k.x < 2.5 ? w : k.z;
	wp = o + r * at.x * w * 0.5 - u * at.y * h * 0.5; if (k.x > 0.5 && k.x < 1.5) wp = o + r * at.x * w * 0.5 - u * (at.y * 0.5 + 0.5) * h; wp += v * min(0.5, l * 0.2); float dense = l * mist.z * exp(-(cam.y - mist.x) / mist.y); thin = exp(-l * haze * (k.x > 1.5 ? 0.25 : 0.7)) * smoothstep(1.5, 9.0, l); VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; wn = u; }
void fragment() { float a; if (k.x > 0.5 && k.x < 1.5) { float y = at.y * 0.5 + 0.5; float e = abs(at.x) / (0.10 + 0.90 * y); a = pow(max(1.0 - e * e, 0.0), 1.5) * pow(1.0 - y, 1.4) * smoothstep(0.0, 0.03, y) * 0.17; } else { float q = dot(at, at); float s = max(1.0 - q, 0.0); a = k.x > 2.5 ? s * s * 0.13 : k.x > 1.5 ? exp(-q * 7.0) * s * 1.6 : s * s * (0.13 + 0.55 * exp(-q * 22.0)); } ALBEDO = tint * a * thin; ALPHA = 1.0; }
"""
# shells over the valley: every few seconds another, somewhere else
const FIRE := """
uniform float clock = 0.0; varying vec2 at; varying vec3 tint; varying float lit;
void vertex() { at = UV * 2.0 - 1.0; vec4 c = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; float when = clock + c.b * 100.0; float n = floor(when / 9.0); float t = when - n * 9.0; float id = n + c.b * 57.0; vec3 mid = o + (vec3(h21(vec2(id, 1.7)), h21(vec2(id, 5.1)), h21(vec2(id, 9.3))) - 0.5) * vec3(260.0, 90.0, 260.0); float a = c.r * 6.2831853; float y = c.g * 2.0 - 1.0; float s = sqrt(max(1.0 - y * y, 0.0)); vec3 dir = vec3(cos(a) * s, y, sin(a) * s) * mix(0.86, 1.0, c.a); float b = t - 1.5; float size = mix(52.0, 88.0, h21(vec2(id, 3.3)));
	vec3 p; if (b < 0.0) { float u = clamp(t / 1.5, 0.0, 1.0); p = mid - vec3(0.0, (1.0 - u) * (1.0 - u) * 170.0 + c.a * 9.0 * (1.0 - u), 0.0); lit = step(c.a, 0.10) * 0.8; } else { p = mid + dir * size * (1.0 - exp(-b * 1.9)) - vec3(0.0, 4.2 * b * b, 0.0); lit = smoothstep(3.4, 1.0, b) * (0.72 + 0.28 * sin(clock * 31.0 + c.a * 90.0)) * (1.0 + 2.5 * exp(-b * 6.0)); }
	float hue = h21(vec2(id, 7.7)); vec3 one = hue < 0.3 ? vec3(1.0, 0.62, 0.22) : hue < 0.55 ? vec3(1.0, 0.24, 0.34) : hue < 0.8 ? vec3(0.36, 0.72, 1.0) : vec3(0.62, 1.0, 0.52); tint = mix(vec3(1.0, 0.86, 0.6), one, smoothstep(0.0, 0.5, b)); tint = mix(tint, vec3(1.0, 0.45, 0.16), smoothstep(1.4, 3.0, b) * 0.6); if (c.a > 0.82) tint = vec3(1.0, 0.95, 0.85);
	vec3 v = normalize(CAMERA_POSITION_WORLD - p); vec3 r = normalize(vec3(v.z, 0.0, -v.x)); float w = lit > 0.0 ? 2.6 : 0.0; wp = p + (r * at.x + cross(v, r) * at.y) * w; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; wn = v; }
void fragment() { float q = dot(at, at); ALBEDO = tint * lit * max(1.0 - q, 0.0) * exp(-q * 3.0) * 2.4; ALPHA = 1.0; }
"""
const FALL := """
uniform sampler2D waves : filter_linear_mipmap, repeat_enable; uniform float clock = 0.0; varying vec2 at; void vertex() { at = UV; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; dome = above(normalize(wn)); fog = foggy(wp, CAMERA_POSITION_WORLD); }
void fragment() { float y = at.y; vec2 p = vec2(at.x * 0.55, y * 0.42 - clock * (0.42 + 0.0)); float a = texture(waves, p).g; float b = texture(waves, vec2(at.x * 1.3 + 0.4, y * 0.75 - clock * 0.62)).r; float w = smoothstep(0.38, 0.72, a * 0.6 + b * 0.55); w *= 0.55 + 0.75 * texture(waves, vec2(at.x * 2.6, y * 0.30 - clock * 0.33)).b; float side = abs(at.x * 2.0 - 1.0); float edge = smoothstep(1.0, 0.55, side + 0.35 * (b - 0.5) + 0.25 * (1.0 - y)); if (edge * (0.35 + w) < 0.22) discard; vec3 c = mix(vec3(0.16, 0.22, 0.32), vec3(0.86, 0.92, 1.0), w * (0.55 + 0.45 * y)); ALBEDO = veil(c * moonlit(wp, normalize(wn), 0.6, 1.0) * 0.8, wp, CAMERA_POSITION_WORLD); }
"""
const BIRD := """
uniform float clock = 0.0; varying flat float pale; void vertex() { float a = clock * INSTANCE_CUSTOM.b * 0.5 + INSTANCE_CUSTOM.r; float r = INSTANCE_CUSTOM.g; float flap = sin(clock * 9.0 * INSTANCE_CUSTOM.b + INSTANCE_CUSTOM.r * 5.0) * smoothstep(-0.3, 0.6, sin(clock * 0.7 + INSTANCE_CUSTOM.r * 3.0)) * mix(0.35, 1.0, INSTANCE_CUSTOM.a); vec3 q = VERTEX; q.y += pow(abs(q.x), 1.4) * (0.22 + 0.45 * flap); float bank = 0.35; q.xy = vec2(q.x * cos(bank) - q.y * sin(bank), q.x * sin(bank) + q.y * cos(bank)); q = vec3(q.x * cos(a) + q.z * sin(a), q.y, -q.x * sin(a) + q.z * cos(a)); VERTEX = q + vec3(cos(a) * r, sin(a * 1.7) * 1.4, -sin(a) * r) * 1.0; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; pale = INSTANCE_CUSTOM.a; }
void fragment() { ALBEDO = far(mix(vec3(0.02), vec3(0.62), pale) * (amb + sun * 0.25), wp, CAMERA_POSITION_WORLD); }
"""
# a short cut: two worn tracks in loose ground, or the wet floor of an alley
const WAY := """
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D ground : filter_linear_mipmap_anisotropic, repeat_enable; uniform int kind = 0; uniform float half_ = 3.6; varying vec4 col;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; col = COLOR; }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 V = normalize(cam - wp); float dist = length(cam - wp); vec3 g = texture(ground, wp.xz * 0.23).rgb; vec3 g2 = texture(ground, wp.zx * 0.031).rgb; vec3 a = texture(grain, wp.xz * 0.21).rgb; float d = abs(UV.y); float rut = exp(-pow((d - 0.95 + 0.25 * (g2.g - 0.5)) / 0.42, 2.0)); vec3 c; vec3 N = vec3(0.0, 1.0, 0.0);
	if (kind == 0) { c = mix(vec3(0.27, 0.19, 0.115), vec3(0.36, 0.27, 0.17), g2.r) * (0.55 + 0.85 * g.g); c *= 1.0 - 0.38 * rut; c = mix(c, vec3(0.12, 0.115, 0.04) * (0.5 + g.g), smoothstep(half_ - 0.6, half_ + 1.2, d + 1.6 * (g.r - 0.5)) + 0.35 * smoothstep(0.5, 0.0, d) * step(0.5, g.r)); }
	else if (kind == 4) { c = mix(vec3(0.58, 0.63, 0.73), vec3(0.70, 0.73, 0.80), g2.r) * (0.86 + 0.24 * g.g); c = mix(c, vec3(0.30, 0.31, 0.35) * (0.7 + 0.5 * g.r), rut * 0.55); }
	else if (kind == 1) { c = mix(vec3(0.44, 0.20, 0.095), vec3(0.56, 0.31, 0.165), g2.r) * (0.60 + 0.75 * g.g); c *= 1.0 - 0.30 * rut; }
	else { c = vec3(0.036, 0.037, 0.043) * (0.6 + 0.8 * a.r); vec2 q = fract(vec2(UV.x / 2.4, UV.y / 1.2)); c *= 1.0 - 0.45 * step(min(q.x, q.y), 0.03) * exp(-dist * 0.03); c = mix(c, vec3(0.5, 0.36, 0.03), smoothstep(0.08, 0.05, abs(d - half_ + 0.25)) * 0.6); if (night < 0.5) c *= 3.0; }
	vec3 o; if (night > 0.5) { float wet = smoothstep(0.35, 0.65, g2.b); o = c * (amb * 2.4 + vec3(1.0, 0.62, 0.38) * 0.55) + env(reflect(-V, N), mix(4.0, 1.5, wet)) * (0.05 + 0.75 * pow(1.0 - max(dot(N, V), 0.0), 3.5)) * (0.35 + 0.65 * wet); } else o = c * (amb * (0.6 + 0.4 * col.r) + sun * max(sun_dir.y, 0.0) * col.r);
	float edge = col.g; if (edge < 0.99 && h21(floor(wp.xz * 9.0)) > edge) discard; ALBEDO = far(o, wp, cam); }
"""
const PETAL := """
uniform float clock = 0.0; varying vec2 at; void vertex() { vec4 c = INSTANCE_CUSTOM; vec3 box = vec3(26.0, 9.0, 26.0); vec3 cam = CAMERA_POSITION_WORLD; float t = clock * (0.5 + 0.5 * c.a); vec3 p = c.rgb * box + vec3(1.1 * t + sin(t * 1.3 + c.a * 40.0) * 0.6, -0.62 * t, 0.5 * t + cos(t * 1.1 + c.r * 30.0) * 0.6); p = mod(p - cam, box) - box * 0.5; float a = t * 2.2 + c.r * 20.0; float b = t * 1.6 + c.g * 20.0; at = UV; vec3 v = VERTEX; v = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), 0.0); v = vec3(v.x * cos(b), v.y, v.x * sin(b)); wp = cam + p + v; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; wn = vec3(0.0, 1.0, 0.0); dome = above(normalize(wn)); }
void fragment() { vec2 q = at * 2.0 - 1.0; if (dot(q, q) > 1.0) discard; ALBEDO = vec3(0.86, 0.50, 0.60) * (moonlit(wp, vec3(0.0, 1.0, 0.0), 0.8, 1.0) + 0.03); }
"""
# liquid steel: it runs, and a dark skin forms and tears on it. skin = how much of it has cooled
const STEEL := """
uniform float clock = 0.0; uniform float skin = 0.35; uniform float pace = 1.0; uniform sampler2D ground : filter_linear_mipmap, repeat_enable; varying vec2 at; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; at = UV; }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; float dist = length(cam - wp); vec2 u = at + vec2(clock * 0.09 * pace, 0.0); float a = texture(ground, u * vec2(0.55, 0.9)).g; float b = texture(ground, u * vec2(1.4, 2.1) + vec2(clock * 0.05 * pace, 0.3)).r; float v = a * 0.65 + b * 0.45; float hot = smoothstep(skin - 0.14, skin + 0.22, v); hot = mix(hot, 0.78 - 0.5 * skin, smoothstep(40.0, 160.0, dist)); vec3 c = mix(vec3(0.42, 0.045, 0.006), vec3(2.6, 0.98, 0.17), hot); c = mix(c, vec3(3.4, 2.1, 0.75), smoothstep(0.80, 1.0, hot) * 0.55); ALBEDO = far(c, wp, cam); }
"""
# slag that ran over the road: a black crust, and light in the cracks. heat fades while it lies there
const SLAG := """
uniform float heat = 1.0; uniform sampler2D ground : filter_linear_mipmap, repeat_enable; varying vec3 obj; void vertex() { obj = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 g = texture(ground, obj.xz * 0.085 + vec2(heat * 0.55, 0.0)).rgb; vec3 g2 = texture(ground, obj.zx * 0.040 + 0.4).rgb; float crack = 1.0 - smoothstep(0.0, 0.11 + 0.09 * heat, abs(g.g - 0.5) + 0.5 * abs(g2.r - 0.5)); float edge = smoothstep(0.55, 0.05, obj.y); float hot = clamp(crack * (0.55 + 0.7 * heat) + edge * 0.75 * heat + (heat - 0.75) * 1.6, 0.0, 1.0); vec3 crust = vec3(0.034, 0.030, 0.029) * (0.5 + g2.g) * (1.0 + 1.6 * max(normalize(wn).y, 0.0)); ALBEDO = far(crust + mix(vec3(0.5, 0.05, 0.0), vec3(2.9, 1.05, 0.18), hot) * hot * (0.35 + 0.75 * heat), wp, cam); }
"""
# flames on the flare stacks (custom.x = 0) and the steam of the cooling towers (custom.x = 1): one flat picture that turns with you
const PLUME := """
uniform float clock = 0.0; uniform sampler2D ground : filter_linear_mipmap, repeat_enable; varying vec2 at; varying flat vec4 k; void vertex() { k = INSTANCE_CUSTOM; at = UV; vec3 o = MODEL_MATRIX[3].xyz; vec3 q = CAMERA_POSITION_WORLD - o; vec3 r = normalize(vec3(q.z, 0.0, -q.x)); float up = 1.0 - UV.y; wp = o + r * (UV.x - 0.5) * k.y + vec3(0.0, up * k.z, 0.0) + vec3(0.55, 0.0, 0.25) * up * up * k.z * 0.35; wn = vec3(0.0, 1.0, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; }
void fragment() { float up = 1.0 - at.y; float x = at.x * 2.0 - 1.0; bool wet = k.x > 0.5; float sp = wet ? 0.035 : 0.62; vec2 u = vec2(at.x * (wet ? 0.35 : 0.5) + k.w, at.y * (wet ? 0.5 : 0.42) + clock * sp); float n = texture(ground, u).g * 0.6 + texture(ground, u * 2.3 + vec2(0.2, clock * sp * 1.1)).r * 0.4; x += (n - 0.5) * (wet ? 0.5 : 0.9) * up; float wide = wet ? 0.42 + 0.45 * up : (0.30 + 0.9 * up) * (1.0 - up) * 1.9 + 0.03; float a = smoothstep(wide, wide * 0.25, abs(x)) * smoothstep(0.0, wet ? 0.12 : 0.03, up) * smoothstep(1.0, wet ? 0.25 : 0.55, up); a *= smoothstep(0.22 + 0.4 * up, 0.62 + 0.3 * up, n + (wet ? 0.15 : 0.22)); vec3 c = wet ? vec3(0.115, 0.060, 0.038) * (1.25 - 0.8 * up) : mix(vec3(1.9, 0.42, 0.05), vec3(2.6, 1.45, 0.45), smoothstep(0.55, 0.0, up + abs(x) * 0.8)); ALBEDO = c * a * exp(-length(CAMERA_POSITION_WORLD - wp) * haze * 0.4); ALPHA = 1.0; }
"""
# sparks that spring off the falling steel: each flies its own arc, over and over
const SPARKLE := """
uniform float clock = 0.0; varying float a_; void vertex() { vec4 c = INSTANCE_CUSTOM; float t = fract(clock * (0.75 + 0.5 * c.b) + c.a) * 1.15; float w = c.r * 6.2832; vec3 v = vec3(cos(w) * (1.0 + 2.6 * c.g), 2.0 + 4.2 * c.b, sin(w) * (1.0 + 2.6 * c.g)); vec3 o = MODEL_MATRIX[3].xyz; vec3 p = o + v * t - vec3(0.0, 4.9 * t * t, 0.0); vec3 m = normalize(v - vec3(0.0, 9.8 * t, 0.0)); vec3 s = normalize(cross(m, CAMERA_POSITION_WORLD - p)); float far_ = length(CAMERA_POSITION_WORLD - p); wp = p + s * (UV.x - 0.5) * max(0.035, far_ * 0.0012) + m * (UV.y - 0.5) * 0.34; a_ = 1.0 - smoothstep(0.6, 1.15, t); VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; }
void fragment() { ALBEDO = vec3(3.0, 1.5, 0.45) * a_; ALPHA = 1.0; }
"""
const FLAKE := """
uniform float clock = 0.0; varying vec2 at; void vertex() { vec4 c = INSTANCE_CUSTOM; vec3 box = vec3(24.0, 10.0, 24.0); vec3 cam = CAMERA_POSITION_WORLD; float t = clock * (0.7 + 0.5 * c.a); vec3 p = c.rgb * box + vec3(1.6 * t + sin(t * 1.1 + c.a * 40.0) * 0.5, -1.05 * t, 0.7 * t + cos(t * 0.9 + c.r * 30.0) * 0.5); p = mod(p - cam, box) - box * 0.5; at = UV; vec3 v = (INV_VIEW_MATRIX * vec4(VERTEX.xy * (0.6 + 0.7 * c.r), 0.0, 0.0)).xyz; v *= step(1.6, length(p)); wp = cam + p + v; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; wn = vec3(0.0, 1.0, 0.0); }
void fragment() { vec2 q = at * 2.0 - 1.0; if (dot(q, q) > 1.0) discard; ALBEDO = vec3(0.86, 0.89, 0.95) * (amb * 0.9 + sun * 0.30); }
"""
const SHADOW := """
uniform float dark = 0.75; void fragment() { vec2 p = abs(UV * 2.0 - 1.0); float d = length(max(p - vec2(0.62, 0.74), 0.0) / vec2(0.38, 0.26)); ALBEDO = vec3(0.0); ALPHA = min(1.0, dark * 1.25) * smoothstep(1.0, 0.0, d); }
"""
const CAR := """
uniform float gain = 1.0; uniform float shade = 1.0; uniform float solid = 0.0; uniform float thin = 0.0;
uniform vec3 paint = vec3(0.7, 0.02, 0.03); uniform vec3 second = vec3(0.02); uniform float metal = 0.6; uniform int livery = 0; uniform vec3 mark = vec3(1.0);
uniform float brake = 0.0; uniform float lamps = 1.0; uniform float strobe = 0.0; uniform vec3 near_col = vec3(0.0); uniform float roll = 0.0; uniform float tunnel = 0.0; uniform float along = 0.0; uniform float dirt = 0.0; uniform float heat = 0.0;
uniform sampler2D coat : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D lampmap : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D glow : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec4 street = vec4(0.0); uniform vec3 ahead = vec3(0.0, 0.0, 1.0); uniform float course = 1000.0; uniform vec3 edge = vec3(0.10, 0.10, 0.06); uniform vec3 floor_ = vec3(0.10);
varying vec3 obj; varying float kind; varying float ao; varying float view;
uniform float flash = 0.0;
// where it has been hit: place and how wide, which way it was pushed in and how deep. lost = pieces that are no longer in their place, one bit for each (tools/redline/panels.py has the list), glass = panes that are (front 1, back 2, sides 4 and 8)
uniform vec4 dents[10]; uniform vec4 shoves[10]; uniform int hurt = 0; uniform int lost = 0; uniform int glass = 0; varying float worn; varying flat float gone; varying vec3 kept;
uniform vec4 axles = vec4(1.3, -1.3, 0.34, 0.34); uniform float roll_ = 0.0;          // wheels that are part of the mesh (everybody else's cars): marked 240, turned here
void vertex() {
	if (COLOR.a > 0.92 && COLOR.a < 0.96) { bool fr = VERTEX.z > 0.0; vec2 m = vec2(fr ? axles.z : axles.w, fr ? axles.x : axles.y); vec2 q = VERTEX.yz - m; float ca = cos(roll_); float sa = sin(roll_); VERTEX.yz = m + vec2(q.x * ca - q.y * sa, q.x * sa + q.y * ca); vec2 nq = NORMAL.yz; NORMAL.yz = vec2(nq.x * ca - nq.y * sa, nq.x * sa + nq.y * ca); }
	obj = VERTEX; int part = int(floor(COLOR.a * 21.25 + 0.5)); gone = part > 0 && (lost & (1 << (part - 1))) != 0 ? 1.0 : 0.0; worn = 0.0; vec3 v = VERTEX; vec3 nn = NORMAL;
	for (int i = 0; i < 10; i++) { if (i >= hurt) break; vec3 q = VERTEX - dents[i].xyz; float r2 = max(dents[i].w * dents[i].w, 0.01); float f = exp(-dot(q, q) / r2) * shoves[i].w; if (f < 0.002) continue; vec3 p = shoves[i].xyz; float ridge = abs(fract(dot(VERTEX, vec3(1.9, 2.7, 2.3)) + float(i) * 0.37) - 0.5) + abs(fract(dot(VERTEX, vec3(-2.6, 1.4, 3.1))) - 0.5); v += p * f * (0.72 + 0.56 * ridge); nn += q * (2.0 * f * dot(p, NORMAL) / r2); worn += f; }
	if (gone > 0.5) { if (part > 10) { v = vec3(0.0, 0.4, 0.0); gone = 0.0; } else v -= normalize(NORMAL + vec3(0.0, 0.3, 0.0)) * 0.075; }
	VERTEX = v; NORMAL = normalize(nn); wn = MODEL_NORMAL_MATRIX * NORMAL; kept = wn; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = COLOR.r * 12.75 - 0.5; ao = COLOR.g; view = COLOR.b * 6.375 - 0.5; }
vec3 h33(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
// creased sheet metal: flat little faces that lean every way, bigger ones folded into smaller ones
vec3 crease(vec3 p) { vec3 best = vec3(0.0); float d = 9.0; vec3 c = floor(p); for (int i = 0; i < 8; i++) { vec3 g = c + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)); vec3 h = h33(g + 7.0); float e = length(p - g - (h - 0.5) * 0.9); if (e < d) { d = e; best = h33(g * 1.7 + 3.0) - 0.5; } } return best; }
uniform float lit_ = 0.0;
float street_tall(float a, float b, float f) { float q = mix(a, b, f * f * (3.0 - 2.0 * f)); return 11.0 * q * q * (0.55 + 0.45 * sin(f * 6.28 + a * 20.0)); }
// What bodywork throws back: the sky, the road under it, and what stands along the road, which slides over the panels as you go by. street = metres along, metres to the right, half the road, on or off.
vec3 around(vec3 d, float lod) {
	vec3 c = env(vec3(d.x, abs(d.y), d.z), lod); if (street.w < 0.5) return d.y < 0.0 ? mix(c, floor_, smoothstep(0.0, -0.12, d.y)) : c;
	vec3 side = vec3(-ahead.z, 0.0, ahead.x); float l = dot(d, side); float sg = l > 0.0 ? 1.0 : -1.0; float t = (street.z + 5.0 - sg * street.y) / max(abs(l), 0.03); float s = street.x + dot(d, ahead) * t; float h = d.y * t + 0.8; float w = exp2(lod - 1.0) * (0.4 + t * 0.012); vec3 road = floor_ * (0.8 + 0.4 * smoothstep(0.0, -0.5, d.y));
	if (moon > 0.5) { vec3 m = textureLod(chart, (wp.xz + d.xz * min(t, 60.0) - plot.xy) / plot.zw, 0.0).rgb; m.gb *= m.gb; float u = s / 9.0 + sg * 7.3; float tall = 5.0 + 9.0 * h21(vec2(floor(u), sg)); vec3 wall = edge * 1.4 + (vec3(0.42, 0.22, 0.09) * m.g + vec3(0.10, 0.16, 0.2) * m.b) * smoothstep(10.0, 1.0, h) + sun * 0.04 * m.r; c = mix(c, wall, smoothstep(tall + w, tall - w, h) * smoothstep(200.0, 90.0, t)); road += floor_ * vec3(6.0, 3.3, 1.4) * m.g; c += vec3(1.0, 0.62, 0.28) * 2.6 * smoothstep(0.80, 0.97, d.y) * lit_; }
	else if (night > 0.5) { vec3 z = textureLod(glow, vec2(s / course, clamp(h / 40.0, 0.012, 0.985) * 0.5 + (sg > 0.0 ? 0.5 : 0.0)), lod).rgb * step(h, 40.0); c = mix(c, z * 1.6 + vec3(0.01), smoothstep(200.0, 90.0, t) * step(0.0, d.y)); }
	else { float u = s / 13.0 + sg * 7.3; float f = fract(u); float a = h21(vec2(floor(u), sg)); float b = h21(vec2(floor(u) + 1.0, sg)); float tall = 0.8 + street_tall(a, b, f); c = mix(c, edge * (0.6 + 0.8 * a), smoothstep(tall + w, tall - w, h) * smoothstep(260.0, 120.0, t)); }
	return mix(c, road, smoothstep(0.03, -0.06, d.y)); }
float stripes() {
	float x = abs(obj.x); if (livery == 1) return step(0.07, x) * step(x, 0.27) * step(-9.0, obj.z);
	if (livery == 2) { float t = obj.y - 0.42 - 0.16 * smoothstep(-2.2, 2.2, -obj.z); return step(0.75, x) * step(0.0, t) * step(t, 0.10 * smoothstep(2.0, -1.8, obj.z) + 0.012); }
	if (livery == 3) return step(obj.y + 0.10 * sin(obj.z * 1.1), 0.50);
	if (livery == 4) { float a = obj.z * 0.9 + obj.y * 1.2 + x * 0.5; float f = fract(a * 1.6); return step(f, smoothstep(1.6, -2.4, obj.z) * 0.95); }
	if (livery == 5) return step(0.0, obj.x + obj.z * 0.10) * step(x, 1.4);
	if (livery == 6) return step(abs(obj.z + 0.15), 1.02) * step(0.5, x) + step(1.02, obj.y);
	return 0.0; }
void fragment() {
	if (thin > 0.0 && fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584)))) < thin) discard;
	vec3 cam = CAMERA_POSITION_WORLD; if (solid < 0.5) { float q = length(cam - wp); if (q < 4.4 && q < 2.4 + 2.0 * fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))))) discard; }
	float shd = shade; vec3 lit = vec3(0.0); if (moon > 0.5) { vec3 m = textureLod(chart, (wp.xz - plot.xy) / plot.zw, 0.0).rgb; m.gb *= m.gb; shd *= m.r; lit = vec3(1.0, 0.55, 0.22) * m.g * 1.1 + vec3(0.45, 0.75, 1.0) * m.b; } vec3 V = normalize(cam - wp); vec3 N = normalize(wn); float bad = smoothstep(0.035, 0.20, worn); if (bad > 0.01) N = normalize(N + (crease(obj * 5.5) * 1.1 + crease(obj * 14.0 + 3.0) * 0.6) * bad); if (dot(N, V) < 0.0) N = normalize(N - V * dot(N, V) * 1.02); float nv = clamp(dot(N, V), 0.0, 1.0); vec3 R = reflect(-V, N); vec3 H = normalize(V + sun_dir);
	float nl = clamp(dot(N, sun_dir), 0.0, 1.0) * shd; float nh = clamp(dot(N, H), 0.0, 1.0); float F = 0.035 + 0.965 * pow(1.0 - nv, 5.0); int k = int(floor(kind + 0.5));
	float open = mix(ao, 1.0, 0.15); float seen = smoothstep(0.05, 0.75, ao + R.y * 0.25); vec3 soft = (env(N, 6.0) * gain + amb * moon * 1.2 + lit * (0.55 + 0.6 * max(N.y, 0.0)) + (moon > 0.5 ? cone(wp, N, lampcar2, lampdir2) * 1.5 : vec3(0.0))) * open; vec4 skin = vec4(0.0, 0.0, 1.0, 0.0); vec3 lampc = vec3(0.0); float side_ = 0.0;
	if (k == 11) { int vw = int(floor(view + 0.5)); float ax = abs(obj.x); vec2 at = vw == 1 ? vec2((obj.z + 2.6) / 5.2 * 1024.0, 340.0 - obj.y * 200.0) : (vw == 2 ? vec2((obj.z + 2.6) / 5.2 * 1024.0, 570.0 - ax * 200.0) : vec2((vw == 4 ? 512.0 : 0.0) + ax / 1.15 * 512.0, 1024.0 - obj.y / 1.02 * 454.0)); at /= 1024.0; skin.rgb = texture(coat, at).rgb; lampc = texture(lampmap, at).rgb; side_ = smoothstep(0.02, 0.10, max(lampc.r, lampc.b)) * smoothstep(0.4, 0.6, skin.r); } vec3 low = vec3(0.0);
	vec3 sharp = (around(R, 0.6) * gain) * seen; if (tunnel > 0.0) { float s = fract((wp.z * 0.0 + along + dot(R, vec3(0.0, 0.0, 1.0)) * 2.0 + obj.z) * 0.16); sharp = mix(sharp, vec3(1.0, 0.86, 0.62) * 2.2 * smoothstep(0.86, 0.93, s) * smoothstep(0.25, 0.75, R.y), tunnel); soft *= mix(1.0, 0.75, tunnel); }
	vec3 c = vec3(0.0);
	if (k <= 1 || k == 11) {
		vec3 p = k == 1 ? second : paint; if (k != 1) p = mix(p, mark, stripes()); p = mix(p, vec3(0.20, 0.16, 0.12), dirt * smoothstep(0.6, 0.1, obj.y) * 0.7);
		p = p * 0.90 + 0.012; float fl = h21(floor(obj.zy * 420.0) + floor(obj.x * 420.0)) * exp(-length(cam - wp) * 0.16); vec3 deep = p * (soft * 1.05 + sun * nl * 0.95); vec3 sheen = p * (env(R, 3.2) * gain) * seen * metal * 1.35 + (p * 0.6 + 0.4 * dot(p, vec3(0.33))) * sun * pow(nh, 18.0) * metal * 0.55 * shd + p * sun * pow(nh, 9.0) * fl * fl * fl * metal * 0.8 * shd;
		c = deep * mix(1.0, 0.62, metal) + sheen + sharp * (0.12 + 0.88 * pow(1.0 - nv, 3.0)) + sun * (pow(nh, 1400.0) * 9.0 + pow(nh, 120.0) * 0.16) * shd * step(0.3, ao);
		if (k == 11) { c *= mix(0.12, 1.0, skin.b * skin.b); vec3 tr_ = (vec3(0.030) * (soft * 1.3 + sun * nl) + sharp * F * 0.30) * (0.10 + 0.90 * skin.b) + vec3(0.42, 0.43, 0.45) * around(R, 2.5) * gain * open * smoothstep(0.80, 1.0, skin.b); c = mix(c, tr_, smoothstep(0.35, 0.65, skin.g));
			vec3 gl = vec3(0.010, 0.012, 0.014) * (0.6 + soft) + sharp * (0.12 + 0.88 * pow(1.0 - nv, 3.2)) + sun * pow(nh, 900.0) * 6.0 * shd; float red = smoothstep(0.10, 0.30, lampc.r - max(lampc.g, lampc.b) * 1.6); float white = smoothstep(0.45, 0.85, min(lampc.g, lampc.b)); vec3 lp = lampc * (0.35 + soft * 0.9 + sun * nl * 0.5) + sharp * (0.06 + 0.7 * pow(1.0 - nv, 3.5)) + lampc * red * (0.25 + 1.0 * lamps + 5.5 * brake) + lampc * white * 3.4 * lamps; c = mix(c, mix(gl, lp, side_), smoothstep(0.4, 0.6, skin.r)); } }
	else if (k == 2) { c = vec3(0.012, 0.014, 0.017) * (0.5 + soft) + sharp * (0.10 + 0.95 * pow(1.0 - nv, 3.6)) + sun * pow(nh, 700.0) * 5.0 * shd; }
	else if (k == 3) { c = vec3(0.022) * (soft * 1.2 + sun * nl) + (env(R, 5.0) * gain) * F * 0.30 * open; }
	else if (k == 4) { vec3 m = vec3(0.62, 0.64, 0.67); c = m * ((around(R, 2.0) * gain) * 0.95 * open + soft * 0.15 + sun * (nl * 0.18 + pow(nh, 60.0) * 1.5 * shd)); }
	else if (k == 5) { c = vec3(0.05) + sharp * 0.3 + vec3(1.0, 0.97, 0.92) * (0.25 + 2.6 * lamps) * (0.55 + 0.45 * nv); }
	else if (k == 6) { c = vec3(0.35, 0.0, 0.01) * (0.3 + soft) + sharp * F + vec3(1.0, 0.03, 0.02) * (1.6 + 0.5 * lamps + 4.4 * brake); }
	else if (k == 7) { c = vec3(0.55, 0.12, 0.02) * (soft + sun * nl) + sharp * F * 0.6; }
	else if (k == 8) { c = vec3(0.020, 0.020, 0.022) * (soft * 1.3 + sun * nl) + (env(R, 5.0) * gain) * F * 0.18; }
	else if (k == 9) { vec2 q = (abs(N.y) > 0.55 ? obj.xz : (abs(N.x) > 0.6 ? obj.zy : obj.xy)) * 62.0; vec2 f = fract(q); float w = mod(floor(q.x) + floor(q.y), 2.0) > 0.5 ? abs(f.x - 0.5) : abs(f.y - 0.5); c = vec3(0.016 + 0.035 * (0.5 - w)) * (soft + sun * nl * 1.2) * 1.6 + sharp * F * 0.95 + sun * pow(nh, 300.0) * 2.0 * shd; }
	else { c = vec3(0.9, 0.95, 1.0) * (0.35 + 1.9 * lamps); }
	if (worn > 0.003 && (k <= 1 || k == 11) && skin.r < 0.5) { float fine_ = exp(-length(cam - wp) * 0.10); float scr = step(1.0 - 0.34 * smoothstep(0.003, 0.03, worn), h33(floor(obj * vec3(7.0, 88.0, 5.0) + vec3(0.0, obj.z * 9.0, 0.0))).x) * step(0.25, h33(floor(obj * vec3(19.0, 24.0, 19.0))).y); c = mix(c, vec3(0.34, 0.34, 0.35) * (soft + sun * nl * 0.7) + sharp * 0.05, scr * 0.45 * fine_); float g1 = h33(floor(obj * 95.0)).x; float g2 = h33(floor(obj * vec3(16.0, 60.0, 16.0))).y; float bare = step(1.0 - bad * 0.55, g2 * 0.75 + g1 * 0.25); vec3 metal_ = vec3(0.30, 0.31, 0.33) * (soft + sun * nl * 0.7) + sharp * 0.22; c = mix(c, metal_, bare * 0.85); c *= 1.0 - 0.45 * bad * step(0.55, h33(floor(obj * 7.0)).z); }
	if (skin.r > 0.5 && k == 11) {          // glass: first a white web, then a hole with teeth along its edge
		bool lamp = side_ > 0.5; int pane = abs(obj.x) > 0.52 + 0.25 * smoothstep(1.0, 0.7, obj.y) && abs(kept.x) > 0.5 * length(kept) ? (obj.x > 0.0 ? 4 : 8) : (obj.z > -0.2 ? 1 : 2); bool out_ = !lamp && (glass & pane) != 0;
		if (lamp) { c = mix(c, vec3(0.03) + sharp * 0.1, smoothstep(0.05, 0.12, worn)); }
		else { float cr = smoothstep(0.02, 0.10, worn); vec3 z = h33(floor(obj * 26.0)); if (out_) { float tooth = step(0.93, h33(floor(obj * vec3(9.0, 13.0, 9.0))).x); c = mix(vec3(0.006, 0.006, 0.007) + vec3(0.02) * soft * step(obj.y, 0.80), vec3(0.30, 0.36, 0.36) * (soft + 0.1) + sharp * 0.25, tooth); } else if (cr > 0.0) { float web = step(1.0 - 0.42 * cr, z.x); c = mix(c, vec3(0.42, 0.47, 0.48) * (soft + sun * nl * 0.5 + 0.06), web * 0.8); } } }
	if (gone > 0.5) { float rib = smoothstep(0.40, 0.44, abs(fract(obj.z * 2.3 + 0.2) - 0.5)) + 0.7 * smoothstep(0.41, 0.45, abs(fract(obj.y * 4.1) - 0.5)); vec3 z2 = h33(floor(obj * vec3(26.0, 18.0, 7.0))); float hose = smoothstep(0.10, 0.04, abs(fract(obj.y * 2.7 + 0.22 * sin(obj.z * 7.0 + obj.x * 3.0)) - 0.5)); vec3 m = mix(vec3(0.010), vec3(0.050, 0.051, 0.055), clamp(rib, 0.0, 1.0)); m *= 0.6 + 0.7 * z2.x; m = mix(m, vec3(0.13, 0.13, 0.14), hose * step(0.45, h33(floor(obj * vec3(1.5, 3.0, 1.5))).x) * 0.8); c = m * (soft * 1.5 + sun * nl * 0.9) + (env(R, 4.0) * gain) * F * 0.14; }
	c += near_col * (0.25 + 0.75 * clamp(-N.y * 0.5 + 0.5, 0.0, 1.0)) * (k <= 1 ? paint + 0.15 : vec3(0.2));
	c = mix(c, vec3(0.7, 0.9, 1.0), flash * 0.6); { float mx = max(c.r, max(c.g, c.b)); c = mix(c, vec3(mx), 0.55 * smoothstep(0.75, 2.6, mx) * (k == 6 ? 0.0 : 1.0 - side_)); }
	ALBEDO = far(c, wp, cam); }
"""
# The same car, drawn in the plainest way: for a computer whose graphics driver gave up on the good one.
const PLAIN_CAR := """
uniform float gain = 1.0; uniform float shade = 1.0; uniform float solid = 0.0; uniform vec3 paint = vec3(0.7, 0.02, 0.03); uniform float brake = 0.0; uniform sampler2D coat : filter_linear_mipmap, repeat_disable; uniform sampler2D lampmap : source_color, filter_linear_mipmap, repeat_disable; varying float kind; varying float view; varying float ao; varying vec3 obj;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; kind = COLOR.r * 12.75 - 0.5; view = COLOR.b * 6.375 - 0.5; ao = COLOR.g; obj = VERTEX; }
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD; vec3 V = normalize(cam - wp); if (solid < 0.5 && length(cam - wp) < 3.4) discard; vec3 N = normalize(wn); if (dot(N, V) < 0.0) N = -N; float k = floor(kind + 0.5); float w = floor(view + 0.5); float ax = abs(obj.x);
	vec2 at = vec2(ax / 1.15 * 512.0 + (w == 4.0 ? 512.0 : 0.0), 1024.0 - obj.y / 1.02 * 454.0); if (w == 1.0) at = vec2((obj.z + 2.6) / 5.2 * 1024.0, 340.0 - obj.y * 200.0); if (w == 2.0) at = vec2((obj.z + 2.6) / 5.2 * 1024.0, 570.0 - ax * 200.0);
	vec3 skin = texture(coat, at / 1024.0).rgb; vec3 lamp = texture(lampmap, at / 1024.0).rgb; vec3 c = vec3(0.022); float shine = 0.3; vec3 own = vec3(0.0);
	if (k <= 1.0) { c = paint; shine = 1.0; }
	if (k == 11.0) { c = paint * mix(0.12, 1.0, skin.b * skin.b); c = mix(c, vec3(0.025) * skin.b, smoothstep(0.35, 0.65, skin.g)); c = mix(c, vec3(0.012), smoothstep(0.4, 0.6, skin.r)); own = lamp * smoothstep(0.4, 0.6, skin.r) * (1.0 + 3.0 * brake); shine = 1.0; }
	if (k == 4.0) { c = vec3(0.35); shine = 1.5; }
	if (k == 5.0) own = vec3(1.0, 0.95, 0.85); if (k == 6.0) own = vec3(1.0, 0.03, 0.02) * (1.0 + 3.0 * brake);
	float F = 0.04 + 0.6 * pow(1.0 - max(dot(N, V), 0.0), 4.0); vec3 o = c * (env(N, 6.0) * gain + amb + sun * max(dot(N, sun_dir), 0.0) * shade) * mix(ao, 1.0, 0.15) + env(reflect(-V, N), 2.0) * F * gain * shine * ao + own; ALBEDO = far(o, wp, cam); }
"""
static var made := {}; static var reach := 1.0; static var safe := 0
var all: Array[ShaderMaterial] = []; var set_ := {}
# A picture that must stay exact travels as text: a finished game carries no .png.
static func sharp(file: String) -> Image: var im := Image.new(); im.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://" + file + ".png.txt"))); return im
static func pic(file: String, mip := true, over := 0) -> Texture2D:          # over: as in a mirror, 1 side to side, 2 top to bottom, 3 the two halves change places
	var word := file if over == 0 else "%s~%d" % [file, over]; if made.has(word): return made[word]
	var im := Image.new(); if FileAccess.file_exists("res://" + file + ".png.txt"): im = sharp(file)
	else: im.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://" + file + ".jpg"))
	if over == 1: im.flip_x()
	elif over == 2: im.flip_y()
	elif over == 3: var a := im.duplicate(); var h := im.get_height() / 2; var w := im.get_width(); im.blit_rect(a, Rect2i(0, h, w, h), Vector2i.ZERO); im.blit_rect(a, Rect2i(0, 0, w, h), Vector2i(0, h))
	if mip: im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im); made[word] = t; return t
func mat(body: String, extra := "", more := {}) -> ShaderMaterial:
	if safe > 0 and body == VAN: body = PROP
	if safe > 1 and body == CAR: body = PLAIN_CAR
	var key := str(body.hash()) + extra; if not made.has(key): var s := Shader.new(); s.code = COMMON % extra + body; made[key] = s
	var m := ShaderMaterial.new(); m.shader = made[key]; all.append(m)
	for k: String in set_: m.set_shader_parameter(k, set_[k])
	for k: String in more: m.set_shader_parameter(k, more[k])
	return m
func put(k: String, v: Variant) -> void: for m in all: m.set_shader_parameter(k, v)
func share(d: Dictionary) -> void: set_.merge(d, true); for k: String in d: put(k, d[k])
static func forget() -> void: made.clear()
