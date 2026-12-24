shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// The arming sword: steel and leather from pictures. Struck, wet, fading and burning it does what figure.gdshader does.
uniform sampler2D colour : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D made_of : repeat_disable, filter_linear_mipmap;          // r shade in the corners, g rough, b metal
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float fill = 0.8;
uniform float flash = 0.0;          // struck
uniform float fade = 0.0;           // going up in light
uniform float heat = 0.0;           // the king's blade
uniform vec3 fire : source_color = vec3(1.0, 0.45, 0.15);
uniform float glow = 1.0;
uniform float wet = 0.0;
varying vec3 at;
varying vec3 nn;
void vertex() { at = VERTEX; nn = abs(NORMAL); }
vec3 tri(vec3 p) {
	vec3 w = nn * nn; w /= max(w.x + w.y + w.z, 0.001);
	return texture(grain, p.zy).rgb * w.x + texture(grain, p.xz).rgb * w.y + texture(grain, p.xy).rgb * w.z;
}
void fragment() {
	vec3 col = texture(colour, UV).rgb; vec3 m = texture(made_of, UV).rgb;
	vec3 big = tri(at * 1.7); vec3 fine = tri(at * 7.0);
	float edge = smoothstep(0.022, 0.030, abs(at.x)) * step(0.09, at.y);          // ground bright along the edges
	col = mix(col * 1.35, vec3(0.62, 0.64, 0.67), m.b * (0.30 + 0.45 * edge));
	AO = m.r; METALLIC = m.b * 0.92; ROUGHNESS = clamp(m.g * mix(1.25, 0.85, edge) - wet * 0.15, 0.10, 0.95); SPECULAR = 0.5;
	NORMAL_MAP = texture(relief, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = col;
	if (heat > 0.0 && m.b > 0.5) {
		float run = tri(at * 2.3 - vec3(0.0, TIME * 0.35, 0.0)).r * 0.6 + tri(at * 5.0 - vec3(0.0, TIME * 0.7, 0.0)).g * 0.4;
		EMISSION += fire * smoothstep(0.75 - heat * 0.42, 0.85, run) * 3.5 * heat;
	}
	EMISSION += col * vec3(0.62, 0.74, 0.95) * (0.10 + 0.55 * pow(max(NORMAL.z, 0.0), 1.5)) * fill * 1.25;     // always a little light from where you look
	EMISSION += vec3(1.0, 0.88, 0.70) * flash * (0.05 + 0.55 * pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), 2.0));
	if (fade > 0.0) {
		float n = big.r * 0.6 + fine.g * 0.4; float gone = fade * 1.3 - 0.15;
		if (n < gone) discard;
		EMISSION += vec3(1.0, 0.72, 0.36) * smoothstep(gone + 0.10, gone, n) * 3.0;
	}
}
