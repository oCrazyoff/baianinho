shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Chuva fina: cada risco cai sozinho, em laço, sem conta nenhuma no processador.

uniform vec4 tint : source_color = vec4(0.62, 0.74, 1.0, 1.0);
uniform float height = 7.0;
uniform float strength = 0.45;

varying float along;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float fall = fract(seed + TIME * (1.1 + 0.4 * INSTANCE_CUSTOM.y));
	// O risco sempre encara a câmera, girando só em pé
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 to = normalize(CAMERA_POSITION_WORLD.xz - root.xz + vec2(0.0001));
	float w = VERTEX.x;
	VERTEX = vec3(to.y * w, VERTEX.y - fall * height, -to.x * w);
	along = UV.y;
}

void fragment() {
	ALBEDO = tint.rgb * strength * (1.0 - along) * along * 4.0;
}
