shader_type spatial;
// Things in the town. The corner's alpha says what it is: dull, lacquer, chrome, glass, lit.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float rust = 0.5;
uniform vec3 tint : source_color = vec3(1.0);        // for whatever was left white
varying vec3 at;
varying flat float kind;
varying vec3 nn;
void vertex() { at = VERTEX; nn = abs(NORMAL); kind = floor(COLOR.a * 5.0 + 0.5); }
float cloud(vec3 p) { vec3 w = nn * nn; w /= max(w.x + w.y + w.z, 0.001); return texture(grain, p.zy).r * w.x + texture(grain, p.xz).r * w.y + texture(grain, p.xy).r * w.z; }
void fragment() {
	float big = cloud(at * 0.045), mid = cloud(at * 0.21), fine = cloud(at * 0.9); vec3 c = COLOR.rgb; c *= c; float white = smoothstep(0.10, 0.02, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))); c *= mix(vec3(1.0), tint, white * step(3.5, kind)); float rough = 0.8, metal = 0.0; float dust = smoothstep(0.30, 0.75, big * 0.5 + mid * 0.5) * (0.35 + 0.65 * smoothstep(0.6, 0.0, at.y));
	if (kind > 4.5) { rough = 0.88 + 0.08 * fine; c *= 0.86 + 0.26 * mid; }
	else if (kind > 3.5) { rough = 0.30 + 0.22 * mid; float bare = smoothstep(0.0, 0.05, mid * 0.6 + fine * 0.28 + big * 0.14 - mix(0.92, 0.66, rust)); c = mix(c, vec3(0.13, 0.062, 0.032) * (0.6 + 0.8 * fine), bare * 0.85); rough = mix(rough, 0.9, bare); }
	else if (kind > 2.5) { rough = 0.20 + 0.22 * mid; metal = 0.92; float spot = smoothstep(0.0, 0.08, mid * 0.65 + fine * 0.35 - mix(0.95, 0.70, rust)); c = mix(c, vec3(0.16, 0.085, 0.045), spot * 0.7); metal *= 1.0 - spot * 0.8; rough = mix(rough, 0.85, spot); }
	else if (kind > 1.5) { rough = 0.07 + 0.25 * dust; metal = 0.0; c = mix(c, vec3(0.20, 0.18, 0.15), dust * 0.35); SPECULAR = 0.9; }
	else { rough = 0.25; c *= 0.8; EMISSION = c * 0.16; }
	c = mix(c, vec3(0.36, 0.30, 0.22), dust * 0.30 * step(kind, 4.5)); ALBEDO = c; ROUGHNESS = rough; METALLIC = metal;
}
