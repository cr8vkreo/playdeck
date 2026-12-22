shader_type spatial;
render_mode unshaded, world_vertex_coords;
// Each spectator is a body instance followed by a head instance. Both share
// one hash so they bounce together. Offsets are in world space, so the
// different instance scales do not separate the head from the body.
uniform float excite = 0.0;
uniform float flash = 0.0;
varying vec3 tint;
float hash(float n){return fract(sin(n*12.9898+4.1)*43758.5453);}
void vertex(){
	float person=floor(float(INSTANCE_ID)/2.0);
	float h=hash(person);
	float bounce=max(0.0,sin(TIME*(5.5+3.0*h)+h*6.283));
	VERTEX.y+=excite*(0.03+0.09*h)*bounce*step(0.35,h+excite*0.5);
	float pop=step(0.988-0.018*flash,hash(person*1.37+floor(TIME*11.0)));
	tint=mix(COLOR.rgb,vec3(1.0,0.97,0.9),pop*flash);
}
void fragment(){
	ALBEDO=tint;
}
