shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment(){
	vec2 d=UV-vec2(0.5);
	ALBEDO=vec3(0.001,0.002,0.004);
	ALPHA=0.82*pow(max(0.0,1.0-4.0*dot(d,d)),2.0);
}
