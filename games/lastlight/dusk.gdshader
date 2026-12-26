shader_type sky;
void sky() {
	vec3 d = normalize(EYEDIR);
	float y = d.y;
	vec3 col = mix(vec3(1.0,0.22,0.09),vec3(1.,0.48,0.20),smoothstep(0.04,0.22,y));
	col = mix(col,vec3(0.32,0.15,0.23),smoothstep(0.17,0.51,y));
	col = mix(col,vec3(0.03,0.055,0.14),smoothstep(0.38,0.74,y));
	float r = length(d - normalize(vec3(0.31,0.232,-1.0)));
	col += vec3(0.55,0.28,0.065)*exp(-7.0*r);
	col = mix(col,vec3(1.0,0.88,0.56),1.-smoothstep(.065,.066,r));
	float k = sin(d.x*17.0 + 1.7*sin(d.x*7.0))*0.006;
	float bands = sin((y+k)*151.0+sin(d.x*22.0)*0.35);
	col = mix(col,vec3(.69,.23,.17),0.28*smoothstep(.68,1.,bands)*smoothstep(.20,.31,y));
	COLOR = col;
}
