extends Control
## 统一三令面板。地图、剧情及交易共用入口，按键和鼠标共用同一组命令。
## 完成选择后先收起本面板，再调用剧情回调，避免吞掉下一段操作。

const Ink = preload("res://ui/ink.gd")
const Service = preload("res://dining/service.gd")
const Checks = preload("res://dining/checks.gd")
const Table = preload("res://dining/table.gd")
const Satchel = preload("res://dining/satchel.gd")
const NUMBERS := [KEY_1, KEY_2, KEY_3, KEY_4]
const KEYPAD := [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4]
const DIRECTIONS := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT,
		KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
const UI_MOVES := {"ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT,
		"ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN}

var host
var meal: Service
var items: Array[Dictionary] = []
var selected_item := 0
var selected_actor := 0
var cursor := -1

var _callback := Callable()
var _revision := 0
var _picking := false


func setup(port) -> void:
	host = port
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func open(id: String, callback: Callable = Callable()) -> void:
	if visible:
		return
	meal = Service.new(id, host.state, host.db, host.stats)
	_callback = callback
	_picking = false
	cursor = -1
	items.clear()
	if not meal.available():
		_close(meal.decide("cancel"))
		return
	show()
	_draw_page()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventMouseButton:
		return
	# 查验会换掉中间选项，药囊的确认键也靠近原先的第三项。双击不能直接代选下一页。
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		get_viewport().set_input_as_handled()


func on_key(event: InputEventKey) -> void:
	if not is_visible_in_tree() or not event.pressed or event.echo:
		return
	var key := event.keycode
	if key == KEY_ESCAPE:
		back()
	elif key == KEY_TAB:
		_move(Vector2i.UP if event.shift_pressed else Vector2i.DOWN)
	elif DIRECTIONS.has(key):
		_move(DIRECTIONS[key])
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE]:
		_accept()
	else:
		var digit := NUMBERS.find(key) if key in NUMBERS else KEYPAD.find(key)
		if digit >= 0:
			if _picking:
				select_item(digit)
			elif digit < actions().size():
				choose(actions()[digit])


## 键盘只走宿主快捷键入口。若宿主已映射其他设备到 Godot 内置 UI 动作，也沿用相同选择规则。
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event is InputEventKey or event is InputEventMouse:
		return
	for key in UI_MOVES:
		if event.is_action_pressed(key):
			get_viewport().set_input_as_handled()
			_move(UI_MOVES[key])
			return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_accept()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func _move(direction: Vector2i) -> void:
	if _picking:
		if direction.y != 0:
			select_actor(wrapi(selected_actor + direction.y, 0, meal.team.crew.size()))
		else:
			select_item(wrapi(selected_item + direction.x, 0, items.size()))
		return
	var index := direction.x + direction.y
	if cursor < 0:
		cursor = 0 if index > 0 else actions().size() - 1
	else:
		cursor = wrapi(cursor + index, 0, actions().size())
	_draw_page()


func _accept() -> void:
	if _picking:
		confirm()
	elif cursor >= 0:
		choose(actions()[cursor])
	else:
		# 上一句对白也可用空格或 E 推进。刚换页的第一次确认只定位，不替玩家吃喝。
		_move(Vector2i.RIGHT)


func actions() -> Array:
	return meal.actions()


func choose(action: String) -> void:
	if not _at_table() or _picking or action not in actions():
		return
	meal.supply_note = ""
	cursor = -1
	host.sound("click")
	match action:
		"cancel":
			_submit(meal.decide("cancel"))
		"inspect_poison":
			var new_insight := meal.inspect()
			if new_insight:
				_save()
			if meal.finding == Checks.Finding.REVEALED:
				host.sound("arrayBreak")
			else:
				host.sound("heal" if meal.finding == Checks.Finding.CLEAR else "click")
			_draw_page()
		"apply_poison":
			_pick()
		_:
			_submit(meal.decide(action))


func back() -> void:
	if not _at_table():
		return
	host.sound("click")
	if _picking:
		_picking = false
		_draw_page()
	else:
		_submit(meal.decide("cancel"))


func select_actor(index: int) -> void:
	if _picking and index >= 0 and index < meal.team.crew.size():
		selected_actor = index
		host.sound("click")
		_draw_page()


func select_item(index: int) -> void:
	if _picking and index >= 0 and index < items.size():
		selected_item = index
		host.sound("click")
		_draw_page()


func confirm() -> void:
	if not _at_table() or not _picking:
		return
	if selected_actor < 0 or selected_actor >= meal.team.crew.size() \
			or selected_item < 0 or selected_item >= items.size():
		back()
		return
	if not meal.accepts(items[selected_item].id):
		host.toast("此物在这里派不上用场，请另选一份。")
		return
	var hero_id: String = meal.team.crew[selected_actor].id
	host.sound("click")
	_submit(meal.decide("apply_poison", items[selected_item].id, hero_id))


func _pick() -> void:
	if not meal.can_counter():
		host.toast("此处不宜施展奇艺，药囊里一份未少。")
		_draw_page()
		return
	items = meal.selection()
	if meal.team.crew.is_empty():
		host.toast("暂无可同行的侠友。")
		_draw_page()
		return
	selected_item = -1
	for index in items.size():
		if meal.accepts(items[index].id):
			selected_item = index
			break
	if selected_item < 0:
		# 空囊与药种不合共用同一反馈，不把手上没有的东西列成已持有的选项。
		meal.supply_note = meal.supplies.missing(host.state, meal.dish)
		_draw_page()
		return
	selected_actor = 0
	for i in range(meal.team.crew.size()):
		if meal.team.crew[i].id == meal.team.expert:
			selected_actor = i
			break
	_picking = true
	_draw_page()


func _submit(result: Dictionary) -> void:
	if result.is_empty():
		_picking = false
		_draw_page()
		return
	if not result.cancel or result.new_observation:
		_save()
	_close(result)


## 同一地点也可能跨时节重建。旧页失效时不把答复交给另一场戏。
func _at_table() -> bool:
	if not visible or meal == null:
		return false
	if meal.on_site(host.state) and meal.available():
		return true
	_callback = Callable()
	_close({"notice": ""})
	return false


func _save() -> void:
	host.refresh()
	host.save_game(true)


func _close(result: Dictionary) -> void:
	var done := _callback
	_callback = Callable()
	_revision += 1
	meal = null
	_picking = false
	hide()
	Ink.clear(self)
	if not result.notice.is_empty():
		host.toast(result.notice)
	if done.is_valid():
		done.call(result)


func guard(method: Callable) -> Callable:
	return _dispatch.bind(method, _revision)


func _dispatch(method: Callable, revision: int) -> void:
	if revision == _revision and is_visible_in_tree():
		method.call()


func _draw_page() -> void:
	_revision += 1
	Ink.clear(self)
	var page = Satchel.new() if _picking else Table.new()
	page.setup(self)
	page.build()
