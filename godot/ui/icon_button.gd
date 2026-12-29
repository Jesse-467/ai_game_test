@tool
extends TextureButton
## 只绘制透明贴图和两道缺口金线，不铺按钮底色。点击范围与圆形外沿一致。
const Atlases = preload("res://art/atlases.gd")
@export_range(0, 15) var seal_index := 0:
	set(value):
		seal_index = value
		if Engine.is_editor_hint() and is_inside_tree():
			glyph = Atlases.new().tile("sigils", value)
var glyph: Texture2D:
	set(value):
		glyph = value
		queue_redraw()
var fold := 0:
	set(value):
		fold = value
		queue_redraw()
var unread := false:
	set(value):
		if unread != value:
			unread = value
			queue_redraw()


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _ready() -> void:
	if Engine.is_editor_hint():
		glyph = Atlases.new().tile("sigils", seal_index)


func _has_point(at: Vector2) -> bool:
	return at.distance_squared_to(size * 0.5) <= pow(size.x * 0.5, 2)


func _draw() -> void:
	if not glyph:
		return
	var hot := is_hovered()
	var radius := size.x * 0.47
	var center := size * 0.5
	var highlight := Color("ffedac") if hot else Color("ffe4a2d4")
	var edge := Color("211614cc")
	for i in 2:
		var start := PI * i + 0.11
		draw_arc(center + Vector2(0, 1), radius, start, start + PI - 0.22, 38, edge, 3.0, true)
		draw_arc(center, radius, start, start + PI - 0.22, 38, highlight, 1.5, true)
	var extent := size * (0.69 if is_pressed() else (0.83 if hot else 0.76))
	var icon := Rect2(center - extent * 0.5, extent)
	draw_texture_rect(glyph, Rect2(icon.position + Vector2(0, 2), extent), false, Color("211613a0"))
	draw_texture_rect(glyph, icon, false, Color(1.13, 1.12, 1.10) if hot else Color.WHITE)
	if unread:
		# 任务收起时，新消息只在笔端留下一点朱砂。
		var dot := center + Vector2(1, -1).normalized() * radius
		draw_circle(dot, 6.5, edge)
		draw_circle(dot, 5.0, Color("ffdd87"))
		draw_circle(dot, 3.5, Color("ca482b"))
	if fold != 0:
		var p := Vector2(center.x, size.y + 4.0)
		var mark := PackedVector2Array([p - Vector2(7, 0), p + Vector2(0, 5 * fold), p + Vector2(7, 0)])
		draw_polyline(mark, edge, 4.5, true)
		draw_polyline(mark, highlight, 2.0, true)
