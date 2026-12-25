shader_type spatial;
// The dodgems' floor with the current in it: blue veins that jump from place to place.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float t = floor(TIME * 14.0) * 0.37; float a = texture(grain, at.xz * 0.055 + t).r + 0.35 * texture(grain, at.xz * 0.21 - t).r; float v = smoothstep(0.045, 0.0, abs(a - 0.72)) + smoothstep(0.030, 0.0, abs(a - 0.55)) * 0.7; ALBEDO = mix(vec3(0.20, 0.50, 1.0), vec3(0.85, 0.95, 1.0), v); ALPHA = clamp(v * 0.9 + 0.05, 0.0, 1.0); }
