shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix;
// Mar: ondas leves, espuma na beira e o caminho de luz do sol.

uniform float shore_z = -7.0;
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
	float tide = sin(TIME * 0.6) * 0.28 + noise(vec2(wpos.x * 0.7, TIME * 0.15)) * 0.9;
	float d = shore_z + tide - wpos.z; // distância da beira para dentro do mar
	float depth = smoothstep(0.0, 45.0, d);
	vec3 c = mix(vec3(0.2, 0.62, 0.66), vec3(0.42, 0.3, 0.55), depth);
	float w = noise(vec2(wpos.x * 0.8 + TIME * 0.25, wpos.z * 2.6 - TIME * 0.5));
	c += 0.12 * (w - 0.5);
	// Reflexo do sol
	float lane = exp(-pow((wpos.x - wpos.z * 0.32) / (1.2 + max(d, 0.0) * 0.14), 2.0));
	float sparkle = step(0.55, noise(vec2(wpos.x * 2.2, wpos.z * 6.0 + TIME * 1.1)));
	c += vec3(1.0, 0.62, 0.35) * lane * (0.25 + 0.55 * sparkle);
	// Espuma
	float foam = 1.0 - smoothstep(0.12, 0.32, d);
	foam += (1.0 - smoothstep(0.0, 0.1, abs(d - 0.95 - 0.25 * sin(TIME * 0.6)))) * 0.6;
	c = mix(c, vec3(1.0, 0.95, 0.92), clamp(foam, 0.0, 1.0) * 0.85);
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 0.08, d) * mix(0.75, 1.0, smoothstep(0.0, 2.0, d));
}
