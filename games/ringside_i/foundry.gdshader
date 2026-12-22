shader_type spatial;
render_mode unshaded;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
float hash(vec2 id){return fract(sin(dot(id,vec2(44.27,64.49)))*4337.299);}
void fragment(){
	vec2 p=UV*vec2(22.,7.);
	vec2 cell=fract(p*vec2(1.45,2.4));
	float soot=texture(wear,UV*vec2(4.,2.)).r;
	float bar=step(.08,cell.x)*step(.1,cell.y)*step(0.08,fract(p.x/2.76));
	float panes=smoothstep(1.6,1.68,p.y)*(1.-smoothstep(4.65,4.74,p.y))*bar;
	float glow=hash(floor(p*vec2(1.45,2.4)))*.65+.2;
	vec3 hue=mix(vec3(.18,.34,.41),vec3(.85,.39,.14),step(.71,hash(vec2(floor(p.x/2.76),0.))));
	float shade=.08+.76*soot;
	ALBEDO=vec3(.031,.041,.063)+hue*shade*(.08+panes*glow*.84);
}
