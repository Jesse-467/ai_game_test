extends RefCounted
## 地面阵眼按等距地图的纵横比翻转至地表。战前演出与九宫格阵眼判定相互独立。

const Paint = preload("res://direction/visuals/pigment.gd")


static func render(c: Control, points: PackedVector2Array, hue: Color, p: float, zoom: float, style: String) -> void:
	var alpha := minf(1.0, (1 - p) * 4.5)
	var color := Color(hue, alpha)
	if points.size() > 1:
		var route := points.duplicate()
		if points.size() > 2:
			route.append(route[0])
		c.draw_polyline(route, Color(hue, alpha * 0.36), 6)
		c.draw_polyline(route, Color(hue, alpha * 0.92), 1.5)
	for i in range(points.size()):
		var center := points[i]
		var t := clampf((p - 0.037 * i) * 3.4, 0.0, 1.0)
		if t < 0.01:
			continue
		var radius := (39 + 7 * sin(PI * t)) * t * zoom
		c.draw_set_transform(center, 0, Vector2(1, 0.49))
		c.draw_circle(Vector2.ZERO, radius * 0.93, Color(hue, 0.13 * alpha))
		for ring in [0.48, 0.86, 1.0]:
			c.draw_arc(Vector2.ZERO, radius * ring, 0, TAU, 44, color, 2.4)
		for spoke in range(8):
			var direction := Vector2.from_angle(spoke * TAU / 8.0 + p * 1.5)
			var at := direction * radius
			c.draw_line(at * 0.50, at * 0.86, color, 1.5)
			Paint.speck(c, at, 4, color)
			if style == "pillars":
				c.draw_line(at * 0.7, (at * 0.7).rotated(PI * 0.75), color, 2)
		c.draw_set_transform(Vector2.ZERO)
		if style == "taiji":
			_taiji(c, center - Vector2(0, 33) * zoom, radius * 0.65, p * 5.0, color)
		if style == "pillars":
			var rise := zoom * minf(155.0, p * 430.0)
			for j in range(9):
				var base := center + Vector2((j - 4) * 8 * zoom, 0)
				c.draw_line(base, base - Vector2(0, rise * (0.86 + 0.13 * cos(j * 23 + p * 13))),
					Color(hue, (0.18 + 0.11 * sin(j * 7)) * alpha), 5 * zoom)
				Paint.speck(c, base - Vector2(0, fposmod(p * 242 + 13 * j, rise + 1)), 3, color)


static func _taiji(c: Control, center: Vector2, radius: float, rotation: float, color: Color) -> void:
	c.draw_set_transform(center, rotation)
	var shadow := Color(Paint.NIGHT, color.a)
	var left := Vector2.LEFT * radius * 0.5
	var right := -left
	c.draw_circle(Vector2.ZERO, radius, shadow)
	var curve := PackedVector2Array([Vector2.ZERO])
	for k in range(19):
		curve.append(Vector2.from_angle(k * PI / 18) * radius)
	c.draw_colored_polygon(curve, color)
	c.draw_circle(left, radius * 0.5, color)
	c.draw_circle(right, radius * 0.5, shadow)
	c.draw_circle(left, radius * 0.15, shadow)
	c.draw_circle(right, radius * 0.15, color)
	c.draw_arc(Vector2.ZERO, radius, 0, TAU, 36, color, 2.2)
	c.draw_set_transform(Vector2.ZERO)
