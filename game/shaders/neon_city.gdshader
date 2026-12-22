shader_type spatial;
render_mode unshaded;
// Janelão do salão futurista: cidade de neon à noite.

uniform float seed = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = vec2(UV.x * 3.0, 1.0 - UV.y);
	vec3 c = mix(vec3(0.16, 0.12, 0.5), vec3(0.01, 0.02, 0.1), smoothstep(0.1, 0.95, uv.y));
	c += step(0.996, hash(floor(uv * vec2(70.0, 60.0)) + seed)) * 0.6;
	for (int i = 0; i < 3; i++) {
		float n = 5.0 + float(i) * 2.0;
		float k = uv.x * n / 1.6 + seed * 3.0 + float(i) * 0.37;
		float id = floor(k);
		float hgt = 0.82 - float(i) * 0.2 - hash(vec2(id, seed + float(i))) * 0.34;
		float inb = step(uv.y, hgt) * step(0.06, fract(k)) * step(fract(k), 0.94);
		vec3 body = mix(vec3(0.05, 0.07, 0.22), vec3(0.015, 0.02, 0.07), float(i) * 0.5);
		vec2 w = vec2(fract(k) * 7.0, uv.y * 42.0);
		float lit = step(0.62, hash(floor(w) + id * 7.0 + float(i))) * step(0.25, fract(w.x)) * step(0.35, fract(w.y));
		vec3 hue = mix(vec3(0.1, 0.8, 1.0), vec3(0.95, 0.25, 0.85), step(0.6, hash(vec2(id, 9.0 + float(i)))));
		body += hue * lit * 0.75;
		body += hue * (1.0 - smoothstep(0.0, 0.012, abs(uv.y - hgt + 0.012))) * 1.1;
		c = mix(c, body, inb);
	}
	ALBEDO = c;
}
