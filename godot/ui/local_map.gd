extends Control
## Tab 只翻阅当前足迹附近的舆图。地名与人物均从同一份已见记录生成，
## 本页只向宿主发送合卷通知，不提交移动、调查或剧情请求。

const Chart = preload("res://ui/chart.gd")
const Ink = preload("res://ui/ink.gd")
const Frame = preload("res://ui/ornament.gd")
const ATLAS = preload("res://ui/scenes/FieldAtlas.tscn")

signal dismissed

var _layout: Control
var _chart: Chart
var _list: VBoxContainer
var _scroller: ScrollContainer
var _heading: Label
var _flavor: Label
var _world
var _note := ""
var _selected := ""
var _items: Dictionary = {}
var _buttons: Dictionary = {}
var _queued := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_layout = ATLAS.instantiate()
	add_child(_layout)
	_layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel: PanelContainer = _layout.get_node("%Cover")
	panel.add_theme_stylebox_override("panel", Ink.box(Color("0e2029e1"), Ink.GOLD, 1, 18))
	Frame.attach(panel)
	var leaf: PanelContainer = _layout.get_node("%Leaf")
	leaf.add_theme_stylebox_override("panel", Ink.box(Color("233f487c"), Ink.LINE, 1, 12))
	for key in ["Caption", "Title", "Heading"]:
		_layout.get_node("%" + key).add_theme_font_override("font", Ink.heading())
	_heading = _layout.get_node("%Heading")
	_flavor = _layout.get_node("%Flavor")
	_scroller = _layout.get_node("%Scroll")
	_list = _layout.get_node("%Entries")
	_chart = _layout.get_node("%Body")
	_chart.inspected.connect(_show_entry)
	_chart.resized.connect(_schedule)
	var close: Button = _layout.get_node("%Close")
	Ink.style_button(close, false)
	close.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	close.pressed.connect(dismissed.emit)
	hide()


func open(world, title: String, note: String) -> void:
	_world = world
	_note = note
	_selected = ""
	_scroller.scroll_vertical = 0
	_layout.get_node("%Caption").text = title + " · 随行舆图"
	show()
	_schedule()


## 方向键只翻阅本页已有的图记，不能改变地图范围或主角的位置。
func on_key(event: InputEventKey) -> void:
	if not visible or _queued or _items.is_empty() or not event.pressed or event.echo:
		return
	var keys := _items.keys()
	var next := maxi(0, keys.find(_selected))
	var first: Button = _buttons[keys.front()]
	var pitch := first.size.y + _list.get_theme_constant("separation")
	var page := maxi(1, floori(_scroller.size.y / maxf(1.0, pitch)))
	match event.keycode:
		KEY_UP, KEY_LEFT:
			next = posmod(next - 1, keys.size())
		KEY_DOWN, KEY_RIGHT:
			next = posmod(next + 1, keys.size())
		KEY_PAGEUP:
			next = maxi(0, next - page)
		KEY_PAGEDOWN:
			next = mini(keys.size() - 1, next + page)
		KEY_HOME:
			next = 0
		KEY_END:
			next = keys.size() - 1
		_:
			return
	_chart.select_entry(keys[next])


## 静态容器排版完成后，按实际图面重建一次。隐藏期间的尺寸事件不会重开地图。
func _schedule() -> void:
	if _world and is_visible_in_tree() and not _queued:
		_queued = true
		_rebuild.call_deferred()


func _rebuild() -> void:
	_queued = false
	if not is_visible_in_tree() or _chart.size.x <= 0.0 or _chart.size.y <= 0.0:
		return
	_chart.configure(_world, true)
	_items.clear()
	_buttons.clear()
	Ink.clear(_list)
	var first := ""
	for entry in _chart.records():
		_add_entry(entry)
		if first.is_empty() or (entry.landmark and entry.info == _note):
			first = entry.key
	_layout.get_node("%Count").text = "共 %d 处" % _items.size()
	if _items.has(_selected):
		first = _selected
	if first.is_empty():
		_selected = ""
		_heading.add_theme_color_override("font_color", Ink.GOLD)
		_heading.text = "行迹初记"
		_flavor.text = "合卷后亲自走过街巷，曾见的地标与人物便会记在这里。"
	else:
		_chart.select_entry(first)


func _add_entry(entry: Dictionary) -> void:
	_items[entry.key] = entry
	var caption := "%s　·　%s" % [entry.type, entry.name]
	var button := Ink.button(caption, _chart.select_entry.bind(entry.key), false, 17)
	button.custom_minimum_size = Vector2(160, 46)
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.name = "Entry_" + entry.key
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.tooltip_text = caption
	_list.add_child(button)
	_buttons[entry.key] = button


func _show_entry(id: String) -> void:
	if _queued or not is_visible_in_tree() or not _items.has(id):
		return
	_selected = id
	var record: Dictionary = _items[id]
	_heading.text = record.name
	_heading.add_theme_color_override("font_color", record.color)
	_flavor.text = record.info if not record.info.is_empty() else "途经此地，留下一笔。"
	for key in _buttons:
		var button: Button = _buttons[key]
		Ink.style_button(button, id == key)
		if id == key:
			_reveal_entry.call_deferred(id)


func _reveal_entry(id: String) -> void:
	if not _queued and is_visible_in_tree() and id == _selected and _buttons.has(id):
		_scroller.ensure_control_visible(_buttons[id])
