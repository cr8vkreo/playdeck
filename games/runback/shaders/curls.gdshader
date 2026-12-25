shader_type spatial;
render_mode ambient_light_disabled, cull_back;
uniform vec3 tint : source_color = vec3(0.03);
uniform float flash = 0.0;
uniform vec3 cube[6];
uniform vec4 echo = vec4(0.0);
uniform float fade = 0.0;          // somebody right in front of the camera lets you see through them
vec3 around(vec3 n) { vec3 q = n * n; return q.x * cube[n.x > 0.0 ? 0 : 1] + q.y * cube[n.y > 0.0 ? 2 : 3] + q.z * cube[n.z > 0.0 ? 4 : 5]; }
varying vec3 at;
void vertex() { at = VERTEX; }
float ha(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float curl(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(ha(i), ha(i + vec3(1, 0, 0)), f.x), mix(ha(i + vec3(0, 1, 0)), ha(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(ha(i + vec3(0, 0, 1)), ha(i + vec3(1, 0, 1)), f.x), mix(ha(i + vec3(0, 1, 1)), ha(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void fragment() {
	if (fade > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;
	vec3 q = at * 95.0; float n = curl(q) * 0.6 + curl(q * 2.3 + 4.0) * 0.4;
	float side = 1.0 - abs(dot(NORMAL, VIEW));
	if (COLOR.g > 0.5 && n < 0.50 + 0.12 * side) discard;      // loose curls round the edge
	vec2 s = vec2(n, 1.0);
	ALBEDO = tint * (0.30 + 1.7 * n * n);
	NORMAL = normalize(NORMAL + (vec3(curl(q + 0.7), curl(q + 9.1), curl(q + 5.3)) - 0.5) * 0.9);
	AO = mix(0.4, 1.0, COLOR.r);
	ROUGHNESS = 0.92; SPECULAR = 0.12; 
	vec3 amb = around(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * mix(0.4, 1.0, COLOR.r);
	EMISSION = ALBEDO * amb + around(normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz)) * 0.05 * s.r + vec3(flash);
	if (echo.w > 0.0) {      // a take that plays back: the edge glows, and fine lines run up it as on a screen
		float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2); float line = 0.5 + 0.5 * sin(FRAGCOORD.y * 1.1 + TIME * 9.0);
		ALBEDO = mix(ALBEDO, vec3(dot(ALBEDO, vec3(0.33))) * (0.6 + echo.rgb), echo.w * 0.55); EMISSION = mix(EMISSION, EMISSION * (0.7 + echo.rgb * 0.8), echo.w * 0.6) + echo.rgb * echo.w * (edge * 1.5 + 0.10 * line);
	}
}
