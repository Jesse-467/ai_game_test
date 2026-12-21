shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D botany : source_color, filter_nearest_mipmap, repeat_disable;
uniform float wind = 0.017;
varying float tone;

void vertex() {
	float phase = VERTEX.x * 1.9 + VERTEX.z * 0.72;
	float ripple = sin(2.22 * TIME + phase) + 0.31 * sin(3.9 * TIME - 2.1 * phase);
	float push = (0.037 * ripple + wind * (0.84 + 0.24 * ripple)) * COLOR.r * COLOR.r;
	VERTEX.x -= push;
	VERTEX.z -= push * 0.54;
	tone = 0.76 + COLOR.g * 0.28;
}

void fragment() {
	vec4 pixel = texture(botany, UV);
	if (pixel.a < 0.51) {
		discard;
	}
	ALBEDO = pixel.rgb * tone;
	EMISSION = pixel.rgb * (0.035 + 0.05 * COLOR.r);
	ROUGHNESS = 0.96;
}
