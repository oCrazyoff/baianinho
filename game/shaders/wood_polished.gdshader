shader_type spatial;
// Madeira envernizada da mesa e dos tacos: veio ao longo do eixo X local.

uniform vec3 color_a : source_color = vec3(0.62, 0.33, 0.15);
uniform vec3 color_b : source_color = vec3(0.45, 0.22, 0.09);
uniform float grain_scale = 30.0;
uniform float roughness = 0.28;

varying vec3 lpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(lpos.x + lpos.z * 0.3, lpos.y + lpos.z);
	float rings = sin((p.y * grain_scale + noise(p * vec2(2.0, 8.0)) * 6.0) * 3.14159);
	float g = rings * 0.5 + 0.5;
	g = mix(g, noise(p * vec2(4.0, 60.0)), 0.35);
	ALBEDO = mix(color_b, color_a, g);
	ROUGHNESS = roughness;
	SPECULAR = 0.55;
	CLEARCOAT = 0.6;
	CLEARCOAT_ROUGHNESS = 0.15;
}
