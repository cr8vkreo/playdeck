shader_type spatial;
render_mode unshaded;
// Three tones and a bright edge, from the colours in the corners.
uniform vec4 flash = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec3 edge = vec3(0.55, 0.7, 1.0);
uniform vec3 shade = vec3(0.60, 0.56, 0.78);
varying vec3 n;
void vertex() { n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 w = normalize(n);
	float d = dot(w, normalize(vec3(-0.35, 0.75, 0.62)));
	vec3 c = COLOR.rgb;
	vec3 col = mix(c * shade, c, smoothstep(0.0, 0.10, d));
	col += c * 0.14 * smoothstep(0.72, 0.80, d);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col += edge * rim * 0.40 * smoothstep(-0.2, 0.5, w.y + 0.3);
	ALBEDO = mix(col, flash.rgb, flash.a);
}
