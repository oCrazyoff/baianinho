shader_type spatial;
// Parede roxa com papel de parede listrado bem sutil e um degradê que escurece em cima.

uniform vec3 color_a : source_color = vec3(0.27, 0.16, 0.40);
uniform vec3 color_b : source_color = vec3(0.23, 0.13, 0.35);
uniform float stripe = 0.18;
uniform float floor_y = -0.42;
uniform float height = 3.2;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float s = wpos.x + wpos.z;
	float band = step(0.5, fract(s / stripe));
	vec3 c = mix(color_a, color_b, band * 0.7);
	// Florzinha discreta a cada faixa
	vec2 q = vec2(fract(s / stripe) - 0.25, fract(wpos.y / (stripe * 1.6)) - 0.5);
	c = mix(c, color_a * 1.25, (1.0 - band) * smoothstep(0.06, 0.04, length(q * vec2(1.0, 0.7))) * 0.5);
	float t = clamp((wpos.y - floor_y) / height, 0.0, 1.0);
	c *= mix(1.05, 0.65, t);
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
