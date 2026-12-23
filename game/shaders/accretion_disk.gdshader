shader_type spatial;
// Disco de acreção do Campeão do Vazio: anel de luz quente que gira, mais claro por dentro.
render_mode unshaded, cull_disabled, blend_add;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float r = length(obj_pos.xz);
	float t = clamp((r - 0.2) / 0.22, 0.0, 1.0);
	float ang = atan(obj_pos.z, obj_pos.x);
	float streak = 0.65 + 0.35 * sin(ang * 7.0 - TIME * 4.0 + r * 30.0);
	vec3 hot = mix(vec3(1.0, 0.95, 0.8), vec3(1.0, 0.45, 0.1), t);
	vec3 col = mix(hot, vec3(0.5, 0.15, 0.6), smoothstep(0.6, 1.0, t));
	ALBEDO = col * streak * (1.6 - t) * 1.5;
	ALPHA = 1.0;
}
