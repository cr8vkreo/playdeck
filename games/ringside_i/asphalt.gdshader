shader_type spatial;
render_mode unshaded;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
void fragment(){
	vec2 p=pos;
	float n=texture(wear,p*.19).r;
	float g=texture(wear,p*1.35).r;
	float grain=texture(wear,p*vec2(2.0,7.0)).r;
	float grit=.48+g*.55+grain*.43;
	vec3 base=mix(vec3(.059,.064,.084),vec3(.245,.244,.268),1.-smoothstep(.0,5.2,length(p)));
	float mark=1.-smoothstep(.04,.055,abs(abs(p.y+1.12)-.091));
	float edge=1.-smoothstep(.023,.036,abs(max(abs(p.x),abs(p.y))-2.96));
	float wet=smoothstep(.30,.56,n+grain*.23-.064);
	vec3 reflection=mix(vec3(.98,.33,.14),vec3(.16,.70,.85),smoothstep(-.6,.6,p.x));
	float band=pow(max(0.,cos(1.73*p.x+.55*g+n+.62*grain-.77)),4.);
	base=mix(base,vec3(.86,.58,.19),clamp(mark+edge,0.,1.)*smoothstep(.25,.74,g+n*.51)*.8);
	base+=reflection*wet*band*(.15+.63*grain)*(.35+.65*smoothstep(.0,2.6,abs(p.y)));
	float cracks=1.-smoothstep(.006,.016,abs(n-.44+g*.075));
	base*=1.-cracks*.28;
	float stripe=1.-smoothstep(.047,.066,abs(fract(2.5*p.x+1.3*p.y)-.5));
	base+=vec3(.48,.31,.09)*stripe*step(2.64,abs(p.y))*step(abs(p.y),2.9)*g;
	ALBEDO=base*grit;
}
