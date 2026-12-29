extends RefCounted
## 山河志左右两栏各自卷动。目录键只会换卷或翻到正文，不会代替玩家拆信。
const Ink = preload("res://ui/ink.gd")
const PageFocus = preload("res://menus/views/page_focus.gd")

var _body: ScrollContainer
var _index: ScrollContainer
var _links := {}
var _current := ""
var _lit: PanelContainer
var _previous: StyleBox


func _init(body: ScrollContainer, contents: ScrollContainer) -> void:
	_body = body
	_index = contents


func register(entry: Button) -> void:
	_links[String(entry.name)] = entry


func highlight(key: String) -> void:
	if _links.has(_current):
		Ink.style_button(_links[_current], false)
	_current = key
	if _links.has(key):
		Ink.style_button(_links[key], true)


func jump(key: String, page: PanelContainer) -> void:
	if not is_instance_valid(page) or not page.is_visible_in_tree():
		return
	highlight(key)
	if is_instance_valid(_lit):
		_lit.add_theme_stylebox_override("panel", _previous)
	_lit = page
	_previous = page.get_theme_stylebox("panel")
	var marked := _previous.duplicate() as StyleBoxFlat
	if marked:
		marked.border_color = Ink.GOLD
		marked.set_border_width_all(2)
		page.add_theme_stylebox_override("panel", marked)
	_body.scroll_vertical += roundi(page.get_global_rect().position.y - _body.get_global_rect().position.y)


func navigate(key: Key, focus: PageFocus, root: Control) -> bool:
	if _links.is_empty():
		return false
	var focused := focus.current_name()
	if (focused.is_empty() and key == KEY_LEFT) or (focused == "Tabs" and key == KEY_DOWN):
		var id: String = _current if _links.has(_current) else _links.keys().front()
		return focus.restore(root, id) != null
	if _links.has(focused) and (key == KEY_RIGHT or key in PageFocus.ACCEPT):
		var button: Button = _links[focused]
		if not _index.get_global_rect().has_point(button.get_global_rect().get_center()):
			_index.ensure_control_visible(button)
			return true
		focus.clear()
		button.pressed.emit()
		return true
	if focused.is_empty() and not _current.is_empty():
		return scroll(_body, key)
	return false


static func scroll(body: ScrollContainer, key: Key) -> bool:
	var step := maxi(1, roundi(body.size.y * 0.15))
	var page := maxi(1, roundi(body.size.y * 0.84))
	match key:
		KEY_UP: body.scroll_vertical -= step
		KEY_DOWN: body.scroll_vertical += step
		KEY_PAGEUP: body.scroll_vertical -= page
		KEY_PAGEDOWN: body.scroll_vertical += page
		KEY_HOME: body.scroll_vertical = 0
		KEY_END: body.scroll_vertical = ceili(body.get_v_scroll_bar().max_value)
		_: return false
	return true
