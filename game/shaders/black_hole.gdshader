shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Buraco Negro: disco preto com braços roxos girando para dentro.

// Raio do buraco de verdade, como fração do desenho.
uniform float hole = 0.5;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float d = length(p);
	float swirl = 0.5 + 0.5 * sin(atan(p.y, p.x) * 3.0 + log(max(d, 0.02)) * 7.0 + TIME * 5.0);
	float outside = smoothstep(hole - 0.03, hole + 0.02, d);
	float rim = smoothstep(0.09, 0.0, abs(d - hole));
	vec3 arms = mix(vec3(0.25, 0.05, 0.6), vec3(0.75, 0.45, 1.0), swirl);
	ALBEDO = mix(vec3(0.0), arms, outside) + vec3(0.7, 0.4, 1.0) * rim;
	ALPHA = mix(1.0, smoothstep(1.0, hole, d) * (0.35 + 0.65 * swirl), outside);
}
