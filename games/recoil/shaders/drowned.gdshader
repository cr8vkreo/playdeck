shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// One of the drowned, all of it in one picture. COLOR: r shade, g what it is (tenths: 0 skin 1 cloth 2 shoes 3 hair 4 eyes
// 5 brows 6 teeth 7 brass 8 window), b hair on skin, a how deep it stood in the water.
uniform sampler2D photo : source_color, filter_linear_mipmap;
uniform vec3 dye : source_color = vec3(1.0);
uniform vec3 glow : source_color = vec3(0.45, 1.0, 0.72);
uniform vec3 hair : source_color = vec3(0.05, 0.045, 0.035);
uniform float light = 1.0;       // of the eyes
uniform float hurt = 0.0;
uniform float fade = 0.0;
uniform float headless = 0.0;
uniform float charred = 0.0;
varying float what;
void vertex() { what = COLOR.g * 10.0; }
float speck(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	if (fade > fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))))) discard;
	vec4 t = texture(photo, UV); vec3 c = t.rgb; vec3 e = vec3(0.0); float rough = 0.42; float metal = 0.0; float shine = 0.5;
	if (what < 0.5) { c = mix(c, hair, clamp(COLOR.b * 1.1, 0.0, 0.85)); rough = 0.52; shine = 0.4; }
	else if (what < 1.5) { c *= dye; rough = 0.74; shine = 0.3; if (!FRONT_FACING) c *= 0.25; }
	else if (what < 2.5) rough = 0.4;
	else if (what < 3.5) { if (t.g < 0.35) discard; c = hair * (0.5 + 1.6 * t.r); rough = 0.52; shine = 0.3; }
	else if (what < 4.5) { c = vec3(0.75, 0.80, 0.72); e = glow * light * 1.35 * smoothstep(0.2, 0.9, dot(NORMAL, VIEW)); rough = 0.1; }
	else if (what < 5.5) c = hair;
	else if (what < 6.5) { c = vec3(0.26, 0.235, 0.17) * (0.3 + 0.7 * t.r); rough = 0.25; }
	else if (what < 7.5) { c = mix(vec3(0.62, 0.34, 0.13), vec3(0.12, 0.36, 0.30), smoothstep(0.62, 0.85, t.r)); metal = 0.65; rough = 0.36 + 0.3 * t.r; }
	else { c = vec3(0.02, 0.05, 0.05); e = glow * light * (0.5 + 1.3 * pow(max(dot(NORMAL, VIEW), 0.0), 2.0)); rough = 0.06; shine = 0.9; }
	float mud = smoothstep(0.25, 0.8, COLOR.a + (t.r - 0.3) * 0.5) * step(what, 2.6); c = mix(c, vec3(0.045, 0.055, 0.03), mud * 0.7);
	c = mix(c, vec3(0.16, 0.012, 0.01), clamp(hurt, 0.0, 1.0) * smoothstep(0.35, 0.65, speck(floor(UV * 90.0)) * 0.4 + t.r * 1.2 + 0.2) * 0.8);
	c = mix(c, vec3(0.012), charred * 0.85); ALBEDO = c; ROUGHNESS = rough; METALLIC = metal; SPECULAR = shine; EMISSION = e; AO = mix(0.25, 1.0, COLOR.r); AO_LIGHT_AFFECT = 0.5;
	RIM = 0.15; RIM_TINT = 0.6;
}
