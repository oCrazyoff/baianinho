shader_type spatial;
// Bola de sinuca: cor sólida ou listrada, círculo branco com o número dos dois
// lados e verniz brilhante (reflexo falso do salão para brilhar até sem luz).

uniform vec4 base_color : source_color = vec4(1.0);
uniform bool striped = false;
uniform bool show_dot = true;
uniform int number = 0;
// Bola especial: borda acesa e pulsando na cor do efeito (0 = bola comum).
uniform float glow = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0);
uniform sampler2D numbers_atlas : filter_linear;

varying vec3 local_dir;

void vertex() {
	local_dir = normalize(VERTEX);
}

void fragment() {
	vec3 c = base_color.rgb;
	vec3 n = normalize(local_dir);
	vec3 white = vec3(0.97, 0.95, 0.9);
	if (striped && abs(n.y) > 0.55) {
		c = white;
	}
	float dot_r = 0.36;
	if (show_dot && length(n.xy) < dot_r) {
		c = white;
		if (number > 0) {
			// Número dentro do círculo (espelhado do outro lado)
			vec2 q = n.xy / dot_r;
			q.x *= sign(n.z);
			vec2 uv = vec2(q.x, -q.y) * 0.5 * 0.92 + 0.5;
			vec2 cell = vec2(float(number % 4), float(number / 4));
			float ink = texture(numbers_atlas, (cell + uv) / 4.0).r;
			c = mix(c, vec3(0.05, 0.04, 0.05), ink);
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.05;
	// Reflexo falso: borda clara (fresnel) e um brilho da luminária em cima
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.55, 0.45, 0.7) * fres * 0.35;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	EMISSION += glow_color.rgb * glow * edge * (1.1 + 0.5 * sin(TIME * 5.0));
}
