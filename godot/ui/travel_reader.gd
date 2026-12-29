extends ColorRect
## 回顾与指南共用一册。只显示已读文字，不恢复演出，也不持有可执行的对白节点。
const Ink = preload("res://ui/ink.gd")
const Guide = preload("res://ui/field_guide.gd")
const TravelLog = preload("res://app/travel_log.gd")
const TAB := preload("res://ui/scenes/ReaderIndex.tscn")
const SHADES := [Ink.TEXT, Ink.GOLD, Ink.JADE, Ink.BLUE]

signal closed
signal clicked

var _log: TravelLog
var _art
var _reading := false
var _pad := false
var _index := 0
var _revision := 0
var _tabs: Array[Button] = []
var _offsets := {}
@onready var _paper: RichTextLabel = %Text
@onready var _bar: VScrollBar = _paper.get_v_scroll_bar()


func _ready() -> void:
	%Cover.add_theme_stylebox_override("panel", Ink.box(Color("0d1c23e9"), Ink.GOLD, 1, 24))
	%Heading.add_theme_font_override("font", Ink.heading())
	for control in [%First, %Last, %Close]:
		Ink.style_button(control, false)
	%First.pressed.connect(_jump.bind(false))
	%Last.pressed.connect(_jump.bind(true))
	%Close.pressed.connect(_close)
	_bar.value_changed.connect(_progress)
	_bar.changed.connect(_progress)
	set_gamepad(false)


func present(logbook: TravelLog, art, history: bool) -> void:
	_reading = history
	_art = art
	_log = logbook
	_offsets.clear()
	_index = 0
	%Heading.text = "灯下回想" if history else "行走江湖"
	%Subtitle.text = "只记此行最近 %d 则。回到卷首，随手记便会清空。" % TravelLog.LIMIT if history else "卷中记着行路、识人和交锋的门道。"
	%Last.text = "最近" if history else "卷末"
	%First.text = "最早" if history else "卷首"
	Ink.clear(%Index)
	_tabs.clear()
	var topics: Array = TravelLog.CATEGORIES if history else Guide.TOPICS
	for i in topics.size():
		var tab: Button = TAB.instantiate()
		tab.text = topics[i]
		if history:
			tab.text += "　%d" % _log.rows(i).size()
		tab.pressed.connect(_select.bind(i))
		%Index.add_child(tab)
		_tabs.append(tab)
	show()
	_render()


func set_gamepad(enabled: bool) -> void:
	var switched := enabled != _pad
	_pad = enabled
	%Close.text = "合卷　B" if enabled else "合卷　Esc"
	%Instructions.text = "左右或 LB / RB 换页　·　上下滚动　·　LT / RT 翻阅" if enabled else "左右或 Tab 换页　·　上下或滚轮翻阅　·　Home / End 跳转"
	if switched and visible and not _reading:
		_offsets[_index] = _bar.value
		_render()


func _select(index: int) -> void:
	if _index == index or not visible:
		return
	clicked.emit()
	_offsets[_index] = _bar.value
	_index = index
	_render()


func _render() -> void:
	_revision += 1
	%Illustration.texture = _art.backdrop("oil_lamp" if _reading else Guide.PLATES[_index])
	for i in _tabs.size():
		var tab := _tabs[i]
		Ink.style_button(tab, i == _index)
		if i == _index:
			tab.add_theme_color_override("font_color", Ink.GOLD)
	_paper.clear()
	if _reading:
		_draw_log()
	else:
		_draw_guide()
	# 等待文本按当前画幅断行。快速切页时，旧页不夺回滚动位置。
	get_tree().process_frame.connect(_restore.bind(_revision), CONNECT_ONE_SHOT)


func _restore(revision: int) -> void:
	if not visible or _revision != revision:
		return
	_bar.value = _offsets.get(_index, _bar.max_value if _reading else 0.0)
	_progress()


func _draw_log() -> void:
	var entries := _log.rows(_index)
	if entries.is_empty():
		var blank := ["沿途的言语和消息会记在此处。", "尚未听到新的言语。", "亲自作答或出示证物后，可在此回看。", "还没有沿途提示。"]
		_write(blank[_index], Ink.MUTED, 20)
		return
	var stamp := ""
	for i in entries.size():
		var entry := entries[i]
		if i:
			_paper.newline()
			_paper.newline()
		if entry.origin != stamp:
			stamp = entry.origin
			_write(stamp, Ink.MUTED, 17)
			_paper.newline()
		_write(entry.speaker + "　", SHADES[entry.kind], 20)
		_write(entry.text, Ink.TEXT, 21)
		if entry.times > 1:
			_write("　×%d" % entry.times, Ink.MUTED, 17)


func _draw_guide() -> void:
	var page: Array = Guide.PAGES[_index]
	for i in page.size():
		if i:
			_paper.newline()
			_paper.newline()
		var paragraph: Array = page[i]
		_write(paragraph[0], Ink.GOLD, 23)
		_paper.newline()
		_write(paragraph[2] if _pad and paragraph.size() > 2 else paragraph[1], Ink.TEXT, 21)


func _write(value: String, tint: Color, px: int) -> void:
	_paper.push_color(tint)
	_paper.push_font_size(px)
	_paper.add_text(value)
	_paper.pop()
	_paper.pop()


func _jump(end: bool) -> void:
	_bar.value = _bar.max_value if end else 0.0


func _progress(_value := 0.0) -> void:
	var bottom := maxf(0.0, _bar.max_value - _bar.page)
	%First.disabled = _bar.value <= 1.0
	%Last.disabled = _bar.value >= bottom - 1.0
	%Marker.text = "已至卷末" if %Last.disabled else "下方还有内容"
	if bottom <= 1.0:
		%Marker.text = ""


func on_key(event: InputEventKey) -> void:
	match event.keycode:
		KEY_ESCAPE, KEY_Y, KEY_H:
			_close()
		KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D:
			var back := event.keycode in [KEY_LEFT, KEY_A] or (event.keycode == KEY_TAB and event.shift_pressed)
			_select(posmod(_index + (-1 if back else 1), _tabs.size()))
		KEY_UP, KEY_W: _bar.value -= 64.0
		KEY_DOWN, KEY_S: _bar.value += 64.0
		KEY_PAGEUP: _bar.value -= _bar.page * 0.85
		KEY_PAGEDOWN: _bar.value += _bar.page * 0.85
		KEY_HOME: _jump(false)
		KEY_END: _jump(true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		_close()


func _close() -> void:
	if visible:
		hide()
		clicked.emit()
		closed.emit()
