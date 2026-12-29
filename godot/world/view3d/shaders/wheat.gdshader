shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D botany : source_color, filter_nearest_mipmap, repeat_disable;
uniform float wind = 0.017;
uniform vec3 walker = vec3(0.0);
varying float tone;

void vertex() {
	float phase = VERTEX.x * 1.9 + VERTEX.z * 0.72;
	float ripple = sin(2.22 * TIME + phase) + 0.31 * sin(3.9 * TIME - 2.1 * phase);
	float push = (0.037 * ripple + wind * (0.84 + 0.24 * ripple)) * COLOR.r * COLOR.r;
	VERTEX.x -= push;
	VERTEX.z -= push * 0.54;
	// UV2 是整株草共用的根部坐标。下缘不动，靠近脚边的叶尖随距离自然伏下。
	vec2 away = UV2 - walker.xz;
	float pressure = (1.0 - smoothstep(0.26, 1.12, length(away))) * walker.y * COLOR.r;
	VERTEX.xz += away * (pressure * 0.71);
	VERTEX.y *= 1.0 - 0.47 * pressure;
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
