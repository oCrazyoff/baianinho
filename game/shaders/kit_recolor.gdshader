shader_type spatial;
uniform float ghost = 0.0; // 0 = normal, 1 = sumiu (só na cópia de ChibiCharacter.ghost_shader)
// Roupa pintada: a textura da Kenney, mas a faixa da camisa (marcada triângulo a triângulo
// em COLOR.r = 1) e os pixels do tom da calça (pernas, COLOR.g = 1) trocam de cor,
// mantendo o claro/escuro pintado. Os tons são comparados em sRGB (textura crua).
// COLOR.b escurece o triângulo (pele e cabelo mais escuros que a paleta).
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform sampler2D raw_tex : filter_nearest;
uniform vec3 shirt_from = vec3(-1.0);
uniform vec3 shirt_to = vec3(1.0);
uniform vec3 legs_from = vec3(-1.0);
uniform vec3 legs_to = vec3(1.0);
// Regiões com cor própria (COLOR.a, CharacterKit.REGION_*): 0,25 olhos, 0,5 boca, 0,75 tênis, 0,9 solado.
// O brilho de cada pixel fica; o branco do olho e o dente ficam brancos.
uniform vec3 eyes_to = vec3(-1.0);
uniform vec3 mouth_to = vec3(-1.0);
uniform vec3 shoes_from = vec3(-1.0);
uniform vec3 shoes_to = vec3(1.0);

varying vec3 region;
varying float own;

void vertex() {
	region = COLOR.rgb;
	own = COLOR.a;
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

bool same_tone(vec3 a, vec3 b) {
	vec3 ha = rgb2hsv(a);
	vec3 hb = rgb2hsv(b);
	if (ha.y < 0.15 || hb.y < 0.15) {
		return ha.y < 0.15 && hb.y < 0.15 && abs(ha.z - hb.z) < 0.25;
	}
	float dh = abs(ha.x - hb.x);
	dh = min(dh, 1.0 - dh);
	return dh < 0.05 && abs(ha.y - hb.y) < 0.2 && abs(ha.z - hb.z) < 0.3;
}

vec3 to_linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) / vec3(1.055), vec3(2.4)), c / vec3(12.92), lessThan(c, vec3(0.04045)));
}

void fragment() {
	vec3 raw = texture(raw_tex, UV).rgb;
	vec3 base = texture(albedo_tex, UV).rgb;
	vec3 hsv = rgb2hsv(raw);
	bool white = hsv.y < 0.2 && hsv.z > 0.75;
	if (own < 0.37 && eyes_to.x >= 0.0) {
		if (!white) {
			base = to_linear(clamp(eyes_to * (0.8 + 0.4 * hsv.z), 0.0, 1.0));
		}
	} else if (own < 0.62 && mouth_to.x >= 0.0) {
		if (!white) {
			base = to_linear(clamp(mouth_to * (0.8 + 0.4 * hsv.z), 0.0, 1.0));
		}
	} else if (own < 0.87 && shoes_from.x >= 0.0) {
		base = to_linear(clamp(shoes_to * hsv.z / max(rgb2hsv(shoes_from).z, 0.05), 0.0, 1.0));
	} else if (own < 0.95 && shoes_from.x >= 0.0) {
		base = to_linear(vec3(0.94, 0.93, 0.9)); // solado branco (pedido do dono)
	} else
	if (region.r > 0.5 && shirt_from.x >= 0.0) {
		base = to_linear(clamp(shirt_to * rgb2hsv(raw).z / max(rgb2hsv(shirt_from).z, 0.05), 0.0, 1.0));
	} else if (region.g > 0.5 && legs_from.x >= 0.0 && same_tone(raw, legs_from)) {
		base = to_linear(clamp(legs_to * rgb2hsv(raw).z / max(rgb2hsv(legs_from).z, 0.05), 0.0, 1.0));
	}
	ALBEDO = base * to_linear(vec3(region.b));
	ROUGHNESS = 1.0;
	SPECULAR = 0.3;
	// GHOST: ChibiCharacter.ghost_shader troca esta linha por ALPHA = 1.0 - ghost na cópia que some
}
