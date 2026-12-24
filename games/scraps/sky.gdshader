shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec3 high : source_color; uniform vec3 low : source_color; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() { float n = texture(noise, UV * vec2(9.0, 5.0)).r; vec3 c = mix(low, high, smoothstep(0.15, 0.85, 1.0 - UV.y)); vec2 g = fract(UV * vec2(150.0, 84.0)) - 0.5; c *= 0.94 + 0.09 * n + 0.02 * (step(0.0, g.x * g.y) - 0.5); ALBEDO = c; }
