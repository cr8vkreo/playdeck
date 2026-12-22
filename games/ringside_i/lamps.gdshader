shader_type spatial;
render_mode blend_add,unshaded,depth_draw_never;
void fragment(){
	vec2 p=UV-vec2(0.5);
	float r=length(p);
	float falloff=pow(max(0.,1.-r*2.),3.);
	float flare=1.-smoothstep(0.,0.015,abs(p.y));
	float bulb=1.-smoothstep(.018,.031,length(p*vec2(.61,1.45)));
	ALBEDO=vec3(1.,.52,.22)*(.39*falloff+.26*flare*falloff)+vec3(1.,.91,.7)*bulb;
}
