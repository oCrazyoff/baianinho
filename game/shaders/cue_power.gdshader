shader_type spatial;
// Casca de luz em volta do taco quando a Barra de Poder está cheia. Cada poder tem um desenho:
// 0 faixas correndo (Mão de Mestre, Assalto), 1 espiral (Redemoinho), 2 lâmina de luz
// varrendo (Corte do Samurai), 3 fogo subindo (Fogo do Inferno), 4 fumaça (Maldição).
render_mode unshaded, cull_back, blend_add, depth_draw_never, shadows_disabled;
uniform float ghost = 0.0; // boneco na frente da mesa (ChibiCharacter.update_fade)

uniform vec4 glow_color : source_color = vec4(1.0, 0.78, 0.25, 1.0);
uniform vec4 second_color : source_color = vec4(1.0, 0.3, 0.05, 1.0);
uniform float strength = 1.0;
uniform float speed = 2.0;
uniform int pattern = 0;
uniform float tip_sign = -1.0;
uniform float half_length = 0.67;

varying float along;
varying float around;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	// 0 no cabo, 1 na ponta
	along = clamp(0.5 + tip_sign * VERTEX.y / (2.0 * half_length), 0.0, 1.0);
	around = atan(VERTEX.z, VERTEX.x) / 6.2832 + 0.5;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	float t = TIME * speed;
	vec3 col = glow_color.rgb;
	float a = 1.0;
	if (pattern == 0) {
		a = (0.55 + 0.45 * sin(along * 26.0 - t * 4.0)) * (0.25 + rim);
	} else if (pattern == 1) {
		float s = sin((around * 3.0 + along * 14.0 - t * 1.5) * 6.2832);
		a = smoothstep(0.2, 0.9, s) * (0.35 + rim);
		col = mix(second_color.rgb, glow_color.rgb, smoothstep(0.6, 1.0, s));
	} else if (pattern == 2) {
		float p = fract(t * 0.35);
		float d = abs(along - p);
		a = (exp(-d * 40.0) * 2.5 + 0.12) * (0.3 + rim);
		col = mix(glow_color.rgb, second_color.rgb, exp(-d * 60.0));
	} else if (pattern == 3) {
		float n = noise(vec2(around * 8.0, along * 18.0 - t * 3.0)) * 0.6
			+ noise(vec2(around * 16.0 + 3.0, along * 36.0 - t * 5.0)) * 0.4;
		float hot = smoothstep(0.35, 0.85, n);
		a = hot * (0.5 + rim) * 1.4;
		col = mix(second_color.rgb, glow_color.rgb, hot);
	} else {
		float n = noise(vec2(around * 5.0 + t * 0.2, along * 9.0 - t * 0.6));
		float m = noise(vec2(around * 7.0 - t * 0.3, along * 12.0 + 5.0));
		a = smoothstep(0.45, 0.8, n) * (0.4 + rim);
		col = mix(glow_color.rgb, second_color.rgb, m);
	}
	float fade = smoothstep(0.0, 0.15, along) * smoothstep(1.0, 0.92, along);
	ALBEDO = col * strength * a * fade * (1.0 - ghost);
}
