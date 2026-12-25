shader_type spatial;
// Light you can see in the rain: a cone that is thin at its edges and gone at its end. UV.y 0 at the lamp.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec3 tone : source_color = vec3(1.0, 0.82, 0.55);
uniform float much = 0.22;
void fragment() { float e = abs(dot(normalize(NORMAL), normalize(VIEW))); float n = length(VERTEX); ALBEDO = tone; ALPHA = much * pow(e, 1.7) * pow(1.0 - UV.y, 1.6) * smoothstep(0.6, 3.0, n); }
