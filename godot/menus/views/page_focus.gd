extends RefCounted
## 键盘只在当前模态窗口内浏览。首次确认仅落焦，始终复用与鼠标相同的按钮回调。
## 保留每个控件原有的可见样式；移开时将焦点交还当前窗口。

const Ink = preload("res://ui/ink.gd")
const AXIS := {
	KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT
}
const PAGES := [KEY_HOME, KEY_END, KEY_PAGEUP, KEY_PAGEDOWN]
const ACCEPT := [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
var _current: Control
var _old_mode := Control.FOCUS_NONE


func active() -> bool:
	return is_instance_valid(_current) and _current.is_visible_in_tree() and _current.has_focus()


func clear() -> void:
	if is_instance_valid(_current):
		if _current.has_focus():
			_current.release_focus()
		_current.focus_mode = _old_mode
	_current = null


func current_name() -> String:
	return String(_current.name) if active() else ""


func restore(root: Control, key: String) -> Control:
	if key.is_empty() or not root.is_visible_in_tree():
		return null
	var choices: Array[Control] = []
	_collect(root, choices)
	for control in choices:
		if control.name == key:
			_focus(control)
			return control
	return null


func handle(root: Control, event: InputEventKey, preferred: String, main_scroll: ScrollContainer = null) -> void:
	if not root.is_visible_in_tree() or not event.pressed or event.echo:
		return
	var key := event.keycode
	if key != KEY_TAB and key not in ACCEPT and key not in PAGES and not AXIS.has(key):
		return
	var choices: Array[Control] = []
	_collect(root, choices)
	if choices.is_empty():
		return
	if not active() or _current not in choices:
		clear()
	if key in PAGES:
		_flip(choices, key, main_scroll)
	elif key in [KEY_UP, KEY_DOWN] and _reading(main_scroll, choices):
		# 列传等只读长卷没有下一枚按钮，方向键直接逐行翻阅，不在页签和合卷之间来回跳。
		_scroll_line(main_scroll, key)
	elif _current == null:
		_focus(_first(choices, preferred, key == KEY_TAB and event.shift_pressed))
	elif key == KEY_TAB:
		var step := -1 if event.shift_pressed else 1
		_focus(choices[posmod(choices.find(_current) + step, choices.size())])
	elif key in ACCEPT:
		if _current is Button and not _current.disabled:
			# 切换画幅、重排长文或拖动滚动条后，焦点可能仍属于卷外的按钮。
			# 先将它完整翻回视野，再接受下一次明确确认。
			if not _current.get_global_rect().has_area() or not _shown(_current, _scroll(_current)):
				_focus(_current)
				return
			_current.pressed.emit()
	elif key == KEY_LEFT or key == KEY_RIGHT:
		if _current is TabBar:
			_turn(_current, -1 if key == KEY_LEFT else 1)
		else:
			_move(choices, AXIS[key])
	elif not _move(choices, AXIS[key]) and is_instance_valid(main_scroll):
		_scroll_line(main_scroll, key)


func _reading(scroll: ScrollContainer, choices: Array[Control]) -> bool:
	if not is_instance_valid(scroll) or not scroll.is_visible_in_tree():
		return false
	if _current != null and not _current is TabBar:
		return false
	if scroll.get_v_scroll_bar().max_value <= scroll.get_v_scroll_bar().page:
		return false
	for choice in choices:
		if scroll.is_ancestor_of(choice):
			return false
	return true


static func _scroll_line(scroll: ScrollContainer, key: Key) -> void:
	var step := maxi(1, roundi(scroll.size.y * 0.15))
	scroll.scroll_vertical += step if key == KEY_DOWN else -step


func _collect(root: Control, results: Array[Control]) -> void:
	if not root.visible or root.is_queued_for_deletion() or root.has_meta("skip_keys"):
		return
	if root is Button:
		if not root.disabled:
			results.append(root)
		return
	if root is TabBar:
		results.append(root)
		return
	for child in root.get_children():
		if child is Control:
			_collect(child, results)


func _first(choices: Array[Control], preferred: String, reverse: bool) -> Control:
	if reverse:
		return choices.back()
	for control in choices:
		if control.name == preferred:
			return control
	for control in choices:
		if control.name != "Close":
			return control
	return choices.front()


func _focus(control: Control, reveal := true) -> void:
	clear()
	_current = control
	_old_mode = control.focus_mode
	control.focus_mode = Control.FOCUS_ALL
	var ring := Ink.box(Color("d5b16518"), Ink.GOLD, 2, 9)
	ring.border_color = Ink.GOLD
	control.add_theme_stylebox_override("tab_focus" if control is TabBar else "focus", ring)
	control.grab_focus()
	if not reveal:
		return
	var scroll := _scroll(control)
	if not scroll:
		return
	# 操作键在卡片下沿。容得下时一并露出名称、效果与用量。
	var focus_rect := control
	var next := control.get_parent()
	while next is Control and next != scroll:
		if next is PanelContainer and next.size.y <= scroll.size.y:
			focus_rect = next
		next = next.get_parent()
	scroll.ensure_control_visible(focus_rect)


func _turn(bar: TabBar, step: int) -> void:
	for offset in range(1, bar.tab_count):
		var index := posmod(bar.current_tab + step * offset, bar.tab_count)
		if not bar.is_tab_disabled(index) and not bar.is_tab_hidden(index):
			bar.current_tab = index
			return


static func _scroll(control: Control) -> ScrollContainer:
	if not is_instance_valid(control):
		return null
	var node := control.get_parent()
	while node is Control:
		if node is ScrollContainer:
			return node
		node = node.get_parent()
	return null


func _flip(choices: Array[Control], key: Key, main_scroll: ScrollContainer) -> void:
	var scroll := _scroll(_current)
	if scroll == null:
		scroll = main_scroll
	if scroll == null:
		_focus(choices.front() if key in [KEY_HOME, KEY_PAGEUP] else choices.back())
		return
	var delta := maxi(1, floori(scroll.size.y * 0.84))
	var bar := scroll.get_v_scroll_bar()
	var maximum := maxi(0, ceili(bar.max_value - bar.page))
	var origin := scroll.scroll_vertical
	var position := origin
	match key:
		KEY_HOME: position = 0
		KEY_END: position = maximum
		KEY_PAGEUP: position = maxi(0, origin - delta)
		KEY_PAGEDOWN: position = mini(maximum, origin + delta)
	var reverse := key in [KEY_END, KEY_PAGEDOWN]
	clear()
	if reverse:
		choices.reverse()
	# 容器在布局阶段才会刷新子项坐标。先从旧位置算出翻页后的可见范围，
	# 最后再提交滚量，防止“落焦时保证可见”把末页拉回原处。
	var visible_area := scroll.get_global_rect()
	visible_area.position.y += position - origin
	for control in choices:
		if _scroll(control) == scroll and visible_area.encloses(control.get_global_rect()):
			_focus(control, false)
			break
	scroll.scroll_vertical = position


static func _shown(control: Control, viewport: ScrollContainer) -> bool:
	return viewport == null or viewport.get_global_rect().has_point(control.get_global_rect().get_center())


func _move(choices: Array[Control], axis: Vector2) -> bool:
	var from_scroll := _scroll(_current)
	var here := _current.get_global_rect().get_center()
	var best := INF
	var chosen: Control
	var within_scroll := false
	for candidate in choices:
		if candidate == _current:
			continue
		var owner := _scroll(candidate)
		# 左右换栏只落在眼前可见的行，沿卷上下则允许滚出下一项。
		if (axis.x != 0.0 or owner != from_scroll) and not _shown(candidate, owner):
			continue
		var offset := candidate.get_global_rect().get_center() - here
		var distance := axis.dot(offset)
		if distance <= 0.0:
			continue
		var sideways := absf(axis.cross(offset))
		if sideways > distance * 2.0 and not (candidate is TabBar or _current is TabBar):
			continue
		var score := distance + sideways * 2.0
		# 穿戴和选人时先在本卷向下翻，末行之后才移至固定的战备栏。
		var aligned := axis.y != 0.0 and from_scroll != null and owner == from_scroll
		if within_scroll and not aligned:
			continue
		if aligned and not within_scroll:
			within_scroll = true
			best = INF
		if score < best:
			chosen = candidate
			best = score
	if chosen:
		_focus(chosen)
		return true
	return false
