extends MarginContainer
## 兵符与出手队列共用中间栏。队列取轮初快照，既不改变排队也不写入人物。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Style = preload("res://battle/view/command_style.gd")
const Rules = preload("res://battle/rules.gd")
const Portrait = preload("res://battle/view/turn_portrait.gd")

signal speed_pressed
signal help_pressed
signal record_pressed
signal retreat_pressed
signal person_pressed(unit: Dictionary)

@onready var _title: Label = %BattleTitle
@onready var _status: Label = %Status
@onready var _notice: Label = %Notice
@onready var _badges: HBoxContainer = %Badges
@onready var _turns: HBoxContainer = %Order
@onready var _speed: Button = %Speed
var _host
var _rules: Rules
var _order: Array = []
var _faces := {}
var _pressed_id := ""


func setup(host, battle_rules: Rules) -> void:
	_host = host
	_rules = battle_rules
	_title.text = _rules.encounter.title
	Style.headline(_title, host.heading_font)
	_title.resized.connect(Style.fit_line.bind(_title, 28, 16))
	_status.resized.connect(Style.fit_line.bind(_status, 17))
	Style.fit_line(_title, 28, 16)
	Style.bind_action(_speed, speed_pressed.emit)
	Style.bind_action(%Record, record_pressed.emit)
	Style.bind_action(%Guide, help_pressed.emit)
	Style.bind_action(%Retreat, retreat_pressed.emit)
	for area in _turns.get_children():
		area.button_down.connect(_remember_press.bind(area.get_index()))
		area.pressed.connect(_inspect.bind(area.get_index()))
	_prepare_badges()


func _fit(widget: Control, text: String, px: int, width: float) -> void:
	var font: Font = _host.heading_font
	while px > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	widget.add_theme_font_size_override("font_size", px)


func _remember_press(index: int) -> void:
	_pressed_id = _order[index].id if index < _order.size() else ""


func _inspect(index: int) -> void:
	# 阵亡、援军、换轮都可能让这枚头像易主。按下和松开必须是同一人。
	if index < _order.size() and _order[index].id == _pressed_id and _rules.selected.is_empty():
		person_pressed.emit(_order[index])
	_pressed_id = ""


func refresh(speed: int) -> void:
	_speed.text = "%d× 倍速" % speed
	%Guide.tooltip_text = Paint.clean(_rules.encounter.subtitle) + "\nH  战前局势与布阵要诀"
	var prep := _rules.phase == "prep"
	_badges.visible = prep
	_turns.visible = not prep
	_notice.hide()
	if prep:
		var note := "战前布阵"
		if not _rules.tactics.medicines.is_empty():
			note += "    ·    " + "、".join(_rules.tactics.medicines)
		_status.text = note
		_status.add_theme_color_override("font_color", Ink.TEXT)
	else:
		_update_order()
		_action()
		_objective()
	Style.fit_line(_status, 17)
	queue_redraw()


func _update_order() -> void:
	_order = _rules.round_order()
	for area: Portrait in _turns.get_children():
		var index := area.get_index()
		area.visible = index < _order.size()
		if not area.visible:
			continue
		var u: Dictionary = _order[index]
		if not _faces.has(u.id):
			_faces[u.id] = _host.portrait(u)
		area.refresh(_faces[u.id], u, _rules.field.speed(u), u == _rules.active,
				u in _rules.order, _rules.selected.is_empty())


func _prepare_badges() -> void:
	var banners := _rules.tactics.banners
	var labels := PackedStringArray()
	for banner in banners:
		labels.append(banner.text)
	var count := mini(labels.size(), _badges.get_child_count())
	var gap := _badges.get_theme_constant("separation")
	var space := (_badges.custom_minimum_size.x - gap * (count - 1)) / maxi(count, 1)
	for item: Button in _badges.get_children():
		var index := item.get_index()
		item.visible = index < count
		if not item.visible:
			continue
		var more := index == count - 1 and count < labels.size()
		var warning: bool = banners[index].warning
		if more:
			item.text = "另有 %d 项" % (labels.size() - index)
			warning = banners.slice(index).any(func(b): return b.warning)
		else:
			item.text = labels[index].get_slice(" · ", 0) if count >= 3 else labels[index]
		item.tooltip_text = "、".join(labels) + "\n点开查看战前局势  [H]"
		item.pressed.connect(help_pressed.emit)
		_fit(item, item.text, 20, space - 29)
		var px := item.get_theme_font_size("font_size")
		var font: Font = _host.heading_font
		var width := ceilf(font.get_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		item.custom_minimum_size.x = clampf(width + 30.0, 50.0, floorf(space))
		item.size_flags_horizontal = SIZE_SHRINK_CENTER
		_insignia(item, warning)


## 深墨描金兵符仍为可点击的独立铭牌，长文从阵诀展开查看。
func _insignia(item: Button, warn: bool) -> void:
	var edge := Color("ff8c69") if warn else Color("f2cf78")
	var fill := Color("331416e8") if warn else Color("0a242be8")
	var glyph := Color("ffd4b8") if warn else Color("98ffe0")
	for key in ["normal", "hover", "pressed"]:
		var panel := Ink.box(fill, edge, 1, 6, 4)
		panel.bg_color = fill if key == "normal" else fill.lightened(0.1)
		panel.border_color = edge
		panel.content_margin_left = 18
		panel.content_margin_right = 6
		item.add_theme_stylebox_override(key, panel)
		item.add_theme_color_override("font_color" if key == "normal" else "font_" + key + "_color", glyph)
	item.add_theme_font_override("font", _host.heading_font)
	item.add_theme_constant_override("outline_size", 3)
	item.draw.connect(func(): Paint.diamond(item, Vector2(11.0, item.size.y * 0.5), 4.0, edge))


func _action() -> void:
	var u := _rules.active
	if u.is_empty():
		return
	var line: String = u.name
	if u.hp <= 0:
		line += "   ·   力竭倒地"
	elif _rules.resting:
		line += "   ·   凝神调息"
	elif u.charging:
		line += "   ·   蓄力"
	elif not _rules.selected.is_empty():
		line += "   ·   " + str(_host.db.SKILLS[_rules.selected].name)
	elif _rules.phase == "player":
		line += "   ·   待令" if _rules.has_affordable_skill() else "   ·   真气不足，调息 [R]"
	elif _rules.phase == "enemy":
		line += "   ·   敌方行动"
	_status.text = line
	_status.add_theme_color_override("font_color", Ink.JADE if u.side == "player" else Ink.RED)


func _objective() -> void:
	var limit := _rules.tactics.silent_rounds
	var goal := _rules.tactics.hold_rounds
	if limit:
		var raised := _rules.tactics.alarm_raised
		_notice.text = "巡哨已鸣锣" if raised else "拦哨 · 余 %d 回合" % (limit + 1 - _rules.round_no)
		_notice.add_theme_color_override("font_color", Ink.RED if raised or _rules.round_no >= limit else Ink.GOLD)
	elif goal:
		_notice.text = "坚守 %d / %d" % [_rules.round_no, goal]
		_notice.add_theme_color_override("font_color", Ink.GOLD)
	elif not _rules.tactics.defeat_target.is_empty():
		_notice.text = "击溃" + _rules.tactics.defeat_target
		_notice.add_theme_color_override("font_color", Ink.GOLD)
	else:
		return
	_notice.show()


func _draw() -> void:
	Style.wash(self, Rect2(Vector2.ZERO, size), Color("051316a8"), Color("05131600"))
	var middle := size.y * 0.5
	draw_line(Vector2(24, 13), Vector2(24, size.y - 13), Paint.DARK_GOLD, 2.0)
	Paint.diamond(self, Vector2(24, middle), 4.0, Ink.GOLD)
