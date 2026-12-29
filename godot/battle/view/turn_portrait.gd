extends Button
## 轮初排队位置固定，头像只在人物倒下或援军入阵时改变。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Trim = preload("res://battle/view/command_trim.gd")

@onready var _portrait: TextureRect = %Face
@onready var _speed: Label = %Speed

var _current := false
var _tone := Ink.TEXT


func _ready() -> void:
	Trim.button(self)
	_portrait.draw.connect(_border)


func refresh(face: Texture2D, unit: Dictionary, speed: int, current: bool, waiting: bool, inspect: bool,
		opening_rank := 0) -> void:
	var remaining := current or waiting or opening_rank > 0
	_current = current
	_tone = Ink.JADE if unit.side == "player" else Ink.RED
	if not remaining:
		_tone = _tone.darkened(0.4)
	_portrait.texture = face
	_portrait.self_modulate = Color.WHITE if remaining else Color("909091")
	_speed.text = str(speed)
	_speed.add_theme_color_override("font_color", Ink.GOLD if current else _tone)
	var status := "正在行动" if current else ("待行动" if waiting else "本轮已过")
	if opening_rank > 0:
		status = "首轮第 %d 位" % opening_rank
	tooltip_text = "%s · %s · 轻功 %d · %s" % [unit.name, Paint.station(unit), speed, status]
	disabled = not inspect
	mouse_default_cursor_shape = CURSOR_HELP if inspect else CURSOR_ARROW
	_portrait.queue_redraw()


func _border() -> void:
	var box := Rect2(Vector2.ZERO, _portrait.size)
	_portrait.draw_rect(box.grow(-0.5), _tone, false, 1.0)
	if _current:
		Paint.corners(_portrait, box.grow(1.5), Ink.GOLD, 7)
