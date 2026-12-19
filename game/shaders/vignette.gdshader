shader_type canvas_item;
// Escurece de leve as bordas da tela (deixa o olhar na mesa).

uniform float strength = 0.45;
uniform vec4 tint : source_color = vec4(0.08, 0.02, 0.12, 1.0);

void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.25, 1.0);
	float v = smoothstep(0.35, 0.85, length(d));
	COLOR = vec4(tint.rgb, v * strength);
}
