shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled;
// Fogo cartoon: línguas que sobem, amarelo embaixo e vermelho em cima.

uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float y = 1.0 - UV.y;
	float n = noise(vec2(UV.x * 5.0 + seed, y * 3.0 - TIME * 2.4 + seed)) * 0.6 + noise(vec2(UV.x * 11.0, y * 6.0 - TIME * 4.0)) * 0.4;
	float x = abs(UV.x - 0.5) * 2.0;
	float shape = (1.0 - x * x) * 1.15 - y * 1.05 + (n - 0.5) * 0.75 * (0.3 + y);
	shape = min(shape, (1.0 - x) * 2.0);
	vec3 c = mix(vec3(1.0, 0.2, 0.04), vec3(1.0, 0.5, 0.08), smoothstep(0.1, 0.35, shape));
	c = mix(c, vec3(1.0, 0.88, 0.45), smoothstep(0.38, 0.68, shape));
	ALBEDO = c * 1.25;
	ALPHA = smoothstep(0.02, 0.12, shape);
}
