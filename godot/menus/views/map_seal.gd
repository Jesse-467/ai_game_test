extends Button
## 行脚图共用两处热区。地名用原画的题签位置，圆点与驿马共用道路端点。
const Ink = preload("res://ui/ink.gd")
var _point := false


func locate(at: Vector2, point: bool, caption: String, state: String, tint: Color) -> void:
	_point = point
	var blank := StyleBoxEmpty.new()
	for key in ["normal", "pressed", "hover", "disabled", "focus"]:
		add_theme_stylebox_override(key, blank)
	if point:
		$Copy.hide()
		custom_minimum_size = Vector2(44, 44)
	else:
		var place: Label = $Copy/Place
		var pass_label: Label = $Copy/Pass
		place.text = caption
		place.add_theme_font_override("font", Ink.heading())
		place.add_theme_color_override("font_color", tint)
		pass_label.text = state
		pass_label.visible = not state.is_empty()
		pass_label.add_theme_color_override("font_color", tint)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	set_anchor(SIDE_LEFT, at.x, true)
	set_anchor(SIDE_RIGHT, at.x, true)
	set_anchor(SIDE_TOP, at.y, true)
	set_anchor(SIDE_BOTTOM, at.y, true)


func _has_point(point: Vector2) -> bool:
	if not _point:
		return Rect2(Vector2.ZERO, size).has_point(point)
	var radius := minf(size.x, size.y) * 0.5
	return point.distance_squared_to(size * 0.5) <= radius * radius
