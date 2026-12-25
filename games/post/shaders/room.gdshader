shader_type spatial;
render_mode ambient_light_disabled, cull_back;
// A place whose light was worked out beforehand. People still throw shadows on it.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D map : filter_linear_mipmap, repeat_enable;
uniform sampler2D lit : filter_linear;
uniform sampler2D mirror : filter_linear;
uniform bool has_tex = false;
uniform bool has_bump = false;
uniform bool glow = false;
uniform bool has_mirror = false;
uniform vec3 tint = vec3(1.0);
uniform float dull = 0.0;
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float wet = 0.0;
uniform float scale = 4.0;
uniform float rain = 0.0;
uniform vec4 dry = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 lamps[10];
uniform vec3 hues[10];
uniform int many = 0;
uniform float shade = 0.55;
uniform float clock = 0.0;
uniform float away = 0.0;             // how far from the eye he stands; 0: nothing gives way
uniform vec2 him = vec2(0.0);
uniform float foot = 0.0;             // what he stands on never gives way
uniform vec4 inner = vec4(-1e6, 1e6, -1e6, 1e6);  // while the eye is behind a wall, all that hangs on that wall is left out
varying vec3 at;
uniform float even = 0.0;            // how little the bumps show in what it mirrors: rough iron must not glitter
uniform bool belt = false;
uniform float slide = 0.0;
varying vec3 kept;
varying float top;                    // 1 where it looks up: shadows of people and things fall there, not smeared down the walls
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y); }
vec2 drops(vec2 p, float t) {
	vec2 sum = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (5.0 + 3.0 * float(k)) + float(k) * 7.3; vec2 c = floor(q); float r = hash(c); float a = fract(t * 1.3 + r);
		vec2 d = fract(q) - 0.3 - 0.4 * vec2(hash(c + 3.1 + floor(t * 1.3 + r)), hash(c + 8.7 + floor(t * 1.3 + r))); float l = length(d) + 0.001;
		sum += d / l * sin((l - a * 0.45) * 42.0) * smoothstep(0.09, 0.0, abs(l - a * 0.45)) * (1.0 - a);
	}
	return sum;
}
void fragment() {
	if (at.y > 0.015 && (at.x < inner.x || at.x > inner.y || at.z < inner.z || at.z > inner.w)) discard;
	if (away > 0.0 && at.y > foot + 0.06) {                    // what stands between the eye and him gives way
		float far_ = -VERTEX.z; float off = length(VERTEX.xy - him * far_ / away);
		float k = smoothstep(away - 0.5, away - 1.1, far_) * smoothstep(1.05, 0.65, off * mix(1.0, away / max(far_, 0.05), 0.55));
		if (k > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584)))) + 0.02) discard;
	}
	top = smoothstep(0.25, 0.7, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	vec4 v = COLOR; vec3 col = v.rgb * v.rgb * 4.0 * tint;
	vec3 light = texture(lit, UV2).rgb; float peak = max(max(light.r, light.g), max(light.b, 0.001)); light = light / peak * pow(peak, 1.5) * scale * 0.85 + vec3(0.040, 0.055, 0.095) * (0.55 + 0.45 * NORMAL.y);          // the eye gets used to the dark
	if (belt) { float k = fract((at.x - slide) * 3.2); float w = fwidth(at.x) * 3.2; col = vec3(0.050, 0.052, 0.060) * (0.75 + 0.5 * smoothstep(0.0, 0.12, k) * smoothstep(1.0, 0.88, k)); float m = abs(fract((at.x - slide) * 0.4) - 0.5) * 2.0; float v = abs(at.z + 7.2) * 1.3; col = mix(col, vec3(0.85, 0.42, 0.05), smoothstep(0.045 + w * 0.12, 0.045, abs(m * 0.9 - 0.45 + v * 0.36)) * step(v, 0.80)); }
	vec3 n = NORMAL; float gloss = 1.0 - rough;
	if (glow) {
		float fr = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		ALBEDO = vec3(0.0); EMISSION = col * v.a * 4.0 * mix(0.55, 1.25, fr); ROUGHNESS = 1.0; SPECULAR = 0.0; kept = vec3(0.0);
	} else {
		if (has_tex) { vec3 c = texture(tex, UV).rgb; c = mix(c, vec3(dot(c, vec3(0.33))), dull); col *= c; }
		if (has_bump) {
			vec3 b = texture(bump, UV).xyz * 2.0 - 1.0; vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(UV), u2 = dFdy(UV);
			vec3 a = cross(p2, NORMAL), d = cross(NORMAL, p1); vec3 T = a * u1.x + d * u2.x, B = a * u1.y + d * u2.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-9));
			n = normalize(T * k * b.x + B * k * b.y + NORMAL * max(b.z, 0.35)); gloss = 1.0 - texture(map, UV).r * rough;
		}
		vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz); vec3 gw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		// the light from lamps lies in the picture; bumps get a little shape back
		light *= has_bump ? clamp(0.55 + 0.45 * (dot(nw, normalize(gw + vec3(0.25, 0.35, 0.3))) / max(dot(gw, normalize(gw + vec3(0.25, 0.35, 0.3))), 0.2)), 0.35, 1.6) : 1.0;
		float open = (at.z < dry.x && at.z > dry.y) || (at.z < dry.z && at.z > dry.w) ? 1.0 : 0.0;
		float pool = 0.0; vec3 extra = vec3(0.0);
		if (wet > 0.0 && gw.y > 0.8) {
			float w = soft(at.xz * 0.55) * 0.65 + soft(at.xz * 1.7 + 4.0) * 0.35; float damp = wet * mix(0.45, 1.0, open);
			pool = smoothstep(0.50, 0.62, w) * damp; gloss = mix(mix(gloss, 0.62, damp), 0.96, pool); col *= mix(1.0, 0.45, damp * 0.8);
			nw = normalize(mix(nw, vec3(0.0, 1.0, 0.0), max(pool, 0.55 * damp)));
			if (rain > 0.0 && open > 0.5) { vec2 r = drops(at.xz, clock) * rain * (0.10 + 0.16 * pool); nw = normalize(nw + vec3(r.x, 0.0, r.y)); }
		}
		if (even > 0.0) { nw = normalize(mix(nw, gw, even)); gloss = min(gloss, mix(1.0, 0.55, even)); }
		vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(nw, vw), 0.0, 1.0), 5.0); fr = mix(fr, 0.6, metal); vec3 fc = mix(vec3(1.0), col * 2.0, metal);
		if (many > 0 && gloss > 0.25) {
			vec3 rd = reflect(-vw, nw);
			float a = mix(0.42, 0.045, gloss); 
			for (int i = 0; i < many; i++) {
				vec3 L = lamps[i].xyz - at; float d2 = dot(L, L); vec3 l = L * inversesqrt(d2); vec3 e = rd - l; e.y *= (wet > 0.0 && gw.y > 0.8) ? 0.42 : 1.0;
				float s = exp(-dot(e, e) / (a * a)); extra += hues[i] * s * lamps[i].w / (1.0 + d2 * 0.12) * 0.045 / a;
			}
			extra *= fc * (0.25 + 2.5 * fr);
		}
		if (has_mirror && wet > 0.0 && gw.y > 0.8) {
			vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y); vec3 nv = (VIEW_MATRIX * vec4(nw - vec3(0.0, 1.0, 0.0), 0.0)).xyz; uv += nv.xy * vec2(0.10, 0.30); float j = hash(FRAGCOORD.xy) - 0.5; vec3 m = vec3(0.0); float sp = mix(0.055, 0.006, max(pool, gloss * gloss));
			for (int i = 0; i < 4; i++) m += texture(mirror, uv + vec2(0.18, 1.0) * sp * (float(i) - 1.5 + j)).rgb; m *= 0.25; m = m * m;
			extra = extra * 0.25 + m * (0.10 + 2.2 * fr) * mix(0.45, 1.0, max(pool, gloss)) * wet * 1.3;
		}
		if (metal > 0.0) extra += light * fr * fc * 0.6;
		kept = light * shade * PI; ALBEDO = col; EMISSION = col * light * (1.0 - shade) + extra + col * v.a * 4.0; ROUGHNESS = 1.0; SPECULAR = 0.0;
	}
}
void light() { if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += kept * mix(1.0, ATTENUATION, top) / PI; }
