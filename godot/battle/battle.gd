extends Control
## 交锋入口。隔离宿主、规则状态机与演出；每次开战独立实例化，无跨场定时器。

const Ink = preload("res://ui/ink.gd")
const Rules = preload("res://battle/rules.gd")
const Battlefield = preload("res://battle/view/battlefield.gd")
const STAGE: PackedScene = preload("res://battle/BattleStage.tscn")
const Cursor = preload("res://battle/view/board_cursor.gd")
const Cues = preload("res://battle/view/skill_cues.gd")
const Dining = preload("res://dining/effects.gd")
const Preparations = preload("res://story/preparations.gd")
const MAX_STEP_SECONDS := 0.10

signal score_requested(encounter_id: String, recon_count: int)

var rules: Rules
var _host
var _view: Battlefield
var _callback: Callable
var _speed := 1
var _wait := 0.0
var _inspected: Dictionary = {}
var _selected: Dictionary = {}
var _guest_seats: Dictionary = {}


func setup(host) -> void:
	_host = host
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	set_process_input(false)
	set_process(false)
	hide()


func start(encounter_id: String, party: Array, formations: Array,
		levels: Dictionary, callback: Callable) -> void:
	if rules:
		return
	if party.is_empty() or not _host.db.ENCOUNTERS.has(encounter_id):
		if callback.is_valid():
			# 入口不能成立时按原场次撤回，不能给剧情留下一个无法核销的空编号。
			callback.call(false, {"id": encounter_id, "roundCount": 0, "rewards": {},
				"usedRevival": false, "alarmRaised": false}, true, [])
		return
	_callback = callback
	_guest_seats = {}
	var food := Dining.for_battle(_host.state, _host.db, encounter_id)
	rules = Rules.new(_host.db, encounter_id, party, formations, levels,
		_host.stats, _host.power, _host.state.worldFlags, _host.state.get("preparations", {}), food)
	_inspected = rules.units.player[0]
	_selected = {}
	_view = STAGE.instantiate() as Battlefield
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.setup(_host, rules)
	_connect_view()
	score_requested.emit(encounter_id, rules.encounter.get("reconCount", -1))
	show()
	set_process_input(true)
	set_process(true)
	_refresh()


func _connect_view() -> void:
	_view.effects.missile_released.connect(_host.sound)
	_view.header.retreat_pressed.connect(retreat)
	_view.header.speed_pressed.connect(_toggle_speed)
	_view.header.help_pressed.connect(_toggle_help)
	_view.header.record_pressed.connect(_toggle_record)
	_view.header.person_pressed.connect(_inspect_live)
	_view.guide.dismissed.connect(_toggle_help)
	_view.record.dismissed.connect(_toggle_record)
	_view.center.started.connect(start_combat)
	_view.center.aligned.connect(auto_align)
	_view.center.preview_chosen.connect(_preview_formation)
	_view.board.chosen.connect(cell_pressed)
	_view.board.inspected.connect(_inspect)
	_view.board.moved.connect(_move_by_drag)
	_view.action_bar.skill_chosen.connect(select_skill)
	_view.center.rest_requested.connect(rest)
	_view.result.confirmed.connect(confirm_result)
	_view.result.record_requested.connect(_toggle_record)


func _process(delta: float) -> void:
	if not rules or _view.covered() or _view.action_bar.inspection_open() or rules.phase == "result":
		return
	# 将跨越命中拍的帧拆为两段。起手和收势共用同一时间预算，换倍速时不重置计时。
	# 长时间失焦后也不会一帧扫过整招，让玩家看不到出手结果。
	var remaining := minf(delta, MAX_STEP_SECONDS) * _speed
	while remaining > 0.0:
		if _wait <= 0.0:
			_animate(remaining)
			return
		var elapsed := minf(remaining, _wait)
		_animate(elapsed)
		remaining -= elapsed
		_wait -= elapsed
		if _wait > 0.0:
			return
		rules.advance()
		_refresh()
		if not rules or rules.phase == "result":
			return


func _animate(elapsed: float) -> void:
	_view.atmosphere.advance(elapsed)
	_view.board.advance(elapsed)
	_view.effects.advance(elapsed)


func _input(event: InputEvent) -> void:
	if not rules or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		get_viewport().set_input_as_handled()
		_cancel()


func on_key(event: InputEventKey) -> void:
	if not rules or not event.pressed or event.echo:
		return
	var key := event.keycode
	var enter := key in [KEY_ENTER, KEY_KP_ENTER]
	if _view.record.visible:
		if enter or key in [KEY_L, KEY_ESCAPE, KEY_SPACE]:
			_toggle_record()
		elif key in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_view.record.scroll_page(key)
		return
	if _view.guide.visible:
		if enter or key in [KEY_ESCAPE, KEY_SPACE, KEY_H]:
			_toggle_help()
		elif key in [KEY_TAB, KEY_LEFT, KEY_RIGHT]:
			_view.guide.switch_page()
		elif key in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_view.guide.scroll_page(key)
		return
	if key == KEY_L:
		_toggle_record()
		return
	if rules.phase == "result":
		if enter:
			confirm_result()
		elif key in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_view.result.scroll_page(key)
		return
	if _view.inspector.visible and _inspection_key(key, event.shift_pressed):
		return
	if key == KEY_I:
		if rules.selected.is_empty():
			_view.action_bar.inspect(_view.board.pointed_unit())
		elif rules.phase == "player":
			_host.toast("按 Esc 收招，再按 I 查阅人物。")
	elif key == KEY_H:
		_toggle_help()
	elif key == KEY_V:
		_toggle_speed()
	elif key == KEY_ESCAPE and event.shift_pressed:
		retreat()
	elif key == KEY_ESCAPE:
		_cancel()
	elif key in Cursor.AXES:
		_view.board.move_cursor(key)
	elif rules.phase == "prep":
		_deployment_key(key, event.shift_pressed)
	elif key == KEY_R:
		rest()
	elif key >= KEY_1 and key <= KEY_4:
		select_skill(key - KEY_1)
	elif key >= KEY_KP_1 and key <= KEY_KP_4:
		select_skill(key - KEY_KP_1)
	elif key == KEY_TAB:
		_view.board.move_cursor(key, event.shift_pressed)
	elif enter or key == KEY_SPACE:
		_view.board.confirm_cursor()


func _inspection_key(key: Key, reverse: bool) -> bool:
	match key:
		KEY_PAGEUP, KEY_PAGEDOWN:
			_view.inspector.scroll_page(key)
		KEY_LEFT, KEY_RIGHT, KEY_TAB:
			_view.inspector.switch_page(key == KEY_LEFT or (key == KEY_TAB and reverse))
		KEY_UP, KEY_DOWN:
			_view.inspector.scroll_line(key)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_I:
			if _view.action_bar.close_inspection():
				_host.sound("click")
		_:
			return false
	return true


func _deployment_key(key: int, reverse: bool) -> void:
	match key:
		KEY_ENTER, KEY_KP_ENTER:
			start_combat()
		KEY_SPACE:
			_view.board.confirm_cursor()
		KEY_TAB:
			_view.center.cycle_formation(reverse)
		KEY_F:
			auto_align()


func _cancel() -> void:
	if _view.record.visible:
		_toggle_record()
		return
	if _view.guide.visible:
		_toggle_help()
		return
	if rules.phase == "result":
		return
	if _view.action_bar.close_inspection():
		_host.sound("click")
		return
	var dropped := _view.board.cancel_drag() if rules.phase == "prep" else false
	if dropped or rules.cancel_selection() or (rules.phase == "prep" and not _selected.is_empty()):
		_selected = {}
		_view.board.clear_cursor()
		_refresh()
		_host.sound("click")


func _toggle_speed() -> void:
	if not rules or _view.covered() or rules.phase == "result":
		return
	_speed = 2 if _speed == 1 else 1
	_view.header.refresh(_speed)
	_host.sound("click")


func _toggle_help() -> void:
	if rules and not _view.record.visible and rules.phase != "result":
		if _view.guide.visible:
			_view.guide.hide()
		else:
			_view.board.cancel_drag()
			_view.guide.open()
		_host.sound("click")


func _toggle_record() -> void:
	if not rules or _view.guide.visible:
		return
	if _view.record.visible:
		_view.record.hide()
	else:
		_view.board.cancel_drag()
		_view.record.open()
	_host.sound("click")


func _preview_formation(id: String) -> void:
	if rules and rules.phase == "prep":
		_view.board.cancel_drag()
		rules.preview(id)
		_refresh()


func auto_align() -> void:
	if rules and rules.phase == "prep":
		_view.board.cancel_drag()
		if rules.auto_align():
			_selected = {}
			_view.board.clear_cursor()
		_refresh()


func _inspect(unit: Dictionary) -> void:
	if rules and rules.phase == "prep" and not unit.is_empty() and not _view.action_bar.inspection_open():
		_inspected = unit
		_view.board.refresh(_inspected, _selected)
		_view.action_bar.refresh(_inspected)


func _inspect_live(unit: Dictionary) -> void:
	if not rules or _view.covered() or rules.phase in ["prep", "result"] or not rules.selected.is_empty():
		return
	if not unit.is_empty() and unit.hp > 0:
		_view.action_bar.inspect(unit)


func _move_by_drag(origin: Vector2i, dest: Vector2i, id: String) -> void:
	if not rules or rules.phase != "prep" or _view.covered():
		return
	var unit := rules.field.occupant("player", origin)
	# 拖拽中若已按 F 重排，源格可能已是另一位队友，不能替新占位者移动。
	if unit.get("id", "") == id and rules.move_player(unit, dest):
		_selected = {}
		_inspected = unit
		_view.board.clear_cursor()
		_refresh()


func cell_pressed(side: String, row: int, col: int) -> void:
	if not rules or _view.covered():
		return
	var point := Vector2i(col, row)
	if rules.phase == "prep":
		_click_formation(side, point)
	elif rules.selected.is_empty():
		_inspect_live(rules.field.occupant(side, point))
	elif rules.phase == "player":
		rules.cast(side, point)
		_refresh()


func _click_formation(side: String, point: Vector2i) -> void:
	var unit := rules.field.occupant(side, point)
	if side == "player" and not _selected.is_empty() and unit != _selected:
		if rules.move_player(_selected, point):
			_inspected = _selected
			_selected = {}
	elif not unit.is_empty():
		_host.sound("click")
		_inspected = unit
		if side == "player":
			_selected = {} if unit == _selected else unit
	_view.board.clear_cursor()
	_refresh()


func start_combat() -> void:
	if not rules or rules.phase != "prep" or _view.covered():
		return
	_view.board.cancel_drag()
	_selected = {}
	rules.begin()
	_refresh()


func select_skill(index: int) -> void:
	if not rules or rules.phase != "player" or _view.covered():
		return
	if index < 0 or index >= rules.active.skills.size():
		return
	var id: String = rules.active.skills[index]
	if rules.select(id):
		_host.sound("click")
		_refresh()
	else:
		var skill: Dictionary = _host.db.SKILLS[id]
		_host.toast("【%s】需 %d 点真气。可按 R 调息回气。" % [skill.name, skill.cost])


func rest() -> void:
	if rules and not _view.covered() and rules.rest():
		_host.sound("click")
		_refresh()


func _refresh() -> void:
	_wait = rules.wait_ms * 0.001
	var first_loss := rules.phase == "result" and not rules.victory and not _view.result.visible
	_view.refresh(_inspected, _selected, _speed)
	if first_loss and Preparations.keep_after_loss(_host.db, rules.encounter.id):
		_view.result.note_retained(_retained_supplies())
	var events := rules.events.take()
	for cue in Cues.batch(events, rules.active):
		_host.sound(cue)
	var visible_events: Array[Dictionary] = []
	for event in events:
		match event.kind:
			"placement":
				# 只记录拖动、点击和一键入阵发出的布阵事件，不记交锋中的震退。
				var member: Dictionary = _host.member(event.id)
				if not member.is_empty():
					member.defaultPos = {"row": event.row, "col": event.col}
				else:
					_guest_seats[event.id] = {"row": event.row, "col": event.col}
			"sound":
				continue
			"toast":
				_host.toast(event.text)
			_:
				visible_events.append(event)
	_view.present(visible_events, _speed)


## 只把当场已有的药名和自身食补名传给战果页。投给对方的药不在保留之列。
func _retained_supplies() -> PackedStringArray:
	var kept := rules.tactics.medicines.duplicate()
	var gifts: Dictionary = _host.db.get("DINING", {}).get("gifts", {})
	for flag: String in [Dining.WARM, Dining.ENERGY]:
		if _host.state.worldFlags.get(flag, false) and gifts.has(flag):
			kept.append(gifts[flag].name)
	return kept


func retreat() -> void:
	if rules and rules.phase != "result" and not _view.covered():
		_close(false, true, [])


func confirm_result() -> void:
	if rules and rules.phase == "result" and not _view.covered():
		_close(rules.victory, false, rules.growth_report())


func _close(won: bool, retreated: bool, growth: Array) -> void:
	# 回调可能马上开启下一段剧情或另一场战斗；先断开旧场次的全部输入。
	var callback := _callback
	_view.board.cancel_drag()
	var encounter := rules.tactics.report(rules.round_no, won and not retreated)
	if won and not retreated and not _guest_seats.is_empty():
		# 只有剧情确认当场正式入队的人才会采用临时阵位，其他来客不写入存档。
		encounter.joiningSeats = _guest_seats
	_guest_seats = {}
	_callback = Callable()
	set_process_input(false)
	set_process(false)
	score_requested.emit("", -1)
	hide()
	_wait = 0.0
	_inspected = {}
	_selected = {}
	rules = null
	_view = null
	Ink.clear(self)
	if callback.is_valid():
		callback.call(won, encounter, retreated, growth)
