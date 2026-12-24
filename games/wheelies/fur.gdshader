shader_type spatial;
// Many thin skins over each other, each with a little less wool.
uniform float thin = 0.0; uniform vec3 wool : source_color = vec3(0.95, 0.5, 0.2);
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec3 pull = vec3(0.0);
varying vec3 o; varying float up;
void vertex() { up = COLOR.r; o = VERTEX * 1.0; VERTEX += NORMAL * up * 0.17 + pull * up * up * 0.20 + vec3(0.0, -0.05, 0.0) * up * up; }
void fragment() { if (thin > 0.0 && fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.25)) + 0.1) < thin) discard;
	vec3 a = abs(normalize(o)); vec3 b = pow(a, vec3(4.0)); b /= b.x + b.y + b.z;
	float t = texture(noise, o.xy * 1.9).g * b.z + texture(noise, o.xz * 1.9).g * b.y + texture(noise, o.zy * 1.9).g * b.x;
	if (up > 0.02 && t < 0.20 + up * 0.50) discard;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 c = wool * (0.42 + 0.72 * up) * (0.85 + 0.3 * t); ALBEDO = mix(c, flash.rgb, flash.a); ROUGHNESS = 1.0; SPECULAR = 0.05; EMISSION = c * rim * 0.45;
}
