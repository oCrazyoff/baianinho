shader_type spatial;
// Chão ou parede futurista: placas escuras e lisas com linhas de neon.

uniform vec3 base : source_color = vec3(0.02, 0.035, 0.09);
uniform vec3 line : source_color = vec3(0.1, 0.7, 1.0);
uniform float cell = 0.75;
uniform float glow = 1.4;
uniform float variation = 0.7; // diferença de tom entre as placas
varying vec3 wpos;
varying vec3 wnormal;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = wnormal.y > 0.5 ? wpos.xz : (wnormal.x > 0.5 ? wpos.zy : wpos.xy);
	vec2 q = p / cell;
	vec2 id = floor(q);
	vec2 f = abs(fract(q) - 0.5);
	float edge = max(f.x, f.y);
	float ln = smoothstep(0.482, 0.492, edge);
	// Pulsos de luz correndo pelas linhas
	float pulse = smoothstep(0.93, 1.0, sin((id.x + id.y) * 1.7 - TIME * 0.9) * 0.5 + 0.5);
	float h = hash(id);
	ALBEDO = base * (1.05 + variation * (h - 0.5));
	EMISSION = line * (ln * (0.35 + 1.2 * pulse) + 0.05 * step(0.9, h)) * glow;
	ROUGHNESS = 0.5;
	METALLIC = 0.35;
	SPECULAR = 0.25;
}
