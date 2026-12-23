shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Anel de tracinhos girando no pano, embaixo de cada bola especial.

uniform vec4 color : source_color = vec4(1.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float d = length(p);
	float ring = smoothstep(0.66, 0.72, d) * smoothstep(0.92, 0.86, d);
	float dash = smoothstep(0.25, 0.35, abs(fract(atan(p.y, p.x) / TAU * 6.0 + TIME * 0.35) - 0.5) * 2.0);
	float glow = smoothstep(1.0, 0.35, d) * 0.35;
	ALBEDO = color.rgb;
	ALPHA = (ring * dash + glow) * (0.8 + 0.2 * sin(TIME * 4.0));
}
