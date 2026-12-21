extends Control
## 左右借位说明和空余招位共用同一张短笺，窄格只保留主要收益。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Trim = preload("res://battle/view/command_trim.gd")
const Readout = preload("res://battle/view/skill_readout.gd")
const DETAILED_WIDTH := 420.0
const WRAP := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE

var _data: Readout
var _accent := Ink.GOLD


func _ready() -> void:
	%Value.add_theme_color_override("font_color", Ink.GOLD)
	%Shape.add_theme_color_override("font_color", Ink.MUTED)
	%Scaling.add_theme_color_override("font_color", Ink.BLUE)
	resized.connect(_fit)


func explain(data: Readout) -> void:
	_data = data
	_accent = data.rarity
	%Title.text = _data.skill.name
	%Title.add_theme_color_override("font_color", _accent)
	%Grade.text = _data.grade + "   " + _data.cost_text
	%Grade.add_theme_color_override("font_color", _data.cost_color)
	%Details.show()
	%Scaling.text = _data.scaling
	%Shape.text = Paint.clean(_data.skill.shapeLabel)
	%Value.text = _data.preview
	%Value.show()
	%Description.text = _data.description
	_fit()
	show()
	queue_redraw()


func advise(title: String, text: String, tint: Color) -> void:
	_data = null
	_accent = tint
	%Title.text = title
	%Title.add_theme_color_override("font_color", _accent)
	%Grade.hide()
	%Details.hide()
	%Value.hide()
	%Rule.show()
	%Description.text = text
	%Description.add_theme_font_size_override("font_size", 16)
	%Description.max_lines_visible = 4
	%Description.show()
	show()
	queue_redraw()


func _fit() -> void:
	if not _data:
		return
	var wide := size.x >= DETAILED_WIDTH
	%Grade.visible = wide
	%Shape.visible = wide
	%Rule.visible = wide
	%Description.visible = wide
	_fit_copy(wide)


## 短笺的高度由招位决定。按排版引擎算出的行数分配给收益和说明，避免裁掉最后一行。
func _fit_copy(wide: bool) -> void:
	var edges: MarginContainer = $Edges
	var body: VBoxContainer = $Edges/Body
	var value: Label = %Value
	var text: Label = %Description
	var width := size.x - edges.get_theme_constant("margin_left") - edges.get_theme_constant("margin_right")
	var room := size.y - edges.get_theme_constant("margin_top") - edges.get_theme_constant("margin_bottom")
	room -= $Edges/Body/Top.get_combined_minimum_size().y + %Details.get_combined_minimum_size().y
	room -= (4 if wide else 2) * body.get_theme_constant("separation")
	if wide:
		room -= %Rule.get_combined_minimum_size().y
	if width <= 1.0 or room <= 1.0:
		return
	var font := value.get_theme_font("font")
	var gap := maxi(0, value.get_theme_constant("line_spacing"))
	for px: int in [16, 15, 14, 13]:
		var lines := floori((room + gap * (2 if wide else 1)) / (ceilf(font.get_height(px)) + gap))
		var preview_rows := _rows(font, value.text, width, px)
		var more := _rows(font, text.text, width, px) if wide else 0
		if px > 13 and preview_rows + more > lines:
			continue
		value.max_lines_visible = clampi(preview_rows, 1, maxi(1, lines - int(wide)))
		text.max_lines_visible = maxi(1, lines - value.max_lines_visible)
		value.add_theme_font_size_override("font_size", px)
		text.add_theme_font_size_override("font_size", px)
		break


static func _rows(font: Font, value: String, width: float, pixels: int) -> int:
	var paragraph := TextParagraph.new()
	paragraph.width = floorf(width)
	paragraph.break_flags = WRAP
	paragraph.add_string(value, font, pixels, "zh")
	return maxi(1, paragraph.get_line_count())


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	Trim.frame(self, bounds, Trim.BRONZE.lerp(_accent, 0.30), Color("0a1c26df"))
	if not _data:
		Trim.seal(self, size - Vector2(54, 56), 53, Color(_accent, 0.07))
