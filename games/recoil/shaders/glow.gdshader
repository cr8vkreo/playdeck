shader_type spatial;
// The bright thing itself and the soft light around it, always facing the eye.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec3 tone : source_color = vec3(1.0, 0.82, 0.55);
uniform float much = 1.0;
uniform float wide = 1.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(wide, 0.0, 0.0, 0.0), vec4(0.0, wide, 0.0, 0.0), vec4(0.0, 0.0, wide, 0.0), MODEL_MATRIX[3]); }
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = tone; ALPHA = clamp(pow(max(1.0 - r, 0.0), 3.0) * 0.75 + smoothstep(0.16, 0.08, r) * 1.5, 0.0, 1.0) * much; }
