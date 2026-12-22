shader_type canvas_item;
uniform float urgency = 0.0;
void fragment(){
	vec2 p=UV-vec2(.5);
	float vig=smoothstep(.055,.52,dot(p,p));
	float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715))));
	float edge=smoothstep(.04,.39,dot(p,p));
	COLOR=vec4(.01+.19*urgency,.01,.025,min(.86,vig*.59+grain*.059+urgency*edge*.49));
}
