extends MarginContainer
## 底栏由预制头像和四个固定招位组成。调息在两军之间，永不占用招式栏。
const Ink = preload("res://ui/ink.gd")
const Rules = preload("res://battle/rules.gd")
const Profile = preload("res://battle/view/active_profile.gd")
const Card = preload("res://battle/view/skill_card.gd")
const Note = preload("res://battle/view/command_note.gd")
const Inspector = preload("res://battle/view/unit_inspection.gd")

signal skill_chosen(index: int)
signal preview(skill: Dictionary)
signal inspection_changed(unit: Dictionary)

@onready var _profile: Profile = %Profile
@onready var _spare: Note = %Spare
var _host
var _rules: Rules
var _cards: Array[Card] = []
var _slot: HBoxContainer
var _explanation: Note
var _inspection: Inspector
var _unit: Dictionary
var _source: Dictionary
var _count := 0
var _hovered := -1
var _selected := -1
var _pressed_index := -1
var _pressed_control: Button
var _key_reading := false
var _gamepad := false


func setup(host, battle_rules: Rules, inspection: Inspector, slot: HBoxContainer) -> void:
	_host = host
	_rules = battle_rules
	_profile.setup(host, battle_rules)
	_profile.button_down.connect(_begin_press.bind(_profile))
	_profile.pressed.connect(_toggle_profile)
	for button in %Cards.get_children():
		if button is Card:
			var index := _cards.size()
			button.setup(index)
			button.button_down.connect(_begin_press.bind(button))
			button.pressed.connect(_choose.bind(index))
			button.skimmed.connect(_skim)
			_cards.append(button)
	_spare.hide()
	_slot = slot
	_explanation = slot.get_node("Note")
	_explanation.hide()
	_spare.resized.connect(_refresh_explanation)
	_inspection = inspection
	_inspection.setup(host, battle_rules)
	_inspection.dismissed.connect(_dismiss)
	_inspection.viewed.connect(_reading)


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	_profile.set_gamepad(enabled)
	for card in _cards:
		card.set_gamepad(enabled)
	if not _unit.is_empty():
		_update_notes()


func refresh(unit: Dictionary) -> void:
	var previous := _selected
	# 底栏复用四张牌。按住鼠标时若键盘已经出招或换人，松手不得触发新牌。
	_pressed_control = null
	close_inspection()
	_clear_skim()
	_source = unit
	_unit = unit
	if unit.is_empty():
		hide()
		return
	show()
	if _rules.phase == "prep":
		_unit = _rules.tactics.preview(unit)
	_profile.refresh(_unit, _host.portrait(_unit), false)
	_count = mini(_unit.displaySkills.size(), _cards.size())
	_selected = -1
	for i in _cards.size():
		var card := _cards[i]
		card.visible = i < _count
		if not card.visible:
			continue
		card.refresh(_host, _rules, _unit, _host.db.SKILLS[_unit.displaySkills[i]])
		if card.selected:
			_selected = i
	if _can_act() and _selected >= 0 and _selected != previous:
		if _pressed_index == _selected:
			_hovered = _selected
		else:
			_key_reading = _count >= 3
	_update_notes()


func _can_act() -> bool:
	return _rules.phase == "player" and _unit.side == "player" and _rules.active.get("id", "") == _unit.id


func _begin_press(source: Button) -> void:
	_pressed_control = source


func _choose(index: int) -> void:
	if index < 0 or index >= _count or _pressed_control != _cards[index]:
		return
	_pressed_control = null
	if _can_act() and not _cards[index].disabled:
		_pressed_index = index
		skill_chosen.emit(index)
		_pressed_index = -1


func _toggle_profile() -> void:
	if _pressed_control != _profile:
		return
	_pressed_control = null
	if inspection_open():
		_dismiss()
	elif not _source.is_empty():
		inspect(_source)


func inspect(unit: Dictionary) -> void:
	if not _rules or unit.is_empty() or unit.hp <= 0 or not _rules.can_inspect():
		return
	release_pointer()
	_inspection.open(unit)


func _reading(unit: Dictionary) -> void:
	var reading := not unit.is_empty()
	_profile.set_reading(reading)
	for index in _count:
		_cards[index].set_reading(reading)
	_update_notes()
	inspection_changed.emit(unit)


func inspection_open() -> bool:
	return _inspection.visible and _inspection.is_inside_tree()


func close_inspection() -> bool:
	if not inspection_open():
		return false
	_inspection.hide()
	_reading({})
	return true


func _dismiss() -> void:
	if close_inspection():
		_host.sound("click")


func release_pointer() -> void:
	_pressed_control = null
	_clear_skim()
	if not _unit.is_empty():
		_update_notes()


func _clear_skim() -> void:
	_key_reading = false
	_explanation.hide()
	if _hovered >= 0:
		_hovered = -1
		preview.emit({})


## 键盘选招时短笺留在目标的另一侧。鼠标开始移动或按方向键即收起，不吞键。
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or (_hovered < 0 and not _key_reading):
		return
	if event is InputEventMouseMotion:
		if not _key_reading or event.relative.is_zero_approx():
			return
	elif event is InputEventKey and event.pressed:
		if event.keycode not in [KEY_LEFT, KEY_UP, KEY_DOWN, KEY_RIGHT, KEY_TAB, KEY_ESCAPE, KEY_I, KEY_H, KEY_L]:
			return
	elif not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		return
	_clear_skim()
	_update_notes()


func _skim(index: int, entered: bool) -> void:
	if _gamepad or inspection_open():
		return
	if not entered and _hovered != index:
		return
	if entered and (index >= _count or not is_visible_in_tree()):
		return
	_key_reading = false
	_hovered = index if entered else -1
	if _rules.phase == "prep" and not inspection_open():
		preview.emit(_cards[index].data.skill if entered else {})
	_update_notes()


func _update_notes() -> void:
	_refresh_explanation()
	if _count == _cards.size():
		_spare.hide()
		return
	_spare.size_flags_stretch_ratio = _cards.size() - _count
	var show_index := _hovered if _hovered >= 0 else _selected
	if show_index >= 0:
		_spare.explain(_cards[show_index].data)
	else:
		_advice()


func _refresh_explanation() -> void:
	_explanation.hide()
	if inspection_open() or _rules.phase not in ["prep", "player"]:
		return
	# 超宽屏的第三招旁可能已经放得下完整说明，避免再遮住棋盘的下路。
	if _count < _cards.size() and _spare.size.x >= Note.DETAILED_WIDTH:
		return
	if _key_reading and _selected >= 0:
		_explain(_selected)
	elif _count >= 3 and _hovered >= 0:
		_explain(_hovered)


func _explain(index: int) -> void:
	var reading := _cards[index].data
	var on_left: bool = (_unit.side == "player") == (reading.skill.targetSide == "enemy")
	_slot.layout_direction = Control.LAYOUT_DIRECTION_LTR if on_left else Control.LAYOUT_DIRECTION_RTL
	_explanation.explain(reading)


func _advice() -> void:
	if inspection_open():
		var pair := "LB / RB" if _gamepad else "Q / E"
		_spare.advise("交锋暂停", "%s 换人，左右键翻页。\n收起人物札记后继续。" % pair, Ink.GOLD)
	elif _rules.resting:
		_spare.advise("调息", "收敛心神，回复真气。", Ink.BLUE)
	elif _count == 1 and _unit.side == "enemy":
		_spare.explain(_cards[0].data)
	elif _rules.phase == "prep":
		var note := "方向键选人，X 查看人物。\nA 换位，LB / RB 选阵，RT 入阵。" if _gamepad else "点头像查看人物。\n悬停招式，可看招法与作用范围。"
		_spare.advise("观阵", note, Ink.GOLD)
	elif _unit.side == "enemy":
		_spare.advise("敌方行动", "留意对手所用的招式与身上的状态。", Ink.RED)
	elif not _rules.has_affordable_skill():
		_spare.advise("真气不足", "按 %s 调息，用这次行动回复真气。" % ("R3" if _gamepad else "R"), Ink.GOLD)
	else:
		var advice := "按招牌上的肩键或扳机选招。\n方向键换人，A 出手，B 收招。" if _gamepad else "先选招式，再点人物出手。\n尚未选招时，点人物可查看详情。"
		_spare.advise("轮到你出招", advice, Ink.JADE)
