extends Control
## 舆图、图例和名册共用符号。地标为菱，所遇为圆，色弱时也可按轮廓辨认。
const Ink = preload("res://ui/ink.gd")

@export var landmark := false:
	set(value):
		landmark = value
		queue_redraw()


func _draw() -> void:
	paint(self, size * 0.5, landmark, 6.0)


static func paint(surface: CanvasItem, center: Vector2, place: bool, radius: float) -> void:
	if place:
		_diamond(surface, center, radius + 2.5, Ink.BG)
		_diamond(surface, center, radius + 0.75, Ink.GOLD)
		if radius >= 5.0:
			_diamond(surface, center, radius * 0.48, Ink.DEEP)
		return
	surface.draw_circle(center, radius + 1.5, Ink.BG)
	surface.draw_circle(center, radius, Ink.BLUE)


static func _diamond(surface: CanvasItem, center: Vector2, distance: float, tint: Color) -> void:
	var dx := Vector2.RIGHT * distance
	var dy := Vector2.DOWN * distance
	surface.draw_colored_polygon(PackedVector2Array([center - dy, center + dx, center + dy, center - dx]), tint)
