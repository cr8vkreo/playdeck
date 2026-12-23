shader_type spatial;
render_mode unshaded;
// The fighters. The corners say which cloth, how shiny and how hidden a place is.
uniform vec3 pal[9] : source_color;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec3 edge : source_color = vec3(0.55, 0.7, 1.0);
uniform vec3 shade : source_color = vec3(0.62, 0.55, 0.80);
uniform vec3 sun = vec3(-0.35, 0.75, 0.62);
uniform float lamp = 1.0;
varying flat int slot;
varying vec3 n;
void vertex() { slot = int(COLOR.r * 16.0 + 0.5); n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 w = normalize(n);
	vec3 l = normalize(sun);
	vec3 c = pal[slot];
	float gloss = COLOR.g, open = COLOR.a;
	float d = dot(w, l);
	// Light falls in two soft steps; corners stay in the shade.
	float lit = smoothstep(-0.02, 0.10, d + (open - 0.80) * 0.55);
	float half_ = smoothstep(-0.55, -0.42, d + (open - 0.80) * 0.5);
	vec3 dark = c * shade * mix(0.66, 1.0, half_);
	if (slot == 3) dark = mix(dark, c * vec3(0.78, 0.46, 0.44), 0.55);      // warm skin
	vec3 col = mix(dark, c, lit);
	col *= mix(0.62, 1.0, smoothstep(0.25, 0.75, open));
	col += c * 0.16 * smoothstep(0.66, 0.80, d) * lit;
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float s = max(0.0, dot(w, normalize(l + v)));
	col += mix(c, vec3(1.0), 0.65) * gloss * (0.55 * smoothstep(0.955, 0.975, s) + 0.18 * smoothstep(0.80, 0.92, s)) * lit;
	if (gloss > 0.9) col = mix(col, vec3(0.75, 0.9, 1.0), 0.35 * smoothstep(0.1, 0.5, w.y) * (1.0 - smoothstep(0.5, 0.62, w.y)));
	float rim = pow(1.0 - clamp(dot(w, v), 0.0, 1.0), 2.4);
	col += edge * smoothstep(0.34, 0.52, rim) * smoothstep(-0.5, 0.5, w.y + w.x * 0.5) * 0.42 * open;
	if (slot == 8) col = c * (1.0 + 0.8 * lamp);
	ALBEDO = mix(col, flash.rgb, flash.a);
}
