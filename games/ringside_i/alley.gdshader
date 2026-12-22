shader_type spatial;
render_mode unshaded;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 tint;
void vertex(){
	p=VERTEX;
	tint=COLOR.rgb;
}
void fragment(){
	vec2 uv=p.xy+p.z*vec2(.43,.7);
	float grit=texture(wear,uv*vec2(.47,.16)).r;
	float dust=texture(wear,uv*vec2(2.7,1.13)).r;
	float beam=abs(fract(p.x/4.65+.5)-.5)*4.65;
	float spill=max(0.,1.-.65*beam)*smoothstep(-.6,2.79,p.y);
	vec3 tube=mix(vec3(.10,.69,.9),vec3(.95,.27,.09),step(2.3,abs(p.x)));
	float lit=smoothstep(.66,.96,max(tint.g,tint.r));
	vec3 brick=tint*(.25+.69*grit+.56*dust);
	brick+=tube*(.075+.23*grit)*spill;
	brick+=tube*.13*smoothstep(.76,.97,grit)*dust;
	ALBEDO=mix(brick,tint,lit);
}
