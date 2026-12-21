extends RefCounted
## 只在文字后压暗环境，控件保持透景。战报、阵图和战果共用同一套笔色。

const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")


static func wash(c: Control, box: Rect2, top: Color, base: Color) -> void:
	var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y),
		box.end, Vector2(box.position.x, box.end.y)])
	c.draw_polygon(corners, PackedColorArray([top, top, base, base]))


static func paper(alpha: float, radius := 18) -> StyleBoxFlat:
	var skin := Ink.box(Color(Color("0b2027"), alpha), Color.TRANSPARENT, 0, radius)
	skin.anti_aliasing = true
	skin.shadow_color = Color("04101548")
	skin.shadow_size = 9
	skin.shadow_offset = Vector2(0, 4)
	return skin


## 点击区域由预制场景的容器分配。绑定时只设置焦点、皮肤和信号。
static func bind_action(control: Button, action: Callable, primary := false) -> void:
	control.focus_mode = Control.FOCUS_NONE
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.pressed.connect(action)
	Ink.style_button(control, primary)
	style(control, primary)


static func headline(label: Label, font: Font, color := Ink.GOLD) -> void:
	label.add_theme_font_override("font", font)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("071219cc"))
	label.add_theme_constant_override("outline_size", 4)


## 容器第一次排版和窗口变化后，从实际分配宽度选字号。clip_text 只作极端字体回退。
static func fit_line(label: Label, preferred: int, minimum := 13) -> void:
	var outline := label.get_theme_constant("outline_size")
	var width := floorf(label.size.x) - maxf(2.0, outline * 2.0)
	if width <= 1 or label.text.is_empty():
		return
	var font := label.get_theme_font("font")
	var px := preferred
	while px > minimum and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	if label.get_theme_font_size("font_size") != px:
		label.add_theme_font_size_override("font_size", px)


static func transparent_text(text: RichTextLabel) -> void:
	text.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	text.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func style(control: Button, primary := false, mark := false) -> void:
	var ink := Color("8e35279e") if primary else Color("10293170")
	var hover := Color("bd5233b0") if primary else Color("33635ea1")
	if mark:
		ink = Color("32665791") if primary else Color("17343139")
		hover = Color("5083709a")
	for key in ["normal", "hover", "pressed", "disabled"]:
		var style_color := ink if key == "normal" else hover
		var edge := Color("e1ae6a73") if key == "normal" else Color("ffe5b5a3")
		if key == "disabled":
			style_color = Color("10283149")
			edge = Color.TRANSPARENT
		var background := Ink.box(style_color, edge, 1, 12, 4)
		background.anti_aliasing = true
		if mark:
			background.content_margin_left = 46
			background.content_margin_right = 8
			background.set_border_width_all(0 if key == "normal" and not primary else 1)
		control.add_theme_stylebox_override(key, background)
	control.add_theme_constant_override("outline_size", 3)
	control.add_theme_color_override("font_outline_color", Color("071219cf"))
	control.add_theme_color_override("font_color", Ink.GOLD if primary else Ink.TEXT)
