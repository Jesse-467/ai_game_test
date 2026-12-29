extends Control
## Tab 只翻阅当前足迹附近的舆图。地名与人物均从同一份已见记录生成，
## 本页只向宿主发送合卷通知，不提交移动、调查或剧情请求。

const Chart = preload("res://ui/chart.gd")
const Ink = preload("res://ui/ink.gd")
const Frame = preload("res://ui/ornament.gd")
const Grid = preload("res://world/grid.gd")
const ATLAS = preload("res://ui/scenes/FieldAtlas.tscn")
const ENTRY = preload("res://ui/scenes/FieldNoteButton.tscn")
const BEARINGS := ["东侧", "东南侧", "南侧", "西南侧", "西侧", "西北侧", "北侧", "东北侧"]

signal dismissed

var _layout: Control
var _chart: Chart
var _list: VBoxContainer
var _scroller: ScrollContainer
var _heading: Label
var _flavor: Label
var _bearing: Label
var _count: Label
var _world
var _note := ""
var _selected := ""
var _district := 0
var _origin := Vector2.ZERO
var _items: Dictionary = {}
var _buttons: Dictionary = {}
var _queued := false
var _gamepad := false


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
	_bearing = _layout.get_node("%Bearing")
	_count = _layout.get_node("%Count")
	_scroller = _layout.get_node("%Scroll")
	_list = _layout.get_node("%Entries")
	_chart = _layout.get_node("%Body")
	_chart.inspected.connect(_show_entry)
	_chart.browsed.connect(_browse)
	_chart.resized.connect(_schedule)
	var close: Button = _layout.get_node("%Close")
	Ink.style_button(close, false)
	close.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	close.pressed.connect(dismissed.emit)
	set_gamepad(_gamepad)
	hide()


func set_gamepad(enabled: bool) -> void:
	_gamepad = enabled
	if not _layout:
		return
	var steps := "用方向键翻阅见闻。" if enabled else "点选图记，或用方向键和图上的滚轮翻阅。"
	_layout.get_node("%Instruction").text = "白点表示面朝方向，金线标示视野。" + steps
	_layout.get_node("%Close").text = "合卷　B" if enabled else "合卷　Esc"


func open(world, title: String, note: String) -> void:
	_world = world
	_note = note
	# 原地合卷再开时仍停在刚读的一条。跨格或换景后回到脚下最近的见闻。
	if _district != world.district.get_instance_id() or Grid.cell(_origin) != Grid.cell(world.hero.position):
		_selected = ""
	_district = world.district.get_instance_id()
	_origin = world.hero.position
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


func _browse(step: int) -> void:
	if _queued or not is_visible_in_tree() or _items.size() < 2:
		return
	var keys := _items.keys()
	var next := clampi(keys.find(_selected) + step, 0, keys.size() - 1)
	if keys[next] != _selected:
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
	var entries := _chart.records().duplicate()
	entries.sort_custom(_closer)
	for entry in entries:
		_add_entry(entry)
		if first.is_empty() or (entry.landmark and entry.info == _note):
			first = entry.key
	if _items.has(_selected):
		first = _selected
	if first.is_empty():
		_selected = ""
		_count.text = ""
		_bearing.hide()
		_heading.add_theme_color_override("font_color", Ink.GOLD)
		_heading.text = "行迹初记"
		_flavor.text = "附近尚无图记。合卷后沿街走走，所见的人与景自会入图。"
	else:
		_chart.select_entry(first)


func _closer(a: Dictionary, b: Dictionary) -> bool:
	var da := _origin.distance_squared_to(a.pos)
	var db := _origin.distance_squared_to(b.pos)
	return da < db if da != db else a.key < b.key


## 图钉为了避让文字可以移位，方位始终取当前记录的真实脚点，只为近处已知事物题字。
func _relative_position(point: Vector2) -> String:
	var offset := point - _origin
	if offset.length_squared() < Grid.TILE * Grid.TILE:
		return "就在身旁"
	var sector := roundi(offset.angle() / TAU * BEARINGS.size())
	return BEARINGS[posmod(sector, BEARINGS.size())]


func _add_entry(entry: Dictionary) -> void:
	_items[entry.key] = entry
	var button: Button = ENTRY.instantiate()
	button.name = "Entry_" + entry.key
	button.tooltip_text = "%s　·　%s" % [entry.type, entry.name]
	button.get_node("%Mark").landmark = entry.landmark
	button.get_node("%Name").text = entry.name
	var category: Label = button.get_node("%Category")
	category.text = entry.type
	category.add_theme_color_override("font_color", entry.color)
	Ink.style_button(button, false)
	button.pressed.connect(_chart.select_entry.bind(entry.key))
	_list.add_child(button)
	_buttons[entry.key] = button


func _show_entry(id: String) -> void:
	if _queued or not is_visible_in_tree() or not _items.has(id):
		return
	if _selected != id and _buttons.has(_selected):
		Ink.style_button(_buttons[_selected], false)
	_selected = id
	var record: Dictionary = _items[id]
	_count.text = "%d / %d" % [_items.keys().find(id) + 1, _items.size()]
	_heading.text = record.name
	_heading.add_theme_color_override("font_color", record.color)
	_bearing.text = "%s　·　%s" % [record.type, _relative_position(record.pos)]
	_bearing.show()
	_flavor.text = record.info if not record.info.is_empty() else "途经此地，留下一笔。"
	Ink.style_button(_buttons[id], true)
	_reveal_entry.call_deferred(id)


func _reveal_entry(id: String) -> void:
	if not _queued and is_visible_in_tree() and id == _selected and _buttons.has(id):
		_scroller.ensure_control_visible(_buttons[id])
