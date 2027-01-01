shader_type spatial;
// The rings of eyes. eyelid: 0 shut, 1 wide. For a run round the ring: set eyelid_to and let run go from 0 to 1, one eye after another goes from eyelid to eyelid_to.
// UV2.x = number of the eye (below 0: bare metal), UV2.y = 1 lid, 0.5 eyeball. middle: radius on which the eyes sit; eyes: how many.
render_mode cull_disabled;
uniform sampler2D col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 ember : source_color = vec3(1.0, 0.478, 0.165);
uniform vec3 white_gold : source_color = vec3(1.0, 0.886, 0.659);
uniform float eyelid : hint_range(0.0, 1.0) = 0.35;
uniform float eyelid_to : hint_range(0.0, 1.0) = 1.0;
uniform float run : hint_range(0.0, 1.0) = 0.0;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float heat = 2.0;
uniform float ash : hint_range(0.0, 1.0) = 0.0;
uniform float eyes = 12.0;
uniform float middle = 1.42;
varying flat float kind; varying flat float one; varying vec3 inner; varying vec3 at; varying float lip;
void vertex() {
	at = VERTEX; lip = 9.0; kind = UV2.x < 0.0 ? 0.0 : UV2.y; one = floor(UV2.x * 16.0); inner = vec3(0.0, 0.0, 1.0);
	if (kind > 0.2) {
		float a = one / eyes * TAU; vec3 out_ = vec3(sin(a), cos(a), 0.0); vec3 along = vec3(cos(a), -sin(a), 0.0); vec3 r = VERTEX - out_ * middle; vec3 q = vec3(dot(r, along), dot(r, out_), r.z); inner = q / 0.072;
		if (kind > 0.8) {
			float open = mix(eyelid, eyelid_to, smoothstep(0.0, 1.0, run * (eyes + 2.0) - one)); float side = q.z < 0.0 ? -1.0 : 1.0; float h = atan(q.y, q.z * side); float l = length(q.yz); lip = abs(h); float up = h < 0.0 ? -1.0 : 1.0;
			float away = mix(0.0, 0.68 + 0.05 * sin(one * 7.0), open); float h2 = up * (PI / 2.0 - (PI / 2.0 - abs(h)) * (1.0 - away)); vec3 q2 = vec3(q.x, sin(h2) * l, cos(h2) * l * side);
			VERTEX = out_ * middle + along * q2.x + out_ * q2.y + vec3(0.0, 0.0, q2.z); float t = (h2 - h) * side; vec3 n = vec3(dot(NORMAL, along), dot(NORMAL, out_), NORMAL.z); n.yz = mat2(vec2(cos(t), -sin(t)), vec2(sin(t), cos(t))) * n.yz; NORMAL = along * n.x + out_ * n.y + vec3(0.0, 0.0, n.z);
		}
	}
}
void fragment() {
	vec3 fire = mix(ember, white_gold, phase);
	if (kind > 0.2 && kind < 0.8) {          // the eye itself: two pupils in one iris
		vec3 d = normalize(inner * vec3(0.77, 1.0, 1.0)); vec2 look = 0.16 * vec2(sin(TIME * 0.37 + one * 2.1) + 0.6 * sin(floor(TIME * 0.9 + one * 0.37) * 5.3), 0.5 * sin(TIME * 0.29 + one * 4.7)); vec2 p = d.xy - look * (1.0 - 0.5 * phase); float r = length(p); float a = atan(p.y, p.x);
		float iris = 1.0 - smoothstep(0.52, 0.57, r); float rim = smoothstep(0.34, 0.55, r); float ray = 0.45 + 0.55 * pow(abs(sin(a * 17.0 + sin(a * 5.0) * 2.5)), 0.6) * smoothstep(0.08, 0.4, r); vec2 s1 = (p - vec2(0.13, 0.0)) * vec2(2.6, 0.72); vec2 s2 = (p + vec2(0.13, 0.0)) * vec2(2.6, 0.72);
		float pupil = 1.0 - smoothstep(0.0, 0.05, min(length(s1), length(s2)) - 0.13); float vein = smoothstep(0.80, 1.0, sin(a * 9.0 + sin(r * 9.0 + one) * 1.6)) * smoothstep(0.55, 0.9, r);
		ALBEDO = mix(mix(vec3(0.15, 0.13, 0.105), vec3(0.05, 0.02, 0.01), vein * 0.8) * (1.0 - 0.6 * smoothstep(0.75, 1.0, r)), vec3(0.10, 0.045, 0.012), iris) * (1.0 - pupil); ROUGHNESS = 0.14; METALLIC = 0.0; SPECULAR = 0.55;
		EMISSION = fire * (iris * ray * (1.0 - 0.75 * rim) * mix(0.50, 1.25, phase) * (1.0 - pupil) + (1.0 - iris) * (0.02 + vein) * phase * 0.28);
	} else {
		vec4 c = texture(col, UV); vec3 o = texture(orm, UV).rgb; float edge = 1.0 - smoothstep(0.06, 0.20, lip); ALBEDO = kind > 0.8 ? mix(c.rgb * 1.5, vec3(0.34, 0.23, 0.09), edge) : c.rgb; AO = o.r; ROUGHNESS = o.g; METALLIC = o.b; SPECULAR = 0.4; NORMAL_MAP = texture(nor, UV).rgb; EMISSION = fire * c.a * heat * mix(0.85 + 0.15 * sin(TIME * 1.7 + at.x * 2.0), 1.9, phase) + fire * edge * mix(0.25, 1.2, phase) * step(0.8, kind);
	}
	if (ash > 0.0) { float left = fract(sin(dot(floor(at * 60.0), vec3(12.9, 78.2, 37.7))) * 43758.5) - ash * 1.05; if (left < 0.0) discard; EMISSION += fire * 3.0 * (1.0 - smoothstep(0.0, 0.08, left)) * step(0.02, ash); }
}
