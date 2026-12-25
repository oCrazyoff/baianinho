shader_type spatial;
// Pano da mesa: verde com fiapos bem finos (feltro), um pouco aveludado nas bordas.

uniform vec3 color : source_color = vec3(0.05, 0.42, 0.28);
// 0 = pano normal, 1 = mesa de gelo
uniform float ice : hint_range(0.0, 1.0) = 0.0;
// Rachaduras do gelo: mais apagadas quando há outro desenho no pano (as setas da Bola Torta)
uniform float cracks : hint_range(0.0, 1.0) = 1.0;

// Desenho das mesas da loja (game/table_skins.gd), sempre discreto para as bolas e as cartas se
// lerem por cima. 0 liso, 1 xadrez, 2 flores, 3 raios, 4 gasto, 5 grade, 6 linhas de torneio,
// 7 acolchoado, 8 estrelas, 9 tatame, 10 penas, 11 ondas, 12 jardim zen com brasão.
uniform int pattern = 0;
uniform vec3 ink : source_color = vec3(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float star(vec2 c, float size) {
	float seg = 6.2832 / 5.0;
	float a = abs(mod(atan(c.x, -c.y) + seg * 0.5, seg) - seg * 0.5) / (seg * 0.5);
	return length(c) - mix(size, size * 0.42, a);
}

// Quanto da segunda cor vai em cada ponto do pano (metros, centro da mesa em 0,0)
float drawing(vec2 p) {
	float w = fwidth(p.x) + fwidth(p.y) + 0.0005;
	if (pattern == 1) {
		vec2 s = step(0.5, fract(p / 0.16));
		return (s.x + s.y) * 0.5;
	} else if (pattern == 2) {
		vec2 q = p / 0.17;
		q.x += mod(floor(q.y), 2.0) * 0.5;
		vec2 c = (fract(q) - 0.5) * 0.17;
		float turn = hash(floor(q)) * 6.2832;
		float d = length(c);
		float petals = 0.019 + 0.011 * cos(atan(c.y, c.x) * 5.0 + turn);
		return (1.0 - smoothstep(petals - w, petals + w, d)) * smoothstep(0.006 - w, 0.006 + w, d);
	} else if (pattern == 3) {
		float zig = abs(fract(p.x / 0.22) - 0.5) * 0.16;
		float d = abs(fract((p.y + zig) / 0.2) - 0.5) * 0.2;
		return 1.0 - smoothstep(0.004, 0.004 + w, d);
	} else if (pattern == 4) {
		float worn = smoothstep(0.45, 0.8, noise(p * 3.2 + 4.0) * 0.7 + noise(p * 13.0) * 0.3);
		return worn * 0.8;
	} else if (pattern == 5) {
		vec2 g = abs(fract(p / 0.12) - 0.5) * 0.12;
		float line = max(smoothstep(0.057 - w, 0.0585, g.x), smoothstep(0.057 - w, 0.0585, g.y));
		return line;
	} else if (pattern == 6) {
		float line = 1.0 - smoothstep(0.0025, 0.0025 + w, abs(p.x + 0.5));
		float half_ring = (1.0 - smoothstep(0.0025, 0.0025 + w, abs(length(p - vec2(-0.5, 0.0)) - 0.15))) * step(p.x, -0.5);
		return max(line, half_ring);
	} else if (pattern == 7) {
		vec2 q = vec2(p.x + p.y, p.x - p.y) / 0.17;
		vec2 g = abs(fract(q) - 0.5);
		float seam = smoothstep(0.42, 0.5, max(g.x, g.y));
		return seam;
	} else if (pattern == 8) {
		float big = star(p, 0.2);
		float ring = abs(length(p) - 0.24) - 0.004;
		vec2 q = p / 0.3;
		q.x += mod(floor(q.y), 2.0) * 0.5;
		float small = star((fract(q) - 0.5) * 0.3, 0.022);
		float far = step(0.32, length(p));
		return max(1.0 - smoothstep(-w, w, min(big, ring)), (1.0 - smoothstep(-w, w, small)) * far * 0.7);
	} else if (pattern == 9) {
		// Esteiras deitadas, com a borda de tecido e a palha trançada bem de leve
		vec2 q = p / vec2(0.62, 0.31);
		q.x += mod(floor(q.y), 2.0) * 0.5;
		vec2 g = (0.5 - abs(fract(q) - 0.5)) * vec2(0.62, 0.31);
		float edge = 1.0 - smoothstep(0.011 - w, 0.011 + w, g.y);
		float seam = 1.0 - smoothstep(0.002, 0.002 + w, g.x);
		float straw = (0.5 + 0.5 * sin(p.x * 420.0)) * 0.22 * (1.0 - smoothstep(0.004, 0.012, w));
		return max(max(edge, seam * 0.8), straw);
	} else if (pattern == 10) {
		// Penas soltas, cada uma virada para um lado: contorno, haste no meio e barbas
		vec2 q = p / 0.21;
		q.x += mod(floor(q.y), 2.0) * 0.5;
		float turn = (hash(floor(q)) - 0.5) * 2.6 + 0.6;
		vec2 c = (fract(q) - 0.5) * 0.21;
		c = vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn));
		float t = clamp((c.x + 0.075) / 0.15, 0.0, 1.0);
		float body = abs(c.y) - 0.021 * sqrt(t) * sqrt(1.0 - t) * 2.0 * mix(0.7, 1.0, t);
		float fill = 1.0 - smoothstep(-w, w, body);
		float shaft = 1.0 - smoothstep(0.0012, 0.0012 + w, abs(c.y));
		float barbs = 0.5 + 0.5 * sin((c.x - abs(c.y) * 1.4) * 520.0);
		return fill * mix(0.45 + 0.25 * barbs, 1.0, shaft) * step(abs(c.x), 0.075);
	} else if (pattern == 11) {
		// Escamas de onda japonesas: leques sobrepostos, os de perto por cima. Mais fracas no
		// meio, onde as bolas ficam
		float r = 0.15;
		float line = 0.0;
		float row = floor(p.y / (r * 0.5));
		for (int k = 0; k < 3; k++) {
			float y = row + float(k);
			float x = (floor(p.x / (r * 2.0) - mod(y, 2.0) * 0.5) + 0.5 + mod(y, 2.0) * 0.5) * r * 2.0;
			float d = length(p - vec2(x, y * r * 0.5));
			if (d < r) {
				float ring = abs(fract(d / r * 3.0 + 0.5) - 0.5) * r / 3.0;
				line = 1.0 - smoothstep(0.002, 0.002 + w, ring);
			}
		}
		return line * mix(0.35, 1.0, smoothstep(0.25, 0.95, length(p / vec2(1.2, 0.6))));
	} else if (pattern == 12) {
		// Areia riscada em volta do brasão do clã
		float d = length(p);
		float a = atan(p.y, p.x);
		float ring = abs(d - 0.15) - 0.006;
		float petals = d - (0.075 + 0.035 * cos(a * 3.0));
		float hole = 0.022 - d;
		float crest = 1.0 - smoothstep(-w, w, min(ring, max(petals, hole)));
		float reach = min(d, length(max(abs(p) - vec2(0.55, 0.0), 0.0)) + 0.17);
		float groove = abs(fract(reach / 0.045) - 0.5) * 0.045;
		float sand = (1.0 - smoothstep(0.002, 0.002 + w, groove)) * step(0.19, d);
		return max(crest, sand * 0.13);
	}
	return 0.0;
}

// Gelo: distância até a borda da rachadura mais perto (células de Voronoi).
// x = F2 - F1 (0 em cima da rachadura), y = sorteio da célula.
vec2 ice_cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 17.3)) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash(i + g + 5.1);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d2 - d1, id);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(wpos.xz * 220.0) * 0.5 + noise(wpos.xz * 35.0) * 0.5;
	vec3 cloth = color;
	if (pattern > 0) {
		cloth = mix(color, ink, drawing(wpos.xz) * amount);
		if (pattern == 4) {
			// Duas marcas de cigarro, perto da tabela
			float burn = min(length(wpos.xz - vec2(0.62, -0.38)), length(wpos.xz - vec2(-0.78, 0.33)));
			cloth *= mix(0.45, 1.0, smoothstep(0.004, 0.02, burn));
		}
	}
	vec3 c = cloth * (0.9 + 0.16 * n);
	vec3 frozen = c;
	float crack = 0.0;
	float frost = 0.0;
	// Sem gelo na mesa, nada disto é calculado: é caro, e o pano enche a tela
	if (ice > 0.0) {
		// Gelo: placa azul funda e fosca, com rachaduras retas que se cruzam, riscos de patins,
		// bolhas presas e geada branca perto das tabelas. Nada de ondas: sem ruído em linha.
		vec2 p = wpos.xz;
		float deep = noise(p * 2.3 + 3.0) * 0.6 + noise(p * 6.0) * 0.4;
		vec3 sheet = mix(vec3(0.04, 0.16, 0.3), vec3(0.13, 0.36, 0.52), deep);
		sheet = mix(sheet, color, 0.08);
		// Fosco: grão fininho e claro, como gelo raspado
		float grain = noise(p * 260.0);
		sheet += vec3(0.05, 0.07, 0.08) * grain;
		// Rachaduras: arestas das células grandes, só uma parte delas, e as pequenas mais fracas
		float aa = fwidth(p.x) * 4.0 + 0.002;
		vec2 big = ice_cells(p * 2.4);
		vec2 small = ice_cells(p * 9.0 + 4.0);
		float show = smoothstep(0.45, 0.6, noise(p * 3.0 + 9.0));
		crack = (1.0 - smoothstep(0.0, aa * 2.4, big.x)) * show;
		crack = max(crack, (1.0 - smoothstep(0.0, aa * 5.0, small.x)) * show * 0.3);
		// Cada placa com um tom um pouco diferente: dá profundidade, como camadas
		sheet *= 0.9 + 0.2 * big.y;
		// Riscos de patins: traços retos e compridos em duas direções
		vec2 r1 = vec2(dot(p, vec2(0.94, 0.34)), dot(p, vec2(-0.34, 0.94)));
		float scratch = (1.0 - smoothstep(0.0, aa * 0.6, abs(fract(r1.y * 7.0 + noise(vec2(r1.x * 0.7, 0.0))) - 0.5) / 7.0)) * step(0.72, noise(vec2(r1.x * 1.5, floor(r1.y * 7.0))));
		// Bolhas presas no gelo
		vec2 bq = p * 26.0;
		vec2 bc = fract(bq) - 0.5 + (vec2(hash(floor(bq)), hash(floor(bq) + 3.0)) - 0.5) * 0.5;
		float bubble = (1.0 - smoothstep(0.06, 0.1, length(bc))) * step(0.86, hash(floor(bq) + 11.0));
		// Geada: branca nas tabelas, sumindo para o meio, com a borda esfarelada
		vec2 edge = vec2(1.12, 0.56) - abs(p);
		float to_rail = min(edge.x, edge.y);
		frost = (1.0 - smoothstep(0.0, 0.09 + 0.07 * noise(p * 11.0), to_rail)) * 0.85;
		frost = max(frost, (1.0 - smoothstep(0.0, 0.05, to_rail)) * 0.9);
		frozen = sheet;
		frozen = mix(frozen, vec3(0.78, 0.92, 1.0), crack * mix(0.2, 0.7, cracks));
		frozen = mix(frozen, vec3(0.7, 0.86, 0.96), scratch * mix(0.15, 0.4, cracks));
		frozen = mix(frozen, vec3(0.8, 0.92, 1.0), bubble * 0.55);
		frozen = mix(frozen, vec3(0.88, 0.95, 1.0) * (0.92 + 0.12 * grain), frost * 0.85);
	}
	ALBEDO = mix(c, frozen, ice);
	// Liso, mas não espelho: as luzes da mesa viravam um clarão branco
	// Gelo liso brilha um pouco; a geada e as rachaduras são foscas
	ROUGHNESS = mix(0.95, mix(0.34, 0.8, max(frost, crack)), ice);
	SPECULAR = mix(0.15, 0.3, ice);
	// Brilho aveludado de tecido
	RIM = 0.35 * (1.0 - ice);
	RIM_TINT = 0.6;
}
