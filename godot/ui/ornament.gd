extends Control
## Stepped corner keys and a double rule drawn in the same grid as the art.

@export var ink := Color("d7ab69")
@export var margin := 4


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var inner := Rect2(Vector2.ZERO, size).grow(-margin)
	draw_rect(inner, Color(ink, 0.54), false, 1)
	for axis: Vector2 in [Vector2.ONE, Vector2(-1, 1), -Vector2.ONE, Vector2(1, -1)]:
		var at := size * (Vector2.ONE - axis) / 2.0 + axis * margin
		var steps := [Vector2(2, 21), Vector2(2, 9), Vector2(14, 9),
				Vector2(14, 14), Vector2(9, 14), Vector2(9, 2), Vector2(21, 2)]
		for i in range(1, steps.size()):
			draw_line(at + steps[i - 1] * axis, at + steps[i] * axis, ink, 2.0)
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(5, 5)), ink)


static func attach(parent: Control) -> Control:
	var frame := new()
	parent.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return frame
