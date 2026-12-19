shader_type spatial;
// Pano da mesa: verde com fiapos bem finos (feltro), um pouco aveludado nas bordas.

uniform vec3 color : source_color = vec3(0.05, 0.42, 0.28);

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(wpos.xz * 220.0) * 0.5 + noise(wpos.xz * 35.0) * 0.5;
	vec3 c = color * (0.9 + 0.16 * n);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	// Brilho aveludado de tecido
	RIM = 0.35;
	RIM_TINT = 0.6;
}
