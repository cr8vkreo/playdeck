shader_type canvas_item;
// A picture or film cut to its frame, with round corners. `fade` melts the
// left side away, for words to stand on.
uniform vec2 size = vec2(100.0);
uniform vec2 inside = vec2(1.0);   // the part of the picture that is shown
uniform float radius = 16.0;
uniform float fade = 0.0;
varying vec2 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec2 q = abs(local - size * 0.5) - (size * 0.5 - vec2(radius));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	COLOR = texture(TEXTURE, (UV - 0.5) * inside + 0.5);
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0) * mix(1.0, smoothstep(0.0, 0.62, local.x / size.x), fade);
}
