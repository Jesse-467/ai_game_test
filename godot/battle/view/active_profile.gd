extends Button
## 只显示当前布阵预览或当前行动者。检视他人时，不替换底栏出招者。
const Ink = preload("res://ui/ink.gd")
const Style = preload("res://battle/view/command_style.gd")
const Trim = preload("res://battle/view/command_trim.gd")
const Rules = preload("res://battle/rules.gd")

@onready var _portrait: Control = %Portrait
@onready var _life: Control = %Life
@onready var _qi: Control = %Qi
@onready var _label: Label = %Inspect
var _unit: Dictionary
var _rules: Rules
var _tint := Ink.JADE
var _image: Texture2D
var _gamepad := false
var _reading := false


func setup(host, rules: Rules) -> void:
	_rules = rules
	Trim.button(self)
	Style.headline(%Name, host.heading_font)
	%Name.resized.connect(Style.fit_line.bind(%Name, 24, 15))
	_label.add_theme_color_override("font_color", Ink.GOLD)
	%Internal.add_theme_color_override("font_color", Ink.GOLD)
	%QiTitle.add_theme_color_override("font_color", Ink.BLUE)
	mouse_entered.connect(_hover)
	mouse_exited.connect(_hover)
	_portrait.draw.connect(_draw_icon)
	_life.draw.connect(_meter.bind(_life, "hp", "maxHp"))
	_qi.draw.connect(_meter.bind(_qi, "qi", "maxQi"))


func refresh(unit: Dictionary, face: Texture2D, reading: bool) -> void:
	_unit = unit
	_image = face
	_tint = Ink.JADE if unit.side == "player" else Ink.RED
	disabled = unit.hp <= 0 or not _rules.can_inspect()
	mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
	%LifeTitle.add_theme_color_override("font_color", _tint)
	%Name.add_theme_color_override("font_color", _tint)
	%Name.text = unit.name
	Style.fit_line(%Name, 24, 15)
	%Internal.text = unit.neigongName
	%LifeValue.text = "%d / %d" % [unit.hp, unit.maxHp]
	%QiValue.text = "%d / %d" % [unit.qi, unit.maxQi]
	%Action.text = _activity()
	%Action.add_theme_color_override("font_color", _tint)
	tooltip_text = unit.name + "  ·  " + unit.neigongName
	set_reading(reading)
	for art in [_portrait, _life, _qi]:
		art.queue_redraw()
	queue_redraw()


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if not _unit.is_empty():
		set_reading(_reading)


func set_reading(reading: bool) -> void:
	_reading = reading
	if _unit.hp <= 0:
		_label.text = "暂离阵列"
	elif disabled:
		_label.text = "择人出招" if _rules.phase == "player" else "交锋中"
	elif _gamepad:
		_label.text = "收起详情  B" if reading else "人物详情  X"
	else:
		_label.text = "收起详情  I" if reading else "人物详情  I"


func _activity() -> String:
	if _unit.hp <= 0:
		return "力竭"
	if _rules.phase == "prep":
		return "布阵预览"
	if _rules.phase == "player":
		if not _rules.has_affordable_skill():
			return "宜调息"
		return "请选招" if _rules.selected.is_empty() else "已选招"
	if _unit.charging:
		return "蓄力中"
	if _rules.resting:
		return "调息中"
	return "出手中" if _unit.side == "player" else "敌方行动"


func _hover() -> void:
	queue_redraw()
	_portrait.queue_redraw()


func _edge() -> Color:
	return Ink.GOLD if is_hovered() and not disabled else Trim.COPPER


func _draw() -> void:
	if not _unit.is_empty():
		Trim.frame(self, Rect2(Vector2.ZERO, size), _edge(), Color("0e2028da"))


func _draw_icon() -> void:
	Trim.icon(_portrait, _image, Rect2(Vector2.ZERO, _portrait.size), _edge())


func _meter(bar: Control, key: String, maximum: String) -> void:
	if _unit.is_empty():
		return
	var box := Rect2(Vector2.ZERO, bar.size).grow(-2.0)
	Trim.meter(bar, box, _unit[key], _unit[maximum], Ink.BLUE if bar == _qi else _tint, bar == _qi)
