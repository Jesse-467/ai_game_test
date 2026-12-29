extends MarginContainer
## 札记挂在目标对侧，遮住的半页停止输入，另一侧仍可切换人物。
const Ink = preload("res://ui/ink.gd")
const Style = preload("res://battle/view/command_style.gd")
const Paint = preload("res://battle/view/paint.gd")
const Trim = preload("res://battle/view/command_trim.gd")
const Body = preload("res://battle/view/inspection_body.gd")
const Rules = preload("res://battle/rules.gd")
const Cursor = preload("res://battle/view/board_cursor.gd")

signal dismissed
signal viewed(unit: Dictionary)

@onready var _slot: HBoxContainer = %Slot
@onready var _panel: MarginContainer = %Panel
@onready var _face: Control = %Face
@onready var _tabs: Array[Button] = [%Inspect0, %Inspect1, %Inspect2]
@onready var _scroll: ScrollContainer = %Scroll
@onready var _body: Body = %Entries
var _host
var _rules: Rules
var _unit: Dictionary
var _source: Dictionary
var _page := 0
var _portrait: Texture2D
var _tint := Ink.JADE


func setup(host, rules: Rules) -> void:
	_host = host
	_rules = rules
	_panel.draw.connect(_draw_panel)
	_face.draw.connect(_draw_face)
	%Caption.resized.connect(Style.fit_line.bind(%Caption, 23, 16))
	%Vitals.resized.connect(Style.fit_line.bind(%Vitals, 17, 14))
	Style.bind_action(%Close, dismissed.emit)
	Style.bind_action(%Previous, _cycle.bind(-1))
	Style.bind_action(%Following, _cycle.bind(1))
	for index in _tabs.size():
		Style.bind_action(_tabs[index], _select.bind(index))
	_body.setup(host, rules)
	hide()


func set_gamepad(enabled: bool) -> void:
	%Previous.text = "LB 上一人" if enabled else "Q 上一人"
	%Following.text = "下一人 RB" if enabled else "下一人 E"
	%Close.text = "收起  B" if enabled else "收起  Esc"


func open(unit: Dictionary) -> void:
	var page := _page if visible else Body.Page.PERSON
	_source = unit
	_unit = _rules.tactics.preview(unit) if _rules.phase == "prep" else unit
	_portrait = _host.portrait(unit)
	_tint = Ink.JADE if unit.side == "player" else Ink.RED
	# 只镜像两翼的排布。Panel 自身保持从左至右，头像、书页与关闭键不随目标换边。
	_slot.layout_direction = Control.LAYOUT_DIRECTION_RTL if unit.side == "player" else Control.LAYOUT_DIRECTION_LTR
	Style.headline(%Caption, _host.heading_font, _tint)
	var positional: bool = unit.role.contains("阵眼") or unit.role.contains("前排") or unit.role.contains("后排")
	%Caption.text = unit.name if unit.name == unit.role or positional else "%s　·　%s" % [unit.name, unit.role]
	%Vitals.text = "%s　气血 %d/%d　真气 %d/%d" % [
		Paint.station(unit), _unit.hp, _unit.maxHp, _unit.qi, _unit.maxQi]
	Style.fit_line(%Caption, 23, 16)
	Style.fit_line(%Vitals, 17, 14)
	_face.queue_redraw()
	show()
	_load(page)
	viewed.emit(unit)


func _cycle(step: int) -> void:
	var people := Cursor.living_in_order(_rules.field)
	var index := people.find(_source)
	if index >= 0 and people.size() > 1:
		open(people[posmod(index + step, people.size())])
		_host.sound("click")


func on_key(key: Key, reverse: bool) -> void:
	match key:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_I, KEY_ESCAPE:
			dismissed.emit()
		KEY_Q, KEY_E:
			_cycle(-1 if key == KEY_Q else 1)
		KEY_LEFT, KEY_RIGHT, KEY_TAB:
			var previous := key == KEY_LEFT or (key == KEY_TAB and reverse)
			_select(posmod(_page + (-1 if previous else 1), _tabs.size()))
		_:
			Paint.scroll(_scroll.get_v_scroll_bar(), key)


func _select(index: int) -> void:
	if visible and _page != index:
		_host.sound("click")
		_load(index)


func _load(index: int) -> void:
	_page = index
	_scroll.scroll_vertical = 0
	for i in _tabs.size():
		Style.style(_tabs[i], i == index)
	_body.fill(_unit, index)


func _draw_panel() -> void:
	Trim.frame(_panel, Rect2(Vector2.ZERO, _panel.size), Trim.COPPER, Color("0a1924eb"), true)


func _draw_face() -> void:
	Trim.icon(_face, _portrait, Rect2(Vector2.ZERO, _face.size), _tint)
