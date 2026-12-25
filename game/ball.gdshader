shader_type spatial;
// Bola de sinuca: cor sólida ou listrada, círculo branco com o número dos dois
// lados e verniz brilhante (reflexo falso do salão para brilhar até sem luz).
// As bolas especiais não têm dono, então viram por inteiro o que fazem (kind):
//   1 = ouro polido com estrela, 2 = faixa inclinada com setas (Bola Torta), 3 = gelo rachado.
// 7 e 8 são a gengiva e os dentes da Caçapa Gigante.
// O mesmo shader desenha o pavio da Bola Explosiva (4 = corda, 5 = faísca, 6 = tampa de metal),
// para a partida não precisar compilar shader novo (peso na Web).

uniform vec4 base_color : source_color = vec4(1.0);
uniform bool striped = false;
uniform bool show_dot = true;
uniform int number = 0;
uniform int kind = 0;
uniform vec3 owner_color : source_color = vec3(0.85, 0.12, 0.16); // boca da Caçapa Gigante: a cor de quem jogou
uniform sampler2D numbers_atlas : filter_linear;

varying vec3 local_dir;
varying vec3 local_pos;

void vertex() {
	local_dir = normalize(VERTEX);
	local_pos = VERTEX;
}

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

// Distância até a borda da célula mais próxima (as rachaduras do gelo).
float cell_edge(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 r = g + hash3(i + g) - f;
				float d = dot(r, r);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash3(i).x;
	float b = hash3(i + vec3(1, 0, 0)).x;
	float c = hash3(i + vec3(0, 1, 0)).x;
	float d = hash3(i + vec3(1, 1, 0)).x;
	float e = hash3(i + vec3(0, 0, 1)).x;
	float g = hash3(i + vec3(1, 0, 1)).x;
	float h = hash3(i + vec3(0, 1, 1)).x;
	float k = hash3(i + vec3(1, 1, 1)).x;
	return mix(mix(mix(a, b, f.x), mix(c, d, f.x), f.y), mix(mix(e, g, f.x), mix(h, k, f.x), f.y), f.z);
}

// Estrela de 5 pontas (distância com sinal), para o emblema da bola de ouro.
float star5(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

// Brilhinhos que piscam (ouro e gelo).
float twinkle(vec3 n, float scale, float time) {
	vec3 cell = floor(n * scale);
	vec3 h = hash3(cell);
	float on = step(0.93, h.x);
	float pulse = pow(max(0.0, sin(time * (2.0 + h.y * 3.0) + h.z * 6.28)), 12.0);
	vec3 f = fract(n * scale) - 0.5;
	return on * pulse * smoothstep(0.35, 0.0, length(f));
}

void fragment() {
	vec3 n = normalize(local_dir);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 3.0);
	vec3 world_n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 refl = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	if (kind == 1) {
		// Ouro polido: metal com um reflexo falso do salão (luminária quente em cima,
		// chão escuro embaixo) e uma estrela em relevo dos dois lados
		vec3 gold = vec3(1.0, 0.72, 0.2);
		vec2 q = n.xy / 0.42;
		float s = star5(q, 0.62, 0.45);
		float in_dot = step(length(q), 1.0) * step(0.0, abs(n.z) - 0.2);
		float rim = smoothstep(0.06, 0.0, abs(length(q) - 0.96)) * in_dot;
		float star = smoothstep(0.03, -0.03, s) * in_dot;
		float groove = smoothstep(0.07, 0.0, abs(s)) * in_dot;
		vec3 c = mix(gold, vec3(1.0, 0.86, 0.45), star);
		c = mix(c, gold * 0.45, max(groove, rim) * 0.85);
		float env = smoothstep(-0.3, 0.7, refl.y);
		float band = smoothstep(0.08, 0.0, abs(refl.y - 0.35)) * 0.8;
		ALBEDO = c * 0.55;
		METALLIC = 0.85;
		ROUGHNESS = 0.22;
		SPECULAR = 0.9;
		EMISSION = c * (0.12 + env * 0.55 + band) + vec3(1.0, 0.95, 0.75) * twinkle(n, 9.0, TIME) * 2.5;
		EMISSION += gold * fres * 0.5;
	} else if (kind == 2) {
		// Bola Torta: roxa, com uma faixa inclinada onde correm as mesmas setas laranja que aparecem no pano
		vec3 axis = normalize(vec3(0.42, 0.86, 0.28));
		float lat = dot(n, axis);
		vec3 u = normalize(cross(axis, vec3(0.0, 0.0, 1.0)));
		float lon = atan(dot(n, cross(axis, u)), dot(n, u)) / 6.28318;
		float at = fract(lon * 5.0 + abs(lat) * 0.95 - TIME * 0.35);
		float inside = smoothstep(0.5, 0.47, abs(lat));
		float arrow = smoothstep(0.16, 0.2, at) * smoothstep(0.62, 0.58, at) * smoothstep(0.4, 0.37, abs(lat));
		float ring = smoothstep(0.05, 0.03, abs(abs(lat) - 0.52));
		vec3 orange = vec3(1.0, 0.5, 0.06);
		vec3 c = mix(vec3(0.34, 0.12, 0.5), vec3(0.09, 0.03, 0.14), inside);
		c = mix(c, vec3(1.0, 0.82, 0.5), ring);
		c = mix(c, orange, arrow);
		ALBEDO = c;
		ROUGHNESS = 0.14;
		SPECULAR = 0.7;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.05;
		EMISSION = orange * arrow * 0.55 + vec3(0.7, 0.4, 0.9) * fres * 0.4;
	} else if (kind == 3) {
		// Gelo: miolo azul fundo que parece transparente, borda branca de geada,
		// rachaduras em duas camadas (a de dentro anda com o olhar) e brilhinhos
		vec3 deep = vec3(0.05, 0.42, 0.8);
		vec3 pale = vec3(0.62, 0.88, 1.0);
		vec3 c = mix(pale, deep, pow(facing, 1.3) * 0.8);
		float crack = 1.0 - smoothstep(0.015, 0.06, cell_edge(n * 2.6));
		vec3 inner_p = n * 1.7 + VIEW * 0.35;
		float inner = 1.0 - smoothstep(0.02, 0.09, cell_edge(inner_p + 7.0));
		float frost = noise3(n * 11.0) * noise3(n * 23.0 + 3.0);
		c = mix(c, vec3(0.55, 0.8, 0.95), inner * 0.45 * facing);
		c = mix(c, vec3(0.96, 1.0, 1.0), clamp(crack * 0.7 + frost * 0.3 + fres * 0.4, 0.0, 1.0));
		ALBEDO = c;
		ROUGHNESS = 0.06;
		SPECULAR = 1.0;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.02;
		EMISSION = deep * (0.18 + 0.35 * (1.0 - facing)) + vec3(0.7, 0.9, 1.0) * (crack * 0.25 + twinkle(n, 12.0, TIME) * 2.2);
	} else if (kind == 4) {
		// Corda do pavio, trançada
		float a = atan(local_pos.z, local_pos.x);
		float twist = 0.5 + 0.5 * sin(a * 2.0 + local_pos.y * 900.0);
		ALBEDO = mix(vec3(0.42, 0.28, 0.14), vec3(0.78, 0.6, 0.36), twist);
		ROUGHNESS = 0.9;
	} else if (kind == 5) {
		// Faísca na ponta do pavio
		float flick = 0.75 + 0.25 * sin(TIME * 37.0) * sin(TIME * 23.0 + 1.3);
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = mix(vec3(1.0, 0.35, 0.05), vec3(1.0, 0.95, 0.6), facing) * 6.0 * flick;
	} else if (kind == 6) {
		// Tampa de metal onde o pavio entra
		ALBEDO = vec3(0.32, 0.33, 0.36);
		METALLIC = 0.6;
		ROUGHNESS = 0.35;
		EMISSION = vec3(0.6, 0.62, 0.7) * smoothstep(0.5, 0.95, world_n.y) * 0.25 + vec3(0.35, 0.42, 0.6) * fres * 0.3;
	} else if (kind == 11) {
		// Branca de chiclete (Bola Chiclete): rosa brilhante e grudenta, com bolhas
		float bub = smoothstep(0.08, 0.0, abs(cell_edge(n * 3.0) - 0.25));
		vec3 c = mix(vec3(0.95, 0.25, 0.6), vec3(1.0, 0.5, 0.75), noise3(n * 6.0));
		ALBEDO = mix(c, vec3(1.0, 0.8, 0.9), bub * 0.4);
		ROUGHNESS = 0.08;
		SPECULAR = 1.0;
		CLEARCOAT = 1.0;
		EMISSION = vec3(1.0, 0.4, 0.7) * fres * 0.6;
	} else if (kind == 12) {
		// Branca fantasma (Bola Fantasma): branco azulado que brilha, com carinha brava sempre
		// virada para quem olha (desenhada pela normal da tela, não gira com a bola)
		vec3 vn = normalize(NORMAL);
		vec2 q = vec2(abs(vn.x), vn.y);
		float eye = step(length((q - vec2(0.28, 0.12)) * vec2(1.0, 0.7)), 0.13);
		float brow = step(abs(q.y - 0.28 - (q.x - 0.28) * 0.6), 0.03) * step(abs(q.x - 0.28), 0.14);
		float mouth = step(length((vn.xy - vec2(0.0, -0.22)) * vec2(1.0, 1.6)), 0.12);
		float face = max(max(eye, brow), mouth) * step(0.3, vn.z);
		vec3 c = mix(vec3(0.86, 0.93, 1.0), vec3(0.1, 0.12, 0.25), face);
		ALBEDO = c;
		ROUGHNESS = 0.3;
		EMISSION = mix(vec3(0.35, 0.55, 1.0) * (0.35 + fres * 1.4), vec3(0.0), face);
	} else if (kind == 14) {
		// Labareda do Turbo: laranja, mais escura na borda
		float flick = 0.8 + 0.2 * sin(TIME * 31.0 + local_pos.x * 400.0);
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = mix(vec3(0.9, 0.18, 0.02), vec3(1.0, 0.55, 0.1), facing) * 1.8 * flick;
	} else if (kind == 13) {
		// Branca em brasa (Turbo): branco quente com a borda pegando fogo
		float flame = 0.5 + 0.5 * sin(TIME * 14.0 + n.y * 9.0 + n.x * 5.0);
		ALBEDO = vec3(1.0, 0.93, 0.8);
		ROUGHNESS = 0.15;
		CLEARCOAT = 1.0;
		EMISSION = mix(vec3(1.0, 0.35, 0.05), vec3(1.0, 0.75, 0.2), flame) * pow(1.0 - facing, 1.6) * 2.5;
	} else if (kind == 7) {
		// Gengiva da boca de demônio (Caçapa Gigante): carne vermelha molhada que pulsa
		float pulse = 0.5 + 0.5 * sin(TIME * 3.2);
		vec3 c = mix(owner_color * 0.4, owner_color, noise3(local_pos * 30.0));
		ALBEDO = c;
		ROUGHNESS = 0.2;
		SPECULAR = 0.8;
		EMISSION = owner_color * (0.3 + 0.45 * pulse) + mix(owner_color, vec3(1.0), 0.3) * fres * 0.4;
	} else if (kind == 10) {
		// Pedra do meteoro: rocha escura com rachaduras de lava acesas
		float lava = 1.0 - smoothstep(0.02, 0.12, cell_edge(n * 2.2));
		float heat = 0.6 + 0.4 * sin(TIME * 6.0 + n.x * 4.0);
		vec3 rock = mix(vec3(0.16, 0.1, 0.07), vec3(0.3, 0.2, 0.13), noise3(n * 8.0));
		ALBEDO = rock * (1.0 - lava);
		ROUGHNESS = 0.85;
		SPECULAR = 0.2;
		EMISSION = mix(vec3(1.0, 0.3, 0.02), vec3(1.0, 0.75, 0.2), lava) * lava * 3.5 * heat + vec3(1.0, 0.4, 0.1) * fres * 0.8;
	} else if (kind == 9) {
		// Garganta da boca: quase preta perto do buraco, vermelha na beira
		float out_r = clamp(length(local_pos.xz), 0.0, 1.0);
		vec3 c = mix(vec3(0.02, 0.0, 0.01), owner_color * 0.45, smoothstep(0.3, 0.9, out_r));
		ALBEDO = c;
		ROUGHNESS = 0.5;
		SPECULAR = 0.3;
		EMISSION = owner_color * 0.8 * smoothstep(0.5, 0.9, out_r) * (0.3 + 0.2 * sin(TIME * 3.2));
	} else if (kind == 8) {
		// Dente: marfim, mais amarelado na raiz
		float root = smoothstep(0.0, -0.13, local_pos.y);
		ALBEDO = mix(vec3(0.98, 0.95, 0.86), vec3(0.8, 0.68, 0.45), root);
		ROUGHNESS = 0.3;
		SPECULAR = 0.8;
		EMISSION = vec3(1.0, 0.85, 0.7) * fres * 0.25;
	} else {
		vec3 c = base_color.rgb;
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
		EMISSION = vec3(0.55, 0.45, 0.7) * fres * 0.35;
	}
}
