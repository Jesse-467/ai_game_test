extends MarginContainer
## 详情、阵诀与战果共用的可换行条目。宽度由外层滚动容器约束，行高随文字增长。
const Ink = preload("res://ui/ink.gd")
const Trim = preload("res://battle/view/command_trim.gd")
const Mark = preload("res://battle/view/formation_mark.gd")

@onready var _art: Control = %Art
var _icon: Texture2D
var _form: Dictionary = {}
var _tint := Ink.TEXT
var _highlight := false


func _ready() -> void:
	_art.draw.connect(_draw_art)
	%Key.add_theme_color_override("font_color", Ink.MUTED)
	%Badge.add_theme_color_override("font_color", Ink.MUTED)
	%Note.add_theme_color_override("font_color", Ink.GOLD)


func line(heading: String, body: String, color := Ink.TEXT) -> void:
	%Line.show()
	%Card.hide()
	%Key.text = heading
	%Value.text = body
	%Value.add_theme_color_override("font_color", color)


func card(image: Texture2D, color: Color, heading: String, badge: String,
		note: String, body: String) -> void:
	%Line.hide()
	%Card.show()
	_icon = image
	_form = {}
	_tint = color
	%Subject.text = heading
	%Subject.add_theme_color_override("font_color", color)
	%Badge.text = badge
	%Note.visible = not note.is_empty()
	%Note.text = note
	%Description.text = body
	_art.visible = image != null
	_art.queue_redraw()


func formation(form: Dictionary, active: bool) -> void:
	card(null, Ink.JADE if active else Ink.GOLD, form.name, "当前阵法" if active else "", "", form.desc)
	_form = form
	_highlight = active
	_art.show()
	_art.queue_redraw()


func _draw_art() -> void:
	if not _form.is_empty():
		Mark.draw(_art, _form, _art.size * 0.5, 19, _highlight)
	elif _icon:
		Trim.icon(_art, _icon, Rect2(Vector2.ZERO, _art.size), _tint)


func _draw() -> void:
	var bottom := Vector2.DOWN * (size.y - 1)
	draw_line(bottom, bottom + Vector2.RIGHT * size.x, Color(Trim.COPPER, 0.31))
