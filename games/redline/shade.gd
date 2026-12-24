extends RefCounted
# All the light in the game is worked out here: one sky picture, one sun, one haze, and shaders that share them.
const COMMON := """shader_type spatial;
render_mode unshaded, shadows_disabled%s;
uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_enable, hint_default_black; uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3); uniform vec3 sun = vec3(1.0); uniform vec3 amb = vec3(0.3); uniform vec3 hazecol = vec3(0.5); uniform float haze = 0.001; uniform float night = 0.0;
vec3 env(vec3 d, float lod) { return textureLod(sky, vec2(atan(d.x, d.z) * 0.15915494 + 0.5, acos(clamp(d.y, -1.0, 1.0)) * 0.31830989), lod).rgb; }
vec3 far(vec3 c, vec3 wp, vec3 cam) { vec3 d = wp - cam; float l = length(d); d /= max(l, 0.001); float f = 1.0 - exp(-pow(l * haze, 1.35)); vec3 h = hazecol * (1.0 + 0.9 * pow(max(dot(d, sun_dir), 0.0), 6.0) * (1.0 - night)); return mix(c, h, f * clamp(1.0 - d.y * 1.6, 0.0, 1.0)); }
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
varying vec3 wp; varying vec3 wn;
"""
const ROAD := """
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D light : source_color, filter_linear, repeat_disable; uniform sampler2D glow : source_color, filter_linear_mipmap, repeat_enable;
uniform float len = 1000.0; uniform float half_ = 8.0; uniform float lw = 10.0; uniform float wet = 0.0; uniform vec3 tone = vec3(0.05); uniform vec3 kerb = vec3(0.6, 0.03, 0.02); uniform float clock = 0.0; uniform vec4 cops[4]; uniform vec4 lampcar = vec4(0.0); uniform vec3 lampdir = vec3(0.0, 0.0, 1.0);
varying vec3 tr; varying vec3 tf;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; tr = TANGENT.xyz; tf = BINORMAL; }
vec3 mirror(vec3 r, float lod, vec2 at) {     // where the look, thrown back by the wet road, meets the houses
	vec3 q = vec3(dot(r, tf), max(dot(r, wn), 0.02), dot(r, tr)); float side = q.z > 0.0 ? 1.0 : -1.0; float t = (side * (half_ + 5.0) - at.y) / (abs(q.z) < 0.004 ? 0.004 * side : q.z); float s = (at.x + q.x * t) / len; float h = q.y * t / 40.0; vec3 c = vec3(0.0);
	if (h < 1.0 && t < 260.0) { float row = clamp(h, 0.012, 0.985) * 0.5 + (side > 0.0 ? 0.5 : 0.0); c = textureLod(glow, vec2(s, row), lod).rgb * (1.0 - smoothstep(120.0, 260.0, t)); }
	return c; }
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD; vec3 V = normalize(cam - wp); float dist = length(cam - wp); vec3 g = texture(grain, UV * 0.21).rgb; vec3 big = texture(grain, UV * vec2(0.013, 0.031)).rgb; float d = UV.y; float a = abs(d); float crisp = exp(-dist * 0.02);
	vec3 base = tone * (0.66 + 0.5 * mix(0.5, g.r, crisp) + 0.42 * (big.g - 0.5)); float worn = exp(-pow((abs(UV2.x) - 0.85) / 0.42, 2.0)) * UV2.y; base *= 1.0 - 0.42 * worn * (0.7 + 0.6 * big.g); base = mix(base, base * 0.55, step(0.965, fract(UV.x / 37.0 + 0.3 * floor(d / 4.0))) * 0.5);
	float aa = max(fwidth(d), 0.01); float line = smoothstep(0.09 + aa, 0.09, abs(a - half_ + 0.45)); line = max(line, smoothstep(0.07 + aa, 0.07, abs(d)) * step(fract(UV.x / 12.0), 0.42) * (1.0 - COLOR.r)); base = mix(base, vec3(0.55, 0.54, 0.50) * (0.75 + 0.4 * g.r), line * (0.72 + 0.3 * big.b)); float smooth_ = line * 0.3;
	if (a > half_ - 0.05) { float k = step(0.5, fract(UV.x / 3.0)); vec3 kc = mix(vec3(0.62), kerb, k) * (0.8 + 0.3 * g.r); base = mix(base * 0.9, kc, COLOR.r * smoothstep(half_ - 0.05, half_, a) * step(a, half_ + 0.95)); }
	vec3 N = normalize(wn); vec3 n2 = texture(relief, UV * 0.33).rgb * 2.0 - 1.0; float puddle = wet * smoothstep(0.44, 0.60, big.b + 0.10 * (texture(grain, UV * 0.05).b - 0.5) - 0.16 * worn); vec3 Nb = normalize(N + (tf * n2.x + tr * n2.y) * mix(0.55, 0.10, max(puddle, wet * 0.62)) * crisp);
	vec3 lm = textureLod(light, vec2(UV.x / len, clamp((d + lw) / (2.0 * lw), 0.02, 0.98)), 0.0).rgb; float nl = max(dot(Nb, sun_dir), 0.0); vec3 R = reflect(-V, Nb); R.y = abs(R.y); float nv = max(dot(Nb, V), 0.0); vec3 c;
	float dry = 1.0 - wet * 0.35 - puddle * 0.25; float F = 0.03 + 0.97 * pow(1.0 - nv, 5.0);
	if (night > 0.5) { c = base * dry * (amb + lm * 3.4); float m = mix(0.30, 1.0, puddle) * wet; vec3 Rs = reflect(-V, normalize(mix(N, Nb, 0.55))); vec3 z = mirror(Rs, mix(3.2, 1.2, puddle), UV); c += (min(z, vec3(0.75)) * 0.95 + env(Rs, 3.0)) * m * (0.09 + 0.80 * pow(1.0 - nv, 2.8)); }
	else { c = base * (amb * (0.55 + 0.45 * lm.r) + sun * nl * lm.r); c += env(R, 4.0) * F * (0.38 + smooth_) * (0.35 + 0.65 * lm.r); vec3 H = normalize(V + sun_dir); c += sun * pow(max(dot(Nb, H), 0.0), 60.0) * (0.10 + 1.4 * F) * lm.r; }
	if (COLOR.g > 0.01) { float q = fract(UV.x / 14.0); float p = exp(-pow((q - 0.5) * 3.4, 2.0)); vec3 t = base * vec3(1.0, 0.82, 0.55) * (0.5 + 2.2 * p) + vec3(1.0, 0.80, 0.5) * F * 1.0 * smoothstep(0.7, 1.0, p) * exp(-pow((d - 2.0 * sign(d) * 1.6) * 0.5, 2.0)); c = mix(c, t, COLOR.g); }
	for (int i = 0; i < 4; i++) { if (cops[i].w != 0.0) { vec3 q = wp - cops[i].xyz; float f = 1.0 / (1.0 + dot(q, q) * 0.055); c += (cops[i].w > 0.0 ? vec3(0.9, 0.04, 0.05) : vec3(0.05, 0.16, 1.0)) * abs(cops[i].w) * f * (base * 3.6 + 0.012 + wet * 0.10); } }
	if (lampcar.w > 0.0) { vec3 q = wp - lampcar.xyz; float f = dot(q, lampdir); float s = length(q - lampdir * f); c += base * vec3(1.0, 0.95, 0.85) * lampcar.w * smoothstep(0.0, 9.0, f) * exp(-f * 0.045) * exp(-pow(s / (1.6 + f * 0.22), 2.0)); }
	ALBEDO = far(c, wp, cam); }
"""
const LAND := """
uniform sampler2D ground : filter_linear_mipmap, repeat_enable; uniform sampler2D rock : filter_linear_mipmap, repeat_enable; uniform int kind = 0;
varying float slope;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); float vis = COLOR.r; float ao = COLOR.g; float bio = COLOR.b; float dist = length(cam - wp); vec3 g = texture(ground, wp.xz * 0.11).rgb; vec3 g2 = texture(ground, wp.zx * 0.017).rgb; vec2 w = abs(N.x) > abs(N.z) ? wp.zy : wp.xy; vec3 r = texture(rock, w * 0.045).rgb; vec3 r2 = texture(rock, w * 0.010).rgb; float steep = smoothstep(0.80, 0.62, N.y + (g2.r - 0.5) * 0.25); vec3 c;
	if (kind == 0) { vec3 grass = mix(vec3(0.155, 0.125, 0.050), vec3(0.072, 0.092, 0.030), clamp(bio * 1.1 + g2.g - 0.5, 0.0, 1.0)) * (0.55 + 0.9 * g.g); vec3 sand = vec3(0.42, 0.31, 0.20) * (0.8 + 0.4 * g.r); c = mix(sand, grass, smoothstep(2.2, 5.0, wp.y + g2.r * 2.0)); vec3 st = mix(vec3(0.23, 0.17, 0.125), vec3(0.33, 0.27, 0.21), r2.b) * (0.35 + 1.1 * r.r); c = mix(c, st, steep); c = mix(c, c * vec3(0.35, 0.40, 0.45), smoothstep(0.9, -0.4, wp.y)); }
	else if (kind == 1) { float y = wp.y + (r2.b - 0.5) * 5.0; float s = fract(y / 7.3); float s2 = fract(y / 2.1 + 0.3); vec3 st = mix(vec3(0.36, 0.115, 0.050), vec3(0.50, 0.235, 0.115), smoothstep(0.2, 0.5, s) - smoothstep(0.75, 0.95, s)); st = mix(st, vec3(0.62, 0.40, 0.25), step(0.86, s2) * 0.45); st *= 0.38 + 1.05 * r.r; vec3 sand = mix(vec3(0.42, 0.185, 0.085), vec3(0.52, 0.29, 0.15), g2.r) * (0.72 + 0.5 * g.r); sand = mix(sand, vec3(0.16, 0.15, 0.06), smoothstep(0.55, 0.75, bio * g.g * 1.6) * 0.5); c = mix(sand, st, steep); }
	else { c = vec3(0.020, 0.021, 0.025) * (0.7 + 0.6 * g.r); vec2 q = abs(fract(wp.xz / 1.2) - 0.5); c *= 1.0 - 0.35 * step(0.47, max(q.x, q.y)) * exp(-dist * 0.03); }
	float nl = max(dot(N, sun_dir), 0.0); vec3 o = c * (amb * ao * (0.72 + 0.35 * N.y) + sun * nl * vis); if (night > 0.5) o = c * (amb * 2.0 + vec3(0.5, 0.32, 0.22) * 0.25) + env(reflect(normalize(wp - cam), N), 4.0) * 0.10; ALBEDO = far(o, wp, cam); }
"""
const PROP := """
varying vec4 col; varying float shine;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL; col = COLOR; }
uniform vec3 lampcol = vec3(1.0, 0.62, 0.38); uniform float lift = 0.25; uniform float bright = 2.2;
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); if (!FRONT_FACING) N = -N; vec3 c = col.rgb * col.rgb; float nl = dot(N, sun_dir); vec3 o = c * (amb * (0.75 + 0.3 * N.y) + sun * mix(max(nl, 0.0), clamp(nl * 0.5 + 0.5, 0.0, 1.0), lift)); if (night > 0.5) o = c * (amb * 1.6 + lampcol * (0.10 + 0.22 * max(N.y, 0.0))); o += c * (1.0 - col.a) * bright; ALBEDO = far(o, wp, cam); }
"""
const WALL := """
uniform float clock = 0.0; uniform sampler2D light : source_color, filter_linear, repeat_disable; uniform float len = 1000.0; uniform float along = 0.0;
varying vec4 col; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; col = COLOR; }
void fragment() { vec3 cam = CAMERA_POSITION_WORLD; vec3 N = normalize(wn); vec3 V = normalize(cam - wp); if (!FRONT_FACING) N = -N; vec3 lm = textureLod(light, vec2(UV.x / len, UV.y), 0.0).rgb; vec3 c = col.rgb * col.rgb; c *= 1.0 - 0.45 * step(0.975, fract(UV.x / 4.0)); vec3 o; float F = 0.04 + 0.6 * pow(1.0 - max(dot(N, V), 0.0), 4.0);
	if (UV2.x > 0.5) { float p = exp(-pow((fract(UV.x / 14.0) - 0.5) * 3.0, 2.0)); o = c * vec3(1.0, 0.80, 0.52) * (0.35 + 1.5 * p) + vec3(1.0, 0.78, 0.45) * F * 0.5 * p; o = mix(o, vec3(1.0, 0.86, 0.62) * 2.4, step(col.a, 0.5) * step(abs(fract(UV.x / 14.0) - 0.5), 0.2)); }
	else { if (night > 0.5) o = c * (amb * 1.6 + lm * 2.4) + env(reflect(-V, N), 3.0) * F; else o = c * (amb * (0.8 + 0.2 * N.y) + sun * max(dot(N, sun_dir), 0.0) * smoothstep(0.1, 0.6, lm.r)) + env(reflect(-V, N), 4.0) * F * 0.5; o += c * (1.0 - col.a) * 2.6; }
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
const SHADOW := """
uniform float dark = 0.75; void fragment() { vec2 p = abs(UV * 2.0 - 1.0); float d = length(max(p - vec2(0.45, 0.62), 0.0) / vec2(0.55, 0.38)); ALBEDO = vec3(0.0); ALPHA = dark * smoothstep(1.0, 0.1, d); }
"""
const CAR := """
uniform float gain = 1.0; uniform float shade = 1.0; uniform float solid = 0.0; uniform float thin = 0.0;
uniform vec3 paint = vec3(0.7, 0.02, 0.03); uniform vec3 second = vec3(0.02); uniform float metal = 0.6; uniform int livery = 0; uniform vec3 mark = vec3(1.0);
uniform float brake = 0.0; uniform float lamps = 1.0; uniform float strobe = 0.0; uniform vec3 near_col = vec3(0.0); uniform float roll = 0.0; uniform float tunnel = 0.0; uniform float along = 0.0; uniform float dirt = 0.0; uniform float heat = 0.0;
varying vec3 obj; varying float kind; varying float ao;
uniform vec4 hit = vec4(0.0); uniform float flash = 0.0;
void vertex() { obj = VERTEX; if (hit.w > 0.0) { vec3 q = VERTEX - hit.xyz; float f = exp(-dot(q, q) * 0.55) * hit.w; vec3 j = vec3(fract(sin(dot(floor(VERTEX * 5.0), vec3(12.9, 78.2, 37.7))) * 43758.5), fract(sin(dot(floor(VERTEX * 5.0), vec3(39.3, 11.1, 83.1))) * 24634.6), fract(sin(dot(floor(VERTEX * 5.0), vec3(73.1, 52.2, 9.7))) * 13758.5)) - 0.5; VERTEX += (-normalize(hit.xyz + vec3(0.001)) * 0.42 + j * 0.30) * f; NORMAL = normalize(NORMAL + j * f * 1.6); } wn = MODEL_NORMAL_MATRIX * NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = COLOR.r * 12.75 - 0.5; ao = COLOR.g; }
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
	vec3 V = normalize(cam - wp); vec3 N = normalize(wn); if (dot(N, V) < 0.0) N = normalize(N - V * dot(N, V) * 1.02); float nv = clamp(dot(N, V), 0.0, 1.0); vec3 R = reflect(-V, N); vec3 H = normalize(V + sun_dir);
	float nl = clamp(dot(N, sun_dir), 0.0, 1.0) * shade; float nh = clamp(dot(N, H), 0.0, 1.0); float F = 0.035 + 0.965 * pow(1.0 - nv, 5.0); int k = int(floor(kind + 0.5));
	float open = mix(ao, 1.0, 0.15); float seen = smoothstep(0.05, 0.75, ao + R.y * 0.25); vec3 soft = (env(N, 6.0) * gain) * open; vec3 low = vec3(0.0);
	vec3 sharp = (env(R, 1.0) * gain) * seen; if (tunnel > 0.0) { float s = fract((wp.z * 0.0 + along + dot(R, vec3(0.0, 0.0, 1.0)) * 2.0 + obj.z) * 0.16); sharp = mix(sharp, vec3(1.0, 0.86, 0.62) * 2.2 * smoothstep(0.86, 0.93, s) * smoothstep(0.25, 0.75, R.y), tunnel); soft *= mix(1.0, 0.75, tunnel); }
	vec3 c = vec3(0.0);
	if (k <= 1) {
		vec3 p = k == 0 ? paint : second; if (k == 0) p = mix(p, mark, stripes()); p = mix(p, vec3(0.20, 0.16, 0.12), dirt * smoothstep(0.6, 0.1, obj.y) * 0.7);
		float fl = h21(floor(obj.zy * 420.0) + floor(obj.x * 420.0)); vec3 deep = p * (soft * 1.05 + sun * nl * 0.95); vec3 sheen = p * (env(R, 3.2) * gain) * seen * metal * 1.35 + (p * 0.6 + 0.4 * dot(p, vec3(0.33))) * sun * pow(nh, 18.0) * metal * 0.55 * shade + p * sun * pow(nh, 9.0) * fl * fl * fl * metal * 0.8 * shade;
		c = deep * mix(1.0, 0.72, metal) + sheen + sharp * (F * 1.25 + 0.035) + sun * pow(nh, 900.0) * 7.0 * shade * step(0.3, ao); }
	else if (k == 2) { c = vec3(0.012, 0.014, 0.017) * (0.5 + soft) + sharp * (0.10 + 0.95 * pow(1.0 - nv, 3.6)) + sun * pow(nh, 700.0) * 5.0 * shade; }
	else if (k == 3) { c = vec3(0.022) * (soft * 1.2 + sun * nl) + (env(R, 5.0) * gain) * F * 0.30 * open; }
	else if (k == 4) { vec3 m = vec3(0.62, 0.64, 0.67); c = m * ((env(R, 3.0) * gain) * 0.85 * open + soft * 0.25 + sun * (nl * 0.18 + pow(nh, 60.0) * 1.5 * shade)); }
	else if (k == 5) { c = vec3(0.05) + sharp * 0.3 + vec3(1.0, 0.97, 0.92) * (0.25 + 2.6 * lamps) * (0.55 + 0.45 * nv); }
	else if (k == 6) { c = vec3(0.35, 0.0, 0.01) * (0.3 + soft) + sharp * F + vec3(1.0, 0.03, 0.02) * (1.6 + 0.5 * lamps + 4.4 * brake); }
	else if (k == 7) { c = vec3(0.55, 0.12, 0.02) * (soft + sun * nl) + sharp * F * 0.6; }
	else if (k == 8) { c = vec3(0.020, 0.020, 0.022) * (soft * 1.3 + sun * nl) + (env(R, 5.0) * gain) * F * 0.18; }
	else if (k == 9) { vec2 q = (abs(N.y) > 0.55 ? obj.xz : (abs(N.x) > 0.6 ? obj.zy : obj.xy)) * 62.0; vec2 f = fract(q); float w = mod(floor(q.x) + floor(q.y), 2.0) > 0.5 ? abs(f.x - 0.5) : abs(f.y - 0.5); c = vec3(0.016 + 0.035 * (0.5 - w)) * (soft + sun * nl * 1.2) * 1.6 + sharp * F * 0.95 + sun * pow(nh, 300.0) * 2.0 * shade; }
	else { c = vec3(0.9, 0.95, 1.0) * (0.35 + 1.9 * lamps); }
	c += near_col * (0.25 + 0.75 * clamp(-N.y * 0.5 + 0.5, 0.0, 1.0)) * (k <= 1 ? paint + 0.15 : vec3(0.2));
	c = mix(c, vec3(0.7, 0.9, 1.0), flash * 0.6); ALBEDO = far(c, wp, cam); }
"""
static var made := {}
var all: Array[ShaderMaterial] = []; var set_ := {}
static func pic(file: String, mip := true) -> Texture2D:
	if made.has(file): return made[file]
	var im := Image.new(); im.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://" + file + ".jpg")); if mip: im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im); made[file] = t; return t
func mat(body: String, extra := "", more := {}) -> ShaderMaterial:
	var key := str(body.hash()) + extra; if not made.has(key): var s := Shader.new(); s.code = COMMON % extra + body; made[key] = s
	var m := ShaderMaterial.new(); m.shader = made[key]; all.append(m)
	for k: String in set_: m.set_shader_parameter(k, set_[k])
	for k: String in more: m.set_shader_parameter(k, more[k])
	return m
func put(k: String, v: Variant) -> void: for m in all: m.set_shader_parameter(k, v)
func share(d: Dictionary) -> void: set_.merge(d, true); for k: String in d: put(k, d[k])
static func forget() -> void: made.clear()
