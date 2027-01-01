shader_type spatial;
// Behind his own lids: nothing but light. heat 0 in phase one.
uniform vec3 white_gold : source_color = vec3(1.0, 0.886, 0.659);
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float ash : hint_range(0.0, 1.0) = 0.0;
void fragment() { if (ash > 0.6) { discard; } ALBEDO = vec3(0.03); ROUGHNESS = 0.3; EMISSION = white_gold * phase * 5.0 * (0.75 + 0.25 * dot(NORMAL, VIEW)); }
