shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform sampler2D ground_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D soil_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D path_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float margin = 0.4;
uniform bool mottled = false;

// 邻边类型已按地图格记录在顶点颜色中。装饰纹理不会改变实际可走边界。
float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1378, 0.1262, 0.0913));
	q += dot(q, q.yzx + 31.37);
	return fract((q.x + q.y) * q.z);
}

float soft_noise(vec2 p) {
	vec2 base = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(base), grain(base + vec2(1.0, 0.0)), f.x),
		mix(grain(base + vec2(0.0, 1.0)), grain(base + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0;
	vec2 pixel = floor(p * 32.0) / 32.0;
	vec2 coord = UV * 0.36;
	vec3 albedo = texture(ground_tex, coord).rgb;
	if (mottled) {
		vec2 worn = coord + vec2(soft_noise(pixel * 1.37), soft_noise(pixel * 1.19)) * 0.05;
		float moss = smoothstep(0.43, 0.97, soft_noise(pixel * 1.32) + grain(pixel) * 0.28);
		albedo = mix(texture(ground_tex, worn).rgb * vec3(0.73, 0.92, 0.96),
			texture(grass_tex, coord).rgb * vec3(0.64, 0.76, 0.81), moss * 0.49);
	}
	vec4 cells = floor(COLOR * 4.0 + 0.5);
	if (dot(cells, vec4(1.0)) > 0.0) {
		vec2 inside = fract(p);
		vec4 edge = vec4(inside.x, 1.0 - inside.x, inside.y, 1.0 - inside.y);
		edge += vec4(2.0) * (vec4(1.0) - step(vec4(0.5), cells));
		float nearest = min(min(edge.x, edge.y), min(edge.z, edge.w));
		float adjacent = nearest == edge.x ? cells.x :
			(nearest == edge.y ? cells.y : (nearest == edge.z ? cells.z : cells.w));
		float rim = (0.14 + soft_noise(pixel * 2.4) * 0.8 + grain(pixel) * 0.31) * margin;
		float weight = 1.0 - smoothstep(rim * 0.52, rim + 0.08, nearest);
		vec3 other = texture(grass_tex, coord).rgb;
		if (adjacent == 2.0) {
			other = texture(snow_tex, coord).rgb;
		} else if (adjacent == 3.0) {
			other = texture(soil_tex, coord).rgb;
		} else if (adjacent == 4.0) {
			other = texture(path_tex, coord).rgb;
		}
		albedo = mix(albedo, other, weight);
	}
	float patch = soft_noise(pixel * 0.41);
	ALBEDO = albedo * mix(0.86, 1.02, patch);
	ROUGHNESS = 0.93;
}
