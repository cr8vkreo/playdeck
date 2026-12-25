shader_type spatial;
// Knox: his colours lie in the points, with how much light gets there in the alpha. Eyes, lids and shine are drawn here.
uniform float rough = 0.8; uniform float metal = 0.0; uniform float weave = 0.0; uniform float hairy = 0.0; uniform bool eyes = false;
uniform vec2 look = vec2(0.0); uniform vec2 lid = vec2(0.10, 0.2);      // the left one, the right one; 0 open, 1 shut
uniform float thin = 0.0; uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float below = -100000.0;      // nothing of him under this height: for a picture of his head
varying vec3 o; varying float high;
void vertex() { o = VERTEX; high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	if (high < below) discard;
	if (thin > 0.0 && fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.25)) + 0.1) < thin) discard;
	vec3 c = pow(COLOR.rgb, vec3(2.2)); float r = rough;
	if (eyes) {
		float g = sign(o.x); float shut = g > 0.0 ? lid.x : lid.y; vec2 p = COLOR.rg * 2.0 - 1.0; vec2 q = p * vec2(0.77, 1.0) - look - vec2(-0.10 * g, -0.04); float d = length(q); float w = fwidth(d) + 0.012;
		c = vec3(0.90, 0.88, 0.82); c = mix(c, vec3(0.03, 0.006, 0.002), smoothstep(0.50 + w, 0.50 - w, d)); c = mix(c, mix(vec3(0.62, 0.16, 0.005), vec3(1.0, 0.48, 0.02), smoothstep(0.35, -0.4, q.y)), smoothstep(0.45 + w, 0.45 - w, d)); c = mix(c, vec3(0.006), smoothstep(0.255 + w, 0.255 - w, d));
		c = mix(c, vec3(1.0), max(smoothstep(0.12 + w, 0.12 - w, length(q - vec2(-0.15, 0.19))), 0.8 * smoothstep(0.055 + w, 0.055 - w, length(q - vec2(0.14, -0.15)))));
		float top = 1.0 - shut * 2.1 - 0.05 * p.x * g; float e = fwidth(p.y) + 0.01; c *= mix(1.0, 0.70, smoothstep(top - 0.42, top, p.y)); float up = smoothstep(top - e, top + e, p.y); c = mix(c, vec3(0.75, 0.39, 0.155), up); c = mix(c, vec3(0.012, 0.010, 0.02), smoothstep(0.085 + e, 0.085 - e, abs(p.y - top))); r = mix(0.10, 0.6, up); if (COLOR.b < 0.5) c = vec3(0.75, 0.39, 0.155);
	}
	vec3 v = VIEW; float rim = pow(1.0 - clamp(dot(NORMAL, v), 0.0, 1.0), 3.0);
	if (weave > 0.0) { vec2 u = o.xy * 260.0; c *= 1.0 + weave * sin(u.x + u.y) * sin(u.x - u.y) * clamp(1.0 - fwidth(o.x) * 160.0, 0.0, 1.0); }
	if (hairy > 0.0) c *= 0.86 + 0.28 * (0.5 + 0.5 * sin(o.x * 190.0 + sin(o.y * 60.0) * 2.2 + o.z * 120.0));
	ROUGHNESS = r; SPECULAR = mix(0.6, 0.25, r); METALLIC = 0.0; EMISSION = c * rim * 0.45 + hairy * vec3(0.05, 0.035, 0.10) * rim;
	if (metal > 0.0) { vec3 f = reflect(-v, NORMAL); float s = smoothstep(0.0, 0.25, f.y) * 0.65 + 0.35 * smoothstep(0.35, 0.0, abs(f.y + 0.35)); c = mix(c, c * (0.45 + 0.85 * s), metal); EMISSION = metal * (c * 0.30 + vec3(1.0, 0.8, 0.4) * pow(s, 4.0) * 0.10) + c * rim * 0.4; }
	float ao = mix(0.35, 1.0, COLOR.a); AO = ao; AO_LIGHT_AFFECT = 0.55; c *= mix(0.75, 1.0, COLOR.a);
	ALBEDO = mix(c, flash.rgb, flash.a); EMISSION = mix(EMISSION, flash.rgb * 0.6, flash.a);
}
// Round and soft like a toy: the light creeps a little past the edge, the shine is one clear spot.
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.38) / 1.38, 0.0, 1.0); vec3 h = normalize(VIEW + LIGHT); float s = pow(max(dot(NORMAL, h), 0.0), mix(90.0, 10.0, ROUGHNESS)) * (1.0 - ROUGHNESS) * 0.8;
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI; SPECULAR_LIGHT += s * ATTENUATION * LIGHT_COLOR / PI * SPECULAR_AMOUNT;
}
