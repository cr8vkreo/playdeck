shader_type spatial;
render_mode ambient_light_disabled, cull_back;
// Everything that moves: the colours lie in the points, the light comes from the net of the room, a soft edge of light round the outside.
uniform vec3 cube[6];
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float weave = 0.0;
uniform float lamp = 0.0;
uniform float hairy = 0.0;
uniform bool eyes = false;
uniform vec2 look = vec2(0.0);
uniform float lid = 0.0;            // 0 open, 1 shut
uniform float wide_ = 1.0;
uniform float fade = 0.0;
uniform float away = 0.0;
uniform vec2 him = vec2(0.0);
uniform float foot = 0.0;             // what he stands on never gives way
uniform vec3 iris : source_color = vec3(0.13, 0.42, 0.38);
uniform vec3 skin : source_color = vec3(0.93, 0.66, 0.50);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool has_grain = false;
varying vec3 rest;
void vertex() { rest = VERTEX; }
vec3 around(vec3 n) { vec3 q = n * n; return q.x * cube[n.x > 0.0 ? 0 : 1] + q.y * cube[n.y > 0.0 ? 2 : 3] + q.z * cube[n.z > 0.0 ? 4 : 5]; }
void fragment() {
	if (away > 0.0 && (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y > foot + 0.06) {                    // what stands between the eye and him gives way
		float far_ = -VERTEX.z; float off = length(VERTEX.xy - him * far_ / away);
		float k = smoothstep(away - 0.5, away - 1.1, far_) * smoothstep(1.05, 0.65, off * mix(1.0, away / max(far_, 0.05), 0.55));
		if (far_ < 0.9) k = max(k, smoothstep(0.9, 0.5, far_));
		if (k > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584)))) + 0.02) discard;
	}
	if (fade > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float ao = COLOR.a; float r = rough; float shine = 1.0 - rough;
	if (eyes) {
		vec2 p = (COLOR.rg * 2.0 - 1.0); vec2 q = p * vec2(0.75, 1.0) - look; float d = length(q); float w = fwidth(d) + 0.01;
		c = vec3(0.90, 0.90, 0.86); c = mix(c, iris * 0.35, smoothstep(0.46 + w, 0.46, d)); c = mix(c, iris, smoothstep(0.40 + w, 0.40, d) * smoothstep(0.30, -0.5, q.y - 0.1)); c = mix(c, vec3(0.012), smoothstep(0.25 * wide_ + w, 0.25 * wide_, d));
		c = mix(c, vec3(1.0), smoothstep(0.105 + w, 0.105, length(q - vec2(-0.13, 0.17)))); c = mix(c, vec3(0.8), smoothstep(0.05 + w, 0.05, length(q - vec2(0.12, -0.12))));
		float top = mix(1.25, -0.35, lid) + 0.10 * p.x * p.x; float low = mix(-1.25, -0.40, lid); float up = max(smoothstep(top - 0.03, top + 0.03, p.y), smoothstep(low + 0.03, low - 0.03, p.y));
		c = mix(c, skin * 0.92, up); r = mix(0.12, 0.6, up); shine = 1.0 - r; if (COLOR.b < 0.5) c = skin; ao = mix(1.0, ao, 0.5); c *= mix(1.0, 0.72, smoothstep(top - 0.45, top, p.y) * (1.0 - up));
	}
	if (weave > 0.0) { vec2 u = rest.xy * 260.0; float k = sin(u.x + u.y) * sin(u.x - u.y); float far = clamp(1.0 - fwidth(rest.x) * 160.0, 0.0, 1.0); c *= 1.0 + weave * k * far; }
	if (hairy > 0.0) c *= 0.88 + 0.24 * hairy * (0.5 + 0.5 * sin(rest.x * 190.0 + sin(rest.y * 60.0) * 2.2 + rest.z * 120.0));
	if (has_grain) { vec3 b = abs(normalize(cross(dFdx(rest), dFdy(rest)))); vec2 u = b.x > max(b.y, b.z) ? rest.zy : b.y > b.z ? rest.xz : rest.xy; c *= mix(vec3(1.0), texture(grain, u * 1.1).rgb * 2.0, 0.65); }
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); vec3 rd = reflect(-vw, nw);
	vec3 amb = around(nw) * mix(0.30, 1.0, ao);
	ALBEDO = c * (1.0 - metal * 0.6); AO = mix(0.4, 1.0, ao); AO_LIGHT_AFFECT = 0.4; ROUGHNESS = r; SPECULAR = mix(0.25, 0.7, shine); METALLIC = metal * 0.7;
	EMISSION = c * amb * (1.0 - metal * 0.4) + around(rd) * mix(vec3(1.0), c * 2.2, min(1.0, metal * 4.0)) * (e * 0.28 + shine * shine * 0.16 + metal * 0.75) * ao + c * amb * e * 0.55;
	EMISSION += c * lamp;
}
