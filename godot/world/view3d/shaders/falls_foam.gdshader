shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

float pore(vec2 grid) {
	vec3 q = fract(vec3(grid.xyx) * vec3(0.138, 0.129, 0.112));
	q += dot(q, q.zyx + 15.175);
	return fract((q.x + q.z) * q.y);
}

void fragment() {
	vec2 p = floor(UV * vec2(192.0, 73.0)) / vec2(192.0, 73.0);
	float t = TIME * 1.97;
	float current = p.y - 0.36 + sin(p.x * 31.2 + t) * 0.069 + sin(p.x * 56.1 - t) * 0.027;
	float edge = length(vec2((p.x - 0.5) * 2.01, current * 1.52));
	float ripple = sin(p.x * 19.3 - t) * 0.73 + cos(p.x * 57.8 + t * 0.42) * 0.36;
	float cell = pore(floor(vec2(p.x * 83.0 + ripple, p.y * 64.0 - t * 4.0)));
	float lace = cos(55.0 * current - t * 2.8 + 2.37 * ripple);
	float pattern = 0.48 + 0.123 * lace + 0.27 * cell + 0.09 * sin(p.x * 28.4 + ripple);
	float brush = floor(clamp(pattern + 0.28 - edge * 0.48, 0.0, 1.0) * 6.0) / 6.0;
	ALBEDO = mix(vec3(0.066, 0.52, 0.59), vec3(0.87, 0.98, 1.0), brush);
	ALPHA = (1.0 - smoothstep(0.52, 1.0, edge)) * (0.16 + 0.68 * brush) * smoothstep(0.0, 0.21, p.y);
}
