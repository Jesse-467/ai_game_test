extends Control
## 随风摆动的小旗与三枚火纹，不承载方向指引或场内行走命令。
@export_enum("Wind", "Fire") var emblem := 0
var light := false
var _time := 0.0
var _burst := 0.0


func kindle(value: bool, animate: bool) -> void:
	if light != value and value and animate:
		_burst = 1.0
	light = value
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or (emblem == 1 and not light):
		return
	_time += delta
	_burst = maxf(0.0, _burst - delta)
	queue_redraw()


func _draw() -> void:
	var pivot := size * 0.5
	var unit := minf(size.x, size.y) / 32.0
	if emblem == 0:
		draw_set_transform(pivot, sin(_time * 4.0) * 0.10, Vector2.ONE * unit)
		var flag := PackedVector2Array([Vector2(10, 10), Vector2(-7, 3), Vector2(-4, -3),
			Vector2(-14, -12), Vector2(1, -8), Vector2(7, -12), Vector2(5, 1)])
		draw_colored_polygon(flag, Color("dc6034"))
		var pole := PackedVector2Array([Vector2(-12, -10), Vector2(11, 11)])
		draw_polyline(pole, Color("361f1c"), 4.0)
		draw_polyline(pole, Color("f8d988"), 2.0)
		draw_circle(Vector2(10, 10), 2.8, Color("ffda8b"))
		return
	var pulse := 0.98 + 0.06 * sin(_time * 8.0) if light else 1.0
	draw_set_transform(pivot, 0.0, Vector2(unit, unit * pulse))
	var flame := PackedVector2Array([Vector2(0, 12), Vector2(-7, 9), Vector2(-10, 3),
		Vector2(-8, -5), Vector2(-6, -2), Vector2(0, -13), Vector2(4, -8),
		Vector2(6, -3), Vector2(9, -6), Vector2(10, 3), Vector2(7, 9)])
	draw_colored_polygon(flame, Color("ed5c19") if light else Color("604638"))
	flame.append(flame[0])
	draw_polyline(flame, Color("ffcf5f") if light else Color("bc8c55"), 1.5)
	if light:
		draw_colored_polygon(PackedVector2Array([Vector2(0, -5), Vector2(5, 6),
			Vector2(0, 10), Vector2(-5, 6)]), Color("ffeba5"))
	for i in 6:
		if _burst <= 0:
			break
		var heading := Vector2.from_angle(-PI + float(i) * 0.54)
		draw_circle(heading * (10 + 21 * (1.0 - _burst)), _burst * 2, Color("ffdb7f"))
