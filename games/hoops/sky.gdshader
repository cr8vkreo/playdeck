shader_type sky;
uniform vec3 top : source_color = vec3(0.10, 0.14, 0.32);
uniform vec3 low : source_color = vec3(0.98, 0.52, 0.30);
uniform vec3 sun_c : source_color = vec3(1.0, 0.75, 0.45);
uniform vec3 sun_at = vec3(-0.6, 0.12, -0.8);
uniform float stars = 0.0;
uniform float dark = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	vec3 d = normalize(EYEDIR); float h = clamp(d.y, 0.0, 1.0); vec3 c = mix(low, top, pow(h, 0.46)); float s = max(0.0, dot(d, normalize(sun_at))); c += sun_c * (pow(s, 420.0) * 3.0 + pow(s, 9.0) * 0.32);
	vec2 q = d.xz / (d.y + 0.16) * 1.3; float cl = noise(q) * 0.55 + noise(q * 2.3) * 0.28 + noise(q * 5.1) * 0.17; cl = smoothstep(0.52, 0.80, cl) * smoothstep(0.02, 0.22, d.y); c = mix(c, mix(low * 1.12, top * 1.5 + 0.08, h), cl * 0.55 * (1.0 - stars * 0.7));
	vec2 g = d.xz / (d.y + 0.3) * 60.0; c += vec3(step(0.994, hash(floor(g))) * smoothstep(0.45, 0.0, length(fract(g) - 0.5))) * stars * h * 1.2;
	COLOR = c * mix(1.0, 0.22, dark);
}
