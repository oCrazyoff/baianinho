shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// A mesa tombou (Bola Torta): setas grandes de contorno escuro andando no pano para o lado que a mesa desce,
// e uma sombra que cresce até a borda de baixo. Lê-se em pano de qualquer cor, com ou sem gelo.

uniform vec2 area = vec2(2.0, 1.0);
uniform vec2 direction = vec2(1.0, 0.0);
// Força da inclinação: 1 = a normal. Mais forte, setas mais juntas e mais rápidas.
uniform float strength = 1.0;
// 1 = inclinada, 0 = já voltou ao plano.
uniform float shown = 1.0;

const float LANE = 0.3; // largura de cada fila de setas, em metros
const float HALF = 0.095; // meia largura da seta
const float THICK = 0.05; // espessura do traço
const float EDGE = 0.014; // contorno

void fragment() {
	vec2 p = (UV - vec2(0.5)) * area;
	float along = dot(p, direction);
	float side = dot(p, vec2(-direction.y, direction.x));
	float row = floor(side / LANE + 0.5);
	float lane = abs(side - row * LANE);
	float gap = 0.34 / clamp(strength, 0.6, 2.0);
	// Distância até o meio do traço da seta mais perto (filas vizinhas alternadas)
	float at = (along + lane * 0.8) / gap - TIME * 0.45 * strength + mod(row, 2.0) * 0.5;
	float off = abs(fract(at) - 0.5) * gap;
	float soft = max(fwidth(along), 0.002);
	float outer = smoothstep(THICK * 0.5 + EDGE + soft, THICK * 0.5 + EDGE, off) * smoothstep(HALF + EDGE + soft, HALF + EDGE, lane);
	float inner = smoothstep(THICK * 0.5 + soft, THICK * 0.5, off) * smoothstep(HALF + soft, HALF, lane);
	float reach = dot(abs(direction), area) * 0.5;
	float low = smoothstep(-0.2, 1.0, along / reach);
	vec3 dark = vec3(0.09, 0.03, 0.12);
	float shade = low * low * 0.42;
	float mark = max(outer * 0.6, inner * mix(0.72, 0.95, low));
	ALBEDO = mix(dark, vec3(1.0, 0.5, 0.06), inner);
	ALPHA = max(shade * (1.0 - inner), mark) * shown;
}
