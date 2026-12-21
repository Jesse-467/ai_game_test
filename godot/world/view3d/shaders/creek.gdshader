shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform float opacity : hint_range(0.0, 1.0) = 0.89;
uniform vec3 deep : source_color = vec3(0.079, 0.242, 0.29);
uniform vec3 shallows : source_color = vec3(0.147, 0.406, 0.414);
uniform vec3 glint : source_color = vec3(0.66, 0.83, 0.78);

float grain(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * 0.0973);
	v += dot(v, v.zyx + 22.371);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec2 p = floor(UV * 68.0) / 34.0;
	float time = TIME * 0.89;
	vec2 here = fract(UV * 2.0);
	vec4 rim = vec4(here.x, 1.0 - here.x, here.y, 1.0 - here.y) + (vec4(1.0) - COLOR);
	float distance_to_rock = min(min(rim.x, rim.y), min(rim.z, rim.w));
	float edge = 1.0 - smoothstep(0.03, 0.59, distance_to_rock);
	float eddy = sin(p.x * 1.65 + p.y * 0.61 + time) * 0.4 + sin(p.y * 2.1 - time * 1.4) * 0.34;
	float swell = 0.48 + 0.18 * eddy + 0.38 * edge;
	float ripples = sin(p.y * 33.0 + eddy * 4.8 - time * 2.2) * 0.55
		+ sin(p.y * 13.0 - p.x * 7.2 + time) * 0.32 + sin(p.x * 7.1 + time) * 0.19;
	float foam = smoothstep(0.76, 0.87, ripples) * 0.58
		+ step(distance_to_rock, 0.043 + 0.082 * grain(p + floor(time * 3.0))) * 0.29;
	ALBEDO = mix(mix(deep, shallows, swell), glint, foam);
	ALPHA = min(1.0, opacity + foam * 0.10);
	ROUGHNESS = 0.44;
	SPECULAR = 0.19;
}
