extends RefCounted
## 像素描边与单行排印。尺寸使用 1440 × 810 设计坐标，按字体实际宽度收缩长名。

const Ink = preload("res://ui/ink.gd")
const FormationMath = preload("res://core/formation_math.gd")
const PURPLE := Color("e6a5ff")
const DARK := Color("0c151b")
const DARK_GOLD := Color("aa8650")
const OUTLINE := Color("081117cc")
const TIERS := {
	"low": Ink.TEXT, "mid": Ink.BLUE, "epic": PURPLE, "high": Ink.GOLD
}
const TONES := {
	"blue": Ink.BLUE, "gold": Ink.GOLD, "jade": Ink.JADE, "purple": PURPLE,
	"red": Ink.RED, "round": Ink.GOLD, "text": Ink.TEXT
}


static func tone(key: String) -> Color:
	return TONES.get(key, Ink.TEXT)


## 札记、战报与战果共用翻阅手感。整页翻动时为上一页的末行保留上下文。
static func scroll(bar: ScrollBar, key: int) -> void:
	match key:
		KEY_PAGEUP, KEY_PAGEDOWN:
			bar.value += (1 if key == KEY_PAGEDOWN else -1) * maxf(1.0, bar.page - 32.0)
		KEY_UP, KEY_DOWN:
			bar.value += 48.0 if key == KEY_DOWN else -48.0
		KEY_HOME:
			bar.value = bar.min_value
		KEY_END:
			bar.value = bar.max_value


static func clean(value: String) -> String:
	return value.replace("⚓", "").replace("★", "").replace("Boss", "主将").replace("：", " · ")


static func station(unit: Dictionary) -> String:
	return ["上路", "中路", "下路"][unit.row] + ["前排", "中排", "后排"][unit.col]


## 阵图说明保留基础值，战场状态牌使用本轮实际生效的共鸣后数值。
static func formation_effects(form: Dictionary) -> String:
	return FormationMath.describe(form)


static func paragraph(canvas: Control, text: String, box: Rect2, px: int, color: Color) -> void:
	var font := canvas.get_theme_default_font()
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	while px > 12:
		var bounds := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, px, -1, flags)
		if bounds.y <= box.size.y:
			break
		px -= 1
	var origin := box.position + Vector2(0, font.get_ascent(px))
	canvas.draw_multiline_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, px, -1, color, flags)


static func line(canvas: Control, text: String, box: Rect2, px: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, font: Font = null,
		shadow := false) -> void:
	if not font:
		font = canvas.get_theme_default_font()
	while px > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.size.x:
		px -= 1
	var baseline := roundf(box.get_center().y + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	var origin := Vector2(box.position.x, baseline)
	if shadow:
		canvas.draw_string_outline(font, origin, text, align, box.size.x, px, 4, Color(OUTLINE, OUTLINE.a * color.a))
	canvas.draw_string(font, origin, text, align, box.size.x, px, color)


static func frame(canvas: Control, rect: Rect2, edge: Color, bg: Color) -> void:
	canvas.draw_rect(rect, bg)
	canvas.draw_rect(rect.grow(-0.5), edge, false, 1)
	corners(canvas, rect, edge.lightened(0.15), 7)


static func corners(canvas: Control, rect: Rect2, color: Color, length: int = 12) -> void:
	for sign_x in [-1, 1]:
		for sign_y in [-1, 1]:
			var outward := Vector2(sign_x, sign_y)
			var p := rect.get_center() + outward * (rect.size * 0.5 - Vector2.ONE * 1.5)
			canvas.draw_line(p, p - Vector2(sign_x * length, 0), color, 3)
			canvas.draw_line(p, p - Vector2(0, sign_y * length), color, 3)


static func diamond(canvas: Control, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for axis in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		points.append(center + axis * radius)
	canvas.draw_colored_polygon(points, color)


