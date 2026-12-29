extends VBoxContainer
## 常驻容器为预览留白，指向变化不挪动调息按钮，也不遮住两军人物。
const Ink = preload("res://ui/ink.gd")
const Style = preload("res://battle/view/command_style.gd")
const Forecast = preload("res://battle/view/target_forecast.gd")

var _gamepad := false
var _ready_to_cast := false


func _ready() -> void:
	Style.headline($Subject, Ink.heading())
	$Subject.resized.connect(_fit)
	$Hint.add_theme_color_override("font_color", Ink.BLUE)
	for line: Label in get_children():
		line.add_theme_color_override("font_outline_color", Color("081018f5"))
		line.add_theme_constant_override("outline_size", 4)
		line.add_theme_color_override("font_shadow_color", Color("050f15de"))
		line.add_theme_constant_override("shadow_offset_y", 2)


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	_instruction()


func display(forecast: Forecast) -> void:
	if not forecast:
		hide()
		return
	_ready_to_cast = forecast.ready
	$Subject.text = forecast.title
	$Scope.text = forecast.scope
	$Effect.text = forecast.effect
	$Tactic.text = forecast.note
	$Effect.add_theme_color_override("font_color", Ink.JADE if forecast.friendly else Ink.GOLD)
	$Tactic.add_theme_color_override("font_color", Ink.RED if forecast.warning else Ink.TEXT)
	_instruction()
	_fit()
	show()


func _instruction() -> void:
	var confirm := "A" if _gamepad else "回车"
	var cancel := "B" if _gamepad else "Esc"
	var action := confirm + "出手" if _ready_to_cast else "方向键选人"
	$Hint.text = "%s   ·   %s 收招" % [action, cancel]


func _fit() -> void:
	Style.fit_line($Subject, 22, 14)
	Style.fit_line($Scope, 16)
	Style.fit_line($Effect, 19)
	Style.fit_line($Tactic, 16)
