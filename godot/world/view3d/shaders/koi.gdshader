shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

// 体斑锁在原始鱼鳞上。实例分量分别为尾相、发力、转弯、花色，水下保持实体深度。
uniform vec3 pearl : source_color = vec3(1.0, 0.95, 0.81);
uniform vec3 vermilion : source_color = vec3(1.0, 0.245, 0.086);
uniform vec3 golden : source_color = vec3(1.0, 0.71, 0.125);
uniform vec3 ink : source_color = vec3(0.107, 0.168, 0.21);
varying vec3 pattern;
varying float coat;

void vertex() {
	pattern = VERTEX;
	coat = floor(INSTANCE_CUSTOM.w * 4.0);
	float u = clamp(0.46 - VERTEX.x, 0.0, 1.0);
	float phase = 2.0 * TAU * INSTANCE_CUSTOM.x;
	float effort = INSTANCE_CUSTOM.y;
	float turn = INSTANCE_CUSTOM.z * 2.0 - 1.0;
	float theta = phase - 5.15 * u;
	float muscle = 0.048 + 0.105 * effort;
	float amp = muscle * (0.035 + 0.965 * u * u * u);
	float bend = amp * sin(theta) + 0.084 * turn * u * u;
	float slope = 5.15 * amp * cos(theta) - 2.895 * muscle * u * u * sin(theta) - 0.168 * turn * u;
	VERTEX.z += bend;
	VERTEX.x += 0.98 * bend * bend;
	// 胸鳍只在外缘轻拍，连接鱼鳃的一端固定。
	float fin = smoothstep(0.105, 0.193, abs(pattern.z));
	VERTEX.y += sin(phase * 0.5 + sign(pattern.z) * 0.45) * fin * 0.023;
	NORMAL = normalize(vec3(NORMAL.x - NORMAL.z * slope, NORMAL.yz));
}

float fleck(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1137, 0.1171, 0.1073));
	v += dot(v, v.yzx + 29.74);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec2 tile = floor(pattern.xz * vec2(38.0, 63.0));
	vec2 spot = (tile + 0.5) / vec2(38.0, 63.0);
	float grain = fleck(tile);
	float u = 0.46 - spot.x;
	float v = spot.y;
	vec3 scales = pearl;
	if (coat < 0.5) {
		if (u < 0.18 + 0.37 * v || abs(u - 0.34 + v) < 0.069 || u > 0.65 + 0.43 * v) {
			scales = vermilion;
		}
	} else if (coat < 1.5) {
		scales = mix(golden, pearl, 0.24 * step(0.56, grain));
	} else if (coat < 2.5) {
		if (abs(u - 0.23 - v) < 0.062 || abs(u - 0.51 + v) < 0.075 || u > 0.68) {
			scales = ink;
		}
		if (length(vec2(u - 0.11, v)) < 0.085 || length(vec2(u - 0.37, v + 0.069)) < 0.076) {
			scales = vermilion;
		}
	} else if (u > 0.58 || length(vec2(u - 0.105, v)) < 0.057) {
		scales = vermilion;
	}
	if (UV.x > 0.5 && UV.x < 1.5) {
		scales = u > 0.71 && coat > 2.5 ? vermilion : mix(scales, pearl, 0.32);
	}
	if (UV.x > 1.5) { scales = coat > 2.5 ? vermilion : pearl; }
	if (UV.x > 2.5) { scales = ink; }
	if (UV.x > 3.5) { scales = pearl; }
	scales *= 0.83 + 0.17 * grain;
	ALBEDO = scales;
	EMISSION = scales * 0.23;
	ROUGHNESS = 0.72;
	SPECULAR = 0.28;
}
