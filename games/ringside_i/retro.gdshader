shader_type canvas_item;
// PS1-style picture: low resolution, 15-bit colour, ordered dithering.
// Colour banding approach from MenacingMecha's godot-psx-style-demo (MIT),
// see tex/LICENSE-PSX.txt.
uniform sampler2D screen: hint_screen_texture, filter_nearest;
uniform vec2 pixels = vec2(426.0, 266.0);
uniform float depth = 31.0;
const float BAYER[16] = float[](0.0,8.0,2.0,10.0,12.0,4.0,14.0,6.0,3.0,11.0,1.0,9.0,15.0,7.0,13.0,5.0);
void fragment(){
	vec2 cell = floor(SCREEN_UV*pixels);
	vec3 c = texture(screen,(cell+0.5)/pixels).rgb;
	int k = int(mod(cell.x,4.0))+int(mod(cell.y,4.0))*4;
	float d = BAYER[k]/16.0-0.47;
	c = round(c*depth+d)/depth;
	COLOR = vec4(c,1.0);
}
