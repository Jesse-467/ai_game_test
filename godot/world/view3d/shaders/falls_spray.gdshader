shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

varying float fade;

void vertex() {
	float p = fract(TIME * (1.25 + INSTANCE_CUSTOM.y * 0.94) + INSTANCE_CUSTOM.x);
	float grain = (0.032 + INSTANCE_CUSTOM.w * 0.055) * (1.0 - 0.63 * p);
	VERTEX *= vec3(grain, grain * 0.58, grain);
	VERTEX.y += 4.0 * p * (1.0 - p) * (0.18 + 0.55 * INSTANCE_CUSTOM.z);
	VERTEX.z += p * (0.299 + INSTANCE_CUSTOM.w * 0.667);
	VERTEX.x += p * (INSTANCE_CUSTOM.y - 0.5) * 0.46;
	fade = 0.89 - 0.66 * p * p;
}

void fragment() {
	ALBEDO = vec3(0.733, 0.917, 0.983);
	ALPHA = fade;
}
