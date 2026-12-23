shader_type canvas_item;
// "Fechou um olho": uma pálpebra cobre metade da tela, com cílios na borda.

uniform float closed : hint_range(0.0, 1.0) = 0.0;
// 1 = olho direito fechado, -1 = olho esquerdo
uniform float side = 1.0;
uniform vec4 lid : source_color = vec4(0.09, 0.04, 0.1, 1.0);

void fragment() {
	// x vai de 0 (meio da tela) a 1 (borda do lado fechado)
	float x = (UV.x - 0.5) * 2.0 * side;
	float edge = 0.03 + 0.05 * sin(UV.y * 3.14159);
	// As duas pálpebras descem e sobem até se encontrar um pouco abaixo do meio
	float meet = 0.58 + 0.05 * sin(clamp(x, 0.0, 1.0) * 3.14159);
	float gap = 1.0 - closed;
	float up = step(UV.y, mix(-0.02, meet, closed));
	float down = step(mix(1.02, meet, closed), UV.y);
	float inside = smoothstep(edge - 0.02, edge + 0.015, x);
	float cover = max(up, down) * inside;
	// Linha dos cílios onde as pálpebras se encontram
	float seam = abs(UV.y - meet - 0.004);
	float lash = smoothstep(0.009, 0.004, seam) * closed;
	float hair = step(meet, UV.y) * step(UV.y, meet + 0.055 - 0.02 * abs(x - 0.5)) * smoothstep(0.16, 0.08, abs(fract(x * 11.0 + (UV.y - meet) * 3.0) - 0.5)) * closed;
	vec3 c = mix(lid.rgb * (1.0 + 0.5 * (1.0 - UV.y)), vec3(0.01, 0.0, 0.02), clamp(lash + hair * step(0.1, x), 0.0, 1.0));
	COLOR = vec4(c, cover * 0.985);
}
