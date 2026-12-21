extends MarginContainer
## 交锋记录按发生顺序保存。展开抽屉时才排版，隐藏时不参与战局绘制或输入。
const Ink = preload("res://ui/ink.gd")
const Paint = preload("res://battle/view/paint.gd")
const Style = preload("res://battle/view/command_style.gd")
const Rules = preload("res://battle/rules.gd")

signal dismissed

@onready var _page: PanelContainer = %Page
@onready var _list: RichTextLabel = %Lines
var _entries: Array[Dictionary] = []
var _rendered := 0


func setup(host, rules: Rules) -> void:
	_page.add_theme_stylebox_override("panel", Style.paper(0.8, 23))
	Style.transparent_text(_list)
	Style.headline(%Caption, host.heading_font)
	Style.bind_action(%Close, dismissed.emit)
	%Hint.add_theme_color_override("font_color", Ink.MUTED)
	%Place.text = rules.encounter.title
	log_entry(Paint.clean(rules.encounter.subtitle), "gold")


func log_entry(text: String, tone: String) -> void:
	_entries.append({"text": text, "tone": tone})


func open() -> void:
	show()
	if _rendered != _entries.size():
		_list.clear()
		for i in range(_entries.size() - 1, -1, -1):
			var entry := _entries[i]
			var line: String = entry.text
			if entry.tone == "round":
				line = "——   %s   ——" % line
			_list.push_color(Paint.tone(entry.tone))
			_list.add_text(line + "\n\n")
			_list.pop()
		_rendered = _entries.size()
	_list.scroll_to_line(0)
	queue_redraw()


func scroll_page(key: int) -> void:
	Paint.scroll_page(_list, key)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not _page.get_global_rect().has_point(get_global_mouse_position()):
			dismissed.emit()


func _draw() -> void:
	Style.wash(self, Rect2(Vector2.ZERO, size), Color("081b2521"), Color("09172365"))
