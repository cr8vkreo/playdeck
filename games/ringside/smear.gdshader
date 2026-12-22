shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Speed smear behind a punching glove. The mesh is a sphere stretched along
// the direction of travel; UV.y runs along it. Brightest at the glove end.
uniform float strength = 0.0;
uniform vec3 tint = vec3(1.0, 0.92, 0.78);
void fragment(){
	float along = 1.0 - UV.y;
	float facing = abs(dot(NORMAL, VIEW));
	float fade = pow(clamp(1.0 - along, 0.0, 1.0), 1.6) * smoothstep(0.05, 0.8, facing);
	ALBEDO = tint * fade * strength * 0.55;
}
