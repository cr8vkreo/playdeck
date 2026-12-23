shader_type spatial;
render_mode unshaded;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform vec4 base : source_color = vec4(0.51,0.53,0.53,1.0);
uniform vec4 mark : source_color = vec4(0.81,0.73,0.6,1.0);
varying vec2 pos;
void vertex(){
	pos=VERTEX.xz*7.0;
}
void fragment(){
	vec2 p=pos;
	float r=length(p);
	float stripes=abs(p.x+0.38*p.y);
	float scuff=texture(wear,p*0.37).r;
	float grain=texture(wear,p*vec2(2.7,1.6)).r;
	float scratch=texture(wear,p*vec2(.84,6.6)).r;
	float fade=smoothstep(0.26,0.77,scuff+grain*0.34-0.15);
	float grit=0.68+scuff*0.31+grain*0.25+scratch*0.09;
	float ink=1.0-smoothstep(.048,.055,abs(r-1.15));
	ink+=1.0-smoothstep(.009,.016,abs(r-1.29));
	ink+=step(stripes,0.102)*step(abs(p.y),0.61);
	ink+=step(abs(stripes-0.35),.10)*step(abs(p.y),.61);
	float rail=max(abs(p.x),abs(p.y));
	ink+=1.0-smoothstep(.016,.025,abs(rail-2.83));
	vec3 cloth=mix(base.rgb*.42,base.rgb,1.0-smoothstep(.1,3.66,r));
	cloth=mix(cloth,mark.rgb,clamp(ink,0.,1.)*fade*.88);
	ALBEDO=cloth*grit;
}
