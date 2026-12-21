shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform vec4 ink : source_color = vec4(0.82, 0.9, 1.0, 0.6);
uniform float slant = 0.16;
uniform float phase = 0.0;

float cloud_seed(vec2 p) {
	return fract(52.982 * fract(dot(p, vec2(0.06711, 0.005838)) + phase));
}

float vapour(vec2 p) {
	vec2 base = floor(p);
	vec2 k = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float below = mix(cloud_seed(base), cloud_seed(base + vec2(1.0, 0.0)), k.x);
	float above = mix(cloud_seed(base + vec2(0.0, 1.0)), cloud_seed(base + vec2(1.0)), k.x);
	return mix(below, above, k.y);
}

void fragment() {
	vec2 grid = (floor(UV * vec2(54.0, 62.0)) + 0.5) / vec2(54.0, 62.0);
	float height = 1.0 - grid.y;
	float flow = TIME * 0.91 + phase;
	float x = grid.x - 0.5 - height * height * slant;
	x += 0.059 * sin(height * 12.1 - flow * 2.8) * sqrt(height);
	float pockets = vapour(vec2(x * 15.0 - height * 2.0, height * 4.37 - flow));
	float wisp = vapour(vec2(x * 22.5, height * 9.16 - flow * 2.29));
	float band = 0.038 + 0.219 * height;
	float density = (1.0 - smoothstep(0.0, band, abs(x))) * (0.25 + 0.73 * pockets + 0.37 * wisp);
	float end = (1.0 - smoothstep(0.45, 1.0, height)) * smoothstep(0.0, 0.108, height);
	ALBEDO = ink.rgb * (0.75 + pockets * 0.45);
	ALPHA = clamp(floor(density * 9.0) / 9.0 * end, 0.0, 1.0) * ink.a;
}
