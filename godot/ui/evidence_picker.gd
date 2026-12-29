extends MarginContainer
## 候选顺序由剧情传入。只展示卡名、出处和已取得的记录，不读答案与未发现的线索。
## 同一问需要补充举证时也会重新 present，不沿用上一次的选中项。
const Ink = preload("res://ui/ink.gd")
const Notes = preload("res://ui/evidence_notes.gd")
const DEDUCTION_SCENE = preload("res://ui/scenes/DeductionPanel.tscn")
const CARD_SCENE = preload("res://ui/scenes/EvidenceCard.tscn")
const ROUNDS := {"CLAIM_1": "第一问", "CLAIM_2": "第二问", "CLAIM_3": "第三问"}

signal submitted(index: int, revision: int)
signal clicked
signal history_requested

var _art
var _cards: Array = []
var _selected := -1
var _reference := -1
var _hovered := -1
var _buttons: Array[Button] = []
var _view: PanelContainer
var _scroll: ScrollContainer
var _cards_row: GridContainer
var _notes: Notes
var _revision := -1
var _submitting := false
var _generation := 0
var _gamepad := false


func present(art, cards: Array, revision: int, part: String, step: Dictionary = {}) -> void:
	close()
	_revision = revision
	_art = art
	_cards = cards.duplicate()
	_view = DEDUCTION_SCENE.instantiate()
	mouse_filter = MOUSE_FILTER_STOP
	add_child(_view)
	_view.add_theme_stylebox_override("panel", Ink.box(Color("0c1b23e5"), Ink.GOLD, 1, 18))
	_notes = Notes.new(_view, part, _cards.size())
	_notes.submit.pressed.connect(_send.bind(_revision, _generation))
	_notes.compare.pressed.connect(_compare.bind(_generation))
	_header(part)
	_statement(step)
	_scroll = _view.get_node("%CardsScroll")
	_scroll.gui_input.connect(_roll_cards.bind(_generation))
	_cards_row = _view.get_node("%CardsRow")
	# 单行证物袋，候选变多时只增加卷宽，保留证言和确认键的高度。
	_cards_row.columns = maxi(1, _cards.size())
	for i in _cards.size():
		_add_card(i)
	_refresh()
	show()


func key_hint() -> String:
	var selection := "方向键 / LB / RB 选择" if _gamepad else "方向键 / Tab / 数字键选择"
	var pin := ""
	if _cards.size() > 1:
		pin = "    ·    %s 比照" % ("X" if _gamepad else "F")
	var accept := "A" if _gamepad else "E / 空格 / 回车"
	var cancel := "B" if _gamepad else "Esc"
	return "%s%s    ·    %s %s    ·    %s 撤选" % [selection, pin, accept, submission_title(), cancel]


func set_gamepad(enabled: bool) -> void:
	if enabled == _gamepad:
		return
	_gamepad = enabled
	if _view == null:
		return
	_notes.set_gamepad(enabled)
	_view.get_node("%KeyHint").text = key_hint()
	for i in _buttons.size():
		_card_tag(i)


func _header(part: String) -> void:
	var recall: Button = _view.get_node("%Recall")
	recall.icon = _art.icon_for("records")
	recall.pressed.connect(_request_history.bind(_generation))
	var title: Label = _view.get_node("%TitleLabel")
	title.text = _notes.words.title
	title.add_theme_font_override("font", Ink.heading())
	title.add_theme_color_override("font_color", Ink.GOLD)
	var question: Label = _view.get_node("%RoundLabel")
	question.text = ROUNDS.get(part, "")
	question.visible = not question.text.is_empty()
	question.add_theme_color_override("font_color", Ink.JADE)
	var help: Label = _view.get_node("%SubtitleLabel")
	help.add_theme_color_override("font_color", Ink.MUTED)
	help.text = _notes.words.help
	var hint: Label = _view.get_node("%KeyHint")
	hint.text = key_hint()
	hint.add_theme_color_override("font_color", Ink.GOLD)


func _request_history(generation: int) -> void:
	if generation == _generation and _ready_for(_revision):
		history_requested.emit()


func submission_title() -> String:
	return _notes.words.verb


## 只复述刚揭完的本拍。台前化名与官衔已由台本决定，无需查询角色原型。
func _statement(step: Dictionary) -> void:
	var words: String = step.get("text", "")
	_view.get_node("%Statement").visible = not words.is_empty()
	if words.is_empty():
		return
	var narrative: bool = step.get("id") == "narrator"
	var portrait: TextureRect = _view.get_node("%SpeakerPortrait")
	portrait.texture = _art.icon_for("records") if narrative else _art.portrait(step)
	portrait.visible = portrait.texture != null
	var tag: Label = _view.get_node("%ClaimTag")
	tag.text = _notes.words.claim
	tag.add_theme_color_override("font_color", Ink.JADE)
	var speaker: Label = _view.get_node("%Claimant")
	speaker.text = "江湖记事" if narrative else step.get("name", "")
	speaker.add_theme_font_override("font", Ink.heading())
	speaker.add_theme_color_override("font_color", Ink.GOLD)
	var role: Label = _view.get_node("%Role")
	role.text = step.get("title", "")
	role.visible = not narrative and not role.text.is_empty() and role.text != speaker.text
	role.add_theme_color_override("font_color", Ink.MUTED)
	var mood: Label = _view.get_node("%Mood")
	mood.text = step.get("mood", "")
	mood.add_theme_color_override("font_color", Ink.JADE)
	_view.get_node("%ClaimWords").text = words


## 鼠标滚轮横向翻过一张图卡，不改变选中物证，也不把滚轮事件透给场景镜头。
func _roll_cards(event: InputEvent, generation: int) -> void:
	if generation != _generation or not _ready_for(_revision) or _buttons.is_empty():
		return
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	var step := _buttons[0].size.x + _cards_row.get_theme_constant("h_separation")
	var direction := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
	var amount: float = event.factor if event.factor > 0.0 else 1.0
	_scroll.scroll_horizontal += roundi(step * direction * amount)
	_scroll.accept_event()


func _picture(card: Dictionary) -> Texture2D:
	var fallback: String = card.get("icon_id", "records")
	if _art.has_method("evidence_icon"):
		return _art.evidence_icon(card.get("evidence_id", ""), fallback)
	return _art.icon_for(fallback)


func _add_card(index: int) -> void:
	var card: Dictionary = _cards[index]
	var button: Button = CARD_SCENE.instantiate()
	button.name = "Evidence_%d" % index
	# 卡片带有独立最小宽度，先入容器再写换行文字，避免以零宽度缓存行高。
	_cards_row.add_child(button)
	_buttons.append(button)
	var title: Label = button.get_node("%CardName")
	var source: Label = button.get_node("%Source")
	title.text = card.label
	source.text = card.get("source", "")
	source.visible = not source.text.is_empty()
	button.get_node("%Symbol").texture = _picture(card)
	button.mouse_entered.connect(_peek.bind(index, true, _generation))
	button.mouse_exited.connect(_peek.bind(index, false, _generation))
	button.pressed.connect(_point.bind(index, _revision, _generation))


## 悬停只翻看未选中的物件。已有明确选择时，不让鼠标经过另一张卡就更换呈交对象。
func _peek(index: int, entered: bool, generation: int) -> void:
	if generation != _generation or not _ready_for(_revision) or _selected >= 0:
		return
	if not entered and index != _hovered:
		return
	_hovered = index if entered and index != _reference else -1
	_read(_hovered)


func _read(index: int) -> void:
	if index < 0:
		_notes.read({}, null, false)
	else:
		_notes.read(_cards[index], _buttons[index].get_node("%Symbol").texture, index == _selected)


func _card_tag(index: int) -> void:
	var tag: Label = _buttons[index].get_node("%NumberTag")
	var number := str(index + 1)
	if index == _reference:
		tag.text = "比照" if _gamepad else number + "  比照"
		tag.add_theme_color_override("font_color", Ink.BLUE)
	elif index == _selected:
		tag.text = "选中" if _gamepad else number + "  选中"
		tag.add_theme_color_override("font_color", Ink.JADE)
	else:
		tag.text = number
		tag.add_theme_color_override("font_color", Ink.MUTED)


func _mark(index: int) -> void:
	var button := _buttons[index]
	var chosen := index == _selected
	Ink.style_button(button, chosen)
	var tint := Ink.TEXT if chosen else Ink.GOLD
	if index == _reference:
		tint = Ink.BLUE
		button.add_theme_stylebox_override("normal", Ink.box(Color("213f519c"), Ink.BLUE, 1, 14, 4))
	button.get_node("%CardName").add_theme_color_override("font_color", tint)
	button.get_node("%Source").add_theme_color_override("font_color", Ink.JADE if chosen else Ink.MUTED)
	_card_tag(index)


func _refresh() -> void:
	_hovered = -1
	for i in _buttons.size():
		_mark(i)
	_notes.show_reference(_cards[_reference] if _reference >= 0 else {}, _gamepad)
	_read(_selected)


func _point(index: int, revision: int, generation: int) -> void:
	if generation == _generation:
		select(index, revision)


func _send(revision: int, generation: int) -> void:
	if generation == _generation:
		confirm(revision)


func _ready_for(revision: int) -> bool:
	return is_visible_in_tree() and can_process() and not _submitting and _view != null and revision == _revision


func move_focus(change: int) -> void:
	if not _ready_for(_revision) or _cards.is_empty():
		return
	var start := 0 if change > 0 else _cards.size() - 1
	var index := start if _selected < 0 else posmod(_selected + change, _cards.size())
	if index == _reference:
		index = posmod(index + change, _cards.size())
	select(index, _revision)


func edge(last: bool) -> void:
	var index := _cards.size() - 1 if last else 0
	if index == _reference:
		index += -1 if last else 1
	select(index, _revision)


func _compare(generation: int) -> void:
	if generation == _generation:
		toggle_compare()


func toggle_compare() -> void:
	if not _ready_for(_revision) or _cards.size() < 2:
		return
	if _reference >= 0:
		_reference = -1
	elif _selected >= 0:
		_reference = _selected
		_selected = -1
	else:
		_read(-1)
		_notes.prompt()
		return
	_refresh()
	clicked.emit()


func unselect() -> void:
	if not _ready_for(_revision):
		return
	if _selected >= 0:
		_selected = -1
	elif _reference >= 0:
		_reference = -1
	else:
		return
	_refresh()
	clicked.emit()


func select(index: int, revision: int) -> void:
	if not _ready_for(revision) or index < 0 or index >= _cards.size():
		return
	if index == _selected:
		return
	if index == _reference:
		_reference = -1
	_selected = index
	_refresh()
	_reveal_choice.call_deferred(index, _generation)
	clicked.emit()


func _reveal_choice(index: int, generation: int) -> void:
	if generation == _generation and index == _selected and _ready_for(_revision):
		_scroll.ensure_control_visible(_buttons[index])


func confirm(revision: int) -> void:
	if not _ready_for(revision):
		return
	if _selected < 0:
		_read(-1)
		_notes.prompt()
		return
	# 下一段可能在信号发出时同步调用 close 和 present，此后不能再修改旧窗口。
	_submitting = true
	_notes.submit.disabled = true
	submitted.emit(_selected, _revision)


func close() -> void:
	_generation += 1
	_revision = -1
	_selected = -1
	_reference = -1
	_hovered = -1
	_submitting = false
	hide()
	_cards = []
	_buttons.clear()
	_notes = null
	_cards_row = null
	_scroll = null
	_view = null
	_art = null
	Ink.clear(self)
