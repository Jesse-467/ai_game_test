extends MarginContainer
## 交锋记录按发生顺序保存。展开抽屉时才排版，隐藏时不参与战局绘制或输入。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Style = preload("res://battle/view/command_style.gd")
const Rules = preload("res://battle/rules.gd")
const RoundSheet = preload("res://battle/view/round_sheet.gd")
const ALL := -1

signal dismissed

@onready var _page: PanelContainer = %Page
@onready var _list: RichTextLabel = %Lines
var _host
var _rules: Rules
var _rounds: Array[RoundSheet] = []
var _whole := RoundSheet.new(ALL)
var _started := false
var _index := 0
var _dirty := true
var _gamepad := false


func setup(host, rules: Rules) -> void:
	_host = host
	_rules = rules
	_page.add_theme_stylebox_override("panel", Style.paper(0.8, 23))
	Style.transparent_text(_list)
	Style.headline(%Caption, host.heading_font)
	Style.bind_action(%Close, dismissed.emit)
	Style.bind_action(%Earlier, _step.bind(-1))
	Style.bind_action(%Later, _step.bind(1))
	Style.bind_action(%Whole, _toggle_index)
	%Ally.add_theme_color_override("font_color", Ink.JADE)
	%Enemy.add_theme_color_override("font_color", Ink.RED)
	%Set.add_theme_color_override("font_color", Ink.GOLD)
	%Hint.add_theme_color_override("font_color", Ink.MUTED)
	%Place.text = rules.encounter.title
	log_entry(Paint.clean(rules.encounter.subtitle), "gold")


## 开战修正先写入战前页。自 opening 起，增援、鸣锣等轮初事件按规则的真实轮数归档。
func begin() -> void:
	_started = true
	_dirty = true


func _current() -> RoundSheet:
	var number := _rules.round_no if _started else 0
	while _rounds.size() <= number:
		_rounds.append(RoundSheet.new(_rounds.size()))
	return _rounds[number]


func log_entry(text: String, tone: String) -> void:
	var sheet := _current()
	_dirty = true
	# 标题在整卷和分回页分别排印，避免标题落到本回文字下方。
	if tone != "round" and not text.is_empty():
		sheet.rows.append({"text": Paint.clean(text), "tone": tone})


func count_impact(event: Dictionary) -> void:
	var caster := _rules.field.by_id(event.source)
	if not caster.is_empty():
		_current().count_impact(caster.side, event)
		_whole.count_impact(caster.side, event)
		_dirty = true


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	%Close.text = "收起  [B]" if enabled else "收起  [L]"
	_hint()


func open() -> void:
	show()
	# 有新战况时直达本轮。收起后未发生新事，保留原页和滚动位置。
	if _dirty:
		_display(_rounds.size() - 1)


func _hint() -> void:
	var navigation := "最新在前    ·    左右换回合    ·    " if _started else ""
	%Hint.text = navigation + ("上下翻阅" if _gamepad else "PgUp / PgDn 翻阅")


func _display(index: int) -> void:
	_dirty = false
	_index = index
	var page := _whole if index == ALL else _rounds[index]
	%Navigation.visible = _started
	%Totals.visible = page.number != 0 and page.player.hits + page.enemy.hits > 0
	%Set.text = page.title()
	%Whole.text = "本回" if index == ALL else "全卷"
	%Earlier.text = "全卷" if index == 0 else ("本回" if index == ALL else "上一回")
	%Later.text = "全卷" if index == _rounds.size() - 1 else ("战前" if index == ALL else "下一回")
	%Ally.text = page.player.describe("我方直击", "伤敌")
	%Enemy.text = page.enemy.describe("敌方直击", "伤我")
	_hint()
	_list.clear()
	if index == ALL:
		for n in range(_rounds.size() - 1, -1, -1):
			_write("——  %s  ——" % _rounds[n].title(), "gold")
			_render_page(_rounds[n])
	else:
		_render_page(page)
	_list.scroll_to_line(0)


func _render_page(sheet: RoundSheet) -> void:
	if not _started:
		# 尚未开战，战前修正还没有发出战报事件，仅做现场预览。
		for row in sheet.rows:
			_write(row.text, row.tone)
		for detail in _rules.tactics.details:
			_write(Paint.clean(detail), "text")
		return
	if sheet.rows.is_empty():
		_write("本回合尚无人出招。", "text")
	for index in range(sheet.rows.size() - 1, -1, -1):
		var row := sheet.rows[index]
		_write(row.text, row.tone)


func _write(text: String, tone: String) -> void:
	_list.push_color(Paint.tone(tone))
	_list.add_text(text + "\n\n")
	_list.pop()


func _step(direction: int) -> void:
	if _started:
		_display(posmod(_index + 1 + direction, _rounds.size() + 1) - 1)
		_host.sound("click")


func _toggle_index() -> void:
	if _started:
		_display(_rounds.size() - 1 if _index == ALL else ALL)
		_host.sound("click")


func on_key(key: Key) -> void:
	match key:
		KEY_ENTER, KEY_KP_ENTER, KEY_L, KEY_ESCAPE, KEY_SPACE:
			dismissed.emit()
		KEY_LEFT, KEY_RIGHT:
			_step(-1 if key == KEY_LEFT else 1)
		KEY_TAB:
			_toggle_index()
		_:
			Paint.scroll(_list.get_v_scroll_bar(), key)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not _page.get_global_rect().has_point(get_global_mouse_position()):
			dismissed.emit()


func _draw() -> void:
	Style.wash(self, Rect2(Vector2.ZERO, size), Color("081b2521"), Color("09172365"))
