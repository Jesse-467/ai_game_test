extends RefCounted
## 斜切时先由刃线向外铺墨，跨过全屏遮罩后改从中间打开。底层只在完全遮住时换场。

const Paint = preload("res://direction/visuals/pigment.gd")
const TILT := -0.335
const FRINGE := 42.0
const COVER := 0.55
const REVEAL := 0.65


static func render(c: Control, t: float, color: Color, flash_strength: float) -> void:
	# 墨幕随视口同步扩展。旋转后半宽和半高取矩形在笔锋两轴上的投影。
	var half := c.size * 0.5
	var axis := Vector2.from_angle(TILT).abs()
	var span := half.dot(axis) + FRINGE
	var extent := half.dot(Vector2(axis.y, axis.x)) + FRINGE
	c.draw_set_transform(half, TILT)
	var closing := t < COVER
	var opening := t > REVEAL
	var factor := clampf(t / COVER, 0, 1) if closing else clampf((t - REVEAL) / (1.0 - REVEAL), 0, 1)
	var edge := extent * factor * factor
	if not closing and not opening:
		c.draw_rect(Rect2(-span, -extent, span * 2.0, extent * 2.0), Color("0b1319"))
	else:
		for side in [-1, 1]:
			var boundary: float = edge * side
			var base: float = 0.0 if closing else extent * side
			var low := minf(base, boundary)
			c.draw_rect(Rect2(-span, low, span * 2.0, absf(base - boundary) + 2), Color("0b1319"))
			var direction: float = side if closing else -side
			_bristles(c, boundary, direction, factor, color, span)
	# 保留遮幕与换场时序，减弱的只是斩屏亮线和电光。
	if t < 0.71 and flash_strength > 0.0:
		var width := span * clampf(t * 4, 0, 1)
		var alpha := clampf((0.71 - t) * 4.5, 0, 1) * flash_strength
		for i in range(5):
			var at := Vector2(0, i * 4 - 9)
			Paint.streak(c, at - Vector2(width, 0), at + Vector2(width, 0), 15 + 4 * i, Color(color, alpha * 0.2))
		Paint.streak(c, Vector2(-width, 0), Vector2(width, 0), 14, Color(color, alpha))
		Paint.streak(c, Vector2(-width, 1), Vector2(width, 1), 5, Color(Color.WHITE, alpha))
		if color == Paint.TONES.purple:
			_thunder(c, width, t, alpha)
		elif color == Paint.TONES.ember:
			_embers(c, width, t, alpha)
		Paint.star(c, Vector2(lerpf(-span, span, clampf(t * 2.1, 0, 1)), 0), 53, Color(Color.WHITE, alpha))
	c.draw_set_transform(Vector2.ZERO)


static func _thunder(c: Control, width: float, t: float, alpha: float) -> void:
	if width < 2:
		return
	var line := PackedVector2Array()
	for i in range(44):
		var x := lerpf(-width, width, i / 43.0)
		var y := sin(i * 112.7 + floorf(t * 22.0)) * (37 + i % 27)
		line.append(Vector2(x, y).round())
	c.draw_polyline(line, Color(Paint.TONES.purple, alpha * 0.6), 16)
	c.draw_polyline(line, Color(Paint.TONES.gold, alpha), 5)
	c.draw_polyline(line, Color(Color.WHITE, alpha), 1.5)


static func _embers(c: Control, width: float, t: float, alpha: float) -> void:
	for i in range(68):
		var x := lerpf(-width, width, i / 67.0)
		var rise := t * (73 + 385 * absf(sin(i * 777.0)))
		var at := Vector2(x + 36 * sin(t * 13.4 + i), -rise)
		Paint.streak(c, at, at + Vector2(3, i % 19 + 8), 3.2, Color(Paint.TONES.ember, alpha))
		Paint.speck(c, at, 2.4, Color(Paint.TONES.gold, alpha))


static func _bristles(c: Control, y: float, direction: float, t: float, tone: Color, span: float) -> void:
	for i in ceili(span / 16.0) + 2:
		var n := sin(i * 17.92 + 2.1)
		var h := absf(n) * 18 + 6
		var x := -span + i * 32.0 + (t - 0.5) * 200 * n
		var at := Vector2(x, y + h * direction * 0.48)
		var color := Color("0b1319") if i % 5 else tone.darkened(0.43)
		Paint.streak(c, at - Vector2(136, 0), at + Vector2(75, -3), h * 0.62, color)
		if i % 3 == 0:
			Paint.speck(c, at + Vector2(55, 26 * direction), h * 0.17, tone)
