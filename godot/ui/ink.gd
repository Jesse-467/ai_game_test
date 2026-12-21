extends RefCounted
## Shared visual vocabulary. Layout stays with each screen, while this file
## owns fonts, interaction states and the pixel-art sampling policy.

const BG := Color("10191f")
const PANEL := Color("19262c")
const DEEP := Color("101c22")
const LINE := Color("69583e")
const GOLD := Color("f6cb7b")
const TEXT := Color("f6ebd1")
const MUTED := Color("bcb49e")
const JADE := Color("83d6b3")
const RED := Color("f48770")
const BLUE := Color("8ccaea")
const BODY_FONT := "res://art/fonts/Wenkai.ttf"
const HEAD_FONT := "res://art/fonts/MaShanZheng.ttf"


static func heading() -> Font:
	return load(HEAD_FONT)


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = load(BODY_FONT)
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_font_size("font_size", "TooltipLabel", 17)
	theme.set_stylebox("panel", "TooltipPanel", box(Color(DEEP, 0.87), GOLD, 1, 16, 10))
	theme.set_stylebox("panel", "Panel", box(PANEL, LINE))
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, LINE))
	theme.set_constant("separation", "VBoxContainer", 8)
	theme.set_constant("separation", "HBoxContainer", 8)
	theme.set_constant("h_separation", "GridContainer", 8)
	theme.set_constant("v_separation", "GridContainer", 8)
	for axis in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", axis, box(BG, BG, 0, 0, 5))
		theme.set_stylebox("grabber", axis, box(Color("987b4f"), LINE, 1, 0, 4))
		theme.set_stylebox("grabber_highlight", axis, box(GOLD, LINE, 1, 0, 4))
		theme.set_stylebox("grabber_pressed", axis, box(TEXT, LINE, 1, 0, 4))
	theme.set_stylebox("separator", "HSeparator", box(LINE, LINE, 0))
	theme.set_stylebox("separator", "VSeparator", box(LINE, LINE, 0))
	return theme


static func box(bg: Color, edge: Color, width: int = 1, radius: int = 10, pad: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	# 透出场景。长对白保留较高对比度，其余面板统一限制底色不透明度。
	var opacity := 0.92 if radius >= 16 else 0.78
	style.bg_color = Color(bg, minf(bg.a, opacity))
	style.border_color = Color(edge, minf(edge.a, 0.58))
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(pad)
	style.anti_aliasing = radius > 1
	return style


static func panel(bg: Color = PANEL, edge: Color = LINE, pad: int = 0) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", box(bg, edge, 1, 0, pad))
	return node


static func label(value: String, px: int = 18, color: Color = TEXT,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", px)
	result.add_theme_color_override("font_color", color)
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.horizontal_alignment = align
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func title(value: String, px: int, color: Color = GOLD,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var result := label(value, px, color, align)
	result.add_theme_font_override("font", heading())
	result.add_theme_color_override("font_shadow_color", Color("090e12b0"))
	result.add_theme_constant_override("shadow_offset_x", 1)
	result.add_theme_constant_override("shadow_offset_y", 2)
	return result


static func button(value: String, action: Callable = Callable(), primary: bool = false,
		px: int = 18) -> Button:
	var result := Button.new()
	result.text = value
	result.focus_mode = Control.FOCUS_NONE
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.add_theme_font_size_override("font_size", px)
	style_button(result, primary)
	if action.is_valid():
		result.pressed.connect(action)
	return result


static func style_button(target: Button, primary: bool) -> void:
	var resting := Color("913d2e9c") if primary else Color("152f384f")
	var hover := Color("b64e398f") if primary else Color("3d6a707c")
	var edge := Color("f4cb84") if primary else Color("cfb4857a")
	target.add_theme_stylebox_override("normal", box(resting, edge, 1, 14, 4))
	target.add_theme_stylebox_override("hover", box(hover, GOLD, 1, 14, 4))
	target.add_theme_stylebox_override("pressed", box(Color("1d151486"), GOLD, 1, 14, 4))
	target.add_theme_stylebox_override("disabled", box(Color("15242a3d"), Color("acaa9564"), 1, 14, 4))
	target.add_theme_color_override("font_outline_color", Color("0c1519da"))
	target.add_theme_constant_override("outline_size", 3)
	target.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	target.add_theme_color_override("font_color", Color("fff0ce") if primary else TEXT)
	target.add_theme_color_override("font_hover_color", Color("fff4c9"))
	target.add_theme_color_override("font_pressed_color", GOLD)
	target.add_theme_color_override("font_disabled_color", Color("8a938c"))


static func art(tex: Texture2D, cover: bool = false) -> TextureRect:
	var result := TextureRect.new()
	result.texture = tex
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
