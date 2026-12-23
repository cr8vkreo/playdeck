shader_type spatial;
render_mode unshaded, cull_back;
// Polished metal without lights: the room it mirrors is a few soft bands
// looked up from the way each face points, so the edges flash as it turns.
uniform vec3 tint : source_color = vec3(0.85, 0.93, 1.0);
uniform vec3 shade : source_color = vec3(0.06, 0.18, 0.42);
uniform float own = 0.0;          // 1 keeps the logo's colours
varying vec3 base;
varying vec3 spot;

void vertex() {
	base = COLOR.rgb;
	spot = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = reflect(-VIEW, n);
	float up = r.y * 0.5 + 0.5;
	float sky = smoothstep(0.42, 0.95, up);
	float band = smoothstep(0.50, 0.53, up) * smoothstep(0.66, 0.58, up);
	float side = smoothstep(0.55, 0.95, abs(r.x)) * 0.55;
	// One bright strip crosses the face as the emblem turns.
	float sweep = exp(-pow((spot.x * 0.8 + spot.y * 0.5 - r.x * 2.2) * 3.2, 2.0));
	vec3 metal = mix(tint, base * 1.25, own);
	vec3 dark = mix(shade, base * 0.22, own);
	vec3 col = mix(dark, metal, 0.30 + 0.62 * sky + 0.25 * n.y);
	col += metal * (band * 0.35 + side) + vec3(1.0) * sweep * 0.55 * smoothstep(0.2, 0.9, abs(n.z));
	col += vec3(1.0) * pow(1.0 - abs(dot(n, VIEW)), 4.0) * 0.35;
	ALBEDO = col;
}
