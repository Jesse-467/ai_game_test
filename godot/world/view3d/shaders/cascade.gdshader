shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec3 river : source_color = vec3(0.15, 0.47, 0.53);
uniform vec3 whitewater : source_color = vec3(0.86, 0.98, 0.98);
uniform float span = 5.0;
uniform float clearance = 0.0;
uniform float passage = 0.5;

float speck(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.13, 0.19, 0.17));
	a += dot(a, a.zxy + 23.46);
	return fract((a.x + a.z) * a.y);
}

void fragment() {
	vec2 cell = vec2(span * 25.0, 84.0);
	vec2 uv = (floor(UV * cell) + 0.5) / cell;
	float stream = floor(uv.x * span * 8.0);
	float glint = speck(vec2(stream, 3.1));
	float speed = 0.56 + glint * 0.37;
	float depth = uv.y + (1.0 - uv.y) * uv.y * 0.36;
	float lengthwise = depth - TIME * speed;
	float ripple = sin(uv.x * 28.3 + 0.61 * sin(TIME * 2.0) + lengthwise * 6.3);
	float detail = speck(vec2(floor(uv.x * cell.x), floor(lengthwise * 7.0)));
	float slip = 0.43 + 0.23 * ripple + 0.23 * glint + 0.13 * detail;
	float streak = step(0.74, slip) + 0.25 * step(0.85, detail);
	float froth = smoothstep(0.76, 1.0, uv.y + 0.14 * speck(floor(uv * cell) + floor(TIME * 15.0)));
	float lip = 1.0 - smoothstep(0.0, 0.15, uv.y);
	float brightness = clamp(0.12 + slip * 0.52 + streak * 0.21 + froth * 0.52 + lip * 0.42, 0.0, 1.0);
	float edge = min(uv.x, 1.0 - uv.x);
	float cover = smoothstep(0.0, 0.031, edge + (glint - 0.5) * 0.022);
	ALBEDO = mix(river, whitewater, floor(brightness * 7.0) / 7.0);
	float distance_to_hero = abs(uv.x - passage) * span;
	float gap = clearance * (1.0 - smoothstep(0.37, 1.07, distance_to_hero));
	ALPHA = (1.0 - 0.69 * gap) * clamp(0.38 + 0.45 * slip + 0.1 * streak + 0.21 * froth, 0.38, 0.96) * cover;
}
