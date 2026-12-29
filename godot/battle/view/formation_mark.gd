extends RefCounted
## 阵图只勾连实际阵眼。朝向和人物站位一致，不展示空位模板。

const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")


static func draw(canvas: Control, form: Dictionary, center: Vector2, stride: float,
		bright := false, occupied: Array[bool] = []) -> void:
	var points := PackedVector2Array()
	var average := Vector2.ZERO
	for slot in form.slots:
		var offset := Vector2(1 - slot.col, slot.row - 1) * stride
		points.append(offset)
		average += offset
	if points.is_empty():
		return
	average /= points.size()
	for i in range(points.size()):
		points[i] = (center + points[i] - average).round()
	var stroke := Ink.GOLD if bright else Color("dbbd84")
	if form.id in ["qixing_kill", "bamen"]:
		# 两种五人阵有共同中枢。按中枢向外勾连，让斜向七星与正向八门一眼可辨。
		var hub := center.round()
		for pt in points:
			if pt != hub:
				canvas.draw_line(hub, pt, Color(stroke, 0.78), 1.5)
	elif points.size() > 1:
		var path := points.duplicate()
		if form.id in ["heyi", "fengshi"]:
			path.append(path[0])
		canvas.draw_polyline(path, Color(stroke, 0.78), 1.5)
	for index in points.size():
		var pt := points[index]
		var tracked := index < occupied.size()
		var filled := tracked and occupied[index]
		var tone := Ink.JADE if filled else stroke
		canvas.draw_circle(pt, 4.9, Color(tone, 0.18))
		Paint.diamond(canvas, pt, 3.8, tone)
		if tracked and not filled:
			Paint.diamond(canvas, pt, 2.5, Color("142425"))
		else:
			Paint.diamond(canvas, pt, 1.35, Color("fff0c6"))
