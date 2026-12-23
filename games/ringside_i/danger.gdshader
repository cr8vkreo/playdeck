shader_type canvas_item;
// Laid over the 3D picture, under the bars, while somebody is stunned.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D grime : hint_default_white, filter_linear, repeat_enable;
uniform vec4 tint : source_color = vec4(0.5, 0.05, 0.06, 1.0);
uniform float amount = 0.0;
uniform float beat = 0.0;
uniform float risk = 0.0;
uniform float shock = 0.0;
void fragment() {
	vec2 p = SCREEN_UV - vec2(0.5);
	float edge = dot(p, p);
	// Seeing double toward the edges, more with every heartbeat.
	vec2 off = p * edge * (0.05 * amount * (0.45 + 0.55 * beat) + 0.10 * shock);
	vec3 c = vec3(texture(screen, SCREEN_UV - off).r, texture(screen, SCREEN_UV).g, texture(screen, SCREEN_UV + off).b);
	float grey = dot(c, vec3(0.30, 0.59, 0.11));
	float drain = amount * (0.66 + 0.16 * risk) + 0.85 * shock;
	c = mix(c, vec3(grey), min(drain, 0.92));
	// Harder contrast, like an old bleached film.
	c = mix(c, smoothstep(vec3(0.02), vec3(0.86), c), 0.55 * amount + 0.4 * shock);
	c = mix(c, c * mix(vec3(1.0), tint.rgb * 2.1 + 0.25, 0.42), amount);
	// Grime that creeps in from the frame.
	float dirt = texture(grime, UV * vec2(1.6, 1.0)).r * 0.6 + texture(grime, UV * vec2(4.3, 2.7) + 0.31).r * 0.4;
	float reach = mix(0.30, 0.13, amount * (0.55 + 0.45 * risk)) - 0.02 * beat;
	float crust = smoothstep(reach, reach + 0.22, edge + (dirt - 0.5) * 0.24);
	c = mix(c, tint.rgb * (0.16 + 0.5 * dirt) * (0.75 + 0.35 * beat), crust * amount * 0.93);
	c += (dirt - 0.5) * 0.05 * amount;
	c = mix(c, vec3(1.0), 0.65 * shock * shock * shock);
	COLOR = vec4(c, 1.0);
}
