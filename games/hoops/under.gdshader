shader_type spatial;
// Where a shoe meets the ground: dark and close under the sole, gone as soon as it lifts.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float much = 0.0;
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); ALBEDO = vec3(0.0); ALPHA = much * pow(clamp(1.0 - r, 0.0, 1.0), 0.8) ; }
