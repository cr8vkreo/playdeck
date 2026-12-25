shader_type spatial;
// Everything that is made: the corners carry the colour and what it is made of (UV2.x: 0 felt, 1 plastic, 2 metal, 3 card or wood, 4 glowing, 5 thread, 6 stone, 7 neon).
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float thin = 0.0; uniform float spin = 0.0; uniform float sway = 0.0; uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0); uniform vec4 tint : source_color = vec4(1.0);
varying vec3 o; varying vec3 n; varying flat vec4 mine;
void vertex() {
	o = VERTEX; n = NORMAL; mine = INSTANCE_CUSTOM;
	if (spin != 0.0) { float a = TIME * spin + INSTANCE_CUSTOM.x; float c = cos(a), s = sin(a); VERTEX = vec3(VERTEX.x * c + VERTEX.z * s, VERTEX.y, -VERTEX.x * s + VERTEX.z * c); NORMAL = vec3(NORMAL.x * c + NORMAL.z * s, NORMAL.y, -NORMAL.x * s + NORMAL.z * c); VERTEX.y += 0.05 * sin(TIME * 2.4 + INSTANCE_CUSTOM.x * 3.0); }
	if (sway != 0.0) { float h = max(0.0, VERTEX.y); VERTEX.x += sin(TIME * 1.7 + INSTANCE_CUSTOM.x * 6.28) * sway * h * h; }
}
void fragment() {
	if (thin > 0.0 && fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.25)) + 0.1) < thin) discard;
	int k = int(UV2.x + 0.5); vec3 c = COLOR.rgb * tint.rgb; vec3 a = abs(n); vec2 q = a.z > max(a.x, a.y) ? o.xy : a.y > a.x ? o.xz : o.zy; float fine = texture(noise, q * 1.1).r; vec3 v = VIEW; float rim = pow(1.0 - clamp(dot(NORMAL, v), 0.0, 1.0), 2.6);
	ROUGHNESS = 1.0; SPECULAR = 0.1; METALLIC = 0.0;
	if (k == 0) { c *= 0.80 + 0.40 * fine; NORMAL = normalize(NORMAL + (vec3(fine, texture(noise, q * 1.1 + 0.4).r, 0.5) - 0.5) * 0.5); EMISSION = c * rim * 0.38; }
	else if (k == 1) { ROUGHNESS = 0.22; SPECULAR = 0.55; EMISSION = c * rim * 0.12; }
	else if (k == 2) { vec3 r = reflect(-v, NORMAL); float s = smoothstep(0.0, 0.25, r.y) * 0.65 + 0.35 * smoothstep(0.35, 0.0, abs(r.y + 0.35)); c = c * (0.35 + 0.95 * s); ROUGHNESS = 0.28; SPECULAR = 0.8; EMISSION = c * 0.28 + vec3(0.5) * pow(max(0.0, dot(r, normalize(vec3(-0.4, 0.7, 0.6)))), 18.0) * c; }
	else if (k == 3) { c *= 0.85 + 0.25 * texture(noise, vec2(q.x * 0.35, q.y * 2.4)).r; ROUGHNESS = 0.8; }
	else if (k == 4) { EMISSION = c * 1.1; }
	else if (k == 6) { float slow = texture(noise, q * 0.17).r; c *= (0.70 + 0.34 * fine) * (0.80 + 0.40 * slow); NORMAL = normalize(NORMAL + (vec3(fine, slow, 0.5) - 0.5) * 0.35); SPECULAR = 0.2; ROUGHNESS = 0.9; EMISSION = c * rim * 0.10; }
	else if (k == 7) { float core = pow(clamp(dot(NORMAL, v), 0.0, 1.0), 2.0); EMISSION = mix(c, vec3(1.0), 0.16 * core * core) * 1.15; c *= 0.12; }
	else { float s = sin(o.y * 62.0 + o.x * 5.0); c *= 0.74 + 0.30 * smoothstep(-0.6, 0.5, s) + 0.1 * fine; NORMAL = normalize(NORMAL + vec3(0.0, s * 0.28, 0.0)); EMISSION = c * rim * 0.25; }
	ALBEDO = mix(c, flash.rgb, flash.a); EMISSION = mix(EMISSION, flash.rgb * 0.6, flash.a);
}
