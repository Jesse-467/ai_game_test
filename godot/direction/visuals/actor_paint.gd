extends RefCounted
## 仅绘制导演演员和足影。传入的屏幕落点已由 CameraRig3D 得出。
static func shadow(canvas: CanvasItem, point: Vector2, width: float) -> void:
	var radius := Vector2(width * 0.5, width * 0.14)
	canvas.draw_set_transform(point, 0.0, radius)
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(0.043, 0.063, 0.14, 0.267))
	canvas.draw_circle(Vector2.ZERO, 0.70, Color(0.086, 0.059, 0.094, 0.14))
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_image(canvas: CanvasItem, texture: Texture2D, rect: Rect2, flip: bool, tint: Color) -> void:
	if not flip:
		canvas.draw_texture_rect(texture, rect, false, tint)
		return
	canvas.draw_set_transform(rect.position + Vector2.RIGHT * rect.size.x, 0.0, Vector2(-1, 1))
	canvas.draw_texture_rect(texture, Rect2(Vector2.ZERO, rect.size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)
