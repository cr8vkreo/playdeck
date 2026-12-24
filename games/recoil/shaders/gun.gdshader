shader_type spatial;
// Metal and plastic from the corners alone: r shade, g worn edge, b which material.
uniform float lens = 0.0;          // > 0: drawn with a lens of its own, and never inside a wall
uniform float close_up = 0.03;
void seat(mat4 proj, vec4 eye, out vec4 pos) {
	mat4 p = proj; float f = 1.0 / tan(radians(lens) * 0.5); p[0][0] = f * proj[0][0] / abs(proj[1][1]); p[1][1] = f * sign(proj[1][1]); pos = p * eye;
	vec4 front = proj * vec4(0.0, 0.0, -close_up, 1.0); pos.z = mix(front.z / front.w, pos.z / pos.w, 0.22) * pos.w;
}
uniform vec3 paint : source_color = vec3(0.125, 0.127, 0.132);
uniform vec3 plastic : source_color = vec3(0.080, 0.081, 0.084);
uniform vec3 trim : source_color = vec3(0.27, 0.215, 0.145);
uniform float heat = 0.0;          // the front end glows a little after a long burst
uniform float muzzle = -0.5;
uniform float camo = 0.0;
varying vec3 rest;
varying vec3 facing;
varying flat float kind;
void vertex() { rest = VERTEX; facing = NORMAL; kind = floor(COLOR.b * 255.0 / 16.0 + 0.5); vec4 eye_at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); if (lens > 0.0) seat(PROJECTION_MATRIX, eye_at, POSITION); else POSITION = PROJECTION_MATRIX * eye_at; }
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
float noise(vec3 p) { return texture(grain, vec2(p.z + p.x * 0.61, p.y + p.x * 0.37) / 64.0).r; }
void fragment() {
	vec3 p = rest * 1000.0; float big = noise(p * 0.055), mid = noise(p * vec3(0.5, 0.5, 0.16)), fine = noise(p * 2.6);
	float ao = COLOR.r, edge = COLOR.g; vec3 c; float rough, metal = 0.0, spec = 0.5; float bump = 0.0;
	float worn = edge * smoothstep(0.42, 0.70, mid * 0.65 + fine * 0.25 + ao * 0.18);
	if (kind < 0.5) { c = paint * (0.86 + 0.28 * big); rough = 0.44 + 0.13 * mid + 0.06 * fine; metal = 0.55; c = mix(c, vec3(0.42, 0.42, 0.43), worn * 0.75); rough = mix(rough, 0.30, worn); metal = mix(metal, 0.9, worn); bump = fine * 0.25; }
	else if (kind < 1.5) { c = plastic * (0.9 + 0.2 * big); rough = 0.60 + 0.10 * fine; bump = fine * 0.8; c = mix(c, vec3(0.085), worn * 0.45); }
	else if (kind < 2.5) { c = mix(trim, vec3(0.055, 0.065, 0.045), camo * step(0.52, noise(p * 0.022) * 0.7 + mid * 0.3)) * (0.86 + 0.28 * big); rough = 0.62 + 0.10 * fine; bump = fine * 0.8; c = mix(c, trim * 1.55, worn * 0.4); }
	else if (kind < 3.5) { c = vec3(0.50, 0.50, 0.51) * (0.85 + 0.2 * mid); rough = 0.24 + 0.16 * mid; metal = 0.95; }
	else if (kind < 4.5) { c = vec3(0.72, 0.48, 0.17) * (0.9 + 0.15 * mid); rough = 0.22 + 0.10 * mid; metal = 0.95; }
	else if (kind < 5.5) { float g = step(0.55, fract((p.y + p.z) * 0.30)) * step(0.55, fract((p.y - p.z) * 0.30)); c = vec3(0.019) + 0.012 * g; rough = 0.82; bump = g; }
	else if (kind < 6.5) { c = vec3(0.46, 0.46, 0.44); rough = 0.65; }
	else if (kind < 8.5) { c = vec3(0.22, 0.10, 0.045) * (0.6 + 0.7 * noise(p * vec3(0.5, 0.5, 0.03))); rough = 0.42; }
	else if (kind < 9.5) { c = vec3(0.42, 0.022, 0.018); rough = 0.36; }
	else if (kind < 10.5) { c = vec3(0.62, 0.27, 0.13); rough = 0.26; metal = 0.95; }
	else { c = vec3(0.35, 1.0, 0.45); rough = 0.3; EMISSION = vec3(0.10, 0.75, 0.22) * 1.3; }
	ALBEDO = c * mix(0.42, 1.0, ao); ROUGHNESS = clamp(rough + (1.0 - ao) * 0.18, 0.05, 1.0); METALLIC = metal; SPECULAR = spec;
	AO = mix(0.10, 1.0, ao * ao); AO_LIGHT_AFFECT = 0.30;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); float keep = 1.0 - smoothstep(0.35, 1.4, length(fwidth(p)));
	float hx = dFdx(bump), hy = dFdy(bump); vec3 r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx); float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (hx * r1 + hy * r2) * 0.00005 * keep);
	if (lens > 0.0) { float z = clamp(NORMAL.z, 0.0, 1.0); EMISSION += (ALBEDO * (0.35 + 1.0 * z) + vec3(0.050, 0.060, 0.075) * pow(1.0 - z, 3.0) * 1.0) * mix(0.3, 1.0, ao); }      // what the ground throws back at something this close
	if (heat > 0.0 && kind < 0.5) EMISSION += vec3(1.0, 0.16, 0.02) * heat * smoothstep(0.10, 0.0, rest.z - muzzle) * smoothstep(0.028, 0.0, length(rest.xy)) * 0.7;
}
