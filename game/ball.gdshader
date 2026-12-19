shader_type spatial;
// Bola de sinuca simples: cor sólida, faixa (listradas) e um círculo branco.

uniform vec4 base_color : source_color = vec4(1.0);
uniform bool striped = false;
uniform bool show_dot = true;

varying vec3 local_dir;

void vertex() {
	local_dir = normalize(VERTEX);
}

void fragment() {
	vec3 c = base_color.rgb;
	vec3 n = normalize(local_dir);
	if (striped && abs(n.y) > 0.55) {
		c = vec3(0.96, 0.95, 0.9);
	}
	if (show_dot && abs(n.z) > 0.94) {
		c = vec3(0.96, 0.95, 0.9);
	}
	ALBEDO = c;
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
}
