shader_type spatial;
// Ithrane's stone, bronze, horn and glaive. The colour picture carries the cracks in its alpha: there it glows.
// phase: 0 embers, 1 white gold. heat: how strongly. ash: 0 whole, 1 gone, eaten away from the ends inwards.
render_mode cull_disabled;
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 ember : source_color = vec3(1.0, 0.478, 0.165);
uniform vec3 white_gold : source_color = vec3(1.0, 0.886, 0.659);
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float heat = 2.2;
uniform float ash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 middle = vec3(0.0, 2.6, 0.0);
uniform float reach = 2.8;
varying vec3 at;
float grain(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 n = vec4(0.0, 57.0, 113.0, 170.0) + dot(i, vec3(1.0, 57.0, 113.0)); vec4 a = fract(sin(n) * 43758.5453); vec4 b = fract(sin(n + 1.0) * 43758.5453); vec4 c = mix(a, b, f.x); vec2 d = mix(c.xz, c.yw, f.y); return mix(d.x, d.y, f.z); }
void vertex() { at = VERTEX; }
void fragment() {
	vec4 c = texture(col, UV); vec3 o = texture(orm, UV).rgb; float beat = 0.82 + 0.18 * sin(TIME * 1.7 + at.y * 1.3);
	ALBEDO = c.rgb; AO = o.r; ROUGHNESS = o.g; METALLIC = o.b; SPECULAR = 0.4; NORMAL_MAP = texture(nor, UV).rgb;
	vec3 glow = mix(ember, white_gold, phase) * c.a * heat * mix(beat, 1.9, phase);
	if (ash > 0.0) {
		float left = 1.0 - distance(at, middle) / reach + (grain(at * 14.0) * 0.6 + grain(at * 41.0) * 0.4 - 0.5) * 0.35 - ash * 1.35 + 0.18;
		if (left < 0.0) discard;
		float rim = 1.0 - smoothstep(0.0, 0.07, left); ALBEDO = mix(ALBEDO, vec3(0.02), smoothstep(0.25, 0.0, left)); glow += mix(ember, white_gold, phase) * rim * 4.0;
	}
	EMISSION = glow;
}
