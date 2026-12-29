shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

// 扇面端点共用侦测多边形。沿当前三角形的外沿与扇面两侧描一线暖金，不向外扩张。
void fragment() {
	float border = min(1.0 - UV.y, min(UV.x, UV.y - UV.x));
	float pixel = max(fwidth(border), 0.0001);
	float rim = 1.0 - smoothstep(0.65 * pixel, 2.4 * pixel, border);
	float center = 1.0 - UV.y;
	ALBEDO = mix(vec3(1.0, 0.42, 0.058), vec3(1.0, 0.82, 0.36), rim);
	ALPHA = mix(0.16 + 0.23 * center, 0.78, rim);
}
