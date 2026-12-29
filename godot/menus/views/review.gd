extends Control
## 只读对照页。选人、换招位和翻页都只换读数，只有确认才把命令交回菜单。
## 正文随内容独立滚动，金额与最后操作固定在卷首、卷尾。

signal canceled
signal accepted(command: Callable)

const Ink = preload("res://ui/ink.gd")
const Ornament = preload("res://ui/ornament.gd")
const Widgets = preload("res://menus/views/widgets.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")
const Comparison = preload("res://menus/domain/comparison.gd")
const Lore = preload("res://menus/views/lore.gd")

@onready var _approve: Button = %Approve
@onready var _decline: Button = %Decline
@onready var _options: VBoxContainer = %Options
@onready var _choices: ScrollContainer = %Choices
@onready var _details: ScrollContainer = %Details
@onready var _reading: VBoxContainer = %Reading

var _keys := PageFocus.new()
var _pages: Array[Callable] = []
var _numbers := {}
var _current := -1
var _initial := 0
var _command: Callable
var _funded := true


func _ready() -> void:
	var leaf: PanelContainer = %Leaf
	leaf.add_theme_stylebox_override("panel", Ink.box(Color("102d35dd"), Color.TRANSPARENT, 0, 20))
	Ornament.attach(leaf)
	Widgets.action_button(_decline, canceled.emit)
	Widgets.action_button(_approve, _submit, true, 18)
	_approve.disabled = true
	_choices.hide()
	%Cost.hide()


func head(category: String, subject: String, art: Texture2D) -> void:
	Widgets.write(self, "Category", category, Ink.MUTED)
	Widgets.write(self, "Subject", subject, Ink.GOLD).add_theme_font_override("font", Ink.heading())
	Widgets.image(self, "Art", art)


func expense(balance: int, price: int, unit: String) -> void:
	var remaining := balance - price
	_funded = remaining >= 0
	var amount := "花费 %d %s" % [price, unit]
	var change := "余 %d" % remaining if _funded else "还差 %d" % -remaining
	Widgets.write(self, "Cost", amount + "　·　" + change, Ink.GOLD if _funded else Ink.RED)


func read_only() -> void:
	_approve.hide()


func option(title: String, note: String, art: Texture2D, describe: Callable, number := 0, initial := false) -> void:
	var index := _pages.size()
	_pages.append(describe)
	if initial:
		_initial = index
	var badge := ""
	if number > 0:
		badge = str(number)
		_numbers[number] = index
	var entry := Widgets.tile(_options, _key(index), title, note, badge, art, _select.bind(index))
	entry.focus_entered.connect(_select.bind(index))
	entry.tooltip_text = title + "\n" + note


func present(gamepad: bool) -> void:
	if not _pages.is_empty():
		_choices.show()
		_select(_initial)
		if _initial != 0:
			_choices.ensure_control_visible.call_deferred(_options.get_child(_initial))
	set_gamepad(gamepad)


func set_gamepad(gamepad: bool) -> void:
	var hint := "A 确认　B 返回　LT / RT 翻阅" if gamepad else "Esc 或右键返回　Page Up / Down 翻阅"
	_decline.text = "返回  B" if gamepad else "返回  Esc"
	if not _pages.is_empty():
		hint = "↑ ↓ 翻阅　→ 转到确认"
		if not _approve.visible:
			hint = "↑ ↓ 换页"
		if not _numbers.is_empty() and not gamepad:
			hint = "按招位数字翻阅　→ 转到确认"
		hint += "　LT / RT 翻页" if gamepad else "　PgUp / PgDn 翻页"
	Widgets.write(self, "Hint", hint, Ink.MUTED)


func line(content: String, tint := Ink.TEXT, px := 18) -> void:
	if not content.is_empty():
		Widgets.body_text(_reading, content, px, tint)


## 同一份面板推导同时用于对照数字和招式实效。例如换上重兵可能令踏雪燕返更难反击。
func forecast(ui, hero: Dictionary, values: Comparison.Forecast, with_moves := true) -> void:
	_changes(values.rows)
	if not with_moves:
		return
	var noted := false
	for id in hero.equippedSkills:
		var skill: Dictionary = ui.host.db.SKILLS[id]
		var level: int = ui.training.level(ui.host.state, id)
		var before := Lore.text(ui.host.preview(skill, values.current, level))
		var after := Lore.text(ui.host.preview(skill, values.projected, level))
		if before == after:
			continue
		if not noted:
			line("随身招式　·　未计阵法与临场增益", Ink.GOLD)
			noted = true
		line("【%s】%s\n　改后　%s" % [skill.name, before, after], Ink.TEXT, 17)


func _changes(rows: Array[Comparison.Change]) -> void:
	if rows.is_empty():
		line("现有属性不变。", Ink.MUTED)
		return
	var table := Widgets.grid(_reading)
	for delta in rows:
		var entry := Widgets.row(table, 6)
		var tint := Ink.JADE if delta.higher else Ink.RED
		Widgets.text_line(entry, delta.label, 17, Ink.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
		Widgets.text_line(entry, delta.before, 17, Ink.MUTED)
		Widgets.text_line(entry, "→", 17, tint)
		Widgets.text_line(entry, delta.after, 17, tint)


func commit(caption: String, command: Callable) -> void:
	_command = command
	_approve.text = caption
	_approve.disabled = not _funded or not command.is_valid()
	_approve.mouse_default_cursor_shape = CURSOR_ARROW if _approve.disabled else CURSOR_POINTING_HAND


func _submit() -> void:
	if not is_visible_in_tree() or _approve.disabled or not _command.is_valid():
		return
	_approve.disabled = true
	accepted.emit(_command)


func _key(index: int) -> String:
	return "choice_%d" % index


func _select(index: int) -> void:
	if index == _current or index < 0 or index >= _pages.size() or not is_visible_in_tree():
		return
	if _current != -1:
		_paint(_current, false)
	_current = index
	_paint(index, true)
	_approve.disabled = true
	Ink.clear(_reading)
	_details.scroll_vertical = 0
	_pages[index].call(self)


func _paint(index: int, chosen: bool) -> void:
	var button := _options.get_child(index) as Button
	var shade := Widgets.ACTIVE if chosen else Color("152f384f")
	var edge := Ink.JADE if chosen else Color(Ink.GOLD, 0.4)
	button.add_theme_stylebox_override("normal", Ink.box(shade, edge, 1, 14, 4))
	var title: Label = button.get_node("%Title")
	title.add_theme_color_override("font_color", Ink.GOLD if chosen else Ink.TEXT)


func clear_focus() -> void:
	_keys.clear()


func on_key(event: InputEventKey) -> void:
	var key := event.keycode
	if key in PageFocus.PAGES:
		# 读长对照时翻右册，切勿让 PageDown 顺带选中另一位试穿者。
		var step := maxi(1, floori(_details.size.y * 0.8))
		match key:
			KEY_HOME: _details.scroll_vertical = 0
			KEY_END: _details.scroll_vertical = ceili(_details.get_v_scroll_bar().max_value)
			KEY_PAGEUP: _details.scroll_vertical -= step
			KEY_PAGEDOWN: _details.scroll_vertical += step
		return
	var main := "Decline" if _approve.disabled else "Approve"
	if _current >= 0:
		var number := key - KEY_KP_1 + 1 if key >= KEY_KP_1 and key <= KEY_KP_4 else key - KEY_1 + 1
		if _numbers.has(number):
			_keys.restore(self, _key(_numbers[number]))
			return
		var entry := _keys.current_name()
		if key == KEY_UP or key == KEY_DOWN:
			var step := -1 if key == KEY_UP else 1
			_keys.restore(self, _key(posmod(_current + step, _pages.size())))
			return
		if key == KEY_LEFT and (entry == "Decline" or entry.is_empty()):
			_keys.restore(self, _key(_current))
			return
		if key == KEY_RIGHT or (entry.begins_with("choice_") and key in PageFocus.ACCEPT):
			_keys.restore(self, main)
			return
		main = _key(_current)
	_keys.handle(self, event, main, _details)
