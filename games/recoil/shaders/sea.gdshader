shader_type spatial;
// Black water at night: long swells, a road of light under the moon, foam where it meets the legs of the pier.
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 moon_at = vec3(0.3, 0.4, -0.86);
uniform float tide = 0.0;
uniform float power = 0.0;
varying vec3 at;
float wave(vec2 p, float t) { return sin(p.x * 0.21 + t * 0.8) * 0.45 + sin(p.y * 0.17 - t * 0.7 + p.x * 0.06) * 0.55 + sin((p.x + p.y) * 0.43 + t * 1.3) * 0.18; }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float a = mix(0.32, 0.16, tide); VERTEX.y += wave(at.xz, TIME) * a; at.y += wave(at.xz, TIME) * a; }
void fragment() {
	vec2 p = at.xz; float t = TIME; float far = length(at - CAMERA_POSITION_WORLD); float soft = 1.0 / (1.0 + far * 0.035);
	vec2 g = vec2(texture(grain, p * 0.031 + t * vec2(0.011, 0.007)).r - texture(grain, p * 0.031 + 0.02 + t * vec2(0.011, 0.007)).r, texture(grain, p * 0.047 - t * vec2(0.008, 0.013)).r - texture(grain, p * 0.047 + 0.02 - t * vec2(0.008, 0.013)).r) * 1.8 + (vec2(texture(grain, p * 0.17 + t * 0.03).r, texture(grain, p * 0.19 - t * 0.027).r) - 0.5) * 0.55;
	g += vec2(cos(p.x * 0.21 + t * 0.8) * 0.21 * 0.15, cos(p.y * 0.17 - t * 0.7) * 0.17 * 0.18); vec3 n = normalize(vec3(-g.x * mix(0.35, 1.0, soft), 1.0, -g.y * mix(0.35, 1.0, soft)));
	vec3 v = normalize(at - CAMERA_POSITION_WORLD); vec3 r = reflect(v, n); float fres = 0.04 + 0.90 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 4.0); vec3 low = mix(vec3(0.070, 0.115, 0.150), vec3(0.045, 0.120, 0.085), tide);
	vec3 c = mix(vec3(0.004, 0.012, 0.016), vec3(0.004, 0.026, 0.016), tide) + low * fres * 0.75; vec3 pale = mix(vec3(0.92, 0.95, 0.88), vec3(0.50, 0.98, 0.70), tide); float m = max(dot(r, normalize(moon_at)), 0.0); c += pale * (pow(m, 60.0) * 0.30 + pow(m, 420.0) * 1.3);
	float edge = max(abs(p.x) - 17.0, max(p.y - 30.0, -78.0 - p.y)); float foam = smoothstep(2.6, 0.0, abs(edge)) * smoothstep(0.50, 0.72, texture(grain, p * 0.11 + t * 0.02).r + 0.10 * sin(t * 1.4 + p.y * 0.2)); c = mix(c, pale * 0.22, foam * mix(0.55, 0.9, tide));
	c += vec3(1.0, 0.45, 0.30) * power * 0.05 * smoothstep(26.0, 0.0, edge) * fres * 3.0; ALBEDO = mix(c, low * 0.85, smoothstep(60.0, 260.0, far));
}
