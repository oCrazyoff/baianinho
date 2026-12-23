shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Mesa Torta: setas claras andando no pano para o lado que a mesa desce.

uniform vec2 area = vec2(2.0, 1.0);
uniform vec2 direction = vec2(1.0, 0.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * area;
	float along = dot(p, direction);
	float side = dot(p, vec2(-direction.y, direction.x));
	float lane = abs(fract(side / 0.26 + 0.5) - 0.5) * 0.26;
	float wave = fract((along + lane * 0.9) / 0.24 - TIME * 0.55);
	float mark = smoothstep(0.0, 0.06, wave) * smoothstep(0.3, 0.24, wave) * smoothstep(0.075, 0.065, lane);
	ALBEDO = vec3(1.0, 0.95, 0.75);
	ALPHA = mark * 0.22;
}
