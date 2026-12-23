shader_type spatial;
// Brilho da Barra de Poder em volta do taco: faixas de luz correndo até a ponta,
// mais fortes nas bordas da casca (parece energia em volta da haste).
render_mode unshaded, cull_back, blend_add, depth_draw_never, shadows_disabled;

uniform vec4 glow_color : source_color = vec4(0.3, 0.75, 1.0, 1.0);
uniform float strength = 1.0;
uniform float speed = 2.0;
uniform float tip_sign = -1.0;
uniform float half_length = 0.67;

varying float along;

void vertex() {
	// 0 no cabo, 1 na ponta
	along = clamp(0.5 + tip_sign * VERTEX.y / (2.0 * half_length), 0.0, 1.0);
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	float bands = 0.55 + 0.45 * sin(along * 26.0 - TIME * speed * 4.0);
	float fade = smoothstep(0.0, 0.25, along) * (0.6 + 0.4 * along);
	ALBEDO = glow_color.rgb * strength * (0.25 + rim) * bands * fade;
}
