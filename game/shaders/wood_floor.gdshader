shader_type spatial;
// Chão de tábuas de madeira, todo procedural (sem textura): cor por tábua,
// veio da madeira, frestas entre as tábuas e brilho de verniz.

uniform vec3 color_a : source_color = vec3(0.46, 0.27, 0.17);
uniform vec3 color_b : source_color = vec3(0.34, 0.19, 0.12);
uniform float plank_w = 0.26;
uniform float plank_l = 1.7;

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
	vec2 p = wpos.xz;
	float row = floor(p.x / plank_w);
	float off = hash(vec2(row, 3.1)) * plank_l;
	float col = floor((p.y + off) / plank_l);
	float h = hash(vec2(row, col));
	vec3 c = mix(color_a, color_b, h * 0.8);
	float grain = noise(vec2(p.x * 55.0 + h * 13.0, p.y * 2.5)) * 0.6 + noise(vec2(p.x * 160.0, p.y * 9.0)) * 0.4;
	c *= 0.82 + 0.28 * grain;
	float fx = fract(p.x / plank_w);
	float fy = fract((p.y + off) / plank_l);
	float seam = smoothstep(0.0, 0.025, fx) * smoothstep(1.0, 0.975, fx) * smoothstep(0.0, 0.006, fy) * smoothstep(1.0, 0.994, fy);
	c *= mix(0.45, 1.0, seam);
	ALBEDO = c;
	ROUGHNESS = 0.38 + 0.25 * grain;
	SPECULAR = 0.45;
}
