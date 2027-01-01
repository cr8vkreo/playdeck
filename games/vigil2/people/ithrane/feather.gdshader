shader_type spatial;
// Feathers and the wings' arms. Cut out, never see-through. UV2.x = how far out on the wing, UV2.y = a number of its own for every feather.
// torn: 0 whole, 1 only a burnt stump is left. phase, heat, ash as in stone.gdshader.
render_mode cull_disabled, alpha_to_coverage;
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 ember : source_color = vec3(1.0, 0.478, 0.165);
uniform vec3 white_gold : source_color = vec3(1.0, 0.886, 0.659);
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float heat = 1.6;
uniform float torn : hint_range(0.0, 1.0) = 0.0;
uniform float ash : hint_range(0.0, 1.0) = 0.0;
float grain(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 a = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(i, vec2(1.0, 57.0))) * 43758.5453); return mix(mix(a.x, a.y, f.x), mix(a.z, a.w, f.x), f.y); }
void fragment() {
	vec4 c = texture(col, UV); vec3 o = texture(orm, UV).rgb; vec3 fire = mix(ember, white_gold, phase); float beat = 0.7 + 0.3 * sin(TIME * 2.1 + UV2.y * 30.0);
	vec3 glow = fire * o.b * heat * mix(beat, 1.7, phase); float a = c.a; float gone = max(torn * 0.78, ash * 1.25);
	if (gone > 0.0) { float left = (1.0 - gone) - UV2.x + (UV2.y - 0.5) * 0.30 * smoothstep(0.0, 0.3, gone) + (grain(UV * 70.0) - 0.5) * 0.035; a *= step(0.0, left); float rim = 1.0 - smoothstep(0.0, 0.05, left); c.rgb *= smoothstep(0.0, 0.12, left); glow += fire * rim * 1.8 * max(ash, 0.35 + 0.3 * sin(TIME * 3.0 + UV2.y * 50.0)); }
	if (gone > 0.0 && !FRONT_FACING && UV.x > 0.89) { glow = fire * 0.5 * gone; c.rgb = vec3(0.01); }          // the hollow of a broken arm
	ALBEDO = c.rgb; AO = o.r; ROUGHNESS = o.g; METALLIC = 0.0; SPECULAR = 0.25; NORMAL_MAP = texture(nor, UV).rgb; BACKLIGHT = c.rgb * 0.35;
	EMISSION = glow; ALPHA = a; ALPHA_SCISSOR_THRESHOLD = 0.45; ALPHA_ANTIALIASING_EDGE = 0.35; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(col, 0));
}
