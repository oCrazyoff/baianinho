shader_type spatial;
render_mode unshaded;
// Janela com pôr do sol e a silhueta da cidade (como na arte de referência).

uniform float seed = 1.0;

float hash(float x) { return fract(sin(x * 91.3458 + seed * 17.0) * 47453.5453); }

void fragment() {
	vec2 uv = UV;
	float y = 1.0 - uv.y;
	vec3 top = vec3(0.32, 0.18, 0.55);
	vec3 mid = vec3(0.98, 0.45, 0.42);
	vec3 low = vec3(1.0, 0.78, 0.42);
	vec3 sky = mix(low, mid, smoothstep(0.15, 0.5, y));
	sky = mix(sky, top, smoothstep(0.5, 1.0, y));
	// Sol baixo
	float sun = smoothstep(0.16, 0.13, length((uv - vec2(0.35 + seed * 0.1, 0.72)) * vec2(1.0, 1.3)));
	sky = mix(sky, vec3(1.0, 0.92, 0.65), sun);
	// Prédios
	float bx = floor(uv.x * 9.0);
	float bh = 0.12 + hash(bx) * 0.3;
	float building = step(y, bh);
	vec3 col = mix(sky, vec3(0.16, 0.08, 0.22), building);
	// Janelinhas acesas nos prédios
	vec2 w = fract(vec2(uv.x * 36.0, y * 40.0));
	float lit = step(0.55, hash(floor(uv.x * 36.0) * 7.1 + floor(y * 40.0) * 3.3));
	col = mix(col, vec3(1.0, 0.8, 0.4), building * lit * step(0.35, w.x) * step(w.x, 0.75) * step(0.3, w.y) * step(w.y, 0.7) * step(y, bh - 0.02));
	ALBEDO = col * 1.15;
}
