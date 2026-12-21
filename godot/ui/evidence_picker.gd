extends MarginContainer
## 候选顺序由剧情传入。只展示卡名、出处和已取得的记录，不读答案与未发现的线索。
## 同一问需要补充举证时也会重新 present，不沿用上一次的选中项。
const Ink = preload("res://ui/ink.gd")
const Frame = preload("res://ui/ornament.gd")
const DEDUCTION_SCENE = preload("res://ui/scenes/DeductionPanel.tscn")
const CARD_SCENE = preload("res://ui/scenes/EvidenceCard.tscn")
const ROUNDS := {"CLAIM_1": "第一问", "CLAIM_2": "第二问", "CLAIM_3": "第三问"}
const PREVIEW := "先择一件证物，核对来历与所见，再出示。"
const SWITCH := "T4_SWITCH"
const SELECT_PETITION := "先选一份章表，核对署名和内容，再换上。"

signal submitted(index: int, revision: int)
signal clicked

var _art
var _cards: Array = []
var _selected := -1
var _buttons: Array[Button] = []
var _view: PanelContainer
var _scroll: ScrollContainer
var _cards_row: GridContainer
var _description: Label
var _title: Label
var _portrait: TextureRect
var _submit: Button
var _revision := -1
var _submitting := false
var _generation := 0
var _switching := false


func present(art, cards: Array, revision: int, part: String, step: Dictionary = {}) -> void:
	close()
	_revision = revision
	_switching = part == SWITCH
	_art = art
	_cards = cards.duplicate()
	_view = DEDUCTION_SCENE.instantiate()
	mouse_filter = MOUSE_FILTER_STOP
	add_child(_view)
	_view.add_theme_stylebox_override("panel", Ink.box(Color("10232bf9"), Ink.GOLD, 1, 12))
	Frame.attach(_view)
	_header(part)
	_statement(step)
	_scroll = _view.get_node("%CardsScroll")
	_scroll.gui_input.connect(_roll_cards.bind(_generation))
	_cards_row = _view.get_node("%CardsRow")
	# 单行证物袋，候选变多时只增加卷宽，保留证言和确认键的高度。
	_cards_row.columns = maxi(1, _cards.size())
	_description = _view.get_node("%DescLabel")
	_description.add_theme_color_override("font_color", Ink.TEXT)
	_title = _view.get_node("%SelectedLabel")
	_title.add_theme_color_override("font_color", Ink.JADE)
	_portrait = _view.get_node("%DetailIcon")
	_submit = _view.get_node("%SubmitButton")
	if _switching:
		_submit.text = "换上章表    回车"
	Ink.style_button(_submit, true)
	_submit.pressed.connect(_send.bind(_revision, _generation))
	for i in _cards.size():
		_add_card(i)
	_clear_preview()
	show()


func key_hint() -> String:
	if _switching:
		return "方向键、Tab 或数字键选章    ·    E / 空格 / 回车换上    ·    Esc 取消选中"
	return "方向键、Tab 或数字键选证    ·    E / 空格 / 回车出示    ·    Esc 取消选中"


func _header(part: String) -> void:
	var title: Label = _view.get_node("%TitleLabel")
	title.add_theme_font_override("font", Ink.heading())
	title.add_theme_color_override("font_color", Ink.GOLD)
	var question: Label = _view.get_node("%RoundLabel")
	question.text = ROUNDS.get(part, "")
	question.visible = not question.text.is_empty()
	question.add_theme_color_override("font_color", Ink.JADE)
	var help: Label = _view.get_node("%SubtitleLabel")
	help.add_theme_color_override("font_color", Ink.MUTED)
	if _switching:
		title.text = "公车门 · 调包章表"
		help.text = "左右翻阅章表，选定后再换上"
	elif _cards.size() > 4:
		help.text = "滚轮或方向键翻阅，选定后再出示"
	var hint: Label = _view.get_node("%KeyHint")
	hint.text = key_hint()
	hint.add_theme_color_override("font_color", Ink.GOLD)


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
	tag.text = "选章" if _switching else "证言"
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
	title.text = "%d　%s" % [index + 1, card.label]
	source.text = card.get("source", "")
	source.visible = not source.text.is_empty()
	button.tooltip_text = _caption(card)
	button.get_node("%Symbol").texture = _picture(card)
	_mark(index, false)
	button.pressed.connect(_point.bind(index, _revision, _generation))


static func _caption(card: Dictionary) -> String:
	var source: String = card.get("source", "")
	return card.label if source.is_empty() else "%s　·　%s" % [card.label, source]


func _mark(index: int, chosen: bool) -> void:
	var button := _buttons[index]
	Ink.style_button(button, chosen)
	button.get_node("%CardName").add_theme_color_override("font_color", Ink.TEXT if chosen else Ink.GOLD)
	button.get_node("%Source").add_theme_color_override("font_color", Ink.JADE if chosen else Ink.MUTED)


func _point(index: int, revision: int, generation: int) -> void:
	if generation == _generation:
		select(index, revision)


func _send(revision: int, generation: int) -> void:
	if generation == _generation:
		confirm(revision)


func _ready_for(revision: int) -> bool:
	return is_visible_in_tree() and not _submitting and _view != null and revision == _revision


func move_focus(change: int) -> void:
	if not _ready_for(_revision) or _cards.is_empty():
		return
	var start := 0 if change > 0 else _cards.size() - 1
	select(start if _selected < 0 else posmod(_selected + change, _cards.size()), _revision)


func _clear_preview() -> void:
	_selected = -1
	_submit.disabled = true
	_submit.mouse_default_cursor_shape = CURSOR_ARROW
	_title.hide()
	_portrait.hide()
	_portrait.texture = null
	_description.text = SELECT_PETITION if _switching else PREVIEW


func unselect() -> void:
	if not _ready_for(_revision) or _selected < 0:
		return
	_mark(_selected, false)
	_clear_preview()
	clicked.emit()


func select(index: int, revision: int) -> void:
	if not _ready_for(revision) or index < 0 or index >= _cards.size():
		return
	if index == _selected:
		return
	if _selected >= 0:
		_mark(_selected, false)
	_selected = index
	_mark(index, true)
	var card: Dictionary = _cards[index]
	_title.text = _caption(card)
	_title.show()
	_portrait.texture = _buttons[index].get_node("%Symbol").texture
	_portrait.visible = _portrait.texture != null
	_description.text = card.get("desc", "")
	_submit.disabled = false
	_submit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_reveal_choice.call_deferred(index, _generation)
	clicked.emit()


func _reveal_choice(index: int, generation: int) -> void:
	if generation == _generation and index == _selected and _ready_for(_revision):
		_scroll.ensure_control_visible(_buttons[index])


func confirm(revision: int) -> void:
	if not _ready_for(revision):
		return
	if _selected < 0:
		var item := "一份章表" if _switching else "一件证物"
		_description.text = "请先用方向键、数字键或鼠标选中%s。" % item
		return
	# 下一段可能在信号发出时同步调用 close 和 present，此后不能再修改旧窗口。
	_submitting = true
	_submit.disabled = true
	submitted.emit(_selected, _revision)


func close() -> void:
	_generation += 1
	_revision = -1
	_switching = false
	_selected = -1
	_submitting = false
	hide()
	_cards = []
	_buttons.clear()
	_submit = null
	_description = null
	_title = null
	_portrait = null
	_cards_row = null
	_scroll = null
	_view = null
	_art = null
	Ink.clear(self)
