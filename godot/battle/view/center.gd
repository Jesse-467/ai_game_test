extends MarginContainer
## 布阵使用可滚动阵图。实战只保留回合、透明短报和独立手动调息。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Rules = preload("res://battle/rules.gd")
const Mark = preload("res://battle/view/formation_mark.gd")
const Style = preload("res://battle/view/command_style.gd")

signal preview_chosen(id: String)
signal aligned
signal started
signal rest_requested

@onready var _deployment: PanelContainer = %Deployment
@onready var _choices: ScrollContainer = %Choices
@onready var _rows: VBoxContainer = %Rows
@onready var _live: VBoxContainer = %Live
@onready var _round: Label = %RoundTitle
@onready var _lines: VBoxContainer = %Lines
@onready var _rest: Button = %Rest

var _rules: Rules
var _buttons := {}
var _recent: Array[Dictionary] = []
var _last_round := 0


func setup(host, battle_rules: Rules) -> void:
	_rules = battle_rules
	_deployment.add_theme_stylebox_override("panel", Style.paper(0.46, 15))
	_deployment.draw.connect(_spindles)
	Style.headline(%Caption, host.heading_font)
	Style.headline(_round, host.heading_font)
	for line: Label in _lines.get_children():
		line.add_theme_color_override("font_outline_color", Color("081018f2"))
		line.add_theme_color_override("font_shadow_color", Color("050f15eb"))
		line.add_theme_constant_override("shadow_offset_x", 1)
		line.add_theme_constant_override("shadow_offset_y", 2)
	Style.bind_action(%Align, aligned.emit)
	Style.bind_action(%Start, started.emit, true)
	%Start.add_theme_font_override("font", host.heading_font)
	Style.bind_action(_rest, rest_requested.emit)
	_rest.icon = host.icon_for("rest")
	_build_deployment(host.db.FORMATIONS)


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
		item.tooltip_text = form.desc
		Style.bind_action(item, preview_chosen.emit.bind(form.id))
		item.draw.connect(_draw_mark.bind(item, form))
		_buttons[form.id] = item


func cycle_formation(reverse: bool) -> void:
	var ids := _buttons.keys()
	if ids.is_empty():
		return
	var index := ids.find(_rules.field.preview_id)
	var step := -1 if reverse else 1
	var next := posmod(index + step, ids.size()) if index >= 0 else 0
	if ids[next] != _rules.field.preview_id:
		preview_chosen.emit(ids[next])
		_choices.ensure_control_visible(_buttons[ids[next]])


func refresh() -> void:
	_deployment.visible = _rules.phase == "prep"
	_live.visible = not _deployment.visible and _rules.phase != "result"
	if _deployment.visible:
		_preview()
	elif _live.visible:
		if _rules.round_no != _last_round:
			_last_round = _rules.round_no
			_recent.clear()
		_rest.disabled = _rules.phase != "player"
		_rest.mouse_default_cursor_shape = CURSOR_ARROW if _rest.disabled else CURSOR_POINTING_HAND
		Style.style(_rest, not _rest.disabled and not _rules.has_affordable_skill())
		if not _rest.disabled:
			var gain := _rules.rest_gain()
			var prompt := "当前可回复 %d 点真气。" % gain if gain > 0 else "真气已满，本次不会再回气。"
			_rest.tooltip_text = prompt + "点击或按 R 立即消耗本次行动，不占招位，不增加造诣。"
		else:
			_rest.tooltip_text = "轮到己方时，点击或按 R 调息。"
		_round.text = "第 %d 回合" % _rules.round_no
		_notes()


func _preview() -> void:
	for id in _buttons:
		var button: Button = _buttons[id]
		Style.style(button, id == _rules.field.preview_id, true)
		button.queue_redraw()
	var form := _rules.field.preview_formation()
	var caption := "尚未结阵"
	if not form.is_empty():
		caption = "%s   %d / %d" % [form.name, _rules.field.filled_slots("player", form), form.slots.size()]
	%Progress.text = caption


func _draw_mark(button: Button, form: Dictionary) -> void:
	Mark.draw(button, form, Vector2(27, button.size.y * 0.5), 11, form.id == _rules.field.preview_id)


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
