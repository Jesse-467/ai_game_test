extends MarginContainer
## 布阵使用可滚动阵图。实战只保留回合、透明短报和独立手动调息。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Rules = preload("res://battle/rules.gd")
const Field = preload("res://battle/domain/field.gd")
const Mark = preload("res://battle/view/formation_mark.gd")
const Forecast = preload("res://battle/view/target_forecast.gd")
const AimNote = preload("res://battle/view/aim_note.gd")
const Style = preload("res://battle/view/command_style.gd")

signal preview_chosen(id: String)
signal aligned
signal history_requested(step: int)
signal started
signal rest_requested

@onready var _deployment: PanelContainer = %Deployment
@onready var _choices: ScrollContainer = %Choices
@onready var _rows: VBoxContainer = %Rows
@onready var _live: VBoxContainer = %Live
@onready var _round: Label = %RoundTitle
@onready var _lines: VBoxContainer = %Lines
@onready var _rest: Button = %Rest
@onready var _aim: AimNote = %AimNote

var _rules: Rules
var _buttons := {}
var _recent: Array[Dictionary] = []
var _last_round := 0
var _reading := false
var _can_undo := false
var _can_redo := false
var _last_diagram := ""
var _gamepad := false
var _pressed: Button


func setup(host, battle_rules: Rules) -> void:
	_rules = battle_rules
	_deployment.add_theme_stylebox_override("panel", Style.paper(0.46, 15))
	_deployment.draw.connect(_spindles)
	Style.headline(%Caption, host.heading_font)
	%Caption.resized.connect(Style.fit_line.bind(%Caption, 17, 13))
	Style.headline(_round, host.heading_font)
	for line: Label in _lines.get_children():
		line.add_theme_color_override("font_outline_color", Color("081018f2"))
		line.add_theme_color_override("font_shadow_color", Color("050f15eb"))
		line.add_theme_constant_override("shadow_offset_x", 1)
		line.add_theme_constant_override("shadow_offset_y", 2)
	_bind_order(%Undo, history_requested.emit.bind(-1))
	_bind_order(%Redo, history_requested.emit.bind(1))
	_bind_order(%Align, aligned.emit)
	_bind_order(%Start, started.emit, true)
	%Start.add_theme_font_override("font", host.heading_font)
	_bind_order(_rest, rest_requested.emit)
	_rest.icon = host.icon_for("rest")
	_build_deployment(host.db.FORMATIONS)


## 按住调息时若已经换招、换人或翻页，旧鼠标松开不能再消耗新行动。
func _bind_order(button: Button, action: Callable, primary := false) -> void:
	button.button_down.connect(_hold.bind(button))
	Style.bind_action(button, _release_order.bind(button, action), primary)


func _hold(button: Button) -> void:
	_pressed = button


func release_pointer() -> void:
	_pressed = null


func _release_order(button: Button, action: Callable) -> void:
	if _pressed != button or button.disabled or _reading:
		return
	release_pointer()
	action.call()


func _build_deployment(forms: Array) -> void:
	var available := forms.filter(func(form):
		return form.id in _rules.field.unlocked and not form.get("enemyOnly", false))
	var slots := _rows.get_child_count()
	# 后续增加阵图时等比扩展列表，只滚动阵图，开战与一键入阵始终保持可见。
	if available.size() > slots:
		var sample: Button = _rows.get_child(0)
		for i in range(slots, available.size()):
			var extra := sample.duplicate() as Button
			extra.name = "Form%d" % (i + 1)
			_rows.add_child(extra)
	var visible_count := mini(slots, available.size())
	var row_height: float = _rows.get_child(0).custom_minimum_size.y
	var gap := _rows.get_theme_constant("separation")
	_choices.custom_minimum_size.y = visible_count * row_height + maxi(0, visible_count - 1) * gap
	for item: Button in _rows.get_children():
		var index := item.get_index()
		item.visible = index < available.size()
		if not item.visible:
			continue
		var form: Dictionary = available[index]
		item.text = form.name
		item.tooltip_text = form.desc + "\n选择可预览阵位，按 F 入阵才会重排。"
		_bind_order(item, preview_chosen.emit.bind(form.id))
		item.draw.connect(_draw_mark.bind(item, form))
		_buttons[form.id] = item


func cycle_formation(reverse: bool) -> void:
	var ids := _buttons.keys()
	if ids.is_empty():
		return
	var index := ids.find(_rules.field.preview_id)
	var step := -1 if reverse else 1
	var next := posmod(index + step, ids.size()) if index >= 0 else (ids.size() - 1 if reverse else 0)
	if ids[next] != _rules.field.preview_id:
		preview_chosen.emit(ids[next])


func set_history(undo_available: bool, redo_available: bool) -> void:
	_can_undo = undo_available
	_can_redo = redo_available


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	_aim.set_gamepad(enabled)
	%Undo.text = "撤销\nLT" if enabled else "撤销\nZ"
	%Redo.text = "重做" if enabled else "重做\nY"
	%Start.text = "开战  Menu" if enabled else "开  战"
	%Start.tooltip_text = "Menu 开战" if enabled else "回车开战"
	refresh()


func show_forecast(forecast: Forecast) -> void:
	_aim.display(forecast)


static func _enable(button: Button, enabled: bool) -> void:
	button.disabled = not enabled
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND if enabled else CURSOR_ARROW


func set_reading(reading: bool) -> void:
	if _reading == reading:
		return
	_reading = reading
	refresh()


func refresh() -> void:
	release_pointer()
	_deployment.visible = _rules.phase == "prep"
	_live.visible = not _deployment.visible and _rules.phase != "result"
	if _deployment.visible:
		_preview()
	elif _live.visible:
		if _rules.round_no != _last_round:
			_last_round = _rules.round_no
			_recent.clear()
		_rest.disabled = _reading or _rules.phase != "player"
		_rest.mouse_default_cursor_shape = CURSOR_ARROW if _rest.disabled else CURSOR_POINTING_HAND
		Style.style(_rest, not _rest.disabled and not _rules.has_affordable_skill())
		var shortcut := "R3" if _gamepad else "R"
		if not _rest.disabled:
			var gain := _rules.rest_gain()
			_rest.text = "调息 %s  ·  %s" % [shortcut, "气 +%d" % gain if gain > 0 else "气已满"]
			var prompt := "当前可回复 %d 点真气。" % gain if gain > 0 else "真气已满，本次不会再回气。"
			_rest.tooltip_text = prompt + "点击或按 %s 立即消耗本次行动，不占招位，不增加造诣。" % shortcut
		elif _reading:
			_rest.text = "交锋暂停"
			_rest.tooltip_text = "收起人物札记可继续交锋。"
		else:
			_rest.text = "调息 %s  ·  气 +2" % shortcut
			_rest.tooltip_text = "轮到己方时，点击或按 %s 调息。" % shortcut
		_round.text = "第 %d 回合" % _rules.round_no
		_notes()


func _preview() -> void:
	_enable(%Undo, not _reading and _can_undo)
	_enable(%Redo, not _reading and _can_redo)
	_enable(%Start, not _reading)
	var form := _rules.field.preview_formation()
	var diagram: String = form.get("id", "")
	var active: String = _rules.field.formations.player.get("id", "")
	for id in _buttons:
		var button: Button = _buttons[id]
		_enable(button, not _reading)
		Style.style(button, id == diagram, true)
		if id == active:
			button.add_theme_color_override("font_color", Ink.JADE)
		button.queue_redraw()
	if diagram != _last_diagram and _buttons.has(diagram):
		_choices.ensure_control_visible(_buttons[diagram])
	_last_diagram = diagram
	var missing := maxi(0, form.get("slots", []).size() - _rules.units.player.size())
	_enable(%Align, not _reading and missing == 0 and not _buttons.is_empty())
	%Align.text = "还差 %d 人" % missing if missing else "一键入阵  %s" % ("RT" if _gamepad else "F")
	%Caption.text = form.get("name", "布  阵")
	Style.fit_line(%Caption, 17, 13)
	var caption := "尚未结阵"
	var color := Ink.TEXT
	if not form.is_empty():
		var count := _rules.field.filled_slots("player", form)
		caption = "预览 %d / %d" % [count, form.slots.size()]
		if diagram == active:
			caption = "已成 %d / %d" % [count, form.slots.size()]
			color = Ink.JADE
		elif count == form.slots.size():
			caption = "另阵优先"
			color = Ink.GOLD
		elif missing > 0:
			color = Ink.RED
	%Progress.text = caption
	%Progress.add_theme_color_override("font_color", color)


func _draw_mark(button: Button, form: Dictionary) -> void:
	var occupied: Array[bool] = []
	for slot in form.slots:
		occupied.append(not _rules.field.occupant("player", Field.coord(slot)).is_empty())
	Mark.draw(button, form, Vector2(27, button.size.y * 0.5), 11, form.id == _last_diagram, occupied)


func _spindles() -> void:
	var edge := _deployment.size
	for y in [0.0, edge.y]:
		var from := Vector2(4, y)
		var to := Vector2(edge.x - 4, y)
		_deployment.draw_line(from, to, Color("4c3523"), 6)
		_deployment.draw_line(from + Vector2.UP, to + Vector2.UP, Paint.DARK_GOLD, 2)
		Paint.diamond(_deployment, from, 4.5, Ink.GOLD)
		Paint.diamond(_deployment, to, 4.5, Ink.GOLD)


func note(text: String, tone := "text") -> void:
	if text.is_empty():
		return
	_recent.push_front({"text": text, "tone": tone})
	if _recent.size() > _lines.get_child_count():
		_recent.pop_back()
	_notes()


func _notes() -> void:
	var quiet := _rules.phase in ["windup", "cooldown"]
	# 结算短报主要出现在收势期。只收敛标题和次行，避免下轮刷新前数字始终看不清。
	_round.modulate.a = 0.75 if quiet else 0.96
	_lines.modulate.a = 0.94 if quiet else 1.0
	for line: Label in _lines.get_children():
		var index := line.get_index()
		line.visible = index < _recent.size()
		if not line.visible:
			continue
		var entry := _recent[index]
		line.text = entry.text
		line.add_theme_color_override("font_color", Paint.tone(entry.tone))
		line.modulate.a = 1.0 if index == 0 else 0.85
