shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
// Céu da praia: pôr do sol com o sol baixo sobre o mar (-Z), nuvens compridas.

varying vec3 dir;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float h = d.y;
	vec3 c = mix(vec3(1.0, 0.78, 0.45), vec3(0.98, 0.48, 0.42), smoothstep(-0.02, 0.16, h));
	c = mix(c, vec3(0.62, 0.3, 0.6), smoothstep(0.12, 0.42, h));
	c = mix(c, vec3(0.2, 0.14, 0.42), smoothstep(0.36, 0.9, h));
	// Sol grande e o clarão em volta
	vec3 sun_dir = normalize(vec3(-0.32, 0.13, -1.0));
	float s = dot(d, sun_dir);
	c += vec3(1.0, 0.55, 0.25) * pow(max(s, 0.0), 24.0) * 0.55;
	c = mix(c, vec3(1.0, 0.93, 0.7), smoothstep(0.9925, 0.9935, s));
	// Nuvens compridas
	vec2 q = vec2(atan(d.x, d.z) * 3.0, h * 16.0);
	float cloud = smoothstep(0.56, 0.74, noise(q) * 0.65 + noise(q * vec2(2.7, 2.2)) * 0.35);
	cloud *= smoothstep(0.05, 0.14, h) * smoothstep(0.62, 0.3, h);
	c = mix(c, vec3(1.0, 0.66, 0.62), cloud * 0.6);
	ALBEDO = c;
}
