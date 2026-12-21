extends RefCounted
## 出招区共用的铜框与印纹。只绘制，输入仍由原生按钮接收。

const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const COPPER := Color("b58d56")
const BRONZE := Color("725535")
const SHADE := Color("081318bf")
const BASE := Color("0c202bca")


static func button(node: Button) -> void:
	node.focus_mode = Control.FOCUS_NONE
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.clip_contents = true
	for key in ["normal", "hover", "pressed", "disabled", "focus"]:
		node.add_theme_stylebox_override(key, StyleBoxEmpty.new())


static func octagon(box: Rect2, cut: float) -> PackedVector2Array:
	var a := box.position
	var b := box.end
	return PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y),
		Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y),
		Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)
	])


static func frame(c: Control, box: Rect2, edge: Color, fill: Color, strong := false) -> void:
	# 墨色随笔锋淡出，角上留铜纹，四边不封死。
	wash(c, box, fill)
	var a := box.position
	var b := box.end
	if strong:
		c.draw_line(a + Vector2(25, 3), Vector2(b.x - 25, a.y + 3), Color(edge, 0.66), 1.5)
		c.draw_line(Vector2(a.x + 24, b.y - 4), b - Vector2(24, 4), Color(edge, 0.6))
	for horizontal in [-1, 1]:
		for vertical in [-1, 1]:
			var sign_vec := Vector2(horizontal, vertical)
			var p := box.get_center() - box.size * sign_vec * 0.5
			var bevel := PackedVector2Array([p + Vector2(22, 4) * sign_vec, p + Vector2(12, 4) * sign_vec,
					p + Vector2(4, 12) * sign_vec, p + Vector2(4, 22) * sign_vec])
			c.draw_polyline(bevel, edge, 2)
			c.draw_line(p + Vector2(15, 8) * sign_vec, p + Vector2(30, 8) * sign_vec, Color(edge, 0.62))
			Paint.diamond(c, p + Vector2(9, 9) * sign_vec, 2.25, edge.lightened(0.26))


static func wash(c: Control, box: Rect2, tint: Color) -> void:
	var a := box.position
	var b := box.end
	var mid := box.get_center()
	var depth := minf(0.88, tint.a)
	var top := Color(tint.lightened(0.05), depth * 0.80)
	var core := Color(tint, depth)
	var bottom := Color(tint.darkened(0.35), depth * 0.93)
	# 上下留出不对称的飞白，分段渐变。只落在本控件可点击的范围内。
	var w := box.size.x
	var points := PackedVector2Array([
		a + Vector2(10, 4), Vector2(a.x + w * 0.44, a.y + 1), Vector2(b.x - 10, a.y + 4),
		Vector2(b.x - 4, a.y + 13), Vector2(b.x - 1, mid.y), b - Vector2(6, 16),
		b - Vector2(12, 5), Vector2(a.x + w * 0.59, b.y - 1), Vector2(a.x + 8, b.y - 5),
		Vector2(a.x + 4, b.y - 14), Vector2(a.x + 1, mid.y), a + Vector2(5, 16)
	])
	var taper := Color(tint, depth * 0.43)
	c.draw_polygon(points, PackedColorArray([taper, top, taper, core, core, bottom,
			taper, bottom, taper, bottom, core, core]))
	for y in [a.y + 8, mid.y, b.y - 11]:
		c.draw_line(Vector2(a.x + 2, y), Vector2(a.x + w * 0.41, y + 1), Color(tint, 0.22), 2.0)


static func seal(c: Control, point: Vector2, radius: float, color: Color) -> void:
	c.draw_arc(point, radius, 0, TAU, 40, color, 1.0)
	for angle in [0.0, PI / 4.0]:
		var corners := PackedVector2Array()
		for i in 5:
			corners.append(point + Vector2.from_angle(angle + i * PI / 2.0) * (radius * 0.86))
		c.draw_polyline(corners, color, 1.0)
	c.draw_arc(point, radius * 0.48, 0, TAU, 20, color, 1.0)


static func icon(c: Control, image: Texture2D, box: Rect2, edge: Color) -> void:
	if image:
		# 不同图集的实际分栏略有出入，框沿用容器尺寸，绘图按原长宽比居中。
		var extent := image.get_size()
		if extent.x > 0.0 and extent.y > 0.0:
			extent *= minf(box.size.x / extent.x, box.size.y / extent.y)
			var corner := (box.get_center() - extent * 0.5).round()
			c.draw_texture_rect(image, Rect2(corner, extent.round()), false)
	Paint.corners(c, box.grow(3), edge, 9)
	for side in [-1, 1]:
		var center := box.get_center() + Vector2((box.size.x * 0.5 + 2.0) * side, 0)
		c.draw_line(center + Vector2(0, -9), center + Vector2(0, 9), edge)
		Paint.diamond(c, center, 3, edge.lightened(0.1))


static func meter(c: Control, box: Rect2, current: int, capacity: int, tint: Color,
		segmented := false) -> void:
	c.draw_colored_polygon(octagon(box.grow(2), 4), Color(BRONZE, 0.9))
	c.draw_colored_polygon(octagon(box.grow(1), 3), SHADE)
	if capacity <= 0:
		return
	var width := roundf(box.size.x * clampf(float(current) / capacity, 0.0, 1.0))
	if width > 0:
		var top := Color(tint.lightened(0.26), 0.95)
		var low := Color(tint.darkened(0.35), 0.91)
		var cut := minf(width * 0.36, 2.0)
		var points := octagon(Rect2(box.position, Vector2(width, box.size.y)), cut)
		c.draw_polygon(points, PackedColorArray([top, top, top, low, low, low, low, top]))
	if segmented:
		for i in range(1, capacity):
			var x := box.position.x + roundf(box.size.x * i / capacity)
			c.draw_line(Vector2(x + 1, box.position.y), Vector2(x - 1, box.end.y), SHADE, 2.0)
