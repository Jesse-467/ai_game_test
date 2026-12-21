extends RefCounted
## 地图与战场共用。对白垫一层微透的浅纸，姓名和身份仅绘字与柔和字影。
const PAPER := Color("fff3dbe8")
const HONEY := Color("ffe9bde9")
const INK := Color("241a16e8")
const BREAKS := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE


## 同一份原生排版同时提供占位和绘制，保留显式换行、中文标点、组合字符和数字的实际宽度。
class Passage:
	var extent: Vector2
	var _paragraph := TextParagraph.new()
	var _margin: Vector2

	func _init(text: String, font: Font, pixels: int, limit: float) -> void:
		var line := font.get_height(pixels)
		_margin = (Vector2(0.57, 0.33) * line).ceil()
		_paragraph.width = -1.0
		_paragraph.break_flags = BREAKS
		_paragraph.add_string(text, font, pixels, "zh")
		var full := ceilf(_paragraph.get_size().x)
		var available := floorf(limit - _margin.x * 2.0)
		_paragraph.width = minf(full, maxf(available, line))
		extent = _paragraph.get_size().ceil() + _margin * 2.0

	func paint(canvas: CanvasItem, origin: Vector2, tint: Color) -> void:
		_paragraph.draw(canvas.get_canvas_item(), origin + _margin, tint)


static func paper(primary: bool = false) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = HONEY if primary else PAPER
	skin.set_corner_radius_all(10)
	skin.anti_aliasing = true
	skin.anti_aliasing_size = 0.75
	skin.shadow_size = 4
	skin.shadow_offset = Vector2(0, 2)
	skin.shadow_color = Color("170d0a50")
	return skin


static func draw_bubble(canvas: CanvasItem, style: StyleBoxFlat, rect: Rect2, speaker_x: float, alpha: float = 1.0) -> void:
	if alpha <= 0.0:
		return
	var fill := style.bg_color
	var shade := style.shadow_color
	if alpha < 1.0:
		style.bg_color = Color(fill, fill.a * alpha)
		style.shadow_color = Color(shade, shade.a * alpha)
	canvas.draw_style_box(style, rect)
	var tip := Vector2(clampf(speaker_x, rect.position.x + 17, rect.end.x - 17), rect.end.y)
	var tail := PackedVector2Array([tip + Vector2(-6, -0.5), tip + Vector2(6, -0.5), tip + Vector2(0, 7)])
	canvas.draw_colored_polygon(tail, style.bg_color)
	if alpha < 1.0:
		style.bg_color = fill
		style.shadow_color = shade


## 地图气泡可在说话人上方、下方或身旁。若因拥挤移得过远，保留署名提示但不画指错人的尾尖。
static func callout(canvas: CanvasItem, style: StyleBoxFlat, rect: Rect2, speaker: Vector2, reach: float) -> void:
	canvas.draw_style_box(style, rect)
	if not speaker.is_finite() or rect.has_point(speaker):
		return
	var near := speaker.clamp(rect.position, rect.end)
	if speaker.distance_to(near) > reach:
		return
	var edge := near
	var horizontal := near.y == rect.position.y or near.y == rect.end.y
	var margin := minf(16.0, (rect.size.x if horizontal else rect.size.y) * 0.4)
	if horizontal:
		edge.x = clampf(edge.x, rect.position.x + margin, rect.end.x - margin)
	else:
		edge.y = clampf(edge.y, rect.position.y + margin, rect.end.y - margin)
	var half := (Vector2.RIGHT if horizontal else Vector2.DOWN) * 5.5
	var tip := edge.move_toward(speaker, 8.0)
	canvas.draw_colored_polygon(PackedVector2Array([edge - half, edge + half, tip]), style.bg_color)


static func letter(canvas: CanvasItem, font: Font, value: String, rect: Rect2, px: int, color: Color) -> void:
	var baseline := rect.position + Vector2(0, (rect.size.y - font.get_height(px)) * 0.5 + font.get_ascent(px))
	canvas.draw_string_outline(font, baseline, value, HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x, px, 3, Color("171413ef"))
	canvas.draw_string(font, baseline, value, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, px, color)
