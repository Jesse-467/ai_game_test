extends Control
## 松下石桌的一角。落子由玩家在原剧情中确认，此处只表现局面变化。
const Stones = preload("res://core/go_diagram.gd")

var _placing := false
var _elapsed := 0.0


func pose(dropped: bool) -> void:
	_placing = dropped
	_elapsed = 0
	queue_redraw()
	set_process(dropped)


func _process(delta: float) -> void:
	_elapsed = minf(1.2, _elapsed + delta)
	if _elapsed >= 1.2:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var scale_px := minf(size.x, size.y)
	var pitch := scale_px * 0.102
	var center := size * 0.5
	var first := center - Vector2.ONE * pitch * (Stones.SIZE - 1) * 0.5
	var board := Rect2(center - Vector2.ONE * scale_px * 0.48, Vector2.ONE * scale_px * 0.96)
	draw_rect(board.grow(4), Color("341f18"))
	draw_rect(board.grow(2), Color("8b5c36"))
	draw_rect(board, Color("d1a365"))
	draw_rect(board.grow(-5), Color("7c552f"), false, 1.0)
	for i in Stones.SIZE:
		var left := first + Vector2.DOWN * i * pitch
		var top := first + Vector2.RIGHT * i * pitch
		draw_line(left, left + Vector2.RIGHT * (Stones.SIZE - 1) * pitch, Color("624023"), 1.45)
		draw_line(top, top + Vector2.DOWN * (Stones.SIZE - 1) * pitch, Color("624023"), 1.45)
	for point in Stones.HOSHI:
		draw_circle(first + Vector2(point) * pitch, pitch * 0.083, Color("412b1c"))
	for point in Stones.DARK:
		_stone(first + Vector2(point) * pitch, pitch * 0.436, false)
	for point in Stones.LIGHT:
		_stone(first + Vector2(point) * pitch, pitch * 0.436, true)
	if _placing:
		var t := smoothstep(0.0, 0.26, _elapsed)
		var at := first + Vector2(Stones.LINK) * pitch
		_stone(at + Vector2.UP * (1 - t) * pitch * 0.78, pitch * lerpf(0.56, 0.436, t), false)
		if _elapsed > 0.26:
			var pulse := smoothstep(0.26, 1.2, _elapsed)
			draw_arc(at, pitch * (0.5 + pulse * 0.4), 0, TAU, 44, Color(1, 0.91, 0.48, 1.0 - pulse), 2.5)
			draw_circle(at, pitch * 0.13, Color("efc36c"))


func _stone(at: Vector2, radius: float, ivory: bool) -> void:
	draw_circle(at + Vector2(1, 2), radius + 1, Color("2918069c"))
	draw_circle(at, radius, Color("b9ada0") if ivory else Color("0e1217"))
	draw_circle(at - Vector2(0, 1.5), radius * 0.92, Color("efe8d2") if ivory else Color("1d2930"))
	draw_circle(at - Vector2(0.24, 0.29) * radius, radius * 0.52, Color("fff9e6") if ivory else Color("27353c"))
	draw_circle(at - Vector2(0.30, 0.41) * radius, radius * 0.12, Color("ffffffb9"))
