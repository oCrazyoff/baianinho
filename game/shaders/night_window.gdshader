shader_type spatial;
render_mode unshaded;
// Janela do chalé: noite azul com lua, pinheiros e neve caindo.

uniform float seed = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec3 c = mix(vec3(0.24, 0.36, 0.62), vec3(0.06, 0.09, 0.24), smoothstep(0.2, 1.0, uv.y));
	float moon = 1.0 - smoothstep(0.075, 0.085, length((uv - vec2(0.72, 0.76)) * vec2(1.3, 1.0)));
	c = mix(c, vec3(0.97, 0.96, 0.85), moon);
	// Duas fileiras de pinheiros
	for (int i = 0; i < 2; i++) {
		float n = 5.0 + float(i) * 2.0;
		float k = uv.x * n + seed + float(i) * 0.4;
		float hgt = 0.62 - float(i) * 0.2 + hash(vec2(floor(k), seed)) * 0.16;
		float tri = hgt - abs(fract(k) - 0.5) * 0.95 - 0.05 * fract((hgt - uv.y) * 9.0);
		c = mix(c, i == 0 ? vec3(0.1, 0.17, 0.32) : vec3(0.04, 0.08, 0.17), step(uv.y, tri));
	}
	c = mix(c, vec3(0.75, 0.83, 0.98), 1.0 - smoothstep(0.11, 0.13, uv.y + 0.03 * sin(uv.x * 7.0 + seed)));
	// Neve
	for (int l = 0; l < 3; l++) {
		float s = 9.0 + float(l) * 5.0;
		vec2 g = vec2(uv.x * s + sin(TIME * 0.4 + float(l)) * 0.4, uv.y * s + TIME * (0.7 + 0.3 * float(l)));
		vec2 id = floor(g);
		vec2 o = vec2(hash(id + seed), hash(id.yx + 3.0)) * 0.6 + 0.2;
		float flake = 1.0 - smoothstep(0.06, 0.13, length(fract(g) - o));
		c = mix(c, vec3(1.0), flake * step(0.5, hash(id * 1.7)) * 0.85);
	}
	ALBEDO = c;
}
