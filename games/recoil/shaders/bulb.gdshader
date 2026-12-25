shader_type spatial;
// Strings of little lamps, all of one string in one go. They run after each other when the power is on.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float on = 0.0;
uniform float wide = 0.16;
uniform float run = 0.0;
uniform float turn = 1.0;
varying float lit;
varying vec3 tone;
void vertex() { tone = COLOR.rgb; float k = INSTANCE_CUSTOM.x; float w = smoothstep(k * 0.35, k * 0.35 + 0.08, on); lit = w * (run > 0.0 ? mix(0.30, 1.0, step(0.5, fract(TIME * run * turn + INSTANCE_CUSTOM.y))) : 0.86 + 0.14 * sin(TIME * 7.0 + INSTANCE_CUSTOM.y * 40.0)); mat4 m = MODEL_MATRIX; vec3 o = (m * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float far = length((VIEW_MATRIX * vec4(o, 1.0)).xyz); float s = wide * (1.0 + far * 0.018); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(s, 0.0, 0.0, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0), vec4(o, 1.0)); }
void fragment() { float r = length(UV * 2.0 - 1.0); float core = smoothstep(0.34, 0.20, r); ALBEDO = mix(tone, vec3(1.0, 0.97, 0.90), core * 0.75); ALPHA = clamp(pow(max(1.0 - r, 0.0), 2.6) * 0.70 * lit + core * (0.10 + 0.95 * lit), 0.0, 1.0); }
