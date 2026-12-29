extends Control
## A bounded notification lane. Repeating a notice extends it in place.
const Ink = preload("res://ui/ink.gd")

const RAIL := preload("res://ui/scenes/NoticeRail.tscn")
const NOTICE := preload("res://ui/scenes/Notice.tscn")

signal posted(message: String)

var _stack: VBoxContainer
var _items: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var rail: MarginContainer = RAIL.instantiate()
	add_child(rail)
	rail.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stack = rail.get_node("%Stack")
	set_process(false)


func send(message: String) -> void:
	if message.is_empty():
		return
	posted.emit(message)
	var lifetime := clampf(1.6 + message.length() * 0.105, 3.15, 8.0)
	for item in _items:
		if item.message == message:
			item.ttl = lifetime
			item.node.modulate.a = 1.0
			return
	if _items.size() >= 3:
		_discard(0)
	var lane: PanelContainer = NOTICE.instantiate()
	_stack.add_child(lane)
	lane.add_theme_stylebox_override("panel", Ink.box(Color("0b181fd7"), Color(Ink.GOLD, 0.32), 1, 22))
	var label: Label = lane.get_node("%Message")
	var font := label.get_theme_font("font")
	var natural := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size"))
	label.custom_minimum_size.x = minf(ceilf(natural.x) + 4.0, size.x * 0.54)
	label.text = message
	_items.append({"message": message, "node": lane, "ttl": lifetime})
	set_process(true)


func dismiss_all() -> void:
	while not _items.is_empty():
		_discard(0)
	set_process(false)


func _process(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		var item: Dictionary = _items[i]
		item.ttl -= delta
		item.node.modulate.a = clampf(item.ttl * 4, 0.0, 1.0)
		if item.ttl <= 0:
			_discard(i)
	if _items.is_empty():
		set_process(false)


func _discard(index: int) -> void:
	_items[index].node.queue_free()
	_items.remove_at(index)
