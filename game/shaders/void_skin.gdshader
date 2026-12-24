shader_type spatial;
uniform float ghost = 0.0; // 0 = normal, 1 = sumiu (só na cópia de ChibiCharacter.ghost_shader)
// Skin do Vazio: corpo quase preto com estrelinhas e uma borda que brilha (fresnel).
render_mode cull_back;

uniform vec4 rim_color : source_color = vec4(0.6, 0.35, 1.0, 1.0);
uniform float rim_power = 2.5;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	vec3 cell = floor(obj_pos * 110.0 + vec3(0.0, TIME * 0.6, 0.0));
	float star = step(0.992, hash(cell)) * (0.5 + 0.5 * sin(TIME * 3.0 + hash(cell + 1.0) * 6.28));
	ALBEDO = vec3(0.01, 0.0, 0.02);
	ROUGHNESS = 0.4;
	EMISSION = rim_color.rgb * fres * 2.0 + vec3(0.8, 0.8, 1.0) * star * 0.8;
	// GHOST: ChibiCharacter.ghost_shader troca esta linha por ALPHA = 1.0 - ghost na cópia que some
}
