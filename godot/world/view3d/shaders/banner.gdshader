shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D brocade : source_color, filter_nearest_mipmap, repeat_disable;
uniform float phase = 0.0;

void vertex() {
	float edge = UV.x;
	float wave = TIME * 3.55 - edge * 5.8 + phase;
	VERTEX.z += edge * (0.18 * sin(wave) + 0.052 * cos(wave * 1.84 + UV.y));
	VERTEX.y += edge * (0.049 * sin(wave + UV.y) - 0.075 * edge);
}

void fragment() {
	ALBEDO = texture(brocade, UV).rgb * (0.94 + 0.06 * cos(UV.x * 21.0));
	ROUGHNESS = 0.9;
}
