shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float w=sin(p.z*11.+TIME*2.+sin(p.x*2.+TIME*.6))+0.6*sin(p.z*19.+TIME*3.+p.x*1.7);
	float col=cos(p.x*.33+w*.46);
	vec3 cold=mix(vec3(.006,.018,.036),vec3(.027,.09,.12),0.5+0.3*w);
	ALBEDO=mix(cold,vec3(.85,.265,.088),smoothstep(.86,1.,col)*smoothstep(.14,1.5,w)*.88);
}
