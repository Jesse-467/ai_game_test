extends Control
## 透过圆窗查看脚下已知地形，地名独立于底图。
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY


func _draw() -> void:
	draw_circle(size * 0.5, size.x * 0.5 - 1.0, Color.WHITE, true, -1.0, true)
