shader_type spatial;
uniform float ghost = 0.0; // 0 = normal, 1 = sumiu (só na cópia de ChibiCharacter.ghost_shader)
// Tacos: um shader só para todos os desenhos, para o site não ter de preparar outro.
// UV.x dá a volta no taco (0 a 1) e UV.y é a distância até a ponta, em metros.
// 0 liso, 1 madeira, 2 espiral, 3 losangos, 4 anéis, 5 fibra trançada, 6 luz que muda de cor,
// 7 madrepérola, 8 estrelas, 9 couro enrolado, 10 madeira gasta, 11 giz espalhado.

uniform vec3 color_a : source_color = vec3(0.9, 0.75, 0.5);
uniform vec3 color_b : source_color = vec3(0.7, 0.5, 0.3);
uniform int pattern = 0;
uniform float repeat_y = 20.0; // repetições por metro
uniform float repeat_x = 3.0; // repetições na volta
uniform float rough = 0.3;
uniform float metal = 0.0;
uniform float glow = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
float grain(vec2 p) {
	float a = p.x * 6.2832;
	vec2 c = vec2(cos(a), sin(a)); // sem emenda na volta
	return noise(vec2(c.x * 3.0 + c.y * 4.0 + 9.0, p.y * 5.0 + c.y)) * 0.6 + noise(vec2(c.x * 9.0 + c.y * 7.0 + 30.0, p.y * 14.0)) * 0.4;
}

void fragment() {
	vec2 p = vec2(UV.x * repeat_x, UV.y * repeat_y);
	vec2 cell = fract(p) - 0.5;
	float soft = max(fwidth(p.x) + fwidth(p.y), 0.001);
	float k = 0.0;
	float r = rough;
	vec3 light = vec3(0.0);
	vec3 col = color_a;
	if (pattern == 1 || pattern == 10) {
		k = smoothstep(0.3, 0.75, grain(UV));
		if (pattern == 10) {
			k = clamp(k + smoothstep(0.62, 0.72, noise(vec2(UV.x * 7.0, UV.y * 32.0))) * 0.7, 0.0, 1.0);
		}
	} else if (pattern == 2) {
		float s = abs(fract(p.x + p.y) - 0.5);
		k = smoothstep(0.25 - soft, 0.25 + soft, s);
	} else if (pattern == 3) {
		float d = abs(cell.x) + abs(cell.y);
		k = 1.0 - smoothstep(0.4 - soft, 0.4 + soft, d);
	} else if (pattern == 4) {
		k = 1.0 - smoothstep(0.12 - soft, 0.12 + soft, abs(cell.y));
	} else if (pattern == 5) {
		vec2 q = floor(p);
		float over = mod(q.x + q.y, 2.0);
		k = over > 0.5 ? 0.5 + 0.5 * cos(cell.x * 6.2832) : 0.35 + 0.35 * cos(cell.y * 6.2832);
	} else if (pattern == 6) {
		col = hue(UV.y * 1.3 - TIME * 0.18);
		light = col * glow * (0.7 + 0.3 * sin(UV.y * 60.0 - TIME * 4.0));
	} else if (pattern == 7) {
		float n = noise(vec2(cos(UV.x * 6.2832) * 2.0 + 5.0, UV.y * 26.0 + sin(UV.x * 6.2832) * 2.0));
		k = smoothstep(0.35, 0.65, abs(n - 0.5) * 2.0);
	} else if (pattern == 8) {
		// Estrela de cinco pontas em fileiras alternadas
		p.x += mod(floor(p.y), 2.0) * 0.5;
		vec2 c = fract(p) - 0.5;
		float a = atan(c.x, c.y);
		float seg = 6.2832 / 5.0;
		a = abs(mod(a + seg * 0.5, seg) - seg * 0.5) / (seg * 0.5);
		k = 1.0 - smoothstep(-soft, soft, length(c) - mix(0.4, 0.17, a));
	} else if (pattern == 9) {
		float s = abs(fract(p.x + p.y) - 0.5) * 2.0;
		k = smoothstep(0.72, 1.0, s);
	} else if (pattern == 11) {
		k = smoothstep(0.38, 0.62, noise(vec2(cos(UV.x * 6.2832) * 3.0 + 7.0, UV.y * 70.0 + sin(UV.x * 6.2832) * 3.0)));
		r = mix(rough, 0.95, k);
	}
	if (pattern != 6) {
		col = mix(color_a, color_b, k);
		light = col * glow;
	}
	ALBEDO = col;
	ROUGHNESS = r;
	METALLIC = metal;
	SPECULAR = 0.5;
	EMISSION = light;
	// GHOST: ChibiCharacter.ghost_shader troca esta linha por ALPHA = 1.0 - ghost na cópia que some
}
