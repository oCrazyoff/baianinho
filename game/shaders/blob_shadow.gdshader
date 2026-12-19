shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Sombra redondinha embaixo das bolas e dos personagens (encosta no chão).

uniform float strength = 0.55;

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = strength * smoothstep(1.0, 0.15, d);
}
