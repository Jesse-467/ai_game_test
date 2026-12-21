shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D textile : source_color, filter_nearest, repeat_disable;
uniform float phase;
uniform int fabric;
uniform float offset;
varying float shade;

// Wind travels away from the shoulder. Bias-cut fabric responds faster at
// the free edge. Depth and transverse folds change the light as it billows.
void vertex() {
	vec2 p = UV * vec2(1672.0, 941.0);
	float t = phase * TAU;
	float wave = 0.0;
	float tension = 0.0;
	shade = 1.0;
	if (fabric == 1) {
		float hem = smoothstep(485.0, 729.0, p.y);
		float side = (1.0 - smoothstep(1042.0, 1290.0, p.x));
		tension = clamp(side * 0.85 + hem * 0.47, 0.0, 1.0);
		float lag = (1310.0 - p.x) * 0.012 + (p.y - 460.0) * 0.011;
		float fold = (p.x + p.y * 0.63) * 0.051;
		float swell = sin(t - lag) + 0.32 * sin(2.0*t - lag * 1.5);
		wave = sin(fold + 0.8 * swell);
		VERTEX.y += tension * (15.0*swell + wave * (3.7 + 2.0*swell));
		VERTEX.x += tension * (6.7*cos(t - lag) - 4.3*swell - 2.0*wave);
		VERTEX.z += tension * (15.0*wave + 12.0*swell);
		shade += 0.16*tension * cos(fold + 0.8*swell) + 0.07*tension*swell;
	} else if (fabric == 2 || fabric == 3) {
		float length_scale = fabric == 2 ? 310.0 : 66.0;
		float x = max(0.0, (1304.0 - p.x) / length_scale);
		tension = smoothstep(0.015, 0.91, x);
		float flow = t - x * 6.2 + offset;
		float twist = sin(flow * 1.9 + t * 0.1 + offset);
		float drift = sin(flow) + 0.26 * twist + 0.19*sin(t - x*2.4);
		float lift = fabric == 2 ? 28.0 : 7.7;
		VERTEX.z += lift*tension * (0.78*cos(flow) + 0.13*sin(flow * 2.0));
		VERTEX.y += lift*tension * drift;
		VERTEX.x += lift*tension * (0.18*cos(flow) + 0.13*twist);
		shade += tension * (0.12*cos(flow) + 0.09*twist);
	}
}

void fragment() {
	vec3 color = texture(textile, UV).rgb;
	ALBEDO = color * shade;
}
