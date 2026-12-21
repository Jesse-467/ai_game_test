extends MarginContainer
## 阵名、阵效、共鸣三处独立排印。阵法重算时始终按本轮真实加成展示。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Style = preload("res://battle/view/command_style.gd")
const Rules = preload("res://battle/rules.gd")

@onready var _title: Label = %Name
@onready var _seal: Label = %Owner
@onready var _benefit: Label = %Benefit
@onready var _art: Label = %ResonanceArt
var _side := ""
var _edge := Ink.GOLD
var _allied := false


func setup(side: String, font: Font) -> void:
	_side = side
	_allied = side == "player"
	_edge = Ink.JADE if _allied else Ink.RED
	_seal.text = "我方" if _allied else "敌方"
	Style.headline(_seal, font, _edge.lightened(0.28))
	Style.headline(_title, font)
	_panel(%Seal, Color("103630e8") if _allied else Color("3c1619e8"), Color(_edge, 0.92))
	_panel(%Resonance, Color("0f2d2be0") if _allied else Color("341718e0"), Color(_edge, 0.55))
	_benefit.add_theme_color_override("font_color", Color("fff7dc"))
	_art.add_theme_color_override("font_color", Color("90ffe2") if _allied else Color("ffbf94"))
	_benefit.resized.connect(_fit)
	queue_redraw()


static func _panel(panel: PanelContainer, color: Color, edge: Color) -> void:
	var box := Ink.box(color, edge, 1, 3)
	# 阵效和共鸣共占两行。保留横向内边距，竖向不额外撑开整翼高度。
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	box.bg_color = color
	box.border_color = edge
	panel.add_theme_stylebox_override("panel", box)


func refresh(rules: Rules) -> void:
	var form: Dictionary = rules.field.formations[_side]
	var broken: bool = rules.field.broken[_side]
	_title.text = "阵法已破" if broken else "散阵"
	_title.add_theme_color_override("font_color", Color("ff7c6e") if broken else Color("ffe89e"))
	_benefit.text = "阵眼失守，阵势已散" if broken else "未占齐阵眼，无阵法加成"
	%Resonance.hide()
	if not _allied and rules.field.enemy_suppressed:
		_title.text = "阵法暂封"
		_benefit.text = "轻敌失措，封阵尚余 %d 回合" % rules.tactics.suppression_remaining()
	elif not form.is_empty():
		_title.text = form.name
		_benefit.text = Paint.formation_effects(form)
		_art.text = "造诣 %d · 共鸣 %d%%" % [form.resonanceArt, form.resonancePct]
		%Resonance.show()
	_fit()


func _fit() -> void:
	var width := _benefit.size.x
	if width < 1.0:
		return
	var px := 16
	var font := _benefit.get_theme_font("font")
	while px > 12 and font.get_string_size(_benefit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	if px != _benefit.get_theme_font_size("font_size"):
		_benefit.add_theme_font_size_override("font_size", px)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("07131ae0"))
	draw_rect(Rect2(0, 0, size.x, 1.5), Color(_edge, 0.72))
	draw_rect(Rect2(0, size.y - 1.5, size.x, 1.5), Color("d9b57475"))
	draw_rect(Rect2(0.0 if _allied else size.x - 4.0, 0.0, 4.0, size.y), _edge)
