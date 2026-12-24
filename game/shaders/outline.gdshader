shader_type spatial;
render_mode unshaded, cull_front;
uniform float ghost = 0.0; // 0 = normal, 1 = sumiu (só na cópia de ChibiCharacter.ghost_shader)
// Contorno escuro dos personagens: casco um pouco maior, desenhado só por dentro.

uniform vec4 color : source_color = vec4(0.07, 0.04, 0.09, 1.0);
uniform float grow = 0.0045;

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	ALBEDO = color.rgb;
	// GHOST: ChibiCharacter.ghost_shader troca esta linha por ALPHA = 1.0 - ghost na cópia que some
}
