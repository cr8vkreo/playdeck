shader_type canvas_item;
// Rounded corners for game art. size is the node size in pixels; the mask
// uses the vertex position so it works with cropped (cover) art too.
uniform vec2 size = vec2(100.0);
uniform float radius = 18.0;
varying vec2 local;
void vertex(){
	local = VERTEX;
}
void fragment(){
	vec2 q = abs(local - size*0.5) - (size*0.5 - vec2(radius));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	COLOR = texture(TEXTURE, UV);
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}
