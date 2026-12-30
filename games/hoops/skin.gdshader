shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 aura = vec3(0.0);
// Photographed skin with light that goes a little way in. Pores and the places where sweat gathers are the engine's own noise.
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D drops_at : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float tone = 1.0;
uniform float beard = 0.0;
uniform float sweat = 0.55;
uniform float sleeve = 0.0;       // 1 left, 2 right, 3 both
uniform vec3 sleeve_tint : source_color = vec3(0.05);
uniform vec3 sock : source_color = vec3(0.93);
uniform vec3 hair_tint : source_color = vec3(0.03);
varying float bare;
varying float drops;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec3 c = texture(photo, UV).rgb * tone; vec2 lean = texture(pores, UV * 9.0).rg * 2.0 - 1.0; float damp = texture(drops_at, UV * 5.0).r;
	float grain = hash(floor(UV * 1500.0));
	float b = COLOR.g * beard * (0.55 + 0.6 * grain);
	c = mix(c, hair_tint * 0.7, clamp(b, 0.0, 0.88));
	float s = smoothstep(0.45, 0.55, COLOR.a) * (UV.x > 0.35 ? mod(sleeve, 2.0) : step(1.5, sleeve));
	float so = smoothstep(0.45, 0.55, COLOR.b);
	bare = 1.0 - max(s, so);
	// the lean, turned from the picture onto the body
	vec2 g = lean * 0.16 * (1.0 - max(s, so)); vec3 n = normalize(NORMAL);
	vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX); vec2 ux = dFdx(UV); vec2 uy = dFdy(UV); vec3 a1 = cross(py, n); vec3 a2 = cross(n, px); float turn = sign(dot(px, a1)); vec3 t = a1 * ux.x + a2 * uy.x; vec3 q = a1 * ux.y + a2 * uy.y;
	NORMAL = normalize(n - turn * (t * g.x + q * g.y) / sqrt(max(max(dot(t, t), dot(q, q)), 1e-20)));
	float hollow = clamp(dot(g, g) * 0.9, 0.0, 0.35);
	c *= 1.0 - hollow * 0.5;
	// a little more blood in it, or it looks like clay
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 1.0 + 0.10 * bare);
	c = mix(c, (sleeve_tint + 0.012) * (0.9 + 0.1 * sin(UV.y * 2600.0)), s);
	c = mix(c, sock * (0.88 + 0.12 * sin(UV.x * 900.0)), so);
	ALBEDO = c;
	AO = mix(0.30, 1.0, COLOR.r) * (1.0 - hollow); AO_LIGHT_AFFECT = 0.35;
	drops = sweat * smoothstep(0.32, 0.72, damp) * smoothstep(0.2, 0.9, COLOR.r) * bare * (1.0 - clamp(b, 0.0, 1.0));
	ROUGHNESS = mix(0.85, mix(0.58, 0.36, drops), bare); SPECULAR = mix(0.15, 0.45, bare);
	EMISSION += aura * (0.10 + 1.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2));
}
void light() {
	float d = dot(NORMAL, LIGHT); float nl = max(d, 0.0);
	// the red reaches past the edge of the shadow
	vec3 wrap = vec3(0.16, 0.085, 0.06) * bare; vec3 l = clamp((d + wrap) / ((1.0 + wrap) * (1.0 + wrap * 0.5)), 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	// two shines: the skin's own, wide and soft, and the sweat on it, small and hard
	vec3 h = normalize(LIGHT + VIEW); float nh = max(dot(NORMAL, h), 0.0); float lh = max(dot(LIGHT, h), 0.05); float f = 0.030 + 0.970 * pow(1.0 - lh, 5.0);
	vec2 a = vec2(ROUGHNESS * ROUGHNESS, 0.055); vec2 a2 = a * a; vec2 q = nh * nh * (a2 - 1.0) + 1.0; vec2 lobe = a2 / (q * q) / (4.0 * max(lh * lh, 0.12) * (a + 0.5));
	SPECULAR_LIGHT += (lobe.x * mix(0.25, 1.0, bare) + lobe.y * drops * 0.55) * f * nl * ATTENUATION * LIGHT_COLOR / PI * SPECULAR_AMOUNT * 1.5;
}
