shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform float phase = 0.0;
uniform float wind = 0.0;

float grain(vec2 cell) {
	vec3 s = fract(cell.xyy * vec3(0.113, 0.125, 0.092));
	s += dot(s, s.zxy + 18.71);
	return fract((s.z + s.y) * s.x);
}

float noise_field(vec2 p) {
	vec2 cell = floor(p);
	vec2 a = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(cell), grain(cell + vec2(1, 0)), a.x),
		mix(grain(cell + vec2(0, 1)), grain(cell + vec2(1, 1)), a.x), a.y);
}

void fragment() {
	vec2 p = (floor(UV * vec2(40.0, 56.0)) + 0.5) / vec2(40.0, 56.0);
	float age = TIME * 2.6 + phase;
	float h = 1.0 - p.y;
	float x = p.x - 0.5 + wind * h * h;
	x += sin(10.1 * h - age * 1.7) * h * 0.06;
	float n = noise_field(vec2(x * 9.0, h * 4.0 - age));
	n += noise_field(vec2(x * 20.0, h * 10.0 - age * 2.1)) * 0.34;
	float density = 0.89 - abs(x) * 2.52 - h * 1.23 + (n - 0.53) * 0.69;
	float glow = max(0.0, 1.0 - length(vec2(x * 2.0, (h - 0.17) * 1.5)));
	float core = smoothstep(0.12, 0.29, density);
	vec3 color = mix(vec3(0.94, 0.22, 0.016), vec3(1.0, 0.51, 0.042), core);
	color = mix(color, vec3(1.0, 0.92, 0.43), smoothstep(0.29, 0.52, density));
	color = mix(color, vec3(1.0, 0.99, 0.85), smoothstep(0.68, 0.76, density));
	float sparks = step(0.985, grain(floor(vec2(x * 28.0, h * 34.0 - age * 7.2)))) *
		smoothstep(0.13, 0.4, h) * step(abs(x), 0.35);
	float alpha = max(sparks, max(smoothstep(-0.02, 0.08, density), glow * glow * 0.55));
	ALBEDO = mix(color, vec3(1.0, 0.74, 0.18), sparks);
	ALPHA = alpha * smoothstep(0.0, 0.04, h) * (1.0 - smoothstep(0.89, 1.0, h));
}
